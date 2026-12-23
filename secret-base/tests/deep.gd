extends SceneTree
## «Глубина». godot --headless --path . -s res://tests/deep.gd [-- unit | ui | pace зерно минуты]
## unit — правила и сохранения, ui — все окна на двух языках и вёрстка на всех, pace — бот проходит игру и пишет темп.

var failed := 0


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	if a.is_empty() or a[0] != "pace":
		_checks.call_deferred(a[0] if not a.is_empty() else "")
		return
	Loc.setup("ru")
	var seeds := a[1].to_int() if a.size() > 1 else 1
	var most := a[2].to_float() if a.size() > 2 else 2400.0
	for seed_value in [seeds]:
		_pace(seed_value, most)
	quit()


func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		failed += 1


func _checks(part: String) -> void:
	Loc.setup("ru")
	if part in ["", "unit"]:
		_story()
		_rules()
		_saves()
		_play()
	if part in ["", "ui"]:
		await _ui()
	print("ИТОГ: %s" % ("все проверки прошли" if failed == 0 else "ошибок: %d" % failed))
	quit(1 if failed else 0)


## Глава, в которой исследование можно изучить, вместе со всем, что нужно до него.
func _tech_act(id: String) -> int:
	if id == "":
		return 0
	var t: Dictionary = DeepData.TECH[id]
	return maxi(int(t.get("act", 0)), t["need"].map(_tech_act).max() if not t["need"].is_empty() else 0)


## Ни одно задание не просит того, что откроется позже него.
func _story() -> void:
	print("Сюжет")
	var late: PackedStringArray = []
	var notes := 0
	var deep := 0
	for q: Dictionary in DeepStory.QUESTS:
		var g: Dictionary = q["goal"]
		if g.has("room") and _tech_act(DeepData.ROOMS[g["room"]].get("tech", "")) > q["act"]:
			late.append("%s: %s" % [q["title"], g["room"]])
		if g.has("depth") and _tech_act(DeepData.LAYERS[DeepData.layer(g["depth"] - 1)]["tech"]) > q["act"]:
			late.append("%s: горизонт %d" % [q["title"], g["depth"]])
		deep = maxi(deep, g.get("depth", 0))
		# Хватает девяти десятых участков на горизонтах, до которых уже дошёл сюжет.
		if g.has("dug") and g["dug"] > maxi(deep, 3) * (DeepData.COLS - 1) * 0.9:
			late.append("%s: участков %d" % [q["title"], g["dug"]])
		if g.has("notes"):
			notes = g["notes"]
			var there := 0
			for l in q["act"] + 1:
				there += [0, 4, 4, 7, 6, 4][l]
			if there < notes:
				late.append("%s: записей %d из %d" % [q["title"], there, notes])
		for n in g.get("made", {}):
			if n == "alloy" and q["act"] < _tech_act("smelt"):
				late.append(q["title"])
		if g.has("choice") and not DeepStory.EVENTS.has(g["choice"]):
			late.append("нет события " + g["choice"])
	check(late.is_empty(), "задания выполнимы в своей главе %s" % ", ".join(late))
	check(DeepStory.NOTES.size() >= notes, "записей хватает на сюжет")
	check(DeepStory.ACT_TEXT.size() == DeepStory.ACTS.size(), "у каждой главы есть вступление")
	for f in 5:
		var s := Simulation.new(f, "", LevelDef.DEEP)
		var r: DeepRules = s.rules
		check(r.find.count("note") == 25, "зерно %d: 25 записей в породе" % f)
		check(r.find.slice(45, 90).count("ore") > 1 and r.find.slice(90, 135).count("ore") > 1, "зерно %d: жилы для рудника есть" % f)


