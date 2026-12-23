class_name DeepWindow
extends PanelContainer
## Большие окна «Глубины»: люди, наука, дела, записи. Время под ними идёт.

const SIZE := Vector2(1120, 600)
const TITLES := {"people": "Люди", "science": "Наука", "deals": "Дела", "notes": "Записи"}

var kind := ""
var sim: Simulation
var rules: DeepRules

var _title: Label
var _head: HBoxContainer
var _body: ScrollContainer
var _key := ""
var _live: Array[Callable] = []
var _menu := PopupMenu.new() # куда поставить человека
var _who := {}
var _fire := -1 # кого просят уволить: ждём второго нажатия
var _trip := {} # какую вылазку собираем
var _team: Array = []


func _ready() -> void:
	visible = false
	add_theme_stylebox_override("panel", UiKit.style(Color(0.062, 0.071, 0.082, 0.985), Color(1, 1, 1, 0.14), 16, 6))
	var col := VBoxContainer.new()
	add_child(col)
	_head = HBoxContainer.new()
	col.add_child(_head)
	_title = UiKit.label("", 20, UiKit.INK, true)
	_title.size_flags_horizontal = SIZE_EXPAND_FILL
	_head.add_child(_title)
	_head.add_child(UiKit.icon_button("close", close, "Esc"))
	_body = ScrollContainer.new()
	_body.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.size_flags_vertical = SIZE_EXPAND_FILL
	col.add_child(_body)
	mouse_force_pass_scroll_events = false
	add_child(_menu)
	_menu.id_pressed.connect(func(id: int) -> void:
		if _who in rules.staff:
			rules.assign(sim, _who, -1 if id == DIG_ID else id))


func bind(s: Simulation) -> void:
	sim = s
	rules = s.rules
	close()


func open(what: String) -> void:
	if kind == what:
		close()
		return
	kind = what
	visible = true
	_key = ""
	_fire = -1
	_trip = {}
	_body.scroll_vertical = 0
	refresh()


func close() -> void:
	kind = ""
	visible = false


## Окно стоит между верхней и нижней полосами.
func fit(view: Vector2, top: float, bottom: float) -> void:
	size = Vector2(minf(SIZE.x, view.x - 24.0), minf(SIZE.y, bottom - top))
	position = Vector2((view.x - size.x) * 0.5, top + maxf(0.0, (bottom - top - size.y) * 0.5))


func refresh() -> void:
	if kind == "":
		return
	var key := kind + Loc.current() + _state()
	if key != _key:
		_key = key
		_live.clear()
		var was := _body.scroll_vertical
		DeepKit.clear(_body)
		_title.text = TITLES[kind]
		var root := VBoxContainer.new()
		root.size_flags_horizontal = SIZE_EXPAND_FILL
		root.add_theme_constant_override("separation", 8)
		_body.add_child(root)
		call("_" + kind, root)
		_body.set_deferred("scroll_vertical", was)
	for c in _live:
		c.call()


func _state() -> String:
	match kind:
		"people": return str([_fire, rules.beds(), rules.staff.map(func(m: Dictionary) -> Array: return [m["id"], m["room"], m["lvl"], m["trip"], m["hurt"] > 0.0, m["known"]]), rules.applicants.map(func(a: Dictionary) -> int: return a["id"]), rules.rooms.map(func(r: Dictionary) -> int: return rules.slots(r)), rules.mood_parts()])
		"science": return str([rules.techs.size(), rules.chapter()])
		"deals": return str([rules.orders.map(func(o: Dictionary) -> Array: return [o["k"], o["n"], o["pay"]]), rules.trips, rules.away.size(), rules.max_trips(), _trip, _team, rules.staff.map(rules.can_go)])
	return str([rules.notes, rules.quest])


# --- Люди ---

