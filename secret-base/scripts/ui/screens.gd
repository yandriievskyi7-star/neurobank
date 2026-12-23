class_name Screens
extends Control
## Полноэкранные окна: старт, пауза, сохранения, победа и разбор провала.

signal new_game
signal deep_game(number: int)
signal level_picked(id: int)
signal resume
signal save_to(slot: String)
signal load_from(slot: String)
signal quality_picked(i: int)
signal quit_game
signal language_picked(code: String)
signal volume_picked(bus: String, on: bool)
signal scale_picked(k: float)
signal alpha_picked(k: float)
signal windows_reset
signal flag_picked(name: String, on: bool)

const SLOT_NAMES := {"deep": "Глубина, автосохранение", "auto": "Автосохранение", "quick": "Быстрое сохранение", "slot1": "Слот 1", "slot2": "Слот 2", "slot3": "Слот 3"}

var kind := ""
var _back := ""
var sound := {"Music": true, "Sfx": true}
var flags := {"focus_pause": true, "warn_pause": false, "daylight": true}
const SCALES: Array[float] = [0.9, 1.0, 1.15, 1.25]
const ALPHAS: Array[float] = [0.8, 0.9, 0.95, 1.0]
var ui_scale := 1.0
var ui_alpha := 0.95
var _settings_from := "pause"
var playing := false # есть ли партия, которую жалко потерять
var level_id := 0 # уровень идущей партии, 0 — свободная игра
var _map_from := "start"
var _end_sim: Simulation
var _notice: Label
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


## Сообщение прямо в открытом окне: баннер под ним не виден.
func notice(text: String) -> void:
	if not visible:
		return
	if _notice == null or not is_instance_valid(_notice) or not _notice.is_inside_tree():
		_notice = UiKit.para("", 13, UiKit.BAD)
		_box.add_child(_notice)
		_box.move_child(_notice, 1)
	_notice.text = text


func _open(k: String, title: String, lead: String, shade := 0.55, width := 440) -> void:
	kind = k
	visible = true
	_notice = null
	_box.add_theme_constant_override("separation", 10)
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
	_open("start", "Объект-30: Под горой", "", 0.35, 480)
	_box.add_child(UiKit.para("«Глубина» — одна база на много часов. Тридцать горизонтов вниз, залы где захотите, свои люди, наука и чей-то стук снизу. Наверху тем временем скучный дорожный бизнес.", 14, UiKit.INK.darkened(0.12)))
	var slot := _latest()
	if slot != "":
		_add_button("Продолжить", func() -> void: load_from.emit(slot), true)
	var had := not SaveStore.info("deep").is_empty()
	_add_button("Глубина: новая база" if had else "Глубина", _ask_deep if had else func() -> void: deep_game.emit(30), slot == "")
	_add_button("Кампания: 12 коротких заданий", show_map.bind("start"))
	_add_button("Свободная игра", func() -> void: new_game.emit())
	_add_button("Загрузить", show_slots.bind(false, "start"))
	_language_row()
	_add_button("Настройки", show_settings.bind("start"))
	_add_button("Выйти", func() -> void: quit_game.emit())


func _ask_deep() -> void:
	_open("confirm", "Начать новую базу?", "Прежняя база останется в автосохранении, пока новая не проживёт день. Чтобы не потерять её, сохраните в слот.")
	_back = "start"
	_add_button("Начать новую базу", func() -> void: deep_game.emit(30), true)
	_add_button("Назад", go_back)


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
	_add_button("Карта кампании", show_map.bind("pause"))
	_add_button("Сохранить", show_slots.bind(true, "pause"))
	_add_button("Загрузить", show_slots.bind(false, "pause"))
	_add_button("Начать уровень заново" if level_id > 0 else "Начать новую базу" if level_id < 0 else "Новая игра", _ask_new)
	_add_button("Настройки", show_settings.bind("pause"))
	_add_button("Выйти из игры", func() -> void: quit_game.emit())


