class_name Screens
extends Control
## Полноэкранные окна: старт, пауза, сохранения, победа и разбор провала.

signal new_game
signal resume
signal save_to(slot: String)
signal load_from(slot: String)
signal quality_picked(i: int)
signal quit_game
signal language_picked(code: String)
signal volume_picked(bus: String, on: bool)

const SLOT_NAMES := {"auto": "Автосохранение", "slot1": "Слот 1", "slot2": "Слот 2", "slot3": "Слот 3"}

var kind := ""
var _back := ""
var sound := {"Music": true, "Sfx": true}
var _box: VBoxContainer
var _shade: ColorRect
var _panel: PanelContainer
var _center: CenterContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_shade = ColorRect.new()
	_shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_shade)
	_center = CenterContainer.new()
	_center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_center)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UiKit.style(Color(0.065, 0.075, 0.087, 0.97), UiKit.LINE, 28, 6))
	_center.add_child(_panel)
	_box = VBoxContainer.new()
	_box.custom_minimum_size.x = 440
	_box.add_theme_constant_override("separation", 10)
	_panel.add_child(_box)
	close()


func close() -> void:
	kind = ""
	visible = false


func _open(k: String, title: String, lead: String, shade := 0.55, width := 440) -> void:
	kind = k
	visible = true
	_shade.color = Color(0.02, 0.025, 0.03, shade)
	_box.custom_minimum_size.x = width
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	_box.add_child(UiKit.label(title, 28, UiKit.INK, true))
	if lead != "":
		_box.add_child(UiKit.para(lead, 14))


func _add_button(text: String, action: Callable, main := false) -> Button:
	var b := UiKit.button(text, action)
	b.custom_minimum_size.y = 40
	if main:
		b.add_theme_stylebox_override("normal", UiKit.style(UiKit.AMBER, Color.TRANSPARENT, 10))
		b.add_theme_stylebox_override("hover", UiKit.style(UiKit.AMBER.lightened(0.15), Color.TRANSPARENT, 10))
		b.add_theme_color_override("font_color", Color(0.08, 0.08, 0.08))
		b.add_theme_color_override("font_hover_color", Color(0.08, 0.08, 0.08))
	_box.add_child(b)
	return b


func show_start() -> void:
	_open("start", "Объект-30: Под горой", "Постройте скрытую базу на отметке −30 м. Снаружи должны видеть только дорожный бизнес.", 0.35)
	for line in [
		"Сначала деньги: СТО и дробилка дают законный доход.",
		"Каждый зал оставляет улики: породу, лишние рейсы, тепло.",
		"Перед съёмкой или проверкой включайте режим тишины.",
	]:
		_box.add_child(UiKit.para(line, 13, UiKit.INK.darkened(0.12)))
	_add_button("Новая игра", func() -> void: new_game.emit(), true)
	var slot := _latest()
	if slot != "":
		_add_button("Продолжить", func() -> void: load_from.emit(slot))
	_add_button("Загрузить", show_slots.bind(false, "start"))
	_language_row()
	_add_button("Выйти", func() -> void: quit_game.emit())


func _latest() -> String:
	var best := ""
	var when := ""
	for s in SaveStore.SLOTS:
		var i := SaveStore.info(s)
		if not i.is_empty() and not i["over"] and str(i["saved_at"]) > when:
			when = i["saved_at"]
			best = s
	return best


func show_pause(quality: int) -> void:
	_open("pause", "Пауза", "")
	_add_button("Продолжить", func() -> void: resume.emit(), true)
	_add_button("Сохранить", show_slots.bind(true, "pause"))
	_add_button("Загрузить", show_slots.bind(false, "pause"))
	_add_button("Новая игра", func() -> void: new_game.emit())
	_row("Графика", ["Низкая", "Средняя", "Высокая"], quality, func(i: int) -> void: quality_picked.emit(i))
	_language_row()
	_row("Музыка", ["Выкл", "Вкл"], int(sound["Music"]), func(i: int) -> void: volume_picked.emit("Music", i == 1))
	_row("Звуки", ["Выкл", "Вкл"], int(sound["Sfx"]), func(i: int) -> void: volume_picked.emit("Sfx", i == 1))
	_box.add_child(UiKit.para("Мышь: левая выбирает и двигает, правая вращает, колесо приближает. Пробел — пауза, 1–3 — скорость, F1–F3 — камера, T — тишина, F5 / F9 — быстрое сохранение и загрузка.", 12))
	_add_button("Выйти из игры", func() -> void: quit_game.emit())


