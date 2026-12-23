extends SceneTree
## Все языки: полнота перевода, подстановки, знаки в шрифтах, вёрстка интерфейса.
## godot --headless --path . -s res://tests/loc.gd [-- play|text|panels|levels [начало конец]]
## Части независимы, их можно гонять одновременно; без аргумента идут все.

var _bad := {}
var _re := RegEx.create_from_string("[А-Яа-яЁё]")


func _initialize() -> void:
	_run.call_deferred()


func _scan(n: Node, where: String) -> void:
	if Loc._cur in ["ru", "uk"]: # здесь кириллица и должна быть
		return
	var texts: Array[String] = []
	if n is Label or n is Button or n is Label3D or n is RichTextLabel:
		texts.append(n.text)
	if n is Control:
		texts.append((n as Control).tooltip_text)
	for t in texts:
		var shown := str(n.atr(t))
		if _re.search(shown) and shown != "Русский":
			_bad[shown] = where
	for c in n.get_children():
		_scan(c, where)


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var args := OS.get_cmdline_user_args()
	var part := args[0] if args.size() > 0 else ""
	if part in ["", "play"]:
		await _play(main)
	if part in ["", "text"]:
		_text(main)
	if part in ["", "panels"]:
		await _layout(main)
	if part in ["", "levels"]:
		await _levels(main, args[1].to_int() if args.size() > 2 else 0, args[2].to_int() if args.size() > 2 else 99)
	for k in _bad:
		print("НЕТ ПЕРЕВОДА (%s): %s" % [_bad[k], (k as String).replace("\n", " | ").left(160)])
	print("ИТОГ: ", "все проверки прошли" if _bad.is_empty() else "без перевода %d" % _bad.size())
	main.queue_free()
	await process_frame
	quit(0 if _bad.is_empty() else 1)


func _play(main: Node) -> void:
	Loc.setup("en")
	main.world.sync()
	main.hud.screens.show_start()
	_scan(main, "старт")
	# Партия идёт с постоянной сменой языка: журнал и карточки обязаны переводиться на лету.
	var play := Loc.LANGS.keys().filter(func(c: String) -> bool: return c not in ["ru", "uk"])
	for seed_n in 3:
		var s := Simulation.new(seed_n)
		main.start_with(s)
		for i in 9000:
			s.advance(0.2)
			if i % 40 == 0 and not s.over:
				Loc.setup(play[(i / 40) % play.size()])
				for id in Catalog.ORDER:
					if s.block_reason(id) == "" and s.builds.is_empty():
						s.start_build(id)
				s.economy.money = maxf(s.economy.money, 900.0 if seed_n else 0.0)
				s.intel.suspicion = minf(s.intel.suspicion, 60.0) if i < 7000 else s.intel.suspicion
				if not s.economy.offers.is_empty():
					s.economy.accept(s, int(s.economy.offers[0]["id"]))
				if i % 400 == 0:
					s.send_dummies()
					s.cover_spoil()
					s.call_plane()
				main.world.step(0.2, 0.2)
				for id in ["hangar", "sto", "garage"]:
					main.hud.refresh(s, id, 1)
					_scan(main, "игра")
				await process_frame
			if s.over:
				break
		main.hud.screens.show_end(s)
		_scan(main, "финал")
	for win in [true, false]:
		main.sim.won = win
		main.hud.screens.show_end(main.sim)
		_scan(main, "финал")
	main.hud.screens.show_pause(1)
	_scan(main, "пауза")
	main.hud.screens.show_slots(false, "pause")
	_scan(main, "слоты")
	main.hud.screens.show_settings("pause")
	_scan(main, "настройки")
	main.hud.screens._ask_new()
	_scan(main, "вопрос")


