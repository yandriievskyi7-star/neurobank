class_name DeepBar
extends HBoxContainer
## Вторая строка верхней полосы: запасы и кнопки больших окон.

signal opened(what: String)

const WINDOWS := {"people": ["Люди", "P"], "science": ["Наука", "R"], "deals": ["Дела", "O"], "notes": ["Записи", "L"]}

var _stock := {}
var _btn := {}
var _alert: Label


func _ready() -> void:
	add_theme_constant_override("separation", 18)
	for n: String in DeepData.STOCKS:
		var row := DeepKit.row(self, 6)
		row.mouse_filter = MOUSE_FILTER_STOP
		var dot := Panel.new()
		dot.add_theme_stylebox_override("panel", UiKit.style(DeepKit.TINT[n], Color.TRANSPARENT, 0, 3))
		dot.custom_minimum_size = Vector2(9, 9)
		dot.size_flags_vertical = SIZE_SHRINK_CENTER
		dot.mouse_filter = MOUSE_FILTER_IGNORE
		row.add_child(dot)
		row.add_child(UiKit.label(DeepData.STOCK_NAMES[n], 12, UiKit.DIM))
		var v := UiKit.label("", 14, UiKit.INK, true)
		row.add_child(v)
		var r := UiKit.label("", 12, UiKit.DIM)
		row.add_child(r)
		_stock[n] = {"row": row, "v": v, "r": r}
	_alert = UiKit.label("", 13, UiKit.AMBER, true)
	_alert.size_flags_horizontal = SIZE_EXPAND_FILL
	_alert.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_alert.clip_text = true
	_alert.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(_alert)
	for w: String in WINDOWS:
		var b := UiKit.button("", func() -> void: opened.emit(w), WINDOWS[w][1])
		b.custom_minimum_size.y = 28
		add_child(b)
		_btn[w] = b


func refresh(sim: Simulation, open: String) -> void:
	var d: DeepRules = sim.rules
	for n: String in _stock:
		var c: Dictionary = _stock[n]
		c["row"].visible = n in ["mat", "food", "sci"] or d.made[n] > 0.0
		c["v"].text = Loc.num(floorf(d.stock[n]))
		var full: bool = n != "sci" and d.stock[n] >= d.cap() - 0.5
		c["v"].add_theme_color_override("font_color", UiKit.AMBER if full else UiKit.BAD if d.stock[n] < 1.0 and d.rates[n] < 0.0 else UiKit.INK)
		var v: float = d.rates[n]
		c["r"].text = "" if absf(v) < 0.05 else "%s%s" % ["+" if v > 0.0 else "−", Loc.num(absf(v)) if absf(v) >= 10.0 else "%.1f" % absf(v)]
		c["r"].add_theme_color_override("font_color", UiKit.GOOD if v > 0.0 else UiKit.BAD)
		c["row"].tooltip_text = Loc.t("%s: в минуту %s%.1f") % [Loc.t(DeepData.STOCK_NAMES[n]), "+" if v >= 0.0 else "−", absf(v)] + ("" if n == "sci" else "\n" + Loc.t("Полки вмещают %d") % int(d.cap()))
	var bad := d.troubles(sim).filter(func(t: Array) -> bool: return t[1] != "info")
	_alert.text = bad[0][0] if not bad.is_empty() else ""
	_alert.tooltip_text = "\n".join(bad.map(func(t: Array) -> String: return t[0]))
	_alert.add_theme_color_override("font_color", UiKit.BAD if not bad.is_empty() and bad[0][1] == "bad" else UiKit.AMBER)
	_mark("people", "%d / %d" % [d.staff.size(), d.beds()], d.staff.size() < d.beds() and d.applicants.any(func(a: Dictionary) -> bool: return d.hire_reason(sim, a) == ""), open)
	_mark("science", "%d" % ready_techs(d).size() if not ready_techs(d).is_empty() else "", not ready_techs(d).is_empty(), open)
	var n_deals: int = d.orders.filter(func(o: Dictionary) -> bool: return d.stock[o["k"]] >= o["n"]).size()
	var go := d.trips.size() > 0 and d.away.size() < d.max_trips()
	_mark("deals", str(n_deals) if n_deals > 0 else "", n_deals > 0 or go, open)
	_mark("notes", str(d.notes), false, open)


static func ready_techs(d: DeepRules) -> Array:
	return DeepData.TECH.keys().filter(func(t: String) -> bool: return d.tech_reason(t) == "")


func _mark(w: String, extra: String, call: bool, open: String) -> void:
	var b: Button = _btn[w]
	b.text = Loc.t(WINDOWS[w][0]) + ("  " + extra if extra != "" else "")
	b.add_theme_color_override("font_color", UiKit.AMBER if call or open == w else UiKit.INK)