func _people(root: VBoxContainer) -> void:
	var top := DeepKit.row(root, 14)
	top.add_child(UiKit.label(Loc.t("На базе %d, мест %d") % [rules.staff.size(), rules.beds()], 14, UiKit.INK, true))
	var mood := UiKit.para("", 12)
	mood.size_flags_horizontal = SIZE_EXPAND_FILL
	mood.size_flags_vertical = SIZE_SHRINK_CENTER
	mood.text = Loc.t("Настроение идёт к %s") % Loc.percent(rules.mood_target()) + ": " + ", ".join(rules.mood_parts().map(func(p: Array) -> String: return "%s %s%d" % [Loc.low(Loc.t(p[0])), "+" if p[1] >= 0 else "−", absi(p[1])]))
	top.add_child(mood)
	var fill := UiKit.button("Расставить свободных", func() -> void: rules.autofill(sim), "Каждый встанет туда, где он сильнее и нужнее")
	fill.disabled = not rules.staff.any(func(m: Dictionary) -> bool: return m["room"] == 0)
	top.add_child(fill)
	top.add_child(UiKit.button("Переставить всех", func() -> void: rules.reshuffle(sim), "Снимет всех с мест и расставит заново под то, чего базе не хватает"))
	var cols := DeepKit.row(root, 16)
	var left := DeepKit.box(cols, 4)
	left.size_flags_stretch_ratio = 2.1
	var right := DeepKit.box(cols, 6)
	var list := rules.staff.duplicate()
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["room"] == 0 and b["room"] != 0 if (a["room"] == 0) != (b["room"] == 0) else a["id"] < b["id"])
	if list.is_empty():
		left.add_child(UiKit.para("Пока никого. Справа те, кто просится на работу.", 14))
	for m: Dictionary in list:
		_worker(left, m)
	right.add_child(UiKit.label("Просятся на базу", 14, UiKit.INK, true))
	for i in rules.applicants.size():
		_applicant(right, rules.applicants[i])
	var next := UiKit.para("", 12, UiKit.FAINT)
	right.add_child(next)
	_live.append(func() -> void: next.text = Loc.t("Новые люди придут через %s") % DeepKit.clock(maxf(0.0, rules.next_people)))


func _skills(parent: Control, m: Dictionary) -> void:
	var best: int = m["sk"].values().max()
	for s: String in DeepData.SKILLS:
		var main: bool = m["sk"][s] == best
		var l := UiKit.label("%s %d" % [Loc.t(SHORT[s]), m["sk"][s]], 12, UiKit.AMBER if main else UiKit.DIM, main)
		l.custom_minimum_size.x = 58
		l.mouse_filter = MOUSE_FILTER_STOP
		l.tooltip_text = DeepData.SKILLS[s]
		parent.add_child(l)

const SHORT := {"dig": "Прох.", "tech": "Тех.", "sci": "Наук.", "guard": "Охр."}


func _trait(m: Dictionary) -> String:
	if not m["known"]:
		return Loc.t("Молчит о себе")
	var t: Dictionary = DeepData.TRAITS[m["tr"]]
	return "%s: %s" % [Loc.t(t["name"]), Loc.t(t["text"])]


func _worker(parent: Control, m: Dictionary) -> void:
	var card := DeepKit.card(Color(UiKit.AMBER, 0.5) if m["room"] == 0 and rules.can_go(m) else Color.TRANSPARENT)
	(card.get_theme_stylebox("panel") as StyleBoxFlat).set_content_margin_all(7)
	parent.add_child(card)
	var col := DeepKit.box(card, 2)
	var row := DeepKit.row(col, 8)
	var n := UiKit.label(Loc.t(m["n"]), 14, UiKit.INK, true)
	n.custom_minimum_size.x = 128
	n.clip_text = true
	row.add_child(n)
	row.add_child(UiKit.label(Loc.t("ур. %d") % m["lvl"], 12, UiKit.DIM))
	_skills(row, m)
	var gap := Control.new()
	row.add_child(DeepKit.wide(gap))
	if m["trip"] > 0:
		row.add_child(UiKit.label("на вылазке", 12, UiKit.INFO))
	elif m["hurt"] > 0.0:
		var h := UiKit.label("", 12, UiKit.BAD)
		row.add_child(h)
		_live.append(func() -> void: h.text = Loc.t("лечится, %s") % DeepKit.clock(m["hurt"]))
	var b := UiKit.button(_place(m), _pick_place.bind(m), "Поставить на другое место")
	b.custom_minimum_size.x = 150
	b.clip_text = true
	row.add_child(b)
	row.add_child(UiKit.icon_button("close", func() -> void:
		if _fire == m["id"]:
			_fire = -1
			rules.fire(sim, m)
		else:
			_fire = m["id"], "Уволить"))
	var low := DeepKit.row(col, 8)
	var t := UiKit.label(_trait(m), 12, UiKit.DIM)
	t.clip_text = true
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	low.add_child(DeepKit.wide(t))
	if _fire == m["id"]:
		low.add_child(UiKit.label("Уволить? Нажмите ещё раз", 12, UiKit.BAD))
	else:
		var mood := UiKit.label("", 12)
		low.add_child(mood)
		_live.append(func() -> void:
			mood.text = Loc.t("настроение %s") % Loc.percent(m["mood"])
			mood.add_theme_color_override("font_color", UiKit.heat_color(1.0 - m["mood"] / 100.0)))


