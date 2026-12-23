extends SceneTree
## Снимки сцены для проверки: godot --path . -s res://tests/shot.gd -- <папка> <сценарий>...
## Сценарии: start, mid, full, surface, smoke, lift, adit, room, scan, snow, drone, plane, lose, win, menu, pause, langs. Язык через @: mid@de.

const LEVELS_MID := {"sto": 1, "crusher": 1, "camo": 1, "warehouse": 1, "barracks": 1, "generator": 1, "garage": 1}
const LEVELS_FULL := {
	"sto": 3, "crusher": 3, "camo": 2, "warehouse": 2, "barracks": 2, "generator": 3, "garage": 2, "tunnel": 2, "hangar": 2,
	"canteen": 2, "medbay": 2, "command": 1, "exchanger": 3, "snowplow": 2, "logistics": 2, "runway": 1,
}
var _out := ""
var _list: Array = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0]
	_list = Array(args.slice(1))
	_run.call_deferred()


func _run() -> void:
	for item: String in _list:
		# «mid@de» — сценарий на нужном языке.
		var name := item.get_slice("@", 0)
		var code := item.get_slice("@", 1) if "@" in item else "ru"
		var main: Node = load("res://scenes/main.tscn").instantiate()
		root.add_child(main)
		await process_frame
		Loc.setup(code)
		main._auto = false
		main.set_quality(1)
		_setup(main, name)
		for i in (12 if name == "smoke" else 2):
			await process_frame
		if name == "plane":
			main.sim.runway_time = 13.0
		await process_frame
		root.get_texture().get_image().save_png("%s/%s.png" % [_out, item])
		print("снимок ", item)
		main.queue_free()
		await process_frame
	quit()


func _setup(main: Node, name: String) -> void:
	if name == "langs":
		main.hud.screens.show_languages("start")
		return
	if name == "menu":
		main.hud.screens.show_start()
		return
	var s := Simulation.new(3)
	var lv: Dictionary = {} if name == "start" else (LEVELS_MID if name.get_slice("_", 0) in ["mid", "scan", "drone", "lose", "far", "smoke", "lift", "adit"] else LEVELS_FULL)
	for id in lv:
		s.levels[id] = lv[id]
	s.economy.money = 412.0
	s.time = 60.0 * 6.4
	if name.get_slice("_", 0) in ["mid", "scan", "drone"]:
		s.start_build("canteen")
		s.start_build("tunnel")
		s.start_build("hangar")
		s.advance(16.0)
		s.economy.pile = 150.0
		s.advance(4.0)
	if name == "snow":
		s.snow = 0.9
		s.snowing = 40.0
	if name.ends_with("_night") or name.ends_with("_dusk"):
		s.time = 60.0 * (6.0 + (0.98 if name.ends_with("_night") else 0.785))
		name = name.get_slice("_", 0)
	main.start_with(s)
	if name in ["surface", "snow", "plane", "drone"]:
		main.world.rig.set_mode("surface", true)
	if name == "scan":
		s.intel.event = {"type": "satellite", "phase": "active", "t": 9.0, "dur": 14.0, "acc": {}}
		main.world.rig.set_mode("scan", true)
	if name == "drone":
		s.intel.event = {"type": "drone", "phase": "active", "t": 9.0, "dur": 18.0, "acc": {}}
		main.world._drone_k = 1.0
	if name == "plane":
		s.runway_time = 14.0
	if name == "lose":
		s.intel.by_cause = {"spoil": 41.0, "traffic": 27.0, "heat": 19.0, "entrance": 8.0}
		s.intel.suspicion = 100.0
		s.finish(false)
	if name == "pause":
		main.open_menu.call_deferred()
	if name == "win":
		s.finish(true)
	for i in 30:
		main.world.step(0.1, 0.1)
	if name == "smoke":
		s.intel.heat = 45.0
		main.world.rig.set_mode("surface", true)
		main.world.rig.focus(Vector3(34, 20, -2))
		main.world.rig._d = 120.0
		main.world.rig._t = Vector3(34, 20, -2)
	if name == "lift":
		main.world._on_truck("in")
		for i in 400:
			main.world.step(0.1, 0.1)
			if main.world.lift_y < -11.0:
				break
		_aim(main, Vector3(-58, -11, -8), 150.0, 14.0, 15.0)
	if name == "room":
		_aim(main, Vector3(0, -18, -6), 150.0, 8.0, 16.0)
	if name == "adit":
		main.world.rig.set_mode("surface", true)
		main.world.vehicles.hidden_truck(true)
		for i in 400:
			main.world.step(0.05, 0.05)
			var t: Array = main.world.vehicles.agents.filter(func(a: Dictionary) -> bool: return a["kind"] == "truck_h")
			if not t.is_empty() and t[0]["node"].position.z < -16.0:
				break
		_aim(main, Vector3(-60, 3, -17), 130.0, -38.0, 32.0)
	if name == "far": # крайний отъезд и поворот: не видно ли пустоты
		_aim(main, Vector3(0, -6, 0), 400.0, 28.0, 4.0)
	if name == "wide":
		main.world.rig.set_mode("surface", true)
		_aim(main, Vector3(0, 0, 0), 400.0, 60.0, 14.0)
	if name == "mid":
		main.select("tunnel")


func _aim(main: Node, target: Vector3, dist: float, yaw: float, pitch: float) -> void:
	var r: CameraRig = main.world.rig
	r.target = target
	r.dist = dist
	r.yaw = yaw
	r.pitch = pitch
	r._t = target
	r._d = dist
	r._y = yaw
	r._p = pitch
