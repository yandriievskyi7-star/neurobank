class_name SidePanel
extends FloatPanel
## Правая колонка: выбранный объект, улики, контракты, журнал.

signal accept_pressed(id: int)
signal build_pressed(id: String)
signal focus_pressed(id: String)

var _card: VBoxContainer
var _name: Label
var _desc: Label
var _now: Label
var _btn: Button
var _stop: Label
var _seen_offer := 0
var _tabs: Array[Button]
var _pages: Array[Control] = []
var _ev := {}
var _gauges := {} # показатели места: полог, риск пожара, погода
var _gauge_box: VBoxContainer
var _goals: Label
var _stats: Label
var _offers: VBoxContainer
var _offers_key := ""
var _active_rows := {}
var _log: RichTextLabel
var _log_key := ""
var _selected := ""
var _quest: Control
var _tab_row: HBoxContainer


func _ready() -> void:
	custom_minimum_size.x = 318
	var col := frame("Сводка", "right")
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 4)
	col.add_child(tabs)
	_tab_row = tabs
	_tabs = UiKit.toggle_group(["Улики", "Контракты", "Журнал"], show_page)
	for b in _tabs:
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		tabs.add_child(b)
	_card = VBoxContainer.new()
	_card.add_theme_constant_override("separation", 6)
	col.add_child(_card)
	_name = UiKit.label("", 16, UiKit.INK, true)
	_card.add_child(_name)
	_desc = UiKit.para("")
	_card.add_child(_desc)
	_now = UiKit.para("", 12, UiKit.INFO)
	_card.add_child(_now)
	_stop = UiKit.para("", 12, UiKit.AMBER)
	_card.add_child(_stop)
	var row := HBoxContainer.new()
	_card.add_child(row)
	_btn = UiKit.button("", func() -> void: build_pressed.emit(_selected))
	_btn.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(_btn)
	row.add_child(UiKit.button("Показать", func() -> void: focus_pressed.emit(_selected)))
	_card.add_child(HSeparator.new())
	_pages = [_evidence_page(), _contracts_page(), _log_page()]
	for p in _pages:
		col.add_child(p)
	show_page(0)


## Первая вкладка «Глубины»: задание и то, что мешает.
func add_quest() -> VBoxContainer:
	var g := _tabs[0].button_group
	var b := UiKit.button("Задание", show_page.bind(3))
	b.toggle_mode = true
	b.button_group = g
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	_tab_row.add_child(b)
	_tab_row.move_child(b, 0)
	_tabs.append(b)
	var col := VBoxContainer.new()
	_quest = _scroll(col)
	_pages.append(_quest)
	body.add_child(_quest)
	return col


func set_deep(on: bool) -> void:
	custom_minimum_size.x = 372 if on else 318
	_tabs[3].visible = on
	show_page(3 if on else 0)


## Новая партия: строки держат данные старой, их надо собрать заново.
func reset(sim: Simulation) -> void:
	var shown: Array = sim.level["evidence"]
	for k in _ev:
		_ev[k]["box"].visible = sim.intel.evidence.has(k) and (shown.is_empty() or k in shown)
	for k in _gauges:
		_gauges[k]["box"].queue_free()
	_gauges.clear()
	_offers_key = ""
	_log_key = ""


func show_page(i: int) -> void:
	UiKit.mark(_tabs, i)
	for k in _pages.size():
		_pages[k].visible = k == i


func _scroll(child: Control) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	child.size_flags_horizontal = SIZE_EXPAND_FILL
	s.add_child(child)
	return s


func _evidence_page() -> Control:
	var col := VBoxContainer.new()
	_goals = UiKit.para("", 12, UiKit.INK)
	col.add_child(_goals)
	_gauge_box = VBoxContainer.new()
	col.add_child(_gauge_box)
	for k: String in Intel.EVIDENCE + ["clearing"]:
		_ev[k] = _meter(col, Intel.INFO[k]["name"])
	_stats = UiKit.para("", 12, UiKit.DIM)
	col.add_child(HSeparator.new())
	col.add_child(_stats)
	return _scroll(col)