func show_settings(from: String) -> void:
	_settings_from = from
	_open("settings", "Настройки", "", 0.55, 560)
	_back = from
	_box.add_theme_constant_override("separation", 8)
	_row("Графика", ["Низкая", "Средняя", "Высокая"], int(get_meta("quality", 1)), func(i: int) -> void: quality_picked.emit(i))
	_language_row()
	_row("Музыка", ["Выкл", "Вкл"], int(sound["Music"]), func(i: int) -> void: volume_picked.emit("Music", i == 1))
	_row("Звуки", ["Выкл", "Вкл"], int(sound["Sfx"]), func(i: int) -> void: volume_picked.emit("Sfx", i == 1))
	_row("Размер интерфейса", SCALES.map(func(k: float) -> String: return Loc.percent(k * 100)), SCALES.find(ui_scale), func(i: int) -> void:
		ui_scale = SCALES[i]
		scale_picked.emit(ui_scale))
	_row("Непрозрачность окон", ALPHAS.map(func(k: float) -> String: return Loc.percent(k * 100)), ALPHAS.find(ui_alpha), func(i: int) -> void:
		ui_alpha = ALPHAS[i]
		alpha_picked.emit(ui_alpha))
	_row("Пауза, когда окно не активно", ["Выкл", "Вкл"], int(flags["focus_pause"]), func(i: int) -> void: flag_picked.emit("focus_pause", i == 1))
	_row("Пауза при предупреждении о проверке", ["Выкл", "Вкл"], int(flags["warn_pause"]), func(i: int) -> void: flag_picked.emit("warn_pause", i == 1))
	_row("Смена дня и ночи", ["Выкл", "Вкл"], int(flags["daylight"]), func(i: int) -> void: flag_picked.emit("daylight", i == 1))
	_box.add_child(UiKit.para("Мышь: левая выбирает и двигает, правая вращает, колесо приближает. Пробел — пауза, 1–3 — скорость, F1–F3 — камера, T — тишина, F5 / F9 — быстрое сохранение и загрузка.", 12))
	_box.add_child(UiKit.para("Окна: тяните за заголовок. B — стройка, J — сводка, Tab — убрать или вернуть все, Home — на место.", 12))
	_add_button("Вернуть окна на место", func() -> void: windows_reset.emit())
	_add_button("Назад", go_back)


func _ask_new() -> void:
	_open("confirm", "Начать заново?", "Текущая партия закончится. Что не сохранено в слот, пропадёт.")
	_back = "pause"
	_add_button("Начать уровень заново" if level_id > 0 else "Начать новую базу" if level_id < 0 else "Новая игра", _again, true)
	_add_button("Назад", go_back)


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


func _again() -> void:
	if level_id > 0:
		level_picked.emit(level_id)
	elif level_id < 0:
		deep_game.emit(30)
	else:
		new_game.emit()


# --- Кампания ---

## Карта: главы рядами, уровни кружками, под каждым звёзды.
func show_map(from: String) -> void:
	_map_from = from
	_open("map", "Карта кампании", "", 0.6, 900)
	_back = from
	var head := HBoxContainer.new()
	var lead := UiKit.label("Щёлкните по уровню, чтобы увидеть задание.", 14, UiKit.DIM)
	lead.size_flags_horizontal = SIZE_EXPAND_FILL
	head.add_child(lead)
	head.add_child(UiKit.label("★ %d / %d" % [Campaign.total(), LevelDef.COUNT * 3], 16, UiKit.AMBER, true))
	_box.add_child(head)
	var now := Campaign.next_level()
	var later := HFlowContainer.new()
	for i in LevelDef.CHAPTERS.size():
		var ch: Dictionary = LevelDef.CHAPTERS[i]
		if ch["from"] > LevelDef.COUNT:
			var chip := UiKit.label(ch["name"], 13, UiKit.FAINT)
			later.add_child(chip)
			if i < LevelDef.CHAPTERS.size() - 1:
				later.add_child(UiKit.label("·", 13, UiKit.FAINT))
			continue
		_box.add_child(_chapter(i, ch, now))
	var soon := VBoxContainer.new()
	soon.add_theme_constant_override("separation", 4)
	soon.add_child(UiKit.label("Следующие главы появятся с обновлениями", 13, UiKit.DIM))
	later.add_theme_constant_override("h_separation", 10)
	soon.add_child(later)
	_box.add_child(soon)
	_add_button("Назад", go_back)


func _chapter(i: int, ch: Dictionary, now: int) -> Control:
	var open := Campaign.unlocked(ch["from"])
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.style(Color(1, 1, 1, 0.035), UiKit.LINE, 14))
	var col := VBoxContainer.new()
	p.add_child(col)
	var got := 0
	for id in range(ch["from"], ch["to"] + 1):
		got += Campaign.stars(id)
	var head := HBoxContainer.new()
	var t := UiKit.label(Loc.t("Глава %d: %s") % [i + 1, Loc.t(ch["name"])], 17, UiKit.INK if open else UiKit.FAINT, true)
	t.size_flags_horizontal = SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(UiKit.label("★ %d / %d" % [got, (ch["to"] - ch["from"] + 1) * 3], 13, UiKit.AMBER if got > 0 else UiKit.FAINT))
	col.add_child(head)
	if not open:
		col.add_child(UiKit.para("Откроется после экзамена прошлой главы.", 12))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	col.add_child(row)
	for id in range(ch["from"], ch["to"] + 1):
		row.add_child(_node(id, id == now))
	return p