func _place(m: Dictionary) -> String:
	if m["room"] == -1:
		return Loc.t("Проходка")
	if m["room"] == 0:
		return Loc.t("Без дела")
	var r := rules.room_by(m["room"])
	return Loc.t("Без дела") if r.is_empty() else "%s, −%d" % [Loc.t(DeepData.ROOMS[r["kind"]]["name"]), DeepData.metres(r["f"])]


func _pick_place(m: Dictionary) -> void:
	_who = m
	_menu.clear()
	_menu.add_item(Loc.t("Без дела"), 0)
	if rules.assigned(-1).size() < rules.dig_slots():
		_menu.add_item("%s (%d / %d)" % [Loc.t("Проходка"), rules.assigned(-1).size(), rules.dig_slots()], DIG_ID)
	for r: Dictionary in rules.rooms:
		var n := rules.assigned(r["id"]).size()
		if n < rules.slots(r):
			_menu.add_item("%s, −%d (%d / %d) · %s" % [Loc.t(DeepData.ROOMS[r["kind"]]["name"]), DeepData.metres(r["f"]), n, rules.slots(r), Loc.low(Loc.t(DeepData.SKILLS[DeepData.ROOMS[r["kind"]]["crew"]]))], r["id"])
	_menu.reset_size()
	_menu.popup(Rect2i(Vector2i(get_global_mouse_position()), Vector2i.ZERO))


func _applicant(parent: Control, a: Dictionary) -> void:
	var card := DeepKit.card()
	parent.add_child(card)
	var col := DeepKit.box(card, 4)
	var row := DeepKit.row(col)
	row.add_child(DeepKit.wide(UiKit.label(Loc.t(a["n"]), 14, UiKit.INK, true)))
	row.add_child(UiKit.label(Loc.t("ур. %d") % a["lvl"], 12, UiKit.DIM))
	_skills(DeepKit.row(col, 4), a)
	col.add_child(UiKit.para(_trait(a), 12))
	var b := UiKit.button("", func() -> void: rules.hire(sim, rules.applicants.find(a)))
	col.add_child(b)
	var stop := UiKit.para("", 12, UiKit.AMBER)
	col.add_child(stop)
	_live.append(func() -> void:
		var why := rules.hire_reason(sim, a)
		b.text = Loc.t("Нанять: %d тыс. $") % int(rules.hire_cost(a))
		b.disabled = why != ""
		stop.visible = why != ""
		stop.text = why)

const DIG_ID := 1 << 30


# --- Наука ---

func _science(root: VBoxContainer) -> void:
	var head := UiKit.label("", 14, UiKit.INFO, true)
	root.add_child(head)
	_live.append(func() -> void: head.text = Loc.t("Накоплено науки: %s, в минуту %.1f") % [Loc.num(floorf(rules.stock["sci"])), rules.rates["sci"]])
	var cols := DeepKit.row(root, 10)
	for b in DeepData.BRANCHES.size():
		var col := DeepKit.box(cols, 6)
		col.size_flags_stretch_ratio = 1.0
		col.custom_minimum_size.x = 200
		col.add_child(UiKit.label(DeepData.BRANCHES[b], 15, UiKit.INK, true))
		var known: PackedStringArray = []
		for id: String in DeepData.TECH:
			if DeepData.TECH[id]["b"] != b:
				continue
			if rules.has(id):
				known.append(Loc.t(DeepData.TECH[id]["name"]))
			else:
				_tech(col, id)
		if not known.is_empty():
			col.add_child(UiKit.para(Loc.t("Изучено: ") + ", ".join(known), 12, UiKit.GOOD.darkened(0.15)))


func _tech(parent: Control, id: String) -> void:
	var t: Dictionary = DeepData.TECH[id]
	var near: bool = t["need"].all(rules.has) and rules.chapter() >= int(t.get("act", 0))
	var card := DeepKit.card(Color(UiKit.INFO, 0.6) if near else Color.TRANSPARENT)
	parent.add_child(card)
	var col := DeepKit.box(card, 3)
	col.add_child(UiKit.para(t["name"], 13, UiKit.INK if near else UiKit.FAINT))
	col.add_child(UiKit.para(t["text"], 12, UiKit.DIM if near else UiKit.FAINT))
	if not near:
		col.add_child(UiKit.para(rules.tech_reason(id), 12, UiKit.FAINT))
		return
	var bar := UiKit.bar(4)
	UiKit.tint(bar, UiKit.INFO)
	col.add_child(bar)
	var b := UiKit.button("", func() -> void: rules.learn(sim, id))
	col.add_child(b)
	_live.append(func() -> void:
		var v: float = rules.stock["sci"] / float(t["cost"])
		bar.value = minf(1.0, v)
		bar.visible = v < 1.0
		b.disabled = v < 1.0
		b.text = Loc.t("Изучить: %s") % Loc.num(t["cost"]))


