class_name Hud
extends CanvasLayer
## Собирает панели и раз в 0,1 с обновляет их из симуляции.

signal layout_changed(d: Dictionary)
signal cell_picked(at: Vector2i)

var top := TopBar.new()
var build := BuildPanel.new()
var side := SidePanel.new()
var bottom := BottomBar.new()
var screens := Screens.new()
var mini_card := PanelContainer.new() # выбранный объект, когда правое окно убрано
var overlay: ShaderMaterial

var _root := Control.new()
var _play := Control.new() # всё, что скрывается под стартовым экраном
var _banner := PanelContainer.new()
var _banner_text: Label
var _banner_sub: Label
var _banner_bar: ProgressBar
var _flash := {} # запись журнала: переводится при показе, а не при получении
var _flash_t := 0.0
var _tabs := {} # значки скрытых окон
var _before: Array = [] # режимы окон до «чистого экрана»
var _mini_name: Label
var _mini_stop: Label
var _mini_btn: Button
var _mini_id := ""
var _hint := PanelContainer.new() # подсказка уровня над нижней панелью
var _hint_l: Label
var _hint_text := ""
var deep: DeepHud
var _hint_off := "" # подсказка, которую игрок закрыл


func _ready() -> void:
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UiKit.theme()
	add_child(_root)
	var tintr := ColorRect.new()
	tintr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tintr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay = ShaderMaterial.new()
	overlay.shader = load("res://shaders/scan_overlay.gdshader")
	tintr.material = overlay
	_root.add_child(tintr)
	_play.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_play.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_play)
	_play.add_child(top)
	_place(bottom, Control.PRESET_CENTER_BOTTOM, Vector4(0, -12, 0, -12))
	bottom.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var layer := Control.new() # отдельный слой: move_to_front не поднимет окно над баннером
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.layout_direction = Control.LAYOUT_DIRECTION_LTR # место окна не зеркалим, зеркалим содержимое
	_play.add_child(layer)
	for f: FloatPanel in [build, side]:
		layer.add_child(f)
		f.bottom_bar = bottom
		f.banner = _banner
		f.peers = [side if f == build else build]
		f.layout_changed.connect(_on_layout)
		var b := UiKit.icon_button("build" if f == build else "side", f.set_mode.bind(FloatPanel.Mode.OPEN), "B" if f == build else "J", 44)
		layer.add_child(b)
		_tabs[f] = b
	_make_banner()
	_make_mini()
	_make_hint()
	deep = DeepHud.new(self)
	_root.add_child(screens)
	get_viewport().size_changed.connect(_settle)
	_settle()


func _settle() -> void:
	for f: FloatPanel in [build, side]:
		f.settle()
		var b: Button = _tabs[f]
		b.visible = f.mode == FloatPanel.Mode.HIDDEN
		var view := _root.get_viewport_rect().size
		b.position = Vector2(12.0 if f.side == "left" else view.x - 56.0, clampf(f.off.y, FloatPanel.top, view.y - 120.0))
	if _tabs[build].visible and _tabs[side].visible and _tabs[build].position.distance_to(_tabs[side].position) < 48.0:
		_tabs[side].position.y += 52.0


func _on_layout() -> void:
	_settle()
	layout_changed.emit({"build": build.to_dict(), "side": side.to_dict()})


func set_layout(d: Variant) -> void:
	for k: String in ["build", "side"]:
		if d is Dictionary and d.get(k) is Dictionary:
			(get(k) as FloatPanel).from_dict(d[k])


func reset_layout() -> void:
	build.home()
	side.home()


## Щелчок по участку горы: показать его на вкладке «Гора».
func pick_cell(at: Vector2i) -> void:
	cell_picked.emit(at)
	build.show_group("base")
	deep.cell.show_cell(at)
	if at.x >= 0 and build.mode != FloatPanel.Mode.OPEN:
		build.set_mode(FloatPanel.Mode.OPEN)


func toggle(f: FloatPanel) -> void:
	f.set_mode(FloatPanel.Mode.OPEN if f.mode != FloatPanel.Mode.OPEN else FloatPanel.Mode.HIDDEN)


## Чистый экран: прячет оба окна, повторное нажатие возвращает как было.
func toggle_all() -> void:
	if build.mode == FloatPanel.Mode.HIDDEN and side.mode == FloatPanel.Mode.HIDDEN:
		var was := _before if not _before.is_empty() else [0, 0]
		build.set_mode(was[0])
		side.set_mode(was[1])
		_before = []
	else:
		_before = [build.mode, side.mode]
		build.set_mode(FloatPanel.Mode.HIDDEN)
		side.set_mode(FloatPanel.Mode.HIDDEN)


func _place(c: Control, preset: Control.LayoutPreset, off: Vector4) -> void:
	_play.add_child(c)
	c.set_anchors_preset(preset)
	c.offset_left = off.x
	c.offset_top = off.y
	c.offset_right = off.z
	c.offset_bottom = off.w


func _make_banner() -> void:
	_place(_banner, Control.PRESET_CENTER_TOP, Vector4(0, 76, 0, 76))
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = 420
	col.add_theme_constant_override("separation", 5)
	_banner.add_child(col)
	_banner_text = UiKit.label("", 15, UiKit.INK, true)
	_banner_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_banner_text)
	_banner_sub = UiKit.label("", 12, UiKit.DIM)
	_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_banner_sub)
	_banner_bar = UiKit.bar(5)
	col.add_child(_banner_bar)