func _node(id: int, now: bool) -> Control:
	var can := Campaign.unlocked(id)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = SIZE_EXPAND_FILL
	col.size_flags_stretch_ratio = 1.0
	col.add_theme_constant_override("separation", 2)
	var b := UiKit.button(str(id), show_level.bind(id, "map"), LevelDef.by_id(id)["name"])
	b.custom_minimum_size = Vector2(64, 52)
	b.size_flags_horizontal = SIZE_SHRINK_CENTER
	b.disabled = not can
	b.add_theme_font_size_override("font_size", 20)
	if now and can:
		b.add_theme_stylebox_override("normal", UiKit.style(UiKit.AMBER, Color.TRANSPARENT, 8, 26))
		b.add_theme_stylebox_override("hover", UiKit.style(UiKit.AMBER.lightened(0.15), Color.TRANSPARENT, 8, 26))
		b.add_theme_color_override("font_color", Color(0.08, 0.08, 0.08))
		b.add_theme_color_override("font_hover_color", Color(0.08, 0.08, 0.08))
	elif LevelDef.is_exam(id):
		b.add_theme_stylebox_override("normal", UiKit.style(UiKit.RAISED, UiKit.AMBER, 8, 26))
	else:
		b.add_theme_stylebox_override("normal", UiKit.style(UiKit.RAISED, UiKit.LINE, 8, 26))
	b.add_theme_stylebox_override("disabled", UiKit.style(Color(UiKit.RAISED, 0.4), UiKit.LINE, 8, 26))
	col.add_child(b)
	var n := Campaign.stars(id)
	var s := UiKit.label("★".repeat(n) + "☆".repeat(3 - n) if can else " ", 14, UiKit.AMBER if n > 0 else UiKit.FAINT)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(s)
	var t := UiKit.para(LevelDef.by_id(id)["name"], 12, UiKit.DIM if can else UiKit.FAINT)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.custom_minimum_size.x = 120
	col.add_child(t)
	return col


## Карточка уровня: задание, проверяющие, звёзды. Из игры открывается с отметками, что уже сделано.
func show_level(id: int, from: String, sim: Simulation = null) -> void:
	var d := LevelDef.by_id(id)
	_open("level", "%d. %s" % [id, Loc.t(d["name"])], d["brief"], 0.6, 620)
	_back = from
	_box.add_theme_constant_override("separation", 7)
	_section("Построить")
	for i: String in d["need"]:
		var n := int(d["need"][i])
		var text := Loc.t(Catalog.item(i)["name"])
		_tick(Loc.t("%s, ур. %d") % [text, n] if n > 1 else text, sim.level_of(i) >= n if sim else null)
	var probe := sim if sim else Simulation.new(1, "", id)
	for c: Dictionary in probe.rules.conditions(probe):
		_tick(Loc.t(c["text"]) % c["args"], c["ok"] if sim else null)
	_section("Проверки")
	var names := func(list: Array) -> String: return ", ".join(list.map(func(t: String) -> String: return Loc.low(Loc.t(Intel.EVENTS[t]["name"]))))
	_box.add_child(UiKit.para(Loc.t("В пути: ") + names.call(d["pool"]), 13, UiKit.INK))
	_box.add_child(UiKit.para(Loc.t("В конце подряд: ") + names.call(d["final"]), 13, UiKit.INK))
	var gone: Array = Catalog.ORDER.filter(func(i: String) -> bool: return not i in d["items"])
	if not gone.is_empty() and gone.size() < 9:
		_box.add_child(UiKit.para(Loc.t("Здесь нельзя: ") + ", ".join(gone.map(func(i: String) -> String: return Loc.low(Loc.t(Catalog.item(i)["name"])))), 12))
	_section("Звёзды")
	_stars_list(d, sim, sim != null and sim.over)
	if from == "game":
		_add_button("Продолжить", close, true)
		return
	if Campaign.stars(id) > 0:
		_box.add_child(UiKit.label(Loc.t("Лучший результат: %s, дней: %.1f") % ["★".repeat(Campaign.stars(id)), float(Campaign.data()["days"].get(str(id), 0.0))], 13, UiKit.AMBER))
	if playing and _map_from == "pause":
		_box.add_child(UiKit.para("Текущая партия закончится. Что не сохранено в слот, пропадёт.", 12, UiKit.AMBER))
	_add_button("Начать", func() -> void: level_picked.emit(id), true)
	if Campaign.can_skip(id):
		_add_button("Пропустить уровень", func() -> void:
			Campaign.skip(id)
			show_map(_map_from))
	_add_button("Назад", go_back)