# --- Дела ---

func _deals(root: VBoxContainer) -> void:
	var cols := DeepKit.row(root, 16)
	var left := DeepKit.box(cols, 6)
	left.size_flags_stretch_ratio = 1.5
	var right := DeepKit.box(cols, 6)
	left.add_child(UiKit.label("Вылазки", 15, UiKit.INK, true))
	for a: Dictionary in rules.away:
		_group(left, a)
	if rules.max_trips() == 0:
		left.add_child(UiKit.para("Группы отправляет командный пункт. Его открывает исследование «Штаб».", 13))
	else:
		if rules.away.size() >= rules.max_trips():
			left.add_child(UiKit.para(Loc.t("Все группы в пути. Сразу можно отправить: %d") % rules.max_trips(), 12, UiKit.AMBER))
		for o: Dictionary in rules.trips:
			_offer(left, o)
	right.add_child(UiKit.label("Заказы", 15, UiKit.INK, true))
	if rules.orders.is_empty():
		right.add_child(UiKit.para("Заказов пока нет. Они приходят со второй главы." if rules.chapter() < 1 else "Заказов пока нет, скоро появятся.", 13))
	for o: Dictionary in rules.orders:
		_order(right, o)
	right.add_child(HSeparator.new())
	right.add_child(UiKit.label("Подвоз с большой земли", 15, UiKit.INK, true))
	right.add_child(UiKit.para("Быстро, но дорого, и фуры видят посты.", 12))
	for n: String in ["mat", "food"]:
		var b := UiKit.button("", func() -> void: rules.buy(sim, n))
		right.add_child(b)
		_live.append(func() -> void:
			b.text = Loc.t("%s +%d за %s тыс. $") % [Loc.t(DeepData.STOCK_NAMES[n]), int(rules.supply_size()), Loc.num(rules.supply_cost(n))]
			b.disabled = sim.quiet or sim.economy.money < rules.supply_cost(n) or rules.stock[n] >= rules.cap())
	right.add_child(HSeparator.new())
	right.add_child(UiKit.label("Продать излишки", 15, UiKit.INK, true))
	right.add_child(UiKit.para(Loc.t("Дёшево, зато сразу. Каждый покупатель запомнит дорогу: подозрение +%d%%.") % int(DeepRules.SELL_SUS), 12))
	for n: String in DeepRules.SELL:
		if rules.made[n] <= 0.0:
			continue
		var b := UiKit.button("", func() -> void: rules.sell(sim, n))
		right.add_child(b)
		_live.append(func() -> void:
			b.text = Loc.t("%s −%d за %s тыс. $") % [Loc.t(DeepData.STOCK_NAMES[n]), int(rules.sell_size(n)), Loc.num(rules.sell_price(n))]
			b.disabled = sim.quiet or rules.stock[n] < rules.sell_size(n))


func _group(parent: Control, a: Dictionary) -> void:
	var card := DeepKit.card(Color(UiKit.INFO, 0.5))
	parent.add_child(card)
	var col := DeepKit.box(card, 4)
	var row := DeepKit.row(col)
	row.add_child(DeepKit.wide(UiKit.label(DeepData.TRIPS[a["i"]]["name"], 14, UiKit.INK, true)))
	var left := UiKit.label("", 13, UiKit.INFO)
	row.add_child(left)
	var bar := UiKit.bar(4)
	UiKit.tint(bar, UiKit.INFO)
	col.add_child(bar)
	_live.append(func() -> void:
		bar.value = a["t"] / a["dur"]
		left.text = Loc.t("вернутся через %s") % DeepKit.clock(maxf(0.0, a["dur"] - a["t"])))