func _row(title: String, names: Array, active: int, on_pick: Callable) -> void:
	var row := HBoxContainer.new()
	var l := UiKit.label(title, 13, UiKit.DIM)
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(l)
	var g := UiKit.toggle_group(names, on_pick)
	for b in g:
		row.add_child(b)
	UiKit.mark(g, active)
	_box.add_child(row)


func _language_row() -> void:
	var row := HBoxContainer.new()
	var l := UiKit.label(Loc.t("Язык") + ("" if Loc.current() == "en" else " / Language"), 13, UiKit.DIM)
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(l)
	row.add_child(UiKit.button(Loc.LANGS[Loc.current()], show_languages.bind(kind)))
	_box.add_child(row)


func show_languages(back: String) -> void:
	_open("language", "Язык", "", 0.55, 520)
	_back = back
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	var codes := Loc.LANGS.keys()
	var g := UiKit.toggle_group(Loc.LANGS.values(), func(i: int) -> void: language_picked.emit(codes[i]))
	for b in g:
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 40
		grid.add_child(b)
	UiKit.mark(g, codes.find(Loc.current()))
	_box.add_child(grid)
	_add_button("Назад", go_back)


## Возврат с вложенного экрана туда, откуда он открыт.
func go_back() -> void:
	if _back == "start":
		show_start()
	else:
		show_pause(int(get_meta("quality", 1)))


func show_slots(saving: bool, back: String) -> void:
	_back = back
	_open("slots", "Сохранить игру" if saving else "Загрузить игру", "")
	for s in SaveStore.SLOTS:
		if saving and s == "auto":
			continue
		var i := SaveStore.info(s)
		var text := Loc.t(SLOT_NAMES[s])
		if i.is_empty():
			text += Loc.t(": пусто")
		else:
			text += Loc.t(": %s, подозрение %d%%, %s") % [Loc.low(Simulation.stamp(i["time"])), roundi(i["suspicion"]), i["saved_at"]]
		var b := _add_button(text, func() -> void: (save_to if saving else load_from).emit(s))
		b.disabled = not saving and i.is_empty()
	_add_button("Назад", go_back)


func show_end(sim: Simulation) -> void:
	var causes := sim.intel.causes()
	if sim.won:
		_open("end", "База готова", "Генеральная проверка ничего не нашла. Для всех это по-прежнему тоннель, гараж и теплица.", 0.6, 560)
	else:
		var top: String = causes[0][0] if not causes.is_empty() else "entrance"
		_open("end", "Базу раскрыли", Loc.t("Главная причина: %s. %s") % [Loc.low(Loc.t(Intel.INFO[top]["name"])), Loc.t(Intel.INFO[top]["why"])], 0.6, 560)
	_box.add_child(UiKit.label(Loc.t("Партия: %s, готовность %d%%, подозрение %d%%") % [Loc.low(Simulation.stamp(sim.time)), roundi(sim.readiness() * 100), roundi(sim.intel.suspicion)], 13, UiKit.DIM))
	if not causes.is_empty():
		_box.add_child(HSeparator.new())
		_box.add_child(UiKit.label("Откуда бралось подозрение", 15, UiKit.INK, true))
	for i in mini(5, causes.size()):
		var c: Array = causes[i]
		if c[1] < 0.02:
			continue
		var row := HBoxContainer.new()
		var n := UiKit.label(Intel.INFO[c[0]]["name"], 13)
		n.custom_minimum_size.x = 190
		row.add_child(n)
		var b := UiKit.bar(8)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.size_flags_vertical = SIZE_SHRINK_CENTER
		b.value = c[1]
		UiKit.tint(b, UiKit.BAD if i == 0 and not sim.won else UiKit.AMBER)
		row.add_child(b)
		var v := UiKit.label("%d%%" % roundi(c[1] * 100), 13, UiKit.DIM)
		v.custom_minimum_size.x = 40
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(v)
		_box.add_child(row)
	if not sim.won and not causes.is_empty():
		_box.add_child(UiKit.para(Loc.t("В следующий раз: ") + Loc.low(Loc.t(Intel.INFO[causes[0][0]]["fix"])), 13, UiKit.INK))
		var tail: Array = sim.log.filter(func(e: Dictionary) -> bool: return e["kind"] == "bad").slice(-3)
		if not tail.is_empty():
			_box.add_child(UiKit.label("Последние события", 15, UiKit.INK, true))
			for e in tail:
				_box.add_child(UiKit.para("%s. %s" % [Simulation.stamp(e["t"]), Loc.entry(e)], 12))
	_add_button("Новая игра", func() -> void: new_game.emit(), true)
	_add_button("Загрузить", show_slots.bind(false, "start"))
	_add_button("Осмотреть базу", close)