func _rules() -> void:
	print("Правила")
	var s := Simulation.new(5, "", LevelDef.DEEP)
	var r: DeepRules = s.rules
	check(r.dig_reason(s, 0, 2) == "" and r.dig_reason(s, 0, 1) != "", "копать можно только от прохода")
	r.toggle_plan(0, 2)
	r.toggle_plan(0, 1)
	r.toggle_plan(0, 0)
	r.toggle_plan(3, 0)
	check(r.plan.size() == 3, "очередь принимает цепочку и отвергает участок без прохода")
	s.economy.money = 5000.0
	s.advance(120.0)
	check(r.is_open(0, 2) and r.is_open(0, 1) and r.is_open(0, 0) and r.plan.is_empty(), "очередь выкопана сама")
	check(r.place(s, "quarters", 0, 0) and r.room_reason(s, "kitchen", 0, 1) != "", "зал занимает два участка")
	s.advance(40.0)
	check(r.beds() == 7, "казарма дала четыре места")
	r.applicants[0]["tr"] = "careful"
	check(r.hire(s, 0) and r.staff.size() == 1, "человека наняли")
	check(r.place(s, "workshop", 0, 2) or r.place(s, "store", 0, 2), "второй зал рядом")
	s.advance(60.0)
	var id: int = r.rooms[1]["id"]
	if r.rooms[1]["kind"] == "workshop":
		check(r.assign(s, r.staff[0], id) and r.rates["mat"] > 0.0, "человек в мастерской делает материалы")
	r.scrap(s, r.rooms[1])
	check(r.rooms.size() == 1 and r.staff[0]["room"] == 0 and r.room_at(0, 2).is_empty(), "разобранный зал освобождает место и людей")
	r.stock["mat"] = 100.0
	s.intel.suspicion = 130.0
	s.advance(0.2)
	check(not s.over and r.raids == 1 and r.stock["mat"] < 90.0 and r.lock > 0.0 and "raid" in r.pending, "сто процентов подозрения — облава, а не конец")
	r.pending.clear()
	r.stock["mat"] = 100.0
	var cash := s.economy.money
	check(r.sell(s, "mat") and s.economy.money > cash and r.stock["mat"] == 40.0 and not r.sell(s, "ore"), "излишки продаются, чего нет — нет")
	s.economy.money = 9000.0
	r.assign(s, r.staff[0], 0)
	r.reshuffle(s)
	check(r.staff[0]["room"] != 0, "расстановка находит место каждому")
	check(r.away_gain(s, 60.0).is_empty(), "за минуту отсутствия ничего не положено")
	r.rates["sci"] = 0.0
	s.economy.money = 0.0
	var gain := r.away_gain(s, 9.0 * 3600.0)
	check(gain.get("money", 0.0) >= 0.0 and gain.values().all(func(v: float) -> bool: return is_finite(v)), "прибыль за отсутствие считается")
	# Каждый вариант каждого события отрабатывает и даёт текст.
	var bad: PackedStringArray = []
	for e: String in DeepStory.EVENTS:
		for i in DeepStory.EVENTS[e]["opts"].size():
			r.pending = [e]
			var got := r.choose(s, e, i)
			if got.is_empty() or e != "door" and str(got["text"]) == "":
				bad.append("%s/%d" % [e, i])
	check(bad.is_empty(), "все варианты событий работают %s" % ", ".join(bad))
	check(r.ending != "", "финал выбран")


## Равны с точностью до округления при записи чисел.
func _alike(a: Variant, b: Variant) -> bool:
	if a is Dictionary and b is Dictionary:
		return a.size() == b.size() and a.keys().all(func(k: Variant) -> bool: return b.has(k) and _alike(a[k], b[k]))
	if a is Array and b is Array:
		return a.size() == b.size() and range(a.size()).all(func(i: int) -> bool: return _alike(a[i], b[i]))
	if a is float and b is float:
		return absf(a - b) < 0.000001 * maxf(1.0, absf(a))
	return a == b


func _saves() -> void:
	print("Сохранения")
	var b := DeepBot.new(9)
	b.run(45.0)
	b.r.toggle_plan(b.r.depth(), DeepRules.SHAFT)
	var text := JSON.stringify(b.s.to_dict(), "", true, true)
	var d: Dictionary = JSON.parse_string(text)
	check(Simulation.validate(d) == "", "запись проходит проверку " + Simulation.validate(d))
	var back := Simulation.from_dict(d)
	check(JSON.parse_string(JSON.stringify(back.to_dict(), "", true, true)) == d, "загруженная партия та же")
	b.s.advance(90.0)
	back.advance(90.0)
	check(_alike(JSON.parse_string(JSON.stringify(back.to_dict())), JSON.parse_string(JSON.stringify(b.s.to_dict()))), "и дальше идёт так же")
	# Портим каждое поле правил по очереди: загрузка обязана отказать, а не упасть.
	var passed: PackedStringArray = []
	for k: String in d["rules"]:
		for junk: Variant in [null, "мусор", [{"x": 1}], {"x": "y"}]:
			var bad: Dictionary = d.duplicate(true)
			bad["rules"][k] = junk
			if Simulation.validate(bad) == "":
				passed.append("%s=%s" % [k, junk])
	check(passed.is_empty(), "испорченные поля не проходят %s" % ", ".join(passed))
	b.r = null