func _text(main: Node) -> void:
	for text: String in ["Свернуть", "Развернуть", "Скрыть", FloatPanel.HINT, "Быстрое сохранение", ": файл повреждён", ": из более новой версии игры",
			"Сохранение сделано в более новой версии игры", "Партия окончена, сохранять нечего"]:
		if not Loc.EN.has(text):
			_bad[text] = "сообщение"
	# Каждый шаблон журнала и каталога обязан иметь перевод с теми же подстановками.
	var ph := RegEx.create_from_string("%[0-9.]*[a-z%]")
	var found := func(x: String) -> Array: return ph.search_all(x).map(func(m: RegExMatch) -> String: return m.get_string())
	# Подстановки идут по порядку, а знак процента вправе переехать: «%50» по-турецки.
	var same := func(a: Array, b: Array) -> bool:
		var arg := func(x: String) -> bool: return x != "%%"
		return a.filter(arg) == b.filter(arg) and a.count("%%") == b.count("%%")
	for pair: Array in [["pt_PT", "pt"], ["zh_TW", "zh"], ["en_GB", "en"], ["be_BY", "ru"], ["sv_SE", "en"], ["", "en"]]:
		if Loc.closest(pair[0]) != pair[1]:
			_bad["%s -> %s" % [pair[0], Loc.closest(pair[0])]] = "язык системы"
	for code: String in Loc.LANGS:
		Loc.setup(code)
		var table: Dictionary = Loc._tables[code]
		for k: String in Loc.EN:
			if not table.has(k) or str(table[k]).strip_edges() == "":
				_bad[code + ": " + k] = "нет строки"
				continue
			var v: String = table[k]
			if ("%s" in k or "%d" in k or "%." in k) and not same.call(found.call(k), found.call(v)):
				_bad[code + ": " + k] = "подстановки"
			if str(main.atr(k)) != v or Loc.t(k) != v:
				_bad[code + ": " + k] = "показан другой текст"
			if Loc.t(v) != v:
				_bad[code + ": " + v] = "повторный перевод меняет текст"
			for c in v + Loc.up(v) + Loc.low(v) + str(Loc.LANGS[code]):
				var u := (c as String).unicode_at(0)
				if u > 32 and not Loc._fonts.any(func(f: Font) -> bool: return f.has_char(u) or f.fallbacks.any(func(g: Font) -> bool: return g.has_char(u))):
					_bad["%s: %s в «%s»" % [code, c, v]] = "нет знака в шрифте"
	for type in Intel.EVENTS:
		if not Loc.EN.has(Intel.EVENTS[type]["begin"]):
			_bad[Intel.EVENTS[type]["begin"]] = "журнал"
	for f in ["simulation", "economy", "intel"]:
		var src := FileAccess.get_file_as_string("res://scripts/sim/%s.gd" % f)
		for m in RegEx.create_from_string("log_event\\(\"\\w+\", \"([^\"]+)\"").search_all(src):
			if not Loc.EN.has(m.get_string(1)):
				_bad[m.get_string(1)] = "журнал"
	# Тексты уровней и правил места: каждая русская строка обязана быть в списке.
	for id in range(1, LevelDef.COUNT + 1):
		var d := LevelDef.by_id(id)
		for text: String in [d["name"], d["brief"]] + d["hints"].map(func(h: Dictionary) -> String: return h["text"]):
			if not Loc.EN.has(text):
				_bad[text] = "уровень %d" % id
	for path in ["res://scripts/sim/level_def.gd", "res://scripts/sim/biomes/forest.gd", "res://scripts/sim/biomes/pass.gd", "res://scripts/ui/screens.gd"]:
		for line in FileAccess.get_file_as_string(path).split("\n"):
			line = line.get_slice(" # ", 0)
			if line.strip_edges().begins_with("#"):
				continue
			for m in RegEx.create_from_string("\"([^\"]*[А-Яа-я][^\"]*)\"").search_all(line):
				if not Loc.EN.has(m.get_string(1)):
					_bad[m.get_string(1)] = path.get_file()


