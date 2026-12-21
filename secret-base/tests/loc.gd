extends SceneTree
## Английская версия без русских хвостов: godot --headless --path . -s res://tests/loc.gd

var _bad := {}
var _re := RegEx.create_from_string("[А-Яа-яЁё]")


func _initialize() -> void:
	_run.call_deferred()


func _scan(n: Node, where: String) -> void:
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
	Loc.setup("en")
	main.set_process(false)
	main.world.sync()
	main.hud.screens.show_start()
	_scan(main, "старт")
	var bot = load("res://tests/bot.gd")
	for seed_n in 3:
		var s := Simulation.new(seed_n)
		main.start_with(s)
		for i in 9000:
			s.advance(0.2)
			if i % 40 == 0 and not s.over:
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
	# Каждый шаблон журнала и каталога обязан иметь перевод с теми же подстановками.
	var ph := RegEx.create_from_string("%[0-9.]*[a-z%]")
	for k: String in Loc.EN:
		var a := ph.search_all(k).map(func(m: RegExMatch) -> String: return m.get_string())
		var b := ph.search_all(Loc.EN[k]).map(func(m: RegExMatch) -> String: return m.get_string())
		if "%s" in k or "%d" in k or "%." in k:
			if a != b:
				_bad[k] = "подстановки"
	for f in ["simulation", "economy", "intel"]:
		var src := FileAccess.get_file_as_string("res://scripts/sim/%s.gd" % f)
		for m in RegEx.create_from_string("log_event\\(\"\\w+\", \"([^\"]+)\"").search_all(src):
			if not Loc.EN.has(m.get_string(1)):
				_bad[m.get_string(1)] = "журнал"
	Loc.setup("ru")
	for k: String in Loc.EN:
		if str(main.atr(k)) != k:
			_bad[k] = "русский подменён"
	for k in _bad:
		print("НЕТ ПЕРЕВОДА (%s): %s" % [_bad[k], (k as String).replace("\n", " | ").left(160)])
	print("ИТОГ: ", "все проверки прошли" if _bad.is_empty() else "без перевода %d" % _bad.size())
	main.queue_free()
	await process_frame
	quit(0 if _bad.is_empty() else 1)
