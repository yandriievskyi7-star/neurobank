class_name DeepKit
extends RefCounted
## Общие кусочки окон «Глубины»: цена, цвет запаса, портрет говорящего.

const TINT := {
	"money": Color(0.62, 0.86, 0.60), "mat": Color(0.80, 0.76, 0.68), "food": Color(0.62, 0.84, 0.42), "sci": Color(0.42, 0.82, 0.98),
	"ore": Color(1.0, 0.62, 0.30), "alloy": Color(0.74, 0.82, 0.92), "crys": Color(0.72, 0.60, 1.0),
}


## Цена строкой: «45 тыс. $ · материалы 30 · сплав 12».
static func price(p: Dictionary) -> String:
	var out: PackedStringArray = []
	for n in p:
		if n == "money":
			out.append(Loc.t("%s тыс. $") % Loc.num(p[n]))
		else:
			out.append("%s %s" % [Loc.low(Loc.t(DeepData.STOCK_NAMES[n])), Loc.num(p[n])])
	return " · ".join(out)


static func clock(t: float) -> String:
	var s := ceili(t)
	return Loc.t("%d с") % s if s < 60 else "%d:%02d" % [s / 60, s % 60]


static func who_name(id: String) -> String:
	return Loc.t(DeepStory.WHO[id][0])


static func card(accent := Color.TRANSPARENT) -> PanelContainer:
	var p := PanelContainer.new()
	var s := UiKit.style(Color(1, 1, 1, 0.045), accent if accent.a > 0.0 else UiKit.LINE, 10)
	p.add_theme_stylebox_override("panel", s)
	return p


static func box(parent: Control, gap := 5) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", gap)
	parent.add_child(col)
	return col


static func row(parent: Control, gap := 6) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", gap)
	parent.add_child(r)
	return r


static func wide(c: Control) -> Control:
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c


static func clear(c: Control) -> void:
	for x in c.get_children():
		c.remove_child(x)
		x.queue_free()


## Главная кнопка: янтарная.
static func loud(b: Button) -> Button:
	b.add_theme_stylebox_override("normal", UiKit.style(UiKit.AMBER, Color.TRANSPARENT, 9))
	b.add_theme_stylebox_override("hover", UiKit.style(UiKit.AMBER.lightened(0.15), Color.TRANSPARENT, 9))
	b.add_theme_color_override("font_color", Color(0.08, 0.08, 0.08))
	b.add_theme_color_override("font_hover_color", Color(0.08, 0.08, 0.08))
	return b


## Портрет: силуэт в цвете человека, рисуется кодом.
class Face extends Control:
	var color := Color.WHITE
	var kind := ""
	func _draw() -> void:
		var r := size.x * 0.5
		var c := Vector2(r, r)
		draw_circle(c, r, Color(color, 0.16), true, -1.0, true)
		if kind == "deep":
			for i in 4:
				draw_arc(c, r * (0.2 + 0.2 * i), 0.0, TAU, 32, Color(color, 0.9 - 0.2 * i), 1.5, true)
			return
		if kind == "vera": # волосы
			draw_circle(c + Vector2(0, -r * 0.2), r * 0.46, color.darkened(0.55), true, -1.0, true)
		draw_circle(c + Vector2(0, -r * 0.18), r * 0.34, color, true, -1.0, true)
		var pts := PackedVector2Array()
		for i in 17:
			var a := PI + PI * i / 16.0
			pts.append(c + Vector2(cos(a) * r * 0.62, r * 0.82 + sin(a) * r * 0.55))
		draw_colored_polygon(pts, color)
		match kind:
			"gleb": # каска
				draw_arc(c + Vector2(0, -r * 0.24), r * 0.36, PI, TAU, 16, Color(1.0, 0.8, 0.3), r * 0.16, true)
			"nina": # наушники
				draw_arc(c + Vector2(0, -r * 0.18), r * 0.42, PI, TAU, 16, Color(0.1, 0.12, 0.14), r * 0.1, true)
				for s in [-1, 1]:
					draw_circle(c + Vector2(s * r * 0.42, -r * 0.14), r * 0.13, Color(0.1, 0.12, 0.14), true, -1.0, true)
			"vera": # очки
				for s in [-1, 1]:
					draw_circle(c + Vector2(s * r * 0.15, -r * 0.16), r * 0.12, Color(0.08, 0.1, 0.12), false, 1.5, true)
				draw_arc(c + Vector2(0, -r * 0.24), r * 0.36, PI * 1.05, PI * 1.95, 12, color.darkened(0.55), r * 0.12, true)
			"sedyh": # козырёк
				draw_rect(Rect2(c + Vector2(-r * 0.42, -r * 0.42), Vector2(r * 0.84, r * 0.12)), Color(0.15, 0.17, 0.2))
				draw_rect(Rect2(c + Vector2(-r * 0.3, -r * 0.62), Vector2(r * 0.6, r * 0.22)), Color(0.28, 0.31, 0.35))
			"lange": # шляпа
				draw_rect(Rect2(c + Vector2(-r * 0.56, -r * 0.42), Vector2(r * 1.12, r * 0.09)), Color(0.12, 0.12, 0.14))
				draw_rect(Rect2(c + Vector2(-r * 0.3, -r * 0.74), Vector2(r * 0.6, r * 0.34)), Color(0.12, 0.12, 0.14))


static func face(id: String, px := 52) -> Face:
	var f := Face.new()
	f.kind = id
	f.color = DeepStory.WHO[id][2]
	f.custom_minimum_size = Vector2(px, px)
	f.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return f
