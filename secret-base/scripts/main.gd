extends Node
## Точка сборки: время, ввод, сохранения. Симуляция, сцена и интерфейс друг о друге не знают.

const SPEEDS: Array[float] = [0.0, 1.0, 2.0, 4.0]
const SETTINGS := "user://settings.json"

var sim: Simulation
var world := WorldView.new()
var hud := Hud.new()
var sfx := Sfx.new()
var selected := ""
var speed_index := 1
var quality := 1
var settings := {}
var no_saves := false # замер скорости не трогает партии игрока

var _last_speed := 1
var _auto := false
var _slow_t := 0.0
var _ui_t := 0.0
var _day := 0
var _held_speed := -1 # скорость до паузы из-за потери фокуса
var _drag := Vector2.ZERO
var _dragging := false
var _held := 0 # кнопка мыши, нажатая в мире


func _ready() -> void:
	_read_settings()
	Loc.setup(settings.get("language", ""))
	add_child(sfx)
	add_child(world)
	add_child(hud)
	hud.top.speed_picked.connect(set_speed)
	hud.top.menu_pressed.connect(open_menu)
	hud.top.goal_pressed.connect(func() -> void:
		if sim.level["id"] > 0 and not sim.over:
			hud.screens.show_level(int(sim.level["id"]), "game", sim))
	hud.build.picked.connect(select.bind(true))
	hud.build.build_pressed.connect(_build)
	hud.side.build_pressed.connect(_build)
	hud.side.focus_pressed.connect(world.focus)
	hud.side.accept_pressed.connect(func(id: int) -> void: sim.economy.accept(sim, id))
	hud.bottom.mode_picked.connect(world.rig.set_mode)
	hud.bottom.action.connect(_action)
	world.rig.mode_changed.connect(hud.bottom.set_mode)
	hud.bottom.set_mode(world.rig.mode)
	var s := hud.screens
	s.new_game.connect(func() -> void: start_with(Simulation.new()))
	s.level_picked.connect(func(id: int) -> void:
		_keep_auto()
		start_with(Simulation.new(0, "", id)))
	s.deep_game.connect(func(n: int) -> void:
		if not (sim.rules is DeepRules):
			_keep_auto()
		var d := Simulation.new(0, "", LevelDef.DEEP)
		(d.rules as DeepRules).number = n
		start_with(d)
		DeepCards.intro(s))
	s.resume.connect(_resume)
	s.save_to.connect(func(slot: String) -> void:
		_save(slot)
		s.show_pause(quality))
	s.load_from.connect(_load)
	s.quality_picked.connect(func(i: int) -> void:
		_auto = false
		set_quality(i)
		_write_setting("quality", i))
	s.language_picked.connect(set_language)
	s.volume_picked.connect(func(bus: String, on: bool) -> void:
		_set_bus(bus, on)
		_write_setting(bus, on))
	s.scale_picked.connect(func(k: float) -> void:
		_fit_scale()
		_write_setting("ui_scale", k))
	s.alpha_picked.connect(func(k: float) -> void:
		hud.set_alpha(k)
		_write_setting("ui_alpha", k))
	s.windows_reset.connect(hud.reset_layout)
	s.flag_picked.connect(func(flag: String, on: bool) -> void:
		s.flags[flag] = on
		world.day.moving = s.flags["daylight"]
		_write_setting(flag, on))
	s.quit_game.connect(_quit)
	hud.cell_picked.connect(func(at: Vector2i) -> void:
		if world.deep:
			world.deep.select(at))
	hud.set_layout(settings.get("panels"))
	hud.layout_changed.connect(func(d: Dictionary) -> void: _write_setting("panels", d))
	_apply_settings()
	start_with(Simulation.new())
	s.playing = false
	hud.set_playing(false)
	s.show_start()
	var bench := Bench.requested()
	if not bench.is_empty():
		var b := Bench.new()
		b.main = self
		b.folder = bench[0]
		if bench.size() > 1:
			b.frames = maxi(1, bench[1].to_int())
		if bench.size() > 2:
			b.quality = clampi(bench[2].to_int(), 0, 2)
		add_child(b)


