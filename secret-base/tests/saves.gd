extends SceneTree
## Сохранения и экраны вокруг них: порча, версии, конец партии, выход, фокус.
## godot --headless --path . -s res://tests/saves.gd

var failed := 0


func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		failed += 1


func _initialize() -> void:
	_run.call_deferred()


func _put(slot: String, d: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(SaveStore.DIR)
	for f in [SaveStore.path(slot), SaveStore.path(slot) + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	var f := FileAccess.open(SaveStore.path(slot), FileAccess.WRITE)
	f.store_string(JSON.stringify(d, "\t", true, true))


func _sample() -> Dictionary:
	var s := Simulation.new(5)
	s.economy.money = 900.0
	for id in ["sto", "crusher", "generator"]:
		s.start_build(id)
	s.advance(95.0)
	s.start_build("warehouse")
	s.advance(3.0)
	return JSON.parse_string(JSON.stringify(s.to_dict(), "", true, true))


func _run() -> void:
	print("Файлы")
	var good := _sample()
	check(Simulation.validate(good) == "", "целая партия проходит проверку")
	var spoil := {
		"нет подозрения": func(d: Dictionary) -> void: d["intel"].erase("suspicion"),
		"стройка нулевой длины": func(d: Dictionary) -> void: d["builds"][0]["dur"] = 0.0,
		"неизвестная проверка": func(d: Dictionary) -> void: d["intel"]["event"] = {"type": "ufo", "phase": "warn", "t": 5.0, "dur": 9.0, "acc": {}},
		"нет снега": func(d: Dictionary) -> void: d.erase("snow"),
		"деньги строкой": func(d: Dictionary) -> void: d["economy"]["money"] = "много",
		"контракт без срока": func(d: Dictionary) -> void: d["economy"]["offers"] = [{"id": 1, "type": "gravel", "title": "x"}],
		"журнал испорчен": func(d: Dictionary) -> void: d["log"] = [1, 2],
	}
	for name: String in spoil:
		var d: Dictionary = good.duplicate(true)
		spoil[name].call(d)
		_put("test", d)
		check(SaveStore.load_slot("test") == null and SaveStore.info("test").is_empty() and SaveStore.error == "broken", "не загружается: " + name)
	var future: Dictionary = good.duplicate(true)
	future["version"] = 999
	_put("test", future)
	check(SaveStore.info("test").is_empty() and SaveStore.error == "newer", "файл из более новой игры опознан")
	_put("test", good)
	var s := SaveStore.load_slot("test")
	check(s != null and is_equal_approx(s.intel.evidence["entrance"], good["intel"]["evidence"]["entrance"]), "улики восстановлены из файла")
	check(SaveStore.save("test", s) and FileAccess.file_exists(SaveStore.path("test") + ".bak"), "прежний файл остаётся запасным")
	# Файл записан прежней игрой до кампании.
	var v1: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/data/save_v1.json"))
	check(int(v1["version"]) == 1 and not v1.has("level"), "образец сделан версией 1")
	_put("test", v1)
	var old := SaveStore.load_slot("test")
	check(old != null and int(old.level["id"]) == 0 and is_equal_approx(old.economy.money, v1["economy"]["money"]) and old.levels["sto"] == 1 and old.builds.size() == 1, "партия версии 1 открывается со всем построенным")
	if old != null:
		old.advance(60.0)
		check(old.levels["warehouse"] == 1 and SaveStore.save("test", old) and SaveStore.load_slot("test") != null, "и продолжается, и сохраняется заново")
	_put("test", good)
	SaveStore.save("test", s)
	var f := FileAccess.open(SaveStore.path("test"), FileAccess.WRITE)
	f.store_string("{обрыв")
	f.close()
	check(SaveStore.load_slot("test") != null, "испорченный файл заменяется запасным")
	check(not SaveStore.write_text("user://нет_такой_папки/a.json", "{}"), "неудачная запись видна вызывающему")
	for x in ["", ".bak"]:
		DirAccess.remove_absolute(SaveStore.path("test") + x)

	print("Экраны")
	root.size = Vector2i(1600, 900)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.no_saves = true
	root.add_child(main)
	await _wait(3)
	Loc.setup("ru")
	var scr: Screens = main.hud.screens
	_put("slot3", {"version": 1, "time": 5})
	main._load("slot3")
	check(scr._notice != null and scr._notice.is_visible_in_tree() and scr._notice.text != "", "ошибка загрузки видна на стартовом экране")
	DirAccess.remove_absolute(SaveStore.path("slot3"))

	var one := Simulation.new(9)
	one.economy._make_offer(one)
	one.economy.accept(one, 1)
	_put("quick", one.to_dict())
	main.start_with(one)
	one.advance(20.0)
	main.hud.refresh(main.sim, "", 1)
	main._load("quick")
	main.sim.advance(10.0)
	main.hud.refresh(main.sim, "", 1)
	var left := ceili(main.sim.economy.active[0]["left"])
	check(str(left) in main.hud.side._active_rows[1]["txt"].text, "таймер контракта идёт после загрузки")

	main.open_menu()
	scr._ask_new()
	check(scr.kind == "confirm" and main.sim.economy.active.size() == 1, "«Новая игра» в паузе спрашивает")
	main.open_menu()
	check(scr.kind == "pause", "Esc возвращает в паузу")
	main._resume()

	main.set_speed(3)
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(main.speed_index == 0, "без фокуса игра на паузе")
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	check(main.speed_index == 3, "скорость возвращается")
	main.set_speed(0)
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	check(main.speed_index == 0, "своя пауза игрока не снимается")

	main.sim.log_event("bad", "Травма в забое: скорую видели у скалы")
	main.hud.refresh(main.sim, "", 1)
	Loc.setup("en")
	main.hud.refresh(main.sim, "", 1)
	check("Injury" in main.hud._banner_text.text or not "Травма" in main.hud._banner_text.text, "баннер переводится на лету")
	Loc.setup("ru")
	main.start_with(Simulation.new(3))
	check(not main.hud._banner.visible, "баннер прошлой партии не виден в новой")

	main.no_saves = false
	var auto := SaveStore.path("auto")
	var had := FileAccess.get_file_as_string(auto) if FileAccess.file_exists(auto) else ""
	main.sim.advance(7.0)
	main.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	check(is_equal_approx(float(SaveStore.info("auto").get("time", 0.0)), main.sim.time), "закрытие окна сохраняет партию")
	main.no_saves = true
	if had != "":
		SaveStore.write_text(auto, had)

	main.sim.finish(false)
	var quick := FileAccess.get_file_as_string(SaveStore.path("quick"))
	main._save("quick")
	check(FileAccess.get_file_as_string(SaveStore.path("quick")) == quick, "законченная партия не затирает сохранение")
	scr.show_slots(false, "end")
	main.open_menu()
	check(scr.kind == "end", "из загрузки возврат к разбору партии")
	DirAccess.remove_absolute(SaveStore.path("quick"))
	print("ИТОГ: %s" % ("все проверки прошли" if failed == 0 else "ошибок: %d" % failed))
	main.queue_free()
	await _wait(1)
	quit(1 if failed else 0)


func _wait(n: int) -> void:
	for i in n:
		await process_frame
