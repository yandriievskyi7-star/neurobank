class_name DeepHud
extends RefCounted
## Интерфейс «Глубины»: вкладка «Гора», запасы, окна, рация и сюжетные экраны. Подключается к обычному Hud.

var hud: Hud
var sim: Simulation
var rules: DeepRules
var cell := DeepCell.new()
var bar := DeepBar.new()
var window := DeepWindow.new()
var radio := PanelContainer.new()

var _quest_box: VBoxContainer
var _quest_key := ""
var _live: Array[Callable] = []
var _said := {} # что сейчас в рации: {who, title, text, event}
var _said_key := ""
var _queue: Array = []


func _init(h: Hud) -> void:
	hud = h
	cell.hud = h
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.add_theme_constant_override("separation", 6)
	hud.build.add_mountain(cell)
	hud.top.add_row(bar)
	bar.opened.connect(open)
	hud._play.add_child(window)
	hud._play.add_child(radio)
	radio.add_theme_stylebox_override("panel", UiKit.style(Color(UiKit.PANEL, 0.97), Color(UiKit.AMBER, 0.55), 12))
	_quest_box = hud.side.add_quest()


func on() -> bool:
	return rules != null


func setup(s: Simulation) -> void:
	sim = s
	rules = s.rules as DeepRules
	var deep := on()
	hud.build.set_deep(deep)
	hud.side.set_deep(deep)
	bar.visible = deep
	window.close()
	radio.visible = false
	_queue.clear()
	_said = {}
	_quest_key = ""
	if not deep:
		return
	rules.refresh(s)
	cell.bind(s)
	window.bind(s)
	rules.told.connect(func(q: int) -> void: _tell(q))
	rules.act_begun.connect(func(a: int) -> void: DeepCards.act(hud.screens, a))
	rules.asked.connect(func(_id: String) -> void: Sfx.play("alert"))
	rules.dug_out.connect(_on_dug)
	_tell(rules.quest)


func open(what: String) -> void:
	window.open(what)


func _tell(q: int) -> void:
	if q < DeepStory.QUESTS.size():
		var d: Dictionary = DeepStory.QUESTS[q]
		_queue = _queue.filter(func(m: Dictionary) -> bool: return not m.get("quest", false))
		_queue.append({"who": d["who"], "title": d["title"], "text": d["text"], "quest": true})
		if _said.get("quest", false):
			_said = {}


func _on_dug(_f: int, _c: int, find: String) -> void:
	if find == "note" and rules.notes <= DeepStory.NOTES.size():
		_queue.append({"who": "note", "title": "Запись из стены", "text": DeepStory.NOTES[rules.notes - 1]})
	Sfx.play("done" if find != "" else "build")


func refresh() -> void:
	bar.refresh(sim, window.kind)
	window.refresh()
	_quest()
	_radio()


func fit(view: Vector2) -> void:
	window.fit(view, FloatPanel.top, hud.bottom.position.y - 12.0)
	radio.size = Vector2.ZERO
	radio.position = Vector2((view.x - radio.size.x) * 0.5, hud.bottom.position.y - radio.size.y - 12.0)


# --- Задание ---

func _quest() -> void:
	var over := rules.quest >= DeepStory.QUESTS.size()
	var key := "%d%s%s" % [rules.quest, Loc.current(), str(rules.troubles(sim).map(func(t: Array) -> String: return t[1]))]
	if key != _quest_key:
		_quest_key = key
		_live.clear()
		DeepKit.clear(_quest_box)
		if over:
			_quest_box.add_child(UiKit.label("История рассказана", 16, UiKit.INK, true))
			_quest_box.add_child(UiKit.para("База остаётся вашей: копайте дальше или начните следующий объект.", 13))
			_quest_box.add_child(UiKit.button(Loc.t("Начать Объект-%d") % (rules.number + 1), func() -> void: DeepCards.ending(hud.screens, sim)))
		else:
			_quest_card(DeepStory.QUESTS[rules.quest])
		_quest_box.add_child(HSeparator.new())
		var list := rules.troubles(sim)
		_quest_box.add_child(UiKit.label("Что мешает" if not list.is_empty() else "Всё спокойно", 13, UiKit.DIM))
		for i in list.size():
			var l := UiKit.para("", 13, {"bad": UiKit.BAD, "warn": UiKit.AMBER}.get(list[i][1], UiKit.DIM))
			_quest_box.add_child(l)
			_live.append(func() -> void:
				var now := rules.troubles(sim)
				l.text = now[i][0] if i < now.size() else "")
	for c in _live:
		c.call()


