class_name DeepCell
extends VBoxContainer
## Вкладка «Гора»: выбранный участок — порода, пустота или зал — и всё, что с ним можно сделать.

var hud: Hud
var sim: Simulation
var rules: DeepRules
var at := Vector2i(-1, -1)

var _key := ""
var _live: Array[Callable] = [] # обновления чисел без пересборки
var _sure := false # второе нажатие разбирает зал


func bind(s: Simulation) -> void:
	sim = s
	rules = s.rules
	at = Vector2i(-1, -1)
	_key = ""


func show_cell(p: Vector2i) -> void:
	at = p
	_sure = false
	_key = ""
	refresh()


func refresh() -> void:
	var key := _state()
	if key != _key:
		_key = key
		_live.clear()
		DeepKit.clear(self)
		_build()
	for c in _live:
		c.call()


## Всё, от чего зависит набор строк. Числа в строках обновляет _live.
func _state() -> String:
	var r := rules.room_at(at.x, at.y) if at.x >= 0 else {}
	var out := "%s|%s|%s|%d|%d|%s" % [at, Loc.current(), _sure, rules.techs.size(), rules.faces.size(), str(rules.plan)]
	if at.x < 0:
		return out + str(rules.troubles(sim).size()) + str(rules.rooms.size()) + str(rules.depth())
	if r.is_empty():
		return out + str(rules.is_open(at.x, at.y)) + str(rules.rooms.size())
	return out + str([r["id"], r["lvl"], rules.building(r), rules.assigned(r["id"]).map(func(m: Dictionary) -> int: return m["id"]), rules.helpers(r).size(), _free(r).map(func(m: Dictionary) -> int: return m["id"])])


func _build() -> void:
	if at.x < 0:
		_overview()
		return
	var r := rules.room_at(at.x, at.y)
	if not r.is_empty():
		_room(r)
	elif rules.is_open(at.x, at.y):
		if at.y == DeepRules.SHAFT:
			_title("Ствол", at.x)
			add_child(UiKit.para("Клеть ходит без остановок. Участки копают от ствола влево и вправо."))
		else:
			_empty()
	else:
		_rock()


func _title(text: String, f: int) -> void:
	var row := DeepKit.row(self)
	row.add_child(DeepKit.wide(UiKit.label(text, 16, UiKit.INK, true)))
	row.add_child(UiKit.label(Loc.t("−%d м") % DeepData.metres(f), 13, UiKit.DIM))
	var x := UiKit.icon_button("close", func() -> void: hud.pick_cell(Vector2i(-1, -1)), "Скрыть", 24)
	row.add_child(x)


## Строка «название — значение», значение считает функция.
func _pair(title: String, value: Callable, tip := "") -> void:
	var row := DeepKit.row(self)
	row.tooltip_text = tip
	row.add_child(DeepKit.wide(UiKit.label(title, 13, UiKit.DIM)))
	var v := UiKit.label("", 13, UiKit.INK, true)
	row.add_child(v)
	_live.append(func() -> void:
		var got: Array = value.call()
		v.text = got[0]
		v.add_theme_color_override("font_color", UiKit.INK if got[1] else UiKit.BAD))


## Кнопка с причиной отказа под ней.
func _act(parent: Control, text: Callable, why: Callable, action: Callable, loud := false) -> Button:
	var b := UiKit.button("", action)
	b.clip_text = true
	b.custom_minimum_size.y = 34
	if loud:
		DeepKit.loud(b)
	parent.add_child(b)
	var stop := UiKit.para("", 12, UiKit.AMBER)
	parent.add_child(stop)
	_live.append(func() -> void:
		var no: String = why.call()
		b.text = text.call()
		b.disabled = no != ""
		stop.text = Loc.t(no)
		# Две кнопки подряд молчат по одной причине: хватит сказать её раз.
		var i := stop.get_index()
		var above := parent.get_child(i - 2) as Label if i > 1 else null
		stop.visible = no != "" and not (above and above.visible and above.text == stop.text))
	return b


# --- Ничего не выбрано ---

