extends SceneTree
## Полная партия через главную сцену: бот строит, сцена и интерфейс реагируют.
## godot --headless --path . -s res://tests/soak.gd

const DT := 0.2

var failed := 0


func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		failed += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	check(main.hud.screens.kind == "start", "открывается стартовый экран")
	main.start_with(Simulation.new(2))
	await _clicks(main)

	var plan: Array = Bot.CAREFUL.duplicate()
	plan.insert(plan.find("hangar"), "runway")
	var peak_agents := 0
	var lift_moved := false
	var landed := false
	var reloaded := false
	var steps := 0
	while not main.sim.over and steps < 12000:
		steps += 1
		var s: Simulation = main.sim
		s.advance(DT)
		main.world.step(DT, DT)
		if steps % 5 == 0:
			if not plan.is_empty() and s.start_build(plan[0]):
				plan.pop_front()
			Bot._react(s)
			if s.intel.event.is_empty() and s.call_plane():
				landed = true
			main.hud.refresh(s, main.selected, main.speed_index)
		peak_agents = maxi(peak_agents, main.world.vehicles.agents.size())
		lift_moved = lift_moved or main.world.lift_y < -30.0
		if not reloaded and s.time > 420.0:
			reloaded = true
			SaveStore.save("test", s)
			main._load("test")
			check(is_equal_approx(main.sim.time, s.time) and main.sim.levels == s.levels, "загрузка посреди партии")
			DirAccess.remove_absolute(SaveStore.path("test"))
		if steps % 200 == 0:
			main.world.rig.set_mode(["cut", "surface", "scan"][(steps / 200) % 3])
			await process_frame
	check(main.sim.over, "партия завершилась: %s, %s, подозрение %d%%" % ["победа" if main.sim.won else "поражение", main.sim.clock_text(), main.sim.intel.suspicion])
	check(main.hud.screens.kind == "end", "показан финальный экран")
	check(peak_agents < 105, "машин на сцене не больше %d" % peak_agents)
	check(lift_moved, "подъёмник доходил до −30 м")
	check(landed, "борт садился на трассу")
	print("ИТОГ: %s" % ("все проверки прошли" if failed == 0 else "ошибок: %d" % failed))
	main.queue_free()
	await process_frame
	quit(1 if failed else 0)


## Клики по объектам сцены в разных режимах камеры.
func _clicks(main: Node) -> void:
	for pair in [["cut", "hangar"], ["cut", "tunnel"], ["surface", "sto"], ["surface", "crusher"], ["scan", "garage"]]:
		main.world.rig.set_mode(pair[0], true)
		main.world.rig._process(0.016)
		for i in 3:
			await physics_frame
		var p: Vector2 = main.world.rig.camera.unproject_position(WorldView.bounds(pair[1]).get_center())
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = p
		for down in [true, false]:
			e.pressed = down
			if down:
				main._unhandled_input(e)
			else:
				main._input(e)
		check(main.selected == pair[1], "клик в режиме %s выбирает %s" % [pair[0], pair[1]])
	main.world.rig.set_mode("cut", true)