func _make_mini() -> void:
	_play.add_child(mini_card)
	mini_card.visible = false
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = 300
	mini_card.add_child(col)
	_mini_name = UiKit.label("", 15, UiKit.INK, true)
	col.add_child(_mini_name)
	_mini_stop = UiKit.para("", 12, UiKit.AMBER)
	col.add_child(_mini_stop)
	var row := HBoxContainer.new()
	col.add_child(row)
	_mini_btn = UiKit.button("", func() -> void: side.build_pressed.emit(_mini_id))
	_mini_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_mini_btn)
	row.add_child(UiKit.button("Показать", func() -> void: side.focus_pressed.emit(_mini_id)))


func _make_hint() -> void:
	_play.add_child(_hint)
	_hint.visible = false
	_hint.add_theme_stylebox_override("panel", UiKit.style(UiKit.PANEL, Color(UiKit.AMBER, 0.55), 10))
	var row := HBoxContainer.new()
	_hint.add_child(row)
	_hint_l = UiKit.para("", 14, UiKit.INK)
	_hint_l.custom_minimum_size.x = 560
	_hint_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_hint_l)
	row.add_child(UiKit.icon_button("close", func() -> void:
		_hint_off = _hint_text
		_hint.visible = false, "Скрыть"))


func _refresh_hint(sim: Simulation) -> void:
	_hint_text = "" if sim.over else LevelDef.hint(sim)
	_hint.visible = _hint_text != "" and _hint_text != _hint_off and not mini_card.visible
	if not _hint.visible:
		return
	_hint_l.text = _hint_text
	_hint.size = Vector2.ZERO
	var view := _root.get_viewport_rect().size
	_hint.position = Vector2((view.x - _hint.size.x) * 0.5, bottom.position.y - _hint.size.y - 12.0)


## Новая партия: окна собираются под уровень.
func setup(sim: Simulation) -> void:
	_hint_off = ""
	build.setup(sim)
	side.reset(sim)
	bottom.setup(sim)
	deep.setup(sim)
	# Верхняя полоса стала выше или ниже: окна и баннер подвинутся за ней.
	FloatPanel.top = 108.0 if deep.on() else 76.0
	_banner.offset_top = FloatPanel.top
	_banner.offset_bottom = FloatPanel.top
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_settle()


func _refresh_mini(sim: Simulation, selected: String) -> void:
	_mini_id = selected
	mini_card.visible = selected != "" and side.mode != FloatPanel.Mode.OPEN and not deep.radio.visible
	if not mini_card.visible:
		return
	var lv := sim.level_of(selected)
	var title := Loc.t(Catalog.item(selected)["name"])
	_mini_name.text = Loc.t("%s, ур. %d") % [title, lv] if lv > 0 else title
	SidePanel.button_state(sim, selected, _mini_btn, _mini_stop)
	mini_card.size = Vector2.ZERO
	var view := _root.get_viewport_rect().size
	mini_card.position = Vector2((view.x - mini_card.size.x) * 0.5, bottom.position.y - mini_card.size.y - 12.0)


func set_alpha(v: float) -> void:
	build.alpha = v
	side.alpha = v


func set_playing(on: bool) -> void:
	_play.visible = on


func flash(kind: String, text: String, args: Array = []) -> void:
	_flash = {"kind": kind, "text": text, "args": args}
	_flash_t = 4.5


func clear_flash() -> void:
	_flash_t = 0.0
	_banner.visible = false


func tick(dt: float) -> void:
	_flash_t = maxf(0.0, _flash_t - dt)


func refresh(sim: Simulation, selected: String, speed_index: int) -> void:
	top.refresh(sim, speed_index)
	build.refresh(sim, selected)
	side.refresh(sim, selected)
	bottom.refresh(sim)
	if deep.on():
		deep.refresh()
		deep.fit(_root.get_viewport_rect().size)
	_refresh_mini(sim, selected)
	_refresh_hint(sim)
	(_tabs[side].get_node("Dot") as Panel).visible = side.news(sim)
	_refresh_banner(sim)


func _refresh_banner(sim: Simulation) -> void:
	var ev := sim.intel.event
	_banner.visible = _flash_t > 0.0 or not ev.is_empty()
	if _flash_t > 0.0 and (ev.is_empty() or ev["phase"] == "warn" and _flash["kind"] == "bad"):
		_banner_text.text = Loc.entry(_flash)
		_banner_text.add_theme_color_override("font_color", UiKit.kind_color(_flash["kind"]).lerp(UiKit.INK, 0.25))
		_banner_sub.visible = false
		_banner_bar.visible = false
		return
	if ev.is_empty():
		return
	_banner_sub.visible = true
	_banner_bar.visible = true
	var live: bool = ev["phase"] == "active"
	var n := Loc.t(Intel.EVENTS[ev["type"]]["name"])
	_banner_text.text = Loc.t("%s идёт, ещё %d с") % [n, ceili(ev["t"])] if live else Loc.t("%s через %d с") % [n, ceili(ev["t"])]
	_banner_text.add_theme_color_override("font_color", UiKit.BAD if live else UiKit.AMBER)
	_banner_bar.value = ev["t"] / ev["dur"]
	UiKit.tint(_banner_bar, UiKit.BAD if live else UiKit.AMBER)
	var hits: Array[String] = []
	for k in Intel.EVENTS[ev["type"]]["weights"]:
		var v := sim.intel.seen(sim, ev["type"], k)
		if v > 0.08:
			hits.append(Loc.low(Loc.t(Intel.INFO[k]["name"])))
	_banner_sub.text = Loc.t("Сейчас увидят: ") + ", ".join(hits) if not hits.is_empty() else "Сейчас смотреть не на что"
