extends SceneTree
## Настоящие события мыши через вьюпорт: меню, карточка стройки, вкладки, режимы камеры.
## godot --headless --path . -s res://tests/ui_click.gd

var failed := 0


func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		failed += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1600, 900)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _wait(4)
	Loc.setup("ru")
	Campaign.file = "user://click_campaign.json"
	DirAccess.remove_absolute(Campaign.file)
	DirAccess.remove_absolute(Campaign.file + ".bak")
	Campaign.forget()
	main.hud.screens.show_start()
	await _wait(2)
	await _press(main, "Кампания: 12 коротких заданий")
	check(main.hud.screens.kind == "map", "открывается карта кампании")
	check(_button(main, "2").disabled and _button(main, "7").disabled, "закрытые уровни не нажимаются")
	await _press(main, "1")
	check(main.hud.screens.kind == "level", "открывается карточка уровня")
	await _press(main, "Начать")
	check(not main.hud.screens.visible and int(main.sim.level["id"]) == 1, "уровень 1 начался")
	check(main.hud._hint.visible, "подсказка первого уровня видна")
	check(_button(main, "Пустые фуры") == null and _button(main, "Брезент") != null, "лишних кнопок на уровне нет")
	for i: String in main.sim.level["need"]:
		main.sim.levels[i] = 1
	main.sim.finish(true)
	await _wait(3)
	check(Campaign.stars(1) == 3 and Campaign.unlocked(2), "победа даёт звёзды и открывает уровень 2")
	await _press(main, "Дальше")
	check(main.hud.screens.kind == "level", "«Дальше» ведёт к следующему уровню")
	await _press(main, "Начать")
	check(int(main.sim.level["id"]) == 2, "уровень 2 начался")
	await _press(main, "Меню")
	await _press(main, "Карта кампании")
	await _press(main, "Назад")
	check(main.hud.screens.kind == "pause", "с карты назад в паузу")
	for i in 3:
		main.sim.over = false
		main.sim.finish(false)
	check(Campaign.can_skip(2) and not Campaign.unlocked(3), "три поражения дают право пропустить уровень")
	Campaign.skip(2)
	check(Campaign.unlocked(3), "пропуск открывает следующий")
	Campaign.forget()
	check(Campaign.stars(1) == 3 and Campaign.skipped(2), "прогресс переживает перезапуск")
	main.hud.screens.show_start()
	await _wait(2)
	await _press(main, "Свободная игра")
	check(not main.hud.screens.visible and int(main.sim.level["id"]) == 0, "свободная игра закрывает меню")
	await _press(main, "Построить: 60 тыс. $, 20 с")
	check(main.sim.is_building("sto"), "кнопка карточки запускает стройку СТО")
	await _press(main, "Прикрытие")
	check(main.hud.build._group == "cover", "вкладка «Прикрытие»")
	await _press(main, "Поверхность и шоссе")
	check(main.world.rig.mode == "surface", "режим «Поверхность и шоссе»")
	await _press(main, "Режим тишины")
	check(main.sim.quiet, "режим тишины включён")
	await _press(main, "4x")
	check(main.speed_index == 3, "скорость 4x")
	await _press(main, "Меню")
	check(main.hud.screens.kind == "pause", "меню паузы")
	await _press(main, "Продолжить")
	check(not main.hud.screens.visible, "возврат в игру")
	await _deep(main)
	main.start_with(Simulation.new(3))
	Loc.setup("en")
	await _wait(10)
	await _press(main, "Cover")
	await _press(main, "Business")
	check(main.hud.build._group == "legal", "английские вкладки")
	main._auto = true
	main.set_quality(1)
	main._slow_t = 4.1
	Engine.max_fps = 10
	# Счётчик кадров обновляется раз в секунду, под нагрузкой позже.
	for i in 50:
		if main.quality == 0:
			break
		await create_timer(0.1).timeout
		main._slow_t = maxf(main._slow_t, 4.1)
	check(main.quality == 0, "автоподбор снижает графику на слабой машине")
	Engine.max_fps = 0
	main.set_quality(1)
	print("ИТОГ: %s" % ("все проверки прошли" if failed == 0 else "ошибок: %d" % failed))
	main.queue_free()
	await _wait(1)
	quit(1 if failed else 0)


