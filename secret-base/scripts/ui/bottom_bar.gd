class_name BottomBar
extends PanelContainer
## Режимы камеры и быстрые действия против улик.

signal mode_picked(mode: String)
signal action(id: String)

const MODES: Array[String] = ["cut", "surface", "scan"]
const MODE_NAMES := ["Разрез базы", "Поверхность и шоссе", "Спутник и разведка"]
var _modes: Array[Button]
var _quiet: Button
var _dummy: Button
var _tarp: Button
var _plane: Button
var _lawyer: Button
var _row: HBoxContainer
var _extra := {} # кнопки места: рубка, тропа, просека


func _ready() -> void:
	var row := HBoxContainer.new()
	add_child(row)
	_row = row
	add_theme_stylebox_override("panel", UiKit.style(UiKit.PANEL, UiKit.LINE, 8))
	_modes = UiKit.toggle_group(MODE_NAMES, func(i: int) -> void: mode_picked.emit(MODES[i]))
	for b in _modes:
		row.add_child(b)
	row.add_child(VSeparator.new())
	_quiet = _act(row, "quiet", "T. Останавливает проходку, рейсы и подъёмник, остужает вентиляцию. Доход ниже на 15%")
	_quiet.toggle_mode = true
	_dummy = _act(row, "dummy", "Три машины официально выезжают и выравнивают баланс")
	_tarp = _act(row, "tarp", "Брезент прячет 70% отвала на 45 секунд")
	_lawyer = _act(row, "lawyer", "Снимает 8% подозрения. Каждый следующий раз дороже, во время проверки не поможет")
	_plane = _act(row, "plane", "Ускоряет текущие стройки. Не в тишине; посадку во время проверки заснимут")


func _act(row: Control, id: String, tip: String) -> Button:
	var b := UiKit.button("", func() -> void: action.emit(id), tip)
	b.custom_minimum_size.x = 96
	row.add_child(b)
	return b


## Новая партия: чего на уровне нет, того нет и на панели.
func setup(sim: Simulation) -> void:
	for id in _extra:
		_extra[id].queue_free()
	_extra.clear()
	_dummy.visible = sim.can_use("dummy")
	_tarp.visible = sim.can_use("tarp")
	_lawyer.visible = sim.can_use("lawyer")


func set_mode(m: String) -> void:
	UiKit.mark(_modes, MODES.find(m))


## Название и под ним цена, остаток времени или причина, почему нельзя.
func _say(b: Button, title: String, cost: float, left: float, wait: String, why: String, sim: Simulation) -> void:
	var state := ""
	if left > 0.0:
		state = Loc.t(wait) % ceili(left)
	elif why != "":
		state = Loc.t(why)
	elif sim.economy.money < cost:
		state = Loc.t("не хватает %d тыс.") % ceili(cost - sim.economy.money)
	else:
		state = Loc.t("%d тыс.") % int(cost)
	b.text = Loc.t(title) + "\n" + state


func refresh(sim: Simulation) -> void:
	for i in 3:
		_modes[i].text = "%s\nF%d" % [Loc.t(MODE_NAMES[i]), i + 1]
	_quiet.set_pressed_no_signal(sim.quiet)
	_quiet.text = Loc.t("Режим тишины") + "\n" + Loc.t("доход −15%")
	_say(_dummy, "Пустые фуры", Simulation.DUMMY_COST, sim.dummy_cd, "через %d с", "" if sim.traffic.imbalance() > 0.5 else "нет перекоса", sim)
	_dummy.disabled = not sim.can_dummy()
	_say(_tarp, "Брезент", Simulation.TARP_COST, sim.intel.tarp, "накрыто, %d с", "", sim)
	_tarp.disabled = not sim.can_tarp()
	_say(_lawyer, "Юрист", sim.lawyer_cost(), sim.lawyer_cd, "через %d с", "идёт проверка" if sim.intel.watched() else "" if sim.intel.suspicion >= 1.0 else "вопросов нет", sim)
	_lawyer.disabled = not sim.can_lawyer()
	_plane.visible = sim.level_of("runway") > 0
	_say(_plane, "Принять борт", 0.0, sim.runway_cd, "через %d с", "мешает тишина" if sim.quiet else "нечего ускорять" if sim.builds.is_empty() else "готов", sim)
	_plane.disabled = not sim.can_land()
	var now := {}
	for a: Dictionary in sim.rules.actions(sim):
		now[a["id"]] = true
		if not _extra.has(a["id"]):
			_extra[a["id"]] = _act(_row, a["id"], a["tip"])
		var b: Button = _extra[a["id"]]
		b.toggle_mode = a["on"] is bool and a["id"] == "cut"
		b.set_pressed_no_signal(a["on"])
		b.disabled = not a["ok"]
		b.text = Loc.t(a["name"]) + "\n" + (Loc.t(a["state"]) % a["args"] if not a["args"].is_empty() else Loc.t(a["state"]))
	for id in _extra:
		_extra[id].visible = now.has(id)
	# Кнопок стало меньше: панель сжимается к середине.
	if size.x > get_combined_minimum_size().x + 1.0:
		offset_left = 0.0
		offset_right = 0.0
