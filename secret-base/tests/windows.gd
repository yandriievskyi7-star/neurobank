extends SceneTree
## Перемещаемые окна настоящими событиями мыши и клавиш: перенос, прилипание, полоска, значок, память, разрешения.
## godot --headless --path . -s res://tests/windows.gd

var failed := 0
var main: Node
var _held := false


func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		failed += 1


func _initialize() -> void:
	_run.call_deferred()


func _mouse(p: Vector2, btn := 0, twice := false, rel := Vector2.ZERO) -> void:
	var e: InputEventMouse
	if btn == 0:
		e = InputEventMouseMotion.new()
		e.relative = rel
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if _held else 0
	else:
		_held = btn > 0
		e = InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = _held
		e.double_click = twice
	e.position = p
	e.global_position = p
	root.push_input(e, true)
	await process_frame


func _key(k: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.pressed = down
		root.push_input(e, true)
		await process_frame
	await _settle()


func _settle() -> void:
	for i in 4:
		main.hud.refresh(main.sim, main.selected, 1)
		await process_frame


func _drag(f: FloatPanel, by: Vector2) -> void:
	var a: Vector2 = f._head.global_position + Vector2(60, 10)
	await _mouse(a)
	await _mouse(a, 1)
	for i in 5:
		await _mouse(a + by * (i + 1) / 5.0)
	await _mouse(a + by, -1)
	await _settle()


func _inside(f: FloatPanel) -> bool:
	return Rect2(Vector2.ZERO, main.hud._root.get_viewport_rect().size).encloses(f.get_global_rect())


func _run() -> void:
	root.size = Vector2i(1600, 900)
	main = load("res://scenes/main.tscn").instantiate()
	main.no_saves = true
	root.add_child(main)
	await process_frame
	Loc.setup("ru")
	main.start_with(Simulation.new(3))
	main.set_process(false)
	var b: FloatPanel = main.hud.build
	var s: FloatPanel = main.hud.side
	main.hud.reset_layout()
	await _settle()
	var start := b.position
	await _drag(b, Vector2(380, 250))
	check(b.position.distance_to(start + Vector2(380, 250)) < 2.0, "окно переехало за мышью")
	await _drag(b, Vector2(-370, -245))
	check(b.position == start, "прилипло к краю и верху")
	await _drag(b, Vector2(4000, 4000))
	check(_inside(b) and b.side == "right", "за экран не вынести")
	main.hud.reset_layout()
	await _settle()
	for size in [Vector2i(1024, 768), Vector2i(3440, 1440), Vector2i(1280, 720), Vector2i(1600, 900)]:
		root.size = size
		main.select("garage")
		await _settle()
		check(_inside(b) and _inside(s) and not b.get_global_rect().intersects(s.get_global_rect()), "оба окна целиком на экране %s" % size)
	check(b.position == start, "после смены разрешения окно на прежнем месте")
	main.select("")
	var tabs_y: float = s._tabs[0].global_position.y
	main.select("tunnel")
	await _settle()
	check(is_equal_approx(s._tabs[0].global_position.y, tabs_y), "вкладки не прыгают при выборе объекта")

	var head: Vector2 = b._head.global_position + Vector2(60, 10)
	await _mouse(head)
	await _mouse(head, 1, true)
	await _mouse(head, -1)
	await _settle()
	check(b.mode == FloatPanel.Mode.FOLDED and b.size.y < 60.0, "двойной щелчок сворачивает в полоску")
	await _mouse(head, 1, true)
	await _mouse(head, -1)
	check(b.mode == FloatPanel.Mode.OPEN, "и разворачивает")

	main.world.rig.set_mode("cut", true)
	main.world.rig._process(0.016)
	for i in 3:
		await physics_frame
	var sto: Vector2 = main.world.rig.camera.unproject_position(WorldView.bounds("sto").get_center())
	main.select("")
	check(b.get_global_rect().has_point(sto), "СТО закрыта окном")
	await _key(KEY_B)
	check(b.mode == FloatPanel.Mode.HIDDEN and main.hud._tabs[b].visible, "B прячет окно, остаётся значок")
	await _mouse(sto)
	await _mouse(sto, 1)
	await _mouse(sto, -1)
	check(main.selected == "sto", "на месте скрытого окна клик выбирает СТО")
	await _key(KEY_J)
	check(main.hud.mini_card.visible, "без правого окна есть короткая карточка")
	main.sim.economy._make_offer(main.sim)
	await _settle()
	check(main.hud._tabs[s].get_node("Dot").visible, "значок отмечает новый контракт")
	await _key(KEY_TAB)
	check(b.mode == FloatPanel.Mode.OPEN and s.mode == FloatPanel.Mode.OPEN, "Tab возвращает оба окна")

	# Карту тянут над окном, если кнопку нажали в мире.
	var from := Vector2(800, 500)
	var was: Vector3 = main.world.rig.target
	await _mouse(from)
	await _mouse(from, 1)
	for i in 8:
		await _mouse(from - Vector2(90 * (i + 1), 20), 0, false, Vector2(-90, 0))
	check(b.get_global_rect().has_point(from - Vector2(720, 20)), "курсор пришёл на окно")
	await _mouse(from - Vector2(720, 20), -1)
	check(absf(main.world.rig.target.x - was.x) > 40.0 and main._held == 0, "карта едет и под окном")

	await _drag(s, Vector2(-300, 60))
	var saved: Dictionary = main.settings["panels"]
	var copy: Dictionary = JSON.parse_string(JSON.stringify(saved))
	var at := s.position
	main.hud.reset_layout()
	main.hud.set_layout(copy)
	await _settle()
	check(s.position.distance_to(at) < 2.0, "место окна помнится между запусками")
	await _key(KEY_HOME)
	check(b.position == start and s.side == "right", "Home возвращает раскладку")

	for item in [[Vector2i(1280, 720), 1.25], [Vector2i(1366, 768), 1.25], [Vector2i(1024, 576), 1.25], [Vector2i(3440, 1440), 1.25], [Vector2i(1920, 1080), 0.9]]:
		root.size = item[0]
		main.hud.screens.ui_scale = item[1]
		main._fit_scale()
		for code: String in ["de", "fr", "pl"]:
			Loc.setup(code)
			main.sim.levels["runway"] = 1
			main.select("garage")
			await _settle()
			var view := Rect2(Vector2(-1, -1), main.hud._root.get_viewport_rect().size + Vector2(2, 2))
			var ok := true
			for c: Control in [main.hud.top, main.hud.bottom, b, s]:
				ok = ok and view.encloses(c.get_global_rect())
			ok = ok and not b.get_global_rect().intersects(main.hud.bottom.get_global_rect()) and not s.get_global_rect().intersects(main.hud.bottom.get_global_rect())
			check(ok, "%s, %d%%, %s: всё помещается (%s)" % [item[0], item[1] * 100, code, view.size - Vector2(2, 2)])
	# Уровень с двумя своими кнопками на самом узком экране.
	root.size = Vector2i(1280, 720)
	main.hud.screens.ui_scale = 1.25
	main._fit_scale()
	var lv := Simulation.new(1, "", 9)
	lv.levels["sawmill"] = 1
	main.start_with(lv)
	for code: String in Loc.LANGS:
		Loc.setup(code)
		await _settle()
		var bar := (main.hud.bottom as Control).get_global_rect()
		check(Rect2(Vector2(-1, -1), main.hud._root.get_viewport_rect().size + Vector2(2, 2)).encloses(bar), "%s: кнопки уровня помещаются (%d)" % [code, bar.size.x])
	main.hud.reset_layout()
	root.content_scale_factor = 1.0
	print("ИТОГ: %s" % ("все проверки прошли" if failed == 0 else "ошибок: %d" % failed))
	main.queue_free()
	await process_frame
	quit(1 if failed else 0)
