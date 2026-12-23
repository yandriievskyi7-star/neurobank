class_name BuildPanel
extends FloatPanel
## Левое меню: объекты по группам, цена, время, причина отказа.

signal picked(id: String)
signal build_pressed(id: String)

var _tabs: Array[Button]
var _group := "legal"
var _cards := {}
var _list: VBoxContainer
var _scroll: ScrollContainer
var _slots: Label
var _mountain: Control # выбранный участок «Глубины»
var _deep := false


func _ready() -> void:
	custom_minimum_size.x = 306
	_slots = UiKit.label("", 12, UiKit.DIM)
	var col := frame("Стройка", "left", _slots)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	col.add_child(row)
	var ids := ["legal", "cover", "base"]
	_tabs = UiKit.toggle_group(["Бизнес", "Прикрытие", "Залы"], func(i: int) -> void: show_group(ids[i]))
	for b in _tabs:
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(b)
	var sc := ScrollContainer.new()
	_scroll = sc
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(sc)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	sc.add_child(_list)


func add_mountain(c: Control) -> void:
	_mountain = c
	_list.add_child(c)


## В «Глубине» первая вкладка — гора, а готовых залов нет.
func set_deep(on: bool) -> void:
	_deep = on
	custom_minimum_size.x = 340 if on else 306
	_tabs[2].text = "Гора" if on else "Залы"
	_tabs[2].get_parent().move_child(_tabs[2], 0 if on else 2)
	show_group("base" if on else "legal")


## Новая партия: на каждом уровне свой набор объектов.
func setup(sim: Simulation) -> void:
	for id in _cards:
		_cards[id]["root"].queue_free()
	_cards.clear()
	for id: String in sim.level["items"]:
		_cards[id] = _card(id)
	show_group("legal")


func show_group(g: String) -> void:
	_group = g
	UiKit.mark(_tabs, ["legal", "cover", "base"].find(g))
	for id in _cards:
		_cards[id]["root"].visible = Catalog.item(id)["group"] == g
	if _mountain:
		_mountain.visible = _deep and g == "base"


func _card(id: String) -> Dictionary:
	var root := PanelContainer.new()
	root.mouse_filter = MOUSE_FILTER_PASS
	root.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	_list.add_child(root)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	col.mouse_filter = MOUSE_FILTER_IGNORE
	root.add_child(col)
	var head := HBoxContainer.new()
	head.mouse_filter = MOUSE_FILTER_IGNORE
	col.add_child(head)
	var name_l := UiKit.label(Catalog.item(id)["name"], 14, UiKit.INK, true)
	name_l.size_flags_horizontal = SIZE_EXPAND_FILL
	name_l.clip_text = true
	name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(name_l)
	var goal := UiKit.label("", 12, UiKit.AMBER, true)
	head.add_child(goal)
	var lvl := UiKit.label("", 12, UiKit.DIM)
	head.add_child(lvl)
	var info := UiKit.para("", 12)
	col.add_child(info)
	var pb := UiKit.bar(5)
	col.add_child(pb)
	var stop := UiKit.para("", 12, UiKit.AMBER)
	col.add_child(stop)
	var b := UiKit.button("", func() -> void: build_pressed.emit(id))
	col.add_child(b)
	root.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			picked.emit(id))
	return {"root": root, "lvl": lvl, "goal": goal, "info": info, "bar": pb, "stop": stop, "btn": b, "sel": null}


func refresh(sim: Simulation, selected: String) -> void:
	_slots.text = Loc.t("Бригады %d из %d") % [sim.builds.size(), sim.build_slots()]
	if mode != Mode.OPEN:
		settle()
		return
	if _mountain and _mountain.visible:
		_mountain.refresh()
	_scroll.custom_minimum_size.y = minf(_list.get_combined_minimum_size().y, room(_scroll))
	settle()
	for id in _cards:
		var c: Dictionary = _cards[id]
		if not c["root"].visible:
			continue
		if c["sel"] != (id == selected):
			c["sel"] = id == selected
			c["root"].add_theme_stylebox_override("panel", UiKit.style(UiKit.RAISED if c["sel"] else Color(1, 1, 1, 0.035), UiKit.AMBER if c["sel"] else UiKit.LINE, 10))
		var lv := sim.level_of(id)
		var mx := sim.max_level(id)
		c["lvl"].text = "%d / %d" % [lv, mx]
		# В свободной игре нужны все залы, там отметки только мешали бы.
		var need := int(sim.level["need"].get(id, 0)) if sim.level["id"] > 0 else 0
		c["goal"].visible = need > 0
		c["goal"].text = "✓" if lv >= need else Loc.t("цель: %d") % need
		c["goal"].add_theme_color_override("font_color", UiKit.GOOD if lv >= need else UiKit.AMBER)
		var b := sim.build_of(id)
		c["bar"].visible = not b.is_empty()
		c["btn"].visible = b.is_empty() and lv < mx
		c["stop"].visible = false
		if not b.is_empty():
			c["bar"].value = b["t"] / b["dur"]
			var stopped: bool = sim.quiet and Catalog.item(id)["hidden"]
			c["info"].text = "Стоит: режим тишины" if stopped else Loc.t("Осталось %d с") % ceili((b["dur"] - b["t"]) / sim.build_speed())
		elif lv >= mx:
			c["info"].text = "Построено полностью"
		else:
			var next := Catalog.level(id, lv + 1)
			c["info"].text = Loc.t(next["effect"]) + ("\n" + Loc.t("Не хватает энергии: строим медленнее") if sim.power_demand() > sim.power_capacity() else "")
			var why := sim.block_reason(id)
			c["btn"].disabled = why != ""
			var price := Loc.t("%d тыс. $, %d с") % [sim.cost_of(id, lv + 1), ceili(next["time"] / sim.build_speed())]
			c["btn"].text = Loc.t("Построить: " if lv == 0 else "Улучшить: ") + price
			c["stop"].visible = why != ""
			c["stop"].text = why_text(sim, id, why)


## Причина отказа; для денег — сколько ещё нужно.
static func why_text(sim: Simulation, id: String, why: String) -> String:
	if why == "Не хватает денег":
		return Loc.t("Не хватает %d тыс.") % ceili(sim.cost_of(id, sim.level_of(id) + 1) - sim.economy.money)
	return Loc.t(why)
