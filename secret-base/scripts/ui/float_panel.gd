class_name FloatPanel
extends PanelContainer
## Окно интерфейса: заголовок-ручка, сворачивание в полоску, скрытие в значок у края.
## Наследник в _ready() вызывает frame() и кладёт содержимое в возвращённый столбец,
## в конце refresh() — settle().

signal layout_changed

const GAP := 12.0
const SNAP := 18.0
const MIN_H := 190.0
const LANE := 92.0 # полоса баннера: 80 + 12

static var top := 76.0 # низ верхней полосы: в «Глубине» она выше

const HINT := "Потяните, чтобы передвинуть. Двойной щелчок сворачивает"

enum Mode { OPEN, FOLDED, HIDDEN }

var mode := Mode.OPEN
var home_side := "left"
var side := "left"        # край, от которого считается отступ
var off := Vector2(GAP, 76.0)
var body: VBoxContainer
var bottom_bar: Control   # чтобы не ложиться на нижнюю панель
var banner: Control
var peers: Array = []
var alpha := 0.95: # непрозрачность без курсора, выбирается в настройках
	set(v):
		alpha = v
		self_modulate.a = v

var _head: Control
var _fold: Button
var _close: Button
var _grab := Vector2.ZERO
var _dragging := false


func frame(title: String, home: String, extra: Control = null) -> VBoxContainer:
	home_side = home
	mouse_force_pass_scroll_events = false # иначе докрученный до конца список начинает двигать камеру
	side = home
	var col := VBoxContainer.new()
	col.layout_direction = LAYOUT_DIRECTION_APPLICATION_LOCALE # само окно LTR, содержимое зеркалится
	add_child(col)
	_head = HBoxContainer.new()
	_head.mouse_filter = MOUSE_FILTER_STOP
	_head.mouse_default_cursor_shape = CURSOR_MOVE
	_head.tooltip_text = HINT
	_head.gui_input.connect(_head_input)
	col.add_child(_head)
	var grip := UiKit.icon("grip")
	_head.add_child(grip)
	var t := UiKit.label(title, 16, UiKit.INK, true)
	t.size_flags_horizontal = SIZE_EXPAND_FILL
	t.clip_text = true
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_head.add_child(t)
	if extra:
		_head.add_child(extra)
	_fold = UiKit.icon_button("fold", func() -> void: set_mode(Mode.OPEN if mode == Mode.FOLDED else Mode.FOLDED), "Свернуть")
	_head.add_child(_fold)
	_close = UiKit.icon_button("close", set_mode.bind(Mode.HIDDEN), "Скрыть")
	_head.add_child(_close)
	body = VBoxContainer.new()
	col.add_child(body)
	mouse_entered.connect(func() -> void: self_modulate.a = 1.0)
	mouse_exited.connect(func() -> void: self_modulate.a = 1.0 if get_global_rect().has_point(get_global_mouse_position()) else alpha)
	self_modulate.a = alpha
	return body


func set_mode(m: Mode) -> void:
	mode = m
	_drop()
	body.visible = m == Mode.OPEN
	visible = m != Mode.HIDDEN
	UiKit.set_icon(_fold, "unfold" if m == Mode.FOLDED else "fold")
	_fold.tooltip_text = "Развернуть" if m == Mode.FOLDED else "Свернуть"
	settle()
	layout_changed.emit()


func _head_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed and e.double_click:
			set_mode(Mode.OPEN if mode == Mode.FOLDED else Mode.FOLDED)
		elif e.pressed:
			_dragging = true
			_head.tooltip_text = "" # иначе подсказка едет вместе с окном
			_grab = _head.get_global_transform() * e.position - global_position
			move_to_front()
		elif _dragging:
			_drop()
			layout_changed.emit()
		_head.accept_event()
	elif e is InputEventMouseMotion and _dragging:
		_move_to(_head.get_global_transform() * e.position - _grab)
		_head.accept_event()


func _drop() -> void:
	_dragging = false
	if _head:
		_head.tooltip_text = HINT


func _notification(what: int) -> void:
	# Окно потеряло фокус или открылось меню: отпускания кнопки уже не будет.
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_VISIBILITY_CHANGED:
		_drop()


## Желаемое место -> край и отступ. Прилипает к краям экрана и к соседнему окну.
func _move_to(p: Vector2) -> void:
	var view := get_viewport_rect().size
	var xs: Array[float] = [GAP, view.x - GAP - size.x]
	var ys: Array[float] = [top]
	for q: Control in peers:
		if q.is_visible_in_tree():
			xs.append_array([q.position.x + q.size.x + GAP, q.position.x - size.x - GAP, q.position.x])
			ys.append_array([q.position.y, q.position.y + q.size.y + GAP])
	for x in xs:
		if absf(p.x - x) < SNAP:
			p.x = x
			break
	for y in ys:
		if absf(p.y - y) < SNAP:
			p.y = y
			break
	side = "left" if p.x + size.x * 0.5 < view.x * 0.5 else "right"
	off = Vector2(p.x if side == "left" else view.x - p.x - size.x, p.y)
	settle()


## Верхняя граница: в средней полосе окно не поднимается выше баннера проверки.
func _ceil(x: float) -> float:
	var mid := get_viewport_rect().size.x * 0.5
	var half := (maxf(444.0, banner.size.x) if banner else 444.0) * 0.5 + GAP # во французском баннер шире: 516
	return top + LANE if x < mid + half and x + size.x > mid - half else top


## Нижняя граница: край экрана, а над нижней панелью её верх.
func _floor(x: float) -> float:
	var view := get_viewport_rect().size
	if bottom_bar and bottom_bar.visible and x < bottom_bar.position.x + bottom_bar.size.x + GAP and x + size.x > bottom_bar.position.x - GAP:
		return bottom_bar.position.y - GAP
	return view.y - GAP


## Сколько места остаётся прокрутке s при нынешнем положении окна.
func room(s: Control) -> float:
	var chrome := get_combined_minimum_size().y - s.custom_minimum_size.y
	return maxf(90.0, _floor(position.x) - position.y - chrome)


## Ставит окно на место с учётом текущего размера экрана. off не меняется:
## вернётся большой экран, вернётся и окно.
func settle() -> void:
	if not is_inside_tree() or mode == Mode.HIDDEN:
		return
	size = Vector2.ZERO
	var view := get_viewport_rect().size
	var x := off.x if side == "left" else view.x - off.x - size.x
	x = clampf(x, GAP, maxf(GAP, view.x - size.x - GAP))
	var least := size.y if mode == Mode.FOLDED else minf(size.y, MIN_H)
	var y := clampf(off.y, _ceil(x), maxf(_ceil(x), _floor(x) - least))
	position = Vector2(x, y)


func home() -> void:
	side = home_side
	off = Vector2(GAP, 76.0)
	set_mode(Mode.OPEN)


func to_dict() -> Dictionary:
	return {"side": side, "x": roundf(off.x), "y": roundf(off.y), "mode": int(mode)}


func from_dict(d: Dictionary) -> void:
	side = "right" if d.get("side", home_side) == "right" else "left"
	off = Vector2(clampf(float(d.get("x", GAP)), 0.0, 4000.0), clampf(float(d.get("y", 76.0)), 0.0, 4000.0))
	set_mode(clampi(int(d.get("mode", 0)), 0, 2) as Mode)
