class_name BottomBar
extends PanelContainer
## Режимы камеры и быстрые действия против улик.

signal mode_picked(mode: String)
signal action(id: String)

const MODES: Array[String] = ["cut", "surface", "scan"]
var _modes: Array[Button]
var _quiet: Button
var _dummy: Button
var _tarp: Button
var _plane: Button


func _ready() -> void:
	var row := HBoxContainer.new()
	add_child(row)
	add_theme_stylebox_override("panel", UiKit.style(UiKit.PANEL, UiKit.LINE, 8))
	_modes = UiKit.toggle_group(["Разрез базы", "Поверхность и шоссе", "Спутник и разведка"], func(i: int) -> void: mode_picked.emit(MODES[i]))
	for i in 3:
		_modes[i].tooltip_text = "F%d" % (i + 1)
		row.add_child(_modes[i])
	row.add_child(VSeparator.new())
	_quiet = UiKit.button("Режим тишины", func() -> void: action.emit("quiet"), "T. Останавливает проходку, рейсы и подъёмник, остужает вентиляцию")
	_quiet.toggle_mode = true
	row.add_child(_quiet)
	_dummy = UiKit.button("", func() -> void: action.emit("dummy"), "Три машины официально выезжают и выравнивают баланс")
	row.add_child(_dummy)
	_tarp = UiKit.button("", func() -> void: action.emit("tarp"), "Брезент прячет 70% отвала на 45 секунд")
	row.add_child(_tarp)
	_plane = UiKit.button("", func() -> void: action.emit("plane"), "Ускоряет текущие стройки. Нельзя сажать во время проверки")
	row.add_child(_plane)


func set_mode(m: String) -> void:
	UiKit.mark(_modes, MODES.find(m))


func refresh(sim: Simulation) -> void:
	_quiet.set_pressed_no_signal(sim.quiet)
	_dummy.text = Loc.t("Пустые фуры: %d тыс.") % int(Simulation.DUMMY_COST) if sim.dummy_cd <= 0.0 else Loc.t("Фуры через %d с") % ceili(sim.dummy_cd)
	_dummy.disabled = not sim.can_dummy()
	_tarp.text = Loc.t("Брезент: %d тыс.") % int(Simulation.TARP_COST) if sim.intel.tarp <= 0.0 else Loc.t("Накрыто, %d с") % ceili(sim.intel.tarp)
	_tarp.disabled = not sim.can_tarp()
	_plane.visible = sim.level_of("runway") > 0
	_plane.text = "Принять борт" if sim.runway_cd <= 0.0 else Loc.t("Борт через %d с") % ceili(sim.runway_cd)
	_plane.disabled = not sim.can_land()