## Первые минуты «Глубины» настоящей мышью: копать, строить, нанять, поставить на место.
func _deep(main: Node) -> void:
	main.no_saves = true
	main.hud.screens.show_start()
	await _wait(2)
	await _press(main, "Глубина")
	if main.hud.screens.kind == "confirm":
		await _press(main, "Начать новую базу")
	check(main.sim.rules is DeepRules and main.hud.screens.visible, "«Глубина» началась со вступления")
	await _press(main, "Дальше")
	var r: DeepRules = main.sim.rules
	await _press(main, "Понятно")
	main.sim.economy.money = 9000.0
	main.world.rig.set_mode("cut", true)
	await _wait(3)
	await _click_cell(main, Vector2i(0, 2))
	check(main.hud.deep.cell.at == Vector2i(0, 2), "щелчок выбирает породу: %s" % main.hud.deep.cell.at)
	await _press(main, "Копать")
	check(not r.face_at(0, 2).is_empty(), "кнопка «Копать» отправляет бригаду")
	await _click_cell(main, Vector2i(0, 1), true)
	check(r.plan.size() == 1, "Shift и щелчок ставят участок в очередь")
	main.sim.advance(80.0)
	await _click_cell(main, Vector2i(0, 1))
	await _wait(12)
	for card: Node in main.hud.deep.cell.find_children("*", "Button", true, false):
		if not (card as Button).disabled and (card as Button).text.contains("тыс."):
			await _press(main, (card as Button).text)
			break
	check(r.rooms.size() == 1 and r.rooms[0]["kind"] == "quarters", "зал строится из списка участка")
	main.sim.advance(40.0)
	await _press(main, r_people(main))
	check(main.hud.deep.window.visible, "окно «Люди» открывается")
	await _wait(12)
	await _press(main, "Нанять: %d тыс. $" % int(r.hire_cost(r.applicants[0])))
	check(r.staff.size() == 1, "нанят первый человек")
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	root.push_input(esc)
	await _wait(2)
	check(not main.hud.deep.window.visible and not main.hud.screens.visible, "Esc закрывает окно, а не игру")


func r_people(main: Node) -> String:
	return main.hud.deep.bar._btn["people"].text


func _click_cell(main: Node, at: Vector2i, shift := false) -> void:
	var c := DeepMap.rect(at.x, at.y).get_center()
	var p: Vector2 = main.world.rig.camera.unproject_position(Vector3(c.x, c.y, 0.0))
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.shift_pressed = shift
		e.position = p
		e.global_position = p
		root.push_input(e)
		await _wait(2)


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _button(main: Node, text: String) -> Button:
	for b: Button in main.hud.find_children("*", "Button", true, false):
		if str(b.atr(b.text)).get_slice("\n", 0) == text and b.is_visible_in_tree():
			return b
	return null


func _press(main: Node, text: String) -> void:
	for b: Button in main.hud.find_children("*", "Button", true, false):
		var shown := str(b.atr(b.text)).get_slice("\n", 0) # вторая строка кнопки — цена или остаток времени
		if (b.text == text or shown == text) and b.is_visible_in_tree():
			var p := b.get_global_rect().get_center()
			var top := root.gui_get_hovered_control()
			var mv := InputEventMouseMotion.new()
			mv.position = p
			mv.global_position = p
			root.push_input(mv, true)
			await _wait(1)
			top = root.gui_get_hovered_control()
			if top != b:
				print("  под курсором не кнопка «%s», а %s" % [text, top])
			for down in [true, false]:
				var e := InputEventMouseButton.new()
				e.button_index = MOUSE_BUTTON_LEFT
				e.pressed = down
				e.position = p
				e.global_position = p
				root.push_input(e, true)
				await _wait(1)
			await _wait(3)
			return
	check(false, "кнопка «%s» найдена" % text)