func _play() -> void:
	print("Первый час")
	var b := DeepBot.new(4)
	b.run(60.0)
	check(b.r.chapter() >= 1, "за час бот проходит первую главу")
	check(b.r.quest >= 8, "и выполняет задания: %d" % b.r.quest)
	check(b.idle < 150.0, "без дела не дольше двух с половиной минут: %.0f с" % b.idle)
	check(b.s.economy.money >= 0.0 and is_finite(b.s.economy.money), "деньги не уходят в минус")
	b.r = null


# --- Окна ---

var _bad := {}
var _re := RegEx.create_from_string("[А-Яа-яЁё]")


func _scan(n: Node, where: String) -> void:
	var texts: Array[String] = []
	if n is Label or n is Button or n is Label3D or n is RichTextLabel:
		texts.append(n.text)
	if n is Control:
		texts.append(n.tooltip_text)
	for t in texts:
		if _re.search(str(n.atr(t))):
			_bad["%s: %s" % [where, str(n.atr(t)).left(90)]] = true
	for c in n.get_children():
		_scan(c, where)


func _fits(rects: Dictionary, where: String) -> void:
	var view := Rect2(-1, -1, 1602, 902)
	for a in rects:
		var ra: Rect2 = rects[a].get_global_rect()
		if not view.encloses(ra):
			_bad["%s: %s за экраном %s" % [where, a, ra]] = true
		for b in rects:
			if a < b and ra.grow(-1).intersects((rects[b] as Control).get_global_rect().grow(-1)):
				_bad["%s: %s и %s налезают" % [where, a, b]] = true


