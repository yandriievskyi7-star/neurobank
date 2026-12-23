extends SceneTree
## Сцена без отрисовки: рельеф у дорог, стыки дальних колец, посадка на пустую трассу, цена кадра.
## godot --headless --path . -s res://tests/world.gd

var failed := 0


func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		failed += 1


func _initialize() -> void:
	_run.call_deferred()


## Рельеф каждого уровня: дороги и площадки ровные, над тоннелем и вентиляцией хватает горы.
func _relief() -> void:
	for id in range(1, LevelDef.COUNT + 1):
		var d := LevelDef.by_id(id)
		Layout.use(d)
		var bad: Array[String] = []
		var roof := INF
		for x in range(-38, 39, 2):
			for z in range(-12, 1, 2):
				roof = minf(roof, Layout.height(x, z))
		if roof < Layout.TUNNEL_H + 1.0:
			bad.append("свод тоннеля %.1f" % roof)
		var vent := minf(Layout.height(Layout.VENT_X, -1.0), Layout.height(Layout.VENT_X, 0.0))
		if vent < 13.0:
			bad.append("вентиляция %.1f" % vent)
		for x in range(-232, 233, 2):
			if absi(x) > 56 and Layout.height(x, Layout.ROAD_Z) > 0.05:
				bad.append("дорога %d" % x)
		for p in Layout.bypass_points():
			for s in [-4.0, 0.0, 4.0]:
				if Layout.height(p.x + s, p.z) > 0.05 and Vector2((p.x + s) / 50.0, (p.z + 6.0) / 38.0).length() > 1.1:
					bad.append("объезд %.0f" % p.x)
		for i: String in d["items"]:
			if not Layout.SITES.has(i) or i in ["tunnel", "camo", "exchanger", "runway"]:
				continue
			var c: Vector3 = Layout.SITES[i][0]
			var z: Vector3 = Layout.SITES[i][1]
			for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2.ZERO]:
				if Layout.height(c.x + q.x * z.x * 0.5, c.z + q.y * z.z * 0.5) > 0.3:
					bad.append("площадка " + i)
		check(bad.is_empty(), "рельеф уровня %d: свод %.1f, вентиляция %.1f %s" % [id, roof, vent, bad.slice(0, 4)])
	Layout.clear()


func _run() -> void:
	var bad := 0
	for p in Layout.bypass_points():
		for s in [-4.0, 0.0, 4.0]:
			if Layout.height(p.x + s, p.z) > 0.05 and Vector2(p.x / 50.0, (p.z + 6.0) / 38.0).length() > 1.1:
				bad += 1
	check(bad == 0, "рельеф не протыкает объезд (%d точек)" % bad)
	var road := 0.0
	for x in range(-232, 233, 2):
		if absi(x) > 56:
			road = maxf(road, Layout.height(x, Layout.ROAD_Z))
	check(road < 0.05, "дорога до порталов лежит на ровном (%.2f)" % road)
	_relief()
	var shown := []
	for code in ["ru", "en", "de", "tr"]:
		Loc.setup(code)
		shown.append(UiKit.money(-1234567.0) + " " + UiKit.money(999.0) + " " + Loc.percent(50.0))
	Loc.setup("ru")
	check(shown == ["−1\u00a0234\u00a0567 999 50%", "−1,234,567 999 50%", "−1.234.567 999 50\u00a0%", "−1.234.567 999 %50"], "числа и проценты по правилам языка")

	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.no_saves = true
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var worst := 0
	for sd in 6:
		var s := Simulation.new(sd + 1)
		for id in Bench.LEVELS:
			s.levels[id] = Bench.LEVELS[id]
		s.intel.next_event = 1e9
		main.start_with(s)
		s.economy.money = 9999.0
		s.start_build("command")
		for i in 100 + sd * 17:
			main.world.step(0.1, 0.0)
		s.call_plane()
		var plane: Node3D = main.world._plane
		while s.runway_time > 0.0:
			s.advance(0.1)
			main.world.step(0.1, 0.0)
			if not plane.visible or plane.position.y > 5.0:
				continue
			for a in main.world.vehicles.agents:
				var p: Vector3 = a["node"].position
				if a["node"].visible and absf(p.x - plane.position.x) < 13.0 and absf(p.z - Layout.ROAD_Z) < 4.0:
					worst += 1
	check(worst == 0, "борт садится на пустую трассу (%d касаний)" % worst)
	var s: Simulation = main.sim
	for i in 200:
		s.advance(0.1)
		main.world.step(0.1, 0.0)
	var a := Time.get_ticks_usec()
	for i in 300:
		main.world.step(4.0 / 60.0, 1.0 / 60.0)
	var ms := (Time.get_ticks_usec() - a) / 300e3
	print("  сцена на 4x: %.2f мс, машин %d" % [ms, main.world.vehicles.agents.size()])
	check(ms < 3.0, "кадр сцены на 4x недорогой")
	print("ИТОГ: %s" % ("все проверки прошли" if failed == 0 else "ошибок: %d" % failed))
	main.queue_free()
	await process_frame
	quit(1 if failed else 0)