## Название, число, полоса и пояснение под ней.
func _meter(col: Control, title: String) -> Dictionary:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	var head := HBoxContainer.new()
	var n := UiKit.label(title, 13)
	n.size_flags_horizontal = SIZE_EXPAND_FILL
	head.add_child(n)
	var v := UiKit.label("", 13, UiKit.DIM)
	head.add_child(v)
	box.add_child(head)
	var b := UiKit.bar(5)
	box.add_child(b)
	var fix := UiKit.para("", 12)
	box.add_child(fix)
	col.add_child(box)
	return {"box": box, "bar": b, "val": v, "fix": fix}


func _contracts_page() -> Control:
	_offers = VBoxContainer.new()
	return _scroll(_offers)


func _log_page() -> Control:
	_log = RichTextLabel.new()
	_log.bbcode_enabled = true
	_log.scroll_following = true
	_log.add_theme_font_size_override("normal_font_size", 12)
	_log.add_theme_constant_override("line_separation", 4)
	return _log


func refresh(sim: Simulation, selected: String) -> void:
	_selected = selected
	if visible:
		_seen_offer = sim.economy.next_id
	if mode != Mode.OPEN:
		settle()
		return
	_fit()
	_card.visible = selected != ""
	if selected != "":
		_refresh_card(sim)
	_refresh_place(sim)
	for k in _ev:
		var v: float = sim.intel.evidence.get(k, 0.0)
		_ev[k]["bar"].value = v
		UiKit.tint(_ev[k]["bar"], UiKit.heat_color(v))
		_ev[k]["val"].text = Loc.percent(v * 100)
		_ev[k]["fix"].visible = v > 0.12
		_ev[k]["fix"].text = Loc.t("Поможет: ") + Loc.low(Loc.t(Intel.INFO[k]["fix"]))
	var tr := sim.traffic
	_stats.text = Loc.t("Въехало %d, выехало %d. Перекос %.0f при допуске %.0f\nОтвал %.0f т при допуске %.0f т\nЭнергия %.0f из %.0f МВт") % [
		tr.trucks_in, tr.trucks_out, tr.imbalance(), tr.tolerance(sim),
		sim.economy.pile, sim.economy.pile_tolerance(sim), sim.power_demand(), sim.power_capacity()]
	_refresh_contracts(sim)
	_refresh_log(sim)


## Условия победы сверх построек и показатели места.
func _refresh_place(sim: Simulation) -> void:
	var lines: Array[String] = []
	for c: Dictionary in sim.rules.conditions(sim):
		lines.append(("✓ " if c["ok"] else "• ") + Loc.t("Цель: ") + Loc.low(Loc.t(c["text"]) % c["args"]))
	_goals.visible = not lines.is_empty()
	_goals.text = "\n".join(lines)
	var seen := {}
	for g: Dictionary in sim.rules.gauges(sim):
		var id: String = g["name"]
		seen[id] = true
		if not _gauges.has(id):
			_gauges[id] = _meter(_gauge_box, id)
			_gauges[id]["fix"].text = g["note"]
		_gauges[id]["bar"].value = g["value"]
		UiKit.tint(_gauges[id]["bar"], UiKit.heat_color(1.0 - g["value"] if g["good"] else g["value"]))
		_gauges[id]["val"].text = Loc.percent(g["value"] * 100)
	for id in _gauges:
		_gauges[id]["box"].visible = seen.has(id)
	_gauge_box.visible = not seen.is_empty()


## Панель по высоте содержимого, но не выше экрана.
func _fit() -> void:
	for p in _pages:
		var want := 460.0 if p == _log else (p.get_child(0) as Control).get_combined_minimum_size().y
		p.custom_minimum_size.y = minf(want, room(p)) if p.visible else 0.0
	settle()


func _refresh_card(sim: Simulation) -> void:
	var it := Catalog.item(_selected)
	var lv := sim.level_of(_selected)
	_name.text = Loc.t("%s, ур. %d") % [Loc.t(it["name"]), lv] if lv > 0 else it["name"]
	_desc.text = it["desc"]
	_now.text = (Loc.t("Сейчас: ") + Loc.t(Catalog.level(_selected, lv)["effect"])) if lv > 0 else "Не построено"
	button_state(sim, _selected, _btn, _stop)


## Есть ли что показать на значке скрытого окна: новый контракт или улика больше половины.
func news(sim: Simulation) -> bool:
	return sim.economy.offers.any(func(o: Dictionary) -> bool: return int(o["id"]) >= _seen_offer) \
		or sim.intel.evidence.values().any(func(v: float) -> bool: return v > 0.5)