func _ui() -> void:
	print("Окна")
	root.size = Vector2i(1600, 900)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.no_saves = true
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var b := DeepBot.new(6)
	b.run(100.0)
	var s := b.s
	var r := b.r
	b.r = null
	r.orders.append({"k": "alloy", "n": 25.0, "pay": 90.0, "t": 200.0})
	main.start_with(s)
	var h: Hud = main.hud
	for code: String in Loc.LANGS:
		Loc.setup(code)
		main.world.sync()
		for what: String in ["", "people", "science", "deals", "notes"]:
			h.deep.window.close()
			if what != "":
				h.deep.open(what)
			for i in 3:
				h.refresh(s, "", 1)
				await process_frame
			var rects := {"верх": h.top, "низ": h.bottom}
			rects["окно"] = h.deep.window
			if what == "":
				rects = {"верх": h.top, "низ": h.bottom, "стройка": h.build, "справа": h.side, "рация": h.deep.radio}
			_fits(rects, "%s/%s" % [code, what])
			if code == "en":
				_scan(h, "окно " + what)
		h.deep.window.close()
		if code != "en":
			continue
		var seen := {}
		for f in r.depth() + 1:
			for c in DeepData.COLS:
				var kind := str(r.room_at(f, c).get("kind", r.find[DeepRules._i(f, c)] if r.known[DeepRules._i(f, c)] == 1 else "?")) + str(r.is_open(f, c))
				if seen.has(kind):
					continue
				seen[kind] = true
				h.pick_cell(Vector2i(f, c))
				h.refresh(s, "", 1)
				await process_frame
				_scan(h.build, "участок " + kind)
		h.pick_cell(Vector2i(-1, -1))
		h.side.show_page(2)
		for i in 60:
			s.advance(2.0)
			h.refresh(s, "", 1)
			_scan(h.side, "журнал")
		h.side.show_page(3)
		for e: String in DeepStory.EVENTS:
			DeepCards.event(h.screens, s, e)
			_scan(h.screens, "событие " + e)
			for o: Dictionary in DeepStory.EVENTS[e]["opts"]:
				if e != "door" and not Loc.EN.has(o["r"]):
					_bad["ответ: " + o["r"]] = true
		for a in DeepStory.ACTS.size():
			DeepCards.act(h.screens, a)
			_scan(h.screens, "глава")
		for e: String in DeepStory.ENDINGS:
			r.ending = e
			DeepCards.ending(h.screens, s)
			await process_frame
			await process_frame
			_fits({"финал": h.screens._panel}, "en")
			_scan(h.screens, "финал")
		DeepCards.away(h.screens, 30000.0, {"money": 10.0, "sci": 5.0})
		_scan(h.screens, "пока вас не было")
		h.screens.close()
		for q in DeepStory.QUESTS.size():
			r.quest = q
			h.deep._tell(q)
			h.refresh(s, "", 1)
			_scan(h.side, "задание %d" % q)
			for t: String in [DeepStory.QUESTS[q]["text"]]:
				if not Loc.EN.has(t):
					_bad[t] = true
		for t: String in DeepStory.NOTES:
			if not Loc.EN.has(t):
				_bad[t] = true
	# Каждая русская строка исходников «Глубины» есть в списке.
	for dir in ["res://scripts/sim/deep/", "res://scripts/ui/deep/", "res://scripts/world/deep/"]:
		for file in DirAccess.get_files_at(dir):
			if not file.ends_with(".gd"):
				continue
			for line in FileAccess.get_file_as_string(dir + file).split("\n"):
				if line.strip_edges().begins_with("#"):
					continue
				for m in RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*[А-Яа-я](?:[^\"\\\\]|\\\\.)*)\"").search_all(line.get_slice(" # ", 0)):
					if not Loc.EN.has(m.get_string(1).c_unescape()):
						_bad["%s: %s" % [file, m.get_string(1).left(80)]] = true
	for k in _bad:
		print("    ", k)
	check(_bad.is_empty(), "всё переведено и помещается, замечаний %d" % _bad.size())
	main.queue_free()
	await process_frame


func _pace(seed_value: int, most: float) -> void:
	var b := DeepBot.new(seed_value)
	var r := b.r
	var ticks := Time.get_ticks_msec()
	r.told.connect(func(q: int) -> void:
		var done: Dictionary = DeepStory.QUESTS[q - 1]
		print("  %6.1f мин  %s  | %s" % [b.s.time / 60.0, done["title"], _state(b)]))
	r.act_begun.connect(func(a: int) -> void: print("== Глава %d «%s» с %.0f мин" % [a + 1, DeepStory.ACTS[a], b.s.time / 60.0]))
	var marks := [12.0, 60.0, 150.0, 300.0, 500.0, 700.0]
	while b.s.time / 60.0 < most and r.ending == "":
		b.run(2.0)
		# Снимки партии для проверки экрана.
		if not marks.is_empty() and b.s.time / 60.0 >= marks[0] and DirAccess.dir_exists_absolute(OS.get_environment("DEEP_OUT")):
			var f := FileAccess.open("%s/deep_%d_%d.json" % [OS.get_environment("DEEP_OUT"), seed_value, int(marks.pop_front())], FileAccess.WRITE)
			f.store_string(JSON.stringify(b.s.to_dict(), "", true, true))
		if r.quest > 0 and OS.get_cmdline_user_args().size() > 3:
			print("%.0f бот %d мс, ядро %d мс" % [b.s.time / 60.0, b.t_bot, b.t_sim])
	print("зерно %d: конец «%s» на %.0f мин, задание %d, решений %d, облав %d, самая долгая пауза %.0f с, счёт %d мс" % [seed_value, r.ending, b.s.time / 60.0, r.quest, b.decisions, r.raids, b.idle, Time.get_ticks_msec() - ticks])
	if r.ending == "":
		print("  застрял: ", _state(b), " нужно ", b._need(), " ", r.goal_parts(b.s, DeepStory.QUESTS[r.quest]))
	b.r = null


func _state(b: DeepBot) -> String:
	var r := b.r
	var why := ""
	for c in b.s.intel.causes().slice(0, 2):
		why += " %s %d%%" % [c[0], c[1] * 100]
	b.s.intel.by_cause.clear()
	return why + " $%d (%+d/мин) люд %d гор %d зал %d мат %d(%+.0f) еда %d(%+.0f) наука %d(%+.0f) сплав %d крист %d МВт %d/%d подозр %d настр %d облав %d" % [b.s.economy.money, b.s.economy.net_income(b.s), r.staff.size(), r.depth(), r.rooms.size(),
		r.stock["mat"], r.rates["mat"], r.stock["food"], r.rates["food"], r.stock["sci"], r.rates["sci"], r.stock["alloy"], r.stock["crys"], b.s.power_demand(), b.s.power_capacity(), b.s.intel.suspicion, r.mood_target(), r.raids]
