extends SceneTree
## Цена кадра на процессоре без отрисовки: godot --headless --path . -s res://tests/cpu.gd

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var s := Simulation.new(3)
	for id in Bench.LEVELS:
		s.levels[id] = Bench.LEVELS[id]
	main.start_with(s)
	s.economy.money = 9999.0
	s.start_build("command")
	for speed: int in [1, 4]:
		var dt := speed / 60.0
		var parts := {"sim": 0, "world": 0, "hud": 0}
		var worst := 0
		for i in 600:
			var a := Time.get_ticks_usec()
			s.advance(dt)
			var b := Time.get_ticks_usec()
			main.world.step(dt, 1.0 / 60.0)
			var c := Time.get_ticks_usec()
			if i % 6 == 0:
				main.hud.refresh(s, "hangar", 1)
			var d := Time.get_ticks_usec()
			parts["sim"] += b - a
			parts["world"] += c - b
			parts["hud"] += d - c
			worst = maxi(worst, d - a)
		print("%dx, мс на кадр: симуляция %.2f, сцена %.2f, интерфейс %.2f, худший кадр %.2f" % [speed, parts["sim"] / 600e3, parts["world"] / 600e3, parts["hud"] / 600e3, worst / 1e3])
	var t := Time.get_ticks_usec()
	main.world._on_finished("hangar")
	print("Завершение стройки зала: %.1f мс" % ((Time.get_ticks_usec() - t) / 1e3))
	t = Time.get_ticks_usec()
	main.world._on_finished("sto")
	print("Завершение СТО: %.1f мс" % ((Time.get_ticks_usec() - t) / 1e3))
	t = Time.get_ticks_usec()
	main.world.sync()
	print("Полная пересборка: %.1f мс" % ((Time.get_ticks_usec() - t) / 1e3))
	main.queue_free()
	await process_frame
	quit()