func _section(title: String) -> void:
	_box.add_child(UiKit.label(title, 15, UiKit.INK, true))


## ok: true — сделано, false — нет, null — ещё не начинали.
func _tick(text: String, ok: Variant) -> void:
	_box.add_child(UiKit.para(("✓ " if ok else "• ") + text, 13, UiKit.GOOD if ok else UiKit.INK))


func _stars_list(d: Dictionary, sim: Simulation, over: bool) -> void:
	var rows: Array = [[{"stat": "win"}]] + d["stars"]
	for i in rows.size():
		var parts: Array[String] = []
		var ok := sim != null
		for c: Dictionary in rows[i]:
			if c["stat"] == "win":
				parts.append(Loc.t("Пройти последнюю проверку"))
				ok = ok and sim.won
				continue
			var text := LevelDef.star_text(c)
			if sim:
				ok = ok and LevelDef.star_ok(sim, c)
				if "%d" in str(LevelDef.STAT_TEXT.get(c["stat"], "%d")):
					text += Loc.t(" (у вас %d)") % roundi(sim.stat(c["stat"]))
			parts.append(text)
		var got := ok and (not over or sim.won and LevelDef.stars(sim) > i)
		var row := HBoxContainer.new()
		var s := UiKit.label("★".repeat(i + 1), 14, UiKit.AMBER if got or sim == null else UiKit.FAINT)
		s.custom_minimum_size.x = 48
		row.add_child(s)
		var l := UiKit.para("; ".join(parts), 13, UiKit.INK if got or sim == null else UiKit.DIM)
		l.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(l)
		_box.add_child(row)


## Возврат с вложенного экрана туда, откуда он открыт.
func go_back() -> void:
	if _back == "game":
		close()
	elif _back == "map":
		show_map(_map_from)
	elif _back == "start":
		show_start()
	elif _back == "settings":
		show_settings(_settings_from)
	elif _back == "end" and _end_sim:
		show_end(_end_sim)
	else:
		show_pause(int(get_meta("quality", 1)))


func show_slots(saving: bool, back: String) -> void:
	_back = back
	_open("slots", "Сохранить игру" if saving else "Загрузить игру", "")
	for s in SaveStore.SLOTS:
		if saving and s in ["auto", "quick", "deep"]:
			continue
		var i := SaveStore.info(s)
		var text := Loc.t(SLOT_NAMES[s])
		if i.is_empty():
			text += Loc.t({"broken": ": файл повреждён", "newer": ": из более новой версии игры"}.get(SaveStore.error, ": пусто"))
		else:
			if int(i["level"]) > 0:
				text += " · " + Loc.t("Уровень %d") % int(i["level"])
			elif int(i["level"]) < 0 and s != "deep":
				text += " · " + Loc.t("Глубина")
			text += Loc.t(": %s, подозрение %d%%, %s") % [Loc.low(Simulation.stamp(i["time"])), roundi(i["suspicion"]), i["saved_at"]]
		var b := _add_button(text, func() -> void: (save_to if saving else load_from).emit(s))
		b.disabled = not saving and i.is_empty()
	_add_button("Назад", go_back)


func show_end(sim: Simulation) -> void:
	_end_sim = sim
	var causes := sim.intel.causes()
	level_id = int(sim.level["id"])
	_map_from = "end"
	if sim.won and level_id > 0:
		_open("end", "Уровень пройден", "", 0.6, 560)
		var n := LevelDef.stars(sim)
		_box.add_child(UiKit.label("★".repeat(n) + "☆".repeat(3 - n), 40, UiKit.AMBER))
		_stars_list(sim.level, sim, true)
	elif sim.won:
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
		var v := UiKit.label(Loc.percent(c[1] * 100), 13, UiKit.DIM)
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
	if level_id > 0:
		var next := level_id + 1
		if sim.won and Campaign.unlocked(next):
			_add_button("Дальше", show_level.bind(next, "map"), true)
		_add_button("Повторить", func() -> void: level_picked.emit(level_id), not sim.won or not Campaign.unlocked(next))
		_add_button("К карте", show_map.bind("end"))
	else:
		_add_button("Новая игра", func() -> void: new_game.emit(), true)
	_add_button("Загрузить", show_slots.bind(false, "end"))
	_add_button("Осмотреть базу", close)