func _overview() -> void:
	add_child(UiKit.label("Хозяйство", 16, UiKit.INK, true))
	add_child(UiKit.para("Щёлкните по породе рядом с проходом, чтобы копать, или по пустому месту, чтобы построить зал."))
	add_child(HSeparator.new())
	_pair("Забои", func() -> Array: return ["%d / %d" % [rules.faces.size(), rules.max_faces()], true], "Сколько мест копают одновременно")
	_pair("Монтаж залов", func() -> Array: return ["%d / %d" % [rules.sites(), rules.max_sites()], true])
	_pair("Энергия, МВт", func() -> Array: return ["%d / %d" % [ceili(sim.power_demand()), int(sim.power_capacity())], sim.power_demand() <= sim.power_capacity() + 0.5], "Не хватает — все залы работают медленнее")
	if rules.has("drain") or rules.water > 0:
		_pair("Откачка воды", func() -> Array: return ["%d / %d" % [rules.water, rules.pumping()], rules.water <= rules.pumping()], "Вода прибывает из вскрытых участков")
	if rules.has("vent") or rules.depth() > 4:
		_pair("Воздуха хватает до", func() -> Array: return [Loc.t("−%d м") % DeepData.metres(mini(rules.air(), DeepData.FLOORS) - 1), rules.air() >= rules.depth()])
	_pair("Настроение", func() -> Array: return [Loc.percent(rules.mood_target()), rules.mood_target() >= 40.0], "Подробности в окне «Люди»")
	if not rules.plan.is_empty():
		_pair("В очереди на проходку", func() -> Array: return [str(rules.plan.size()), true])
		add_child(UiKit.button("Очистить очередь", func() -> void:
			rules.plan.clear()
			rules.changed.emit("grid")))
	if not rules.faces.is_empty():
		add_child(HSeparator.new())
		for x: Dictionary in rules.faces:
			_progress(Loc.t("Забой на −%d м") % DeepData.metres(x["f"]), x, func() -> float: return rules.dig_speed(sim))
	var sites := rules.rooms.filter(rules.building)
	for r: Dictionary in sites:
		_progress(Loc.t(DeepData.ROOMS[r["kind"]]["name"]), r, func() -> float: return 0.0 if sim.quiet or rules.lock > 0.0 else 1.0)


func _progress(title: String, x: Dictionary, speed: Callable) -> void:
	var row := DeepKit.row(self)
	row.add_child(DeepKit.wide(UiKit.label(title, 13)))
	var left := UiKit.label("", 13, UiKit.DIM)
	row.add_child(left)
	var b := UiKit.bar(5)
	add_child(b)
	_live.append(func() -> void:
		var v: float = speed.call()
		b.value = x["t"] / x["dur"]
		left.text = DeepKit.clock((x["dur"] - x["t"]) / v) if v > 0.0 else Loc.t("стоит"))


# --- Порода ---

func _rock() -> void:
	var f := at.x
	var c := at.y
	var i := DeepRules._i(f, c)
	_title("Ствол" if c == DeepRules.SHAFT else "Порода", f)
	add_child(UiKit.label(DeepData.LAYERS[DeepData.layer(f)]["name"], 13, UiKit.DIM))
	if c != DeepRules.SHAFT:
		if rules.known[i] == 0:
			add_child(UiKit.para("Что внутри, пока не видно."))
		elif rules.find[i] == "":
			add_child(UiKit.para("Сплошной камень, без сюрпризов."))
		else:
			var d: Dictionary = DeepData.FINDS[rules.find[i]]
			add_child(UiKit.label(Loc.t("Внутри: %s") % Loc.low(Loc.t(d["name"])), 14, d["color"], true))
			add_child(UiKit.para(FIND_TEXT[rules.find[i]], 12))
	var x := rules.face_at(f, c)
	if not x.is_empty():
		_progress(Loc.t("Копаем"), x, func() -> float: return rules.dig_speed(sim))
		return
	_pair("Цена", func() -> Array: return [DeepKit.price(rules.dig_cost(f, c)), true])
	_pair("Время", func() -> Array:
		var v := rules.dig_speed(sim)
		return [DeepKit.clock(rules.dig_time(f, c) / v) if v > 0.0 else Loc.t("стоит"), v > 0.0])
	if i in rules.plan:
		add_child(UiKit.label(Loc.t("В очереди: %d") % (rules.plan.find(i) + 1), 13, UiKit.INFO))
		add_child(UiKit.button("Убрать из очереди", func() -> void: rules.toggle_plan(f, c)))
		return
	_act(self, func() -> String: return Loc.t("Копать"), func() -> String: return rules.dig_reason(sim, f, c), func() -> void: rules.dig(sim, f, c), true)
	_act(self, func() -> String: return Loc.t("В очередь"), func() -> String: return rules.plan_reason(f, c), func() -> void: rules.toggle_plan(f, c))
	add_child(UiKit.para("Быстрее: щёлкните по породе с зажатым Shift, и она встанет в очередь.", 12, UiKit.FAINT))