func start_with(s: Simulation) -> void:
	sim = s
	_day = int(s.time / Catalog.DAY)
	s.finished.connect(_on_finished)
	s.logged.connect(_on_logged)
	s.build_started.connect(func(_id: String) -> void: Sfx.play("build"))
	s.build_finished.connect(_on_built)
	world.bind(s)
	select("")
	hud.screens.close()
	hud.screens.playing = true
	hud.clear_flash()
	hud.setup(s)
	hud.set_playing(true)
	set_speed(1)
	hud.refresh(sim, selected, speed_index)


func _process(dt: float) -> void:
	_watch_speed(dt)
	# Длинный кадр (свёрнутое окно) не должен проматывать игру.
	dt = minf(dt, 0.1)
	var game_dt := 0.0
	var demo := hud.screens.kind == "start"
	if demo:
		world.step(dt, dt)
	else:
		if not hud.screens.visible and not sim.over:
			game_dt = dt * SPEEDS[speed_index]
			sim.advance(game_dt)
			_autosave()
		world.step(game_dt, dt)
	hud.tick(dt)
	hud.overlay.set_shader_parameter("mix_amount", world.rig.scan)
	hud.overlay.set_shader_parameter("alert", 1.0 if sim.intel.watched() and not sim.over else 0.0)
	_keys(dt)
	_ui_t -= dt
	if _ui_t <= 0.0:
		_ui_t = 0.1
		hud.refresh(sim, selected, speed_index)


func _autosave() -> void:
	var day := int(sim.time / Catalog.DAY)
	if day != _day:
		_day = day
		_keep_auto()


func _keep_auto() -> void:
	if hud.screens.playing and not sim.over and not no_saves:
		SaveStore.save("deep" if sim.rules is DeepRules else "auto", sim)


func _quit() -> void:
	_keep_auto()
	get_tree().quit()


func set_speed(i: int) -> void:
	if i > 0:
		_last_speed = i
	speed_index = i


func select(id: String, show := false) -> void:
	selected = id
	world.select(id)
	if id != "":
		hud.build.show_group(Catalog.item(id)["group"])
		if show:
			world.focus(id)


func _build(id: String) -> void:
	if sim.start_build(id):
		select(id)


func _action(id: String) -> void:
	match id:
		"quiet": sim.set_quiet(not sim.quiet)
		"dummy": sim.send_dummies()
		"tarp": sim.cover_spoil()
		"lawyer": sim.hire_lawyer()
		"plane":
			if sim.call_plane():
				world.rig.set_mode("surface")
		_: sim.rules.act(sim, id)


func _on_logged(e: Dictionary) -> void:
	if e["kind"] in ["bad", "warn"]:
		Sfx.play("bad" if e["kind"] == "bad" else "alert")
	if e["text"].begins_with("Предупреждение") and hud.screens.flags["warn_pause"]:
		set_speed(0)
	if e["kind"] in ["bad", "good"]:
		hud.flash(e["kind"], e["text"], e.get("args", []))


func _on_built(id: String) -> void:
	Sfx.play("done")
	if id == "garage":
		SteamBridge.unlock(SteamBridge.ACH_LIFT)


func _on_finished(win: bool) -> void:
	Sfx.play("done" if win else "bad")
	if not no_saves and not Campaign.record(sim):
		hud.flash("bad", "Не удалось записать сохранение")
	# Достижения — за базу целиком, а не за учебный уровень.
	if win and sim.level["need"].size() >= Catalog.REQUIRED.size():
		SteamBridge.unlock(SteamBridge.ACH_WIN)
		if sim.intel.suspicion < 25.0:
			SteamBridge.unlock(SteamBridge.ACH_CLEAN)
	hud.screens.show_end(sim)


func open_menu() -> void:
	if hud.screens.visible:
		if hud.screens.kind in ["slots", "language", "confirm", "settings", "map", "level"]:
			hud.screens.go_back()
		elif hud.screens.kind == "pause" and not sim.over:
			_resume()
		return
	if sim.over:
		hud.screens.show_end(sim)
	else:
		hud.screens.set_meta("quality", quality)
		hud.screens.level_id = int(sim.level["id"])
		hud.screens.show_pause(quality)


func _resume() -> void:
	hud.screens.close()


func _save(slot: String) -> void:
	if sim.over:
		hud.flash("warn", "Партия окончена, сохранять нечего")
	elif SaveStore.save(slot, sim):
		hud.flash("good", "Игра сохранена")
	else:
		hud.flash("bad", "Не удалось записать сохранение")