## Панели на 1600x900 не вылезают за экран и не налезают друг на друга.
func _layout(main: Node) -> void:
	root.size = Vector2i(1600, 900)
	var s := Simulation.new(3)
	for id in Bench.LEVELS:
		s.levels[id] = mini(1, Bench.LEVELS[id])
	s.levels["runway"] = 1
	s.economy.money = 90.0
	main.start_with(s)
	s.intel.event = {"type": "inspection", "phase": "active", "t": 9.0, "dur": 18.0, "acc": {}}
	for k in s.intel.evidence:
		s.intel.evidence[k] = 0.5
	for code: String in Loc.LANGS:
		Loc.setup(code)
		main.world.sync()
		for g: String in ["legal", "cover", "base"]:
			main.hud.build.show_group(g)
			main.hud.refresh(s, "garage", 1)
			for i in 3:
				await process_frame
			main.hud.refresh(s, "garage", 1)
			await process_frame
			var h: Node = main.hud
			var rects := {"верх": h.top, "низ": h.bottom, "стройка": h.build, "справа": h.side, "событие": h._banner}
			_check_rects(rects, code + "/" + g)
		for screen: String in ["start", "pause", "settings", "confirm", "language", "slots", "end"]:
			match screen:
				"start": main.hud.screens.show_start()
				"pause": main.hud.screens.show_pause(1)
				"settings": main.hud.screens.show_settings("pause")
				"confirm": main.hud.screens._ask_new()
				"language": main.hud.screens.show_languages("start")
				"slots": main.hud.screens.show_slots(false, "start")
				"end":
					s.intel.by_cause = {"spoil": 41.0, "traffic": 27.0, "heat": 19.0, "lift": 8.0}
					main.hud.screens.show_end(s)
			for i in 3:
				await process_frame
			_check_rects({"экран": main.hud.screens._panel}, code + "/" + screen)
		main.hud.screens.close()


## Экраны кампании и панели уровней: на каждом языке свой набор уровней, вместе проверены все.
func _levels(main: Node, from: int, to: int) -> void:
	root.size = Vector2i(1600, 900)
	Campaign.file = "user://loc_campaign_%d.json" % from
	Campaign.forget()
	for i in range(1, LevelDef.COUNT + 1):
		Campaign.data()["stars"][str(i)] = 2
	var codes := Loc.LANGS.keys()
	for n in range(from, mini(to, codes.size())):
		Loc.setup(codes[n])
		main.hud.refresh(main.sim, "", 1) # в игре это делает каждый кадр
		main.world.sync()
		main.hud.screens.show_map("start")
		for i in 3:
			await process_frame
		_check_rects({"экран": main.hud.screens._panel}, codes[n] + "/карта")
		_scan(main, "карта")
		for id in range(1, LevelDef.COUNT + 1):
			main.hud.screens.show_level(id, "map")
			for i in 2:
				await process_frame
			_check_rects({"экран": main.hud.screens._panel}, "%s/карточка %d" % [codes[n], id])
			_scan(main, "карточка")
		for id: int in [1 + n % 12, 9 if n % 2 else 11]:
			var s := Simulation.new(3, "", id)
			for i: String in s.level["items"]:
				s.levels[i] = 1
			main.start_with(s)
			s.intel.event = {"type": s.level["pool"][0], "phase": "active", "t": 9.0, "dur": 18.0, "acc": {}}
			for i in 4:
				main.hud.refresh(s, "", 1)
				await process_frame
			var h: Node = main.hud
			var rects := {"верх": h.top, "низ": h.bottom, "стройка": h.build, "справа": h.side, "событие": h._banner}
			if h._hint.visible:
				rects["подсказка"] = h._hint
			_check_rects(rects, "%s/уровень %d" % [codes[n], id])
			_scan(main, "уровень")
			s.finish(true)
			for i in 3:
				await process_frame
			_check_rects({"экран": main.hud.screens._panel}, "%s/итог %d" % [codes[n], id])
			_scan(main, "итог")
	for f in [Campaign.file, Campaign.file + ".bak"]:
		DirAccess.remove_absolute(f)


func _check_rects(rects: Dictionary, where: String) -> void:
	var view := Rect2(-1, -1, 1602, 902)
	for a in rects:
		var ra: Rect2 = rects[a].get_global_rect()
		if not view.encloses(ra):
			_bad["%s: %s %s" % [where, a, ra]] = "вне экрана"
		for b in rects:
			if a < b and ra.grow(-1).intersects((rects[b] as Control).get_global_rect().grow(-1)):
				_bad["%s: %s и %s" % [where, a, b]] = "панели налезают"
		for l: Label in (rects[a] as Node).find_children("*", "Label", true, false):
			if l.is_visible_in_tree() and l.clip_text:
				var w := l.get_theme_font("font").get_string_size(str(l.atr(l.text)), HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
				if w > l.size.x + 1.0:
					_bad["%s: «%s» %d > %d" % [where, l.atr(l.text), w, l.size.x]] = "обрезан текст"