const FIND_TEXT := {
	"ore": "Даст руду сразу, а с рудником — постоянно.",
	"water": "Затопит, если не хватит насосов.",
	"cave": "Копать втрое быстрее, а на дне бывает интересное.",
	"gas": "Опасен для бригады, пока нет вентиляции.",
	"cache": "Деньги и материалы, спрятанные до вас.",
	"note": "Здесь уже кто-то был. Стоит прочесть.",
	"crys": "Поют, если приложить ухо. Нужны для самых глубоких залов.",
}


# --- Пустое место ---

func _empty() -> void:
	_title("Пустое место", at.x)
	if not rules.has_air(at.x):
		add_child(UiKit.para("Здесь нечем дышать: зал будет работать вполсилы.", 12, UiKit.AMBER))
	var i := DeepRules._i(at.x, at.y)
	if rules.find[i] == "ore":
		add_child(UiKit.para("В стене рудная жила: место для рудника.", 12, DeepData.FINDS["ore"]["color"]))
	add_child(UiKit.label("Что построить", 13, UiKit.DIM))
	var later: PackedStringArray = []
	var tight: PackedStringArray = []
	for kind: String in DeepData.ROOM_ORDER:
		var d: Dictionary = DeepData.ROOMS[kind]
		if not rules.has(d.get("tech", "")):
			later.append(Loc.low(Loc.t(d["name"])))
			continue
		if d.get("one", false) and rules.room_count(kind, 0) > 0:
			continue
		if rules.spot(kind, at.x, at.y) < 0 or d.has("on") and rules.find[i] != d["on"]:
			tight.append("%s (%s)" % [Loc.low(Loc.t(d["name"])), Loc.t("на жилу") if d.has("on") else "■".repeat(d["w"])])
			continue
		var card := DeepKit.card()
		add_child(card)
		var col := DeepKit.box(card, 4)
		var row := DeepKit.row(col)
		row.add_child(DeepKit.wide(UiKit.label(d["name"], 14, UiKit.INK, true)))
		row.add_child(UiKit.label("■".repeat(d["w"]), 11, UiKit.DIM))
		col.add_child(UiKit.para(d["desc"], 12))
		var now := UiKit.para("", 12, UiKit.INFO)
		now.text = gives(rules, kind, 1)
		now.visible = now.text != ""
		col.add_child(now)
		_act(col, func() -> String: return DeepKit.price(rules.room_cost(kind, 1)) + " · " + DeepKit.clock(rules.room_time(kind, 1)),
			func() -> String: return rules.room_reason(sim, kind, at.x, at.y), func() -> void: rules.place(sim, kind, at.x, at.y))
	if not tight.is_empty():
		add_child(UiKit.para(Loc.t("Сюда не встанут: ") + ", ".join(tight), 12, UiKit.DIM))
	if not later.is_empty():
		add_child(UiKit.para(Loc.t("Откроет наука: ") + ", ".join(later), 12, UiKit.FAINT))


## Что даёт зал на уровне: выпуск на одного работника или постоянная польза.
static func gives(r: DeepRules, kind: String, lvl: int) -> String:
	var d: Dictionary = DeepData.ROOMS[kind]
	var parts: PackedStringArray = []
	if DeepRules.EFF.has(kind):
		var v: int = DeepRules.EFF[kind][lvl]
		if kind == "power":
			v = int(v * (1.0 + r.k("mw")))
		elif kind == "quarters":
			v += int(r.k("beds"))
		parts.append(Loc.t(d["eff"]) % v)
	for n in d.get("out", {}):
		var v: float = d["out"][n] * DeepRules.LVL[lvl]
		match n:
			"calm": parts.append(Loc.t("подозрение −%.1f в минуту") % v)
			"heal": parts.append(Loc.t("лечит в %.1f раза быстрее") % (1.0 + v * 1.5))
			"watch": parts.append(Loc.t("проверка своих ×%.1f") % v)
			"mw": parts.append(Loc.t("+%d МВт") % int(v))
			"notes": parts.append(Loc.t("%s +%.1f в минуту") % [Loc.t("Наука"), v * r.notes])
			_: parts.append(Loc.t("%s +%.1f в минуту") % [Loc.t(DeepData.STOCK_NAMES[n]), v])
	for n in d.get("use", {}):
		if n != "rock":
			parts.append(Loc.t("%s −%.1f в минуту") % [Loc.t(DeepData.STOCK_NAMES[n]), d["use"][n] * DeepRules.LVL[lvl]])
	if d["crew"] != "" and not parts.is_empty():
		return Loc.t("На работника: ") + ", ".join(parts)
	return ", ".join(parts)


# --- Зал ---