## Кнопка стройки и строка с причиной отказа: одинаковы в окне и в короткой карточке.
static func button_state(sim: Simulation, id: String, btn: Button, stop: Label) -> void:
	var lv := sim.level_of(id)
	stop.visible = false
	var b := sim.build_of(id)
	if not b.is_empty():
		btn.disabled = true
		btn.text = Loc.t("Строится, %d%%") % int(100.0 * b["t"] / b["dur"])
	elif lv >= sim.max_level(id):
		btn.disabled = true
		btn.text = Loc.t("Максимум")
	else:
		var why := sim.block_reason(id)
		btn.disabled = why != ""
		stop.visible = why != ""
		stop.text = BuildPanel.why_text(sim, id, why)
		btn.text = Loc.t("%s: %d тыс. $") % [Loc.t("Построить" if lv == 0 else "Улучшить"), sim.cost_of(id, lv + 1)]


func _refresh_contracts(sim: Simulation) -> void:
	var key := Loc.current()
	for c in sim.economy.offers + sim.economy.active:
		key += "%d%s," % [c["id"], c.has("left")]
	key += str(sim.economy.active.size())
	if key != _offers_key:
		_offers_key = key
		_active_rows.clear()
		for ch in _offers.get_children():
			ch.queue_free()
		_offers.add_child(UiKit.label(Loc.t("В работе (%d из 2)") % sim.economy.active.size(), 13, UiKit.DIM))
		for c in sim.economy.active:
			_offers.add_child(_contract(c, false, true))
		_offers.add_child(UiKit.label("Предложения", 13, UiKit.DIM))
		if sim.economy.offers.is_empty():
			_offers.add_child(UiKit.para("Новых пока нет. СТО, дробилка и тоннель открывают более дорогие."))
		for c in sim.economy.offers:
			_offers.add_child(_contract(c, true, sim.economy.active.size() < 2))
	for id in _active_rows:
		var row: Dictionary = _active_rows[id]
		var c: Dictionary = row["c"]
		if c.has("left"):
			row["bar"].value = c["done"] / c["need"] if c["need"] > 0.0 else 1.0 - c["left"] / c["dur"]
			row["txt"].text = Loc.t("%s, осталось %d с") % [Loc.t("%.0f из %.0f т") % [c["done"], c["need"]] if c["need"] > 0.0 else Loc.t("Идёт"), ceili(c["left"])]
		else:
			row["txt"].text = Loc.t("Срок %d с. Предложение исчезнет через %d с") % [int(c["dur"]), ceili(c["expires"])]
			if c["type"] == "gravel":
				row["txt"].text += "\n" + Loc.t("Дробилка успеет" if sim.economy.gravel_possible(sim, c) else "Дробилка не успеет: мало породы")


func _contract(c: Dictionary, offer: bool, can: bool) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.style(Color(1, 1, 1, 0.035), UiKit.LINE, 10))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	p.add_child(col)
	var head := HBoxContainer.new()
	var n := UiKit.label(Loc.t(c["title"]), 14, UiKit.INK, true)
	n.size_flags_horizontal = SIZE_EXPAND_FILL
	head.add_child(n)
	head.add_child(UiKit.label(Loc.t("+%d тыс. $") % roundi(c["reward"]), 13, UiKit.GOOD))
	col.add_child(head)
	var txt := UiKit.para("", 12)
	col.add_child(txt)
	var b := UiKit.bar(5)
	b.visible = not offer
	col.add_child(b)
	if offer:
		var btn := UiKit.button("Взять", func() -> void: accept_pressed.emit(int(c["id"])))
		btn.disabled = not can
		col.add_child(btn)
	_active_rows[int(c["id"])] = {"c": c, "bar": b, "txt": txt}
	return p


func _refresh_log(sim: Simulation) -> void:
	var last: Dictionary = sim.log.back() if not sim.log.is_empty() else {}
	var key := Loc.current() + "%d|%s|%s" % [sim.log.size(), last.get("t", 0), last.get("text", "")]
	if key == _log_key:
		return
	_log_key = key
	var s := ""
	for e in sim.log:
		s += "[color=#%s]%s[/color]\n[color=#%s]%s[/color]\n" % [UiKit.FAINT.to_html(false), Simulation.stamp(e["t"]), UiKit.kind_color(e["kind"]).lerp(UiKit.INK, 0.35).to_html(false), Loc.entry(e)]
	_log.text = s