func _offer(parent: Control, o: Dictionary) -> void:
	var d: Dictionary = DeepData.TRIPS[o["i"]]
	var open: bool = is_same(o, _trip)
	var card := DeepKit.card(Color(UiKit.AMBER, 0.6) if open else Color.TRANSPARENT)
	parent.add_child(card)
	var col := DeepKit.box(card, 4)
	var row := DeepKit.row(col)
	row.add_child(DeepKit.wide(UiKit.label(d["name"], 14, UiKit.INK, true)))
	row.add_child(UiKit.label(Loc.t("%s %d · %s") % [Loc.t(DeepData.SKILLS[d["skill"]]), o["need"], DeepKit.clock(o["dur"])], 12, UiKit.DIM))
	col.add_child(UiKit.para(d["text"], 12))
	col.add_child(UiKit.label(Loc.t("Добыча: ") + DeepRules.gain_text(rules.trip_gain(o)), 13, UiKit.GOOD))
	var pool := rules.staff.filter(rules.can_go)
	pool.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["sk"][d["skill"]] > b["sk"][d["skill"]])
	if not open:
		var b := UiKit.button("Собрать группу", func() -> void:
			_trip = o
			_team = pool.slice(0, 3).map(func(m: Dictionary) -> int: return m["id"]))
		b.disabled = pool.is_empty() or rules.away.size() >= rules.max_trips()
		col.add_child(b)
		return
	col.add_child(UiKit.para("До четырёх человек. Пока их нет, залы работают без них.", 12))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 5)
	flow.add_theme_constant_override("v_separation", 5)
	col.add_child(flow)
	for m: Dictionary in pool.slice(0, 10):
		var b := UiKit.button("%s %d" % [Loc.t(m["n"]), m["sk"][d["skill"]]], func() -> void:
			if m["id"] in _team:
				_team.erase(m["id"])
			elif _team.size() < 4:
				_team.append(m["id"]), _place(m))
		b.toggle_mode = true
		b.set_pressed_no_signal(m["id"] in _team)
		flow.add_child(b)
	var team := rules.staff.filter(func(m: Dictionary) -> bool: return m["id"] in _team and rules.can_go(m))
	var low := DeepKit.row(col)
	var chance := rules.trip_chance(o, team)
	low.add_child(DeepKit.wide(UiKit.label(Loc.t("Шанс %s") % Loc.percent(chance * 100.0), 15, UiKit.heat_color(1.0 - chance), true)))
	low.add_child(UiKit.button("Назад", func() -> void: _trip = {}))
	var go := DeepKit.loud(UiKit.button("Отправить", func() -> void:
		if rules.send(sim, o, team):
			_trip = {}))
	go.disabled = team.is_empty() or rules.away.size() >= rules.max_trips()
	low.add_child(go)


func _order(parent: Control, o: Dictionary) -> void:
	var card := DeepKit.card()
	parent.add_child(card)
	var col := DeepKit.box(card, 4)
	var row := DeepKit.row(col)
	row.add_child(DeepKit.wide(UiKit.label("%s %s" % [Loc.t(DeepData.STOCK_NAMES[o["k"]]), Loc.num(o["n"])], 14, DeepKit.TINT[o["k"]], true)))
	row.add_child(UiKit.label(Loc.t("%s тыс. $") % Loc.num(o["pay"]), 14, UiKit.GOOD, true))
	var left := UiKit.label("", 12, UiKit.DIM)
	row.add_child(left)
	var b := UiKit.button("", func() -> void: rules.deliver(sim, o))
	col.add_child(b)
	_live.append(func() -> void:
		left.text = Loc.t("ещё %s") % DeepKit.clock(o["t"])
		b.disabled = rules.stock[o["k"]] < o["n"]
		b.text = Loc.t("Сдать заказ") if not b.disabled else Loc.t("Собрано %s из %s") % [Loc.num(floorf(rules.stock[o["k"]])), Loc.num(o["n"])])


# --- Записи ---

func _notes(root: VBoxContainer) -> void:
	var cols := DeepKit.row(root, 20)
	var left := DeepKit.box(cols, 8)
	var right := DeepKit.box(cols, 8)
	left.add_child(UiKit.label(Loc.t("Журнал Объекта-29: %d из %d") % [mini(rules.notes, DeepStory.NOTES.size()), DeepStory.NOTES.size()], 15, UiKit.INK, true))
	if rules.notes == 0:
		left.add_child(UiKit.para("Записи лежат в породе. На разрезе они светятся белым.", 13))
	for i in mini(rules.notes, DeepStory.NOTES.size()):
		left.add_child(UiKit.para(DeepStory.NOTES[i], 13, UiKit.INK.darkened(0.1)))
	right.add_child(UiKit.label("Что было", 15, UiKit.INK, true))
	for i in range(mini(rules.quest, DeepStory.QUESTS.size() - 1), -1, -1):
		var q: Dictionary = DeepStory.QUESTS[i]
		var row := DeepKit.row(right, 10)
		row.add_child(DeepKit.face(q["who"], 34))
		var col := DeepKit.box(row, 2)
		col.add_child(UiKit.label("%s · %s" % [DeepKit.who_name(q["who"]), Loc.t(q["title"])], 13, DeepStory.WHO[q["who"]][2], true))
		col.add_child(UiKit.para(q["text"], 12))