func _load(slot: String) -> void:
	var s := SaveStore.load_slot(slot)
	if s == null:
		var why: String = {"newer": "Сохранение сделано в более новой версии игры"}.get(SaveStore.error, "Сохранение не найдено или повреждено")
		hud.flash("bad", why)
		hud.screens.notice(why)
		return
	start_with(s)
	if s.over:
		hud.screens.show_end(s)
	elif s.rules is DeepRules and slot == "deep":
		var gone := SaveStore.away
		var gain := (s.rules as DeepRules).away_gain(s, gone)
		if not gain.is_empty():
			DeepCards.away(hud.screens, gone, gain)
			_keep_auto()


# --- Ввод ---

## Карту тянут и над окнами, если кнопку нажали в мире.
func _input(e: InputEvent) -> void:
	if _held == 0 or hud.screens.visible:
		return
	if e is InputEventMouseMotion:
		if e.button_mask == 0:
			_held = 0
			_dragging = false
			return
		_move_map(e)
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton and not e.pressed and e.button_index == _held:
		if _dragging and _drag.length() < 6.0:
			_click(e)
		_dragging = false
		_held = 0
		get_viewport().set_input_as_handled()


## В «Глубине» щелчок по разрезу выбирает участок горы, с Shift — ставит его в очередь на проходку.
func _click(e: InputEventMouseButton) -> void:
	if world.deep:
		var at := world.deep.pick(e.position)
		if at.x >= 0 and e.shift_pressed and not world.deep.rules.is_open(at.x, at.y):
			world.deep.rules.toggle_plan(at.x, at.y)
			Sfx.play("click")
			return
		hud.pick_cell(at)
		if at.x >= 0:
			select("")
			return
	select(world.pick(e.position))


func _move_map(e: InputEventMouseMotion) -> void:
	match _held:
		MOUSE_BUTTON_RIGHT: world.rig.orbit(e.relative)
		MOUSE_BUTTON_MIDDLE: world.rig.pan(e.relative)
		MOUSE_BUTTON_LEFT:
			_drag += e.relative
			if _drag.length() >= 6.0:
				world.rig.pan(e.relative)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		_key(e.keycode)
	if hud.screens.visible:
		return
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			world.rig.zoom(1.0)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			world.rig.zoom(-1.0)
		elif e.pressed and e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE] and _held == 0:
			_held = e.button_index
			_drag = Vector2.ZERO
			_dragging = e.button_index == MOUSE_BUTTON_LEFT


func _key(k: Key) -> void:
	if world.deep and hud.deep.window.visible and k == KEY_ESCAPE and not hud.screens.visible:
		hud.deep.window.close()
		return
	if k == KEY_ESCAPE:
		open_menu()
		return
	if hud.screens.visible:
		return
	if world.deep:
		for w: String in DeepBar.WINDOWS:
			if k == OS.find_keycode_from_string(DeepBar.WINDOWS[w][1]):
				hud.deep.open(w)
				return
	match k:
		KEY_SPACE: set_speed(_last_speed if speed_index == 0 else 0)
		KEY_1: set_speed(1)
		KEY_2: set_speed(2)
		KEY_3: set_speed(3)
		KEY_F1: world.rig.set_mode("cut")
		KEY_F2: world.rig.set_mode("surface")
		KEY_F3: world.rig.set_mode("scan")
		KEY_T: _action("quiet")
		KEY_B: hud.toggle(hud.build)
		KEY_J: hud.toggle(hud.side)
		KEY_TAB: hud.toggle_all()
		KEY_HOME: hud.reset_layout()
		KEY_F5: _save("quick")
		KEY_F9: _load("quick")
		KEY_F11:
			var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)


func _keys(dt: float) -> void:
	if hud.screens.visible:
		return
	var d := Vector2.ZERO
	d.x = float(Input.is_physical_key_pressed(KEY_A)) - float(Input.is_physical_key_pressed(KEY_D))
	d.y = float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S))
	if d != Vector2.ZERO:
		world.rig.pan(d * dt * 700.0)
	var r := float(Input.is_physical_key_pressed(KEY_Q)) - float(Input.is_physical_key_pressed(KEY_E))
	if r != 0.0:
		world.rig.orbit(Vector2(r * dt * 260.0, 0))


# --- Настройки ---