func _quest_card(q: Dictionary) -> void:
	_quest_box.add_child(UiKit.label(Loc.t("Глава %d: %s") % [rules.chapter() + 1, Loc.t(DeepStory.ACTS[rules.chapter()])], 12, UiKit.DIM))
	_quest_box.add_child(UiKit.label(q["title"], 17, UiKit.INK, true))
	var row := DeepKit.row(_quest_box, 10)
	row.add_child(DeepKit.face(q["who"], 40))
	var col := DeepKit.box(row, 2)
	col.add_child(UiKit.label(DeepKit.who_name(q["who"]), 13, DeepStory.WHO[q["who"]][2], true))
	col.add_child(UiKit.label(DeepStory.WHO[q["who"]][1], 12, UiKit.DIM))
	for i in rules.goal_parts(sim, q).size():
		var head := DeepKit.row(_quest_box)
		var t := UiKit.para("", 13, UiKit.INK)
		head.add_child(DeepKit.wide(t))
		var n := UiKit.label("", 13, UiKit.AMBER, true)
		head.add_child(n)
		var b := UiKit.bar(5)
		_quest_box.add_child(b)
		_live.append(func() -> void:
			var p: Array = rules.goal_parts(sim, q)[i]
			t.text = p[0]
			n.text = "%s / %s" % [Loc.num(minf(p[1], p[2])), Loc.num(p[2])]
			b.value = float(p[1]) / maxf(1.0, p[2])
			UiKit.tint(b, UiKit.GOOD if p[1] >= p[2] else UiKit.AMBER))
	if not q["gain"].is_empty():
		_quest_box.add_child(UiKit.para(Loc.t("Награда: ") + DeepRules.gain_text(q["gain"]), 12, UiKit.GOOD))
	_quest_box.add_child(UiKit.button("Повторить по рации", func() -> void: _tell(rules.quest)))


# --- Рация ---

## Событие ждёт ответа сколько угодно: игра не останавливается, пока его не откроют.
func _radio() -> void:
	if not rules.pending.is_empty() and not _said.has("event"):
		var id: String = rules.pending[0]
		_said = {"who": DeepStory.EVENTS[id]["who"], "title": "Вызов по рации", "text": "Ждёт вашего решения.", "event": id}
	elif _said.has("event") and not _said["event"] in rules.pending:
		_said = {}
	if _said.is_empty() and not _queue.is_empty():
		_said = _queue.pop_front()
	radio.visible = not _said.is_empty() and not window.visible
	if not radio.visible:
		return
	var key := str(_said) + Loc.current()
	if key == _said_key:
		return
	_said_key = key
	DeepKit.clear(radio)
	var row := DeepKit.row(radio, 14)
	row.add_child(DeepKit.face(_said["who"], 56))
	var col := DeepKit.box(row, 3)
	col.custom_minimum_size.x = 470
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_child(UiKit.label("%s · %s" % [DeepKit.who_name(_said["who"]), Loc.t(_said["title"])], 14, DeepStory.WHO[_said["who"]][2], true))
	col.add_child(UiKit.para(_said["text"], 14, UiKit.INK))
	var b: Button
	if _said.has("event"):
		b = DeepKit.loud(UiKit.button("Ответить", func() -> void:
			if not rules.pending.is_empty():
				DeepCards.event(hud.screens, sim, rules.pending[0])))
	else:
		b = UiKit.button("Понятно", func() -> void: _said = {})
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(b)