func _free(r: Dictionary) -> Array:
	var skill: String = DeepData.ROOMS[r["kind"]]["crew"]
	if skill == "":
		return []
	var pool := rules.staff.filter(func(m: Dictionary) -> bool: return m["room"] == 0 and rules.can_go(m))
	pool.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["sk"][skill] > b["sk"][skill])
	return pool.slice(0, 4)


func _room(r: Dictionary) -> void:
	var d: Dictionary = DeepData.ROOMS[r["kind"]]
	_title(d["name"], r["f"])
	if rules.building(r):
		_progress(Loc.t("Строим") if r["lvl"] == 0 else Loc.t("Улучшаем до ур. %d") % (r["lvl"] + 1), r, func() -> float: return 0.0 if sim.quiet or rules.lock > 0.0 else 1.0)
	add_child(UiKit.para(d["desc"], 12))
	if rules.ready(r):
		var row := DeepKit.row(self)
		row.add_child(UiKit.label(Loc.t("Уровень %d") % r["lvl"], 13, UiKit.AMBER, true))
		var pips := UiKit.label("●".repeat(r["lvl"]) + "○".repeat(d["max"] - r["lvl"]), 12, UiKit.AMBER)
		row.add_child(pips)
		var now := UiKit.para(gives(rules, r["kind"], r["lvl"]), 12, UiKit.INFO)
		now.visible = now.text != ""
		add_child(now)
		for h: Dictionary in rules.helpers(r):
			add_child(UiKit.label(Loc.t("Сосед помогает: %s, +12%%") % Loc.low(Loc.t(DeepData.ROOMS[h["kind"]]["name"])), 12, UiKit.GOOD))
		if rules.helpers(r).is_empty() and DeepRules.NEAR.has(r["kind"]):
			var near: Array = DeepRules.NEAR[r["kind"]].map(func(n: String) -> String: return Loc.low(Loc.t(DeepData.ROOMS[n]["name"])))
			add_child(UiKit.para(Loc.t("Лучше рядом с: ") + ", ".join(near), 12, UiKit.FAINT))
		if not rules.has_air(r["f"]):
			add_child(UiKit.para("Не хватает воздуха: работа вполсилы.", 12, UiKit.AMBER))
	if rules.slots(r) > 0:
		_crew(r, d["crew"])
	if r["lvl"] < d["max"] and not rules.building(r):
		add_child(HSeparator.new())
		var more := gives(rules, r["kind"], r["lvl"] + 1)
		add_child(UiKit.para(Loc.t("Следующий уровень. %s") % more, 12))
		_act(self, func() -> String: return Loc.t("Улучшить: ") + DeepKit.price(rules.room_cost(r["kind"], r["lvl"] + 1)),
			func() -> String: return rules.upgrade_reason(sim, r), func() -> void: rules.upgrade(sim, r), true).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if rules.ready(r):
		add_child(UiKit.button("Точно разобрать? Вернётся часть материалов" if _sure else "Разобрать зал", func() -> void:
			if _sure:
				rules.scrap(sim, r)
			_sure = not _sure))


func _crew(r: Dictionary, skill: String) -> void:
	add_child(HSeparator.new())
	var team := rules.assigned(r["id"])
	var head := DeepKit.row(self)
	head.add_child(DeepKit.wide(UiKit.label(Loc.t("Смена %d из %d") % [team.size(), rules.slots(r)], 13, UiKit.INK, true)))
	head.add_child(UiKit.label(DeepData.SKILLS[skill], 12, UiKit.DIM))
	for m: Dictionary in team:
		var row := DeepKit.row(self)
		row.add_child(DeepKit.wide(UiKit.label(Loc.t(m["n"]), 13)))
		row.add_child(UiKit.label(str(m["sk"][skill]), 13, UiKit.AMBER, true))
		row.add_child(UiKit.icon_button("close", func() -> void: rules.assign(sim, m, 0), "Снять со смены", 24))
	if team.size() >= rules.slots(r):
		return
	var free := _free(r)
	if free.is_empty():
		add_child(UiKit.para("Свободных людей нет. Нанять можно в окне «Люди».", 12, UiKit.AMBER))
		add_child(UiKit.button("Люди", func() -> void: hud.deep.open("people")))
	for m: Dictionary in free:
		var b := UiKit.button(Loc.t("Назначить: %s, %d") % [Loc.t(m["n"]), m["sk"][skill]], func() -> void: rules.assign(sim, m, r["id"]), Loc.t(DeepData.TRAITS[m["tr"]]["text"]) if m["known"] else "")
		b.clip_text = true
		add_child(b)
