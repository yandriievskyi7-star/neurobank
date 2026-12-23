class_name TopBar
extends PanelContainer
## Деньги, доход, время, готовность, подозрение, скорость.

signal speed_picked(index: int)
signal menu_pressed
signal goal_pressed

var _money: Label
var _income: Label
var _clock: Label
var _ready_l: Label
var _ready_bar: ProgressBar
var _susp: Label
var _susp_bar: ProgressBar
var _trend: Label
var _speed: Array[Button]
var _rows := VBoxContainer.new()
var _goal: Control # готовность базы: в «Глубине» её заменяют задания


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	var s := UiKit.style(UiKit.PANEL, UiKit.LINE, 8, 0)
	s.content_margin_left = 18
	s.content_margin_right = 14
	add_theme_stylebox_override("panel", s)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 30)
	add_child(_rows)
	_rows.add_child(row)
	_money = _cell(row, "Бюджет, тыс. $", 96)
	_income = _cell(row, "Доход в минуту", 96)
	_clock = _cell(row, "Время", 128)

	var r := _column(row, 150)
	_ready_l = UiKit.label("", 12, UiKit.DIM)
	r.add_child(_ready_l)
	_ready_bar = UiKit.bar(8)
	UiKit.tint(_ready_bar, UiKit.INFO)
	r.add_child(_ready_bar)
	# Щелчок по готовности открывает карточку уровня с целями.
	_goal = r
	r.mouse_filter = MOUSE_FILTER_STOP
	r.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	r.tooltip_text = "Цели уровня"
	r.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			goal_pressed.emit())

	var q := _column(row, 260)
	q.size_flags_horizontal = SIZE_EXPAND_FILL
	var head := HBoxContainer.new()
	q.add_child(head)
	_susp = UiKit.label("", 14, UiKit.INK, true)
	head.add_child(_susp)
	_trend = UiKit.label("", 12, UiKit.DIM)
	head.add_child(_trend)
	_susp_bar = UiKit.bar(10)
	q.add_child(_susp_bar)

	var sp := HBoxContainer.new()
	sp.add_theme_constant_override("separation", 4)
	sp.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(sp)
	_speed = UiKit.toggle_group(["Пауза", "1x", "2x", "4x"], func(i: int) -> void: speed_picked.emit(i))
	for b in _speed:
		sp.add_child(b)
	_speed[0].tooltip_text = "Пробел"
	var m := UiKit.button("Меню", func() -> void: menu_pressed.emit(), "Esc")
	m.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(m)


func add_row(c: Control) -> void:
	_rows.add_child(c)
	c.visibility_changed.connect(func() -> void: _goal.visible = not c.visible)


func _column(row: Control, w: int) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 5)
	c.custom_minimum_size.x = w
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(c)
	return c


func _cell(row: Control, title: String, w: int) -> Label:
	var c := _column(row, w)
	c.add_theme_constant_override("separation", 0)
	c.add_child(UiKit.label(title, 12, UiKit.DIM))
	var v := UiKit.label("", 18, UiKit.INK, true)
	c.add_child(v)
	return v


func refresh(sim: Simulation, speed_index: int) -> void:
	_money.text = UiKit.money(sim.economy.money)
	var net := sim.economy.net_income(sim)
	_income.text = "%s%.0f" % ["+" if net >= 0.0 else "−", absf(net)]
	_income.add_theme_color_override("font_color", UiKit.GOOD if net > 0.0 else UiKit.BAD)
	_clock.text = sim.clock_text()
	_ready_l.text = Loc.t("Готовность базы %d%%") % roundi(sim.readiness() * 100)
	_ready_bar.value = sim.readiness()
	var v := sim.intel.suspicion / 100.0
	_susp.text = Loc.t("Подозрение %d%%") % roundi(v * 100)
	_susp_bar.value = v
	UiKit.tint(_susp_bar, UiKit.heat_color(v))
	var tr := sim.intel.trend
	_trend.text = "без изменений" if absf(tr) < 0.5 else Loc.t("%s%.0f%% в минуту") % ["+" if tr > 0.0 else "−", absf(tr)]
	_trend.add_theme_color_override("font_color", UiKit.BAD if tr > 0.5 else UiKit.DIM)
	UiKit.mark(_speed, speed_index)
