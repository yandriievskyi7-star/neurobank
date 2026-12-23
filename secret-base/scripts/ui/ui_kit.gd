class_name UiKit
extends RefCounted
## Тема и мелкие фабрики интерфейса.

const INK := Color(0.90, 0.92, 0.93)
const DIM := Color(0.60, 0.65, 0.69)
const FAINT := Color(0.42, 0.47, 0.51)
const PANEL := Color(0.070, 0.080, 0.092, 0.93)
const RAISED := Color(0.125, 0.140, 0.158)
const LINE := Color(1, 1, 1, 0.08)
const AMBER := Color(0.98, 0.66, 0.20)
const GOOD := Color(0.45, 0.80, 0.52)
const BAD := Color(0.95, 0.38, 0.30)
const INFO := Color(0.44, 0.78, 0.90)

static var bold: Font


static func style(bg: Color, border := Color.TRANSPARENT, pad := 10, radius := 4) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	if border.a > 0.0:
		s.border_color = border
		s.set_border_width_all(1)
	return s


static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = load("res://assets/fonts/Inter-Regular.otf")
	t.default_font_size = 14
	bold = load("res://assets/fonts/Inter-SemiBold.otf")
	t.set_color("font_color", "Label", INK)
	t.set_stylebox("panel", "PanelContainer", style(PANEL, LINE, 12))
	for kind in ["Button", "OptionButton"]:
		t.set_font("font", kind, bold)
		t.set_font_size("font_size", kind, 13)
		var n := style(RAISED, LINE, 8)
		n.content_margin_left = 12
		n.content_margin_right = 12
		var h: StyleBoxFlat = n.duplicate()
		h.bg_color = RAISED.lightened(0.09)
		var p: StyleBoxFlat = n.duplicate()
		p.bg_color = AMBER
		var d: StyleBoxFlat = n.duplicate()
		d.bg_color = Color(RAISED, 0.45)
		var f := StyleBoxFlat.new()
		f.draw_center = false
		f.border_color = AMBER
		f.set_border_width_all(2)
		f.set_corner_radius_all(4)
		t.set_stylebox("normal", kind, n)
		t.set_stylebox("hover", kind, h)
		t.set_stylebox("pressed", kind, p)
		t.set_stylebox("hover_pressed", kind, p)
		t.set_stylebox("disabled", kind, d)
		t.set_stylebox("focus", kind, f)
		t.set_color("font_color", kind, INK)
		t.set_color("font_hover_color", kind, Color.WHITE)
		t.set_color("font_pressed_color", kind, Color(0.08, 0.08, 0.08))
		t.set_color("font_hover_pressed_color", kind, Color(0.08, 0.08, 0.08))
		t.set_color("font_disabled_color", kind, FAINT)
	t.set_stylebox("background", "ProgressBar", style(Color(1, 1, 1, 0.09), Color.TRANSPARENT, 0, 2))
	t.set_stylebox("fill", "ProgressBar", style(AMBER, Color.TRANSPARENT, 0, 2))
	t.set_stylebox("panel", "TooltipPanel", style(Color(0.05, 0.055, 0.065, 0.98), LINE, 8))
	t.set_constant("separation", "VBoxContainer", 8)
	t.set_constant("separation", "HBoxContainer", 8)
	return t


static func label(text: String, size := 14, color := INK, heavy := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if heavy:
		l.add_theme_font_override("font", bold)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func para(text: String, size := 13, color := DIM) -> Label:
	var l := label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func button(text: String, action: Callable, tip := "") -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func() -> void: Sfx.play("click"))
	b.pressed.connect(action)
	return b


## Значки рисуем линиями: в Inter и в Noto нет нужных знаков, и размер не зависит от языка.
class Icon extends Control:
	var kind := "grip"
	var color := DIM
	func _draw() -> void:
		var c := (size * 0.5).round()
		match kind:
			"grip":
				for x in [-2, 2]:
					for y in [-5, 0, 5]:
						draw_rect(Rect2(c + Vector2(x - 1, y - 1), Vector2(2, 2)), color)
			"fold": draw_line(c + Vector2(-5, 0), c + Vector2(5, 0), color, 2.0)
			"unfold": draw_rect(Rect2(c - Vector2(5, 5), Vector2(10, 10)), color, false, 2.0)
			"close":
				draw_line(c + Vector2(-4, -4), c + Vector2(4, 4), color, 2.0, true)
				draw_line(c + Vector2(4, -4), c + Vector2(-4, 4), color, 2.0, true)
			"build":
				for i in 3:
					draw_rect(Rect2(c + Vector2(-8, 4 - i * 6), Vector2(6 + i * 5, 4)), color)
			"side":
				draw_circle(c + Vector2(-2, -2), 6.0, color, false, 2.0, true)
				draw_line(c + Vector2(3, 3), c + Vector2(8, 8), color, 3.0, true)


static func icon(kind: String, px := 14) -> Icon:
	var i := Icon.new()
	i.kind = kind
	i.custom_minimum_size = Vector2(px, px)
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return i


static func icon_button(kind: String, action: Callable, tip: String, px := 28) -> Button:
	var b := button("", action, tip)
	b.custom_minimum_size = Vector2(px, px)
	var i := icon(kind)
	i.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(i)
	var dot := Panel.new() # отметка «есть новое»
	dot.name = "Dot"
	dot.add_theme_stylebox_override("panel", style(BAD, Color.TRANSPARENT, 0, 5))
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.position = Vector2(px - 13, 3)
	dot.size = Vector2(10, 10)
	dot.visible = false
	b.add_child(dot)
	return b


static func set_icon(b: Button, kind: String) -> void:
	var i: Icon = b.get_child(0)
	if i.kind != kind:
		i.kind = kind
		i.queue_redraw()


static func toggle_group(names: Array, on_pick: Callable) -> Array[Button]:
	var g := ButtonGroup.new()
	var out: Array[Button] = []
	for i in names.size():
		var b := button(names[i], on_pick.bind(i))
		b.toggle_mode = true
		b.button_group = g
		out.append(b)
	return out


## Отмечает одну кнопку группы без вызова сигналов.
static func mark(group: Array[Button], index: int) -> void:
	for i in group.size():
		group[i].set_pressed_no_signal(i == index)


static func bar(h := 6) -> ProgressBar:
	var p := ProgressBar.new()
	p.show_percentage = false
	p.max_value = 1.0
	p.step = 0.001
	p.custom_minimum_size.y = h
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("fill", style(AMBER, Color.TRANSPARENT, 0, 2))
	return p


static func tint(p: ProgressBar, c: Color) -> void:
	(p.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = c


static func heat_color(v: float) -> Color:
	if v < 0.5:
		return GOOD.lerp(AMBER, v * 2.0)
	return AMBER.lerp(BAD, (v - 0.5) * 2.0)


static func money(v: float) -> String:
	var n := roundi(v)
	var s := str(absi(n))
	for i in range(s.length() - 3, 0, -3):
		s = s.insert(i, " ")
	return ("−" if n < 0 else "") + s


static func kind_color(kind: String) -> Color:
	return {"good": GOOD, "bad": BAD, "warn": AMBER}.get(kind, DIM)