func set_quality(i: int) -> void:
	quality = i
	var vp := get_viewport()
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_4X, Viewport.MSAA_4X][i]
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if i == 0 else Viewport.SCREEN_SPACE_AA_DISABLED
	world.rig.env.ssao_enabled = i > 0
	world.rig.env.glow_enabled = i > 0
	RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 8192][i], true)
	world.set_quality(i)
	hud.screens.set_meta("quality", i)
	_fit_resolution()


## На экранах выше 1440p сцена считается в 1440 строк, интерфейс остаётся чётким.
func _fit_resolution() -> void:
	var rows := maxf(get_window().size.y, 1.0)
	get_viewport().scaling_3d_scale = [minf(0.75, 900.0 / rows), minf(1.0, 1440.0 / rows), 1.0][quality]


## Крупный интерфейс нужен маленьким экранам, но верхняя полоса уже 1240 не сожмётся.
func _fit_scale() -> void:
	var w := get_window()
	var base := maxf(1600.0, 900.0 * w.size.x / maxf(w.size.y, 1.0))
	w.content_scale_factor = clampf(hud.screens.ui_scale, 0.5, maxf(1.0, base / 1240.0))


func set_language(code: String) -> void:
	Loc.setup(code)
	_write_setting("language", code)
	world.sync()
	hud.refresh(sim, selected, speed_index)
	hud.screens.go_back()


func _set_bus(bus: String, on: bool) -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index(bus), not on)
	hud.screens.sound[bus] = on


func _read_settings() -> void:
	if FileAccess.file_exists(SETTINGS):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS))
		if d is Dictionary:
			settings = d


func _write_setting(key: String, value: Variant) -> void:
	settings[key] = value
	var f := FileAccess.open(SETTINGS, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(settings))


func _apply_settings() -> void:
	for bus: String in ["Music", "Sfx"]:
		_set_bus(bus, bool(settings.get(bus, true)))
	for flag: String in hud.screens.flags:
		hud.screens.flags[flag] = bool(settings.get(flag, hud.screens.flags[flag]))
	get_window().size_changed.connect(_fit_resolution)
	get_window().min_size = Vector2i(1024, 576)
	var small := get_window().size.y < 900
	hud.screens.ui_scale = Screens.SCALES[maxi(0, Screens.SCALES.find(snappedf(float(settings.get("ui_scale", 1.25 if small else 1.0)), 0.01)))]
	hud.screens.ui_alpha = Screens.ALPHAS[maxi(0, Screens.ALPHAS.find(snappedf(float(settings.get("ui_alpha", 0.95)), 0.01)))]
	hud.set_alpha(hud.screens.ui_alpha)
	world.day.moving = hud.screens.flags["daylight"]
	get_window().size_changed.connect(_fit_scale)
	_fit_scale()
	_auto = not settings.has("quality")
	if _auto:
		# Встроенная графика начинает с низкой, остальное решит замер.
		var weak := RenderingServer.get_video_adapter_type() in [RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU, RenderingDevice.DEVICE_TYPE_CPU]
		set_quality(0 if weak else 1)
	else:
		set_quality(clampi(int(settings["quality"]), 0, 2))


## Пока игрок не выбрал графику сам: четыре секунды ниже 45 кадров — ступень вниз.
func _watch_speed(raw_dt: float) -> void:
	if not _auto or quality == 0 or not get_window().has_focus():
		_slow_t = 0.0
		return
	_slow_t = _slow_t + raw_dt if Engine.get_frames_per_second() < 45.0 and raw_dt < 1.0 else 0.0
	if _slow_t > 4.0:
		_slow_t = 0.0
		set_quality(quality - 1)
		hud.flash("info", "Графика снижена, чтобы игра шла плавно")


## В фоне игра не должна греть видеокарту.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		Engine.max_fps = 20
		if sim and hud.screens.flags["focus_pause"] and speed_index > 0:
			_held_speed = speed_index
			set_speed(0)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		Engine.max_fps = 0
		if _held_speed > 0:
			set_speed(_held_speed)
		_held_speed = -1
	elif what == NOTIFICATION_WM_CLOSE_REQUEST and sim:
		_keep_auto()


func _exit_tree() -> void:
	Pal.clear()
	Kit.clear()
	Vehicles.clear_cache()
	Layout.clear()
	UiKit.bold = null
