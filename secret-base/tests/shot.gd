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
		for i in (40 if name.ends_with("_fire") else 12 if name == "smoke" else 2):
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
	if name in ["map", "card8", "card6"]:
		Campaign.file = "user://shot_campaign.json"
		Campaign.forget()
		for i in range(1, 9):
			Campaign.data()["stars"][str(i)] = [3, 2, 3, 1, 2, 2, 3, 0][i - 1]
		if name == "map":
			main.hud.screens.show_map("start")
		else:
			main.hud.screens.show_level(name.trim_prefix("card").to_int(), "map")
		return
	if name == "menu":
		main.hud.screens.show_start()
		return
	if name.begins_with("lv"):
		_level(main, name)
		return
	if name.begins_with("deep"): # deep<файл партии>_<горизонт или окно>
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("%s/%s.json" % [_out.get_base_dir(), "deep_1_" + name.get_slice("_", 1)]))
		main.start_with(Simulation.from_dict(d))
		_deep(main, name.get_slice("_", 2))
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


## lv8, lv8_top, lv8_far, lv8_new: уровень кампании, построено всё нужное; new — самое начало.
func _level(main: Node, name: String) -> void:
	var id := name.trim_prefix("lv").get_slice("_", 0).to_int()
	var how := name.get_slice("_", 1) if "_" in name else ""
	var s := Simulation.new(3, "", id)
	if how != "new":
		for i: String in s.level["items"]:
			if i in s.level["need"] or i in ["sto", "camo", "crusher", "sawmill", "nursery", "exchanger"]:
				s.levels[i] = s.max_level(i)
		s.time = 60.0 * (6.4 if id != 10 else 6.2)
		s.economy.pile = 60.0
		if s.rules is ForestRules:
			s.rules.canopy = 58.0
			s.rules.risk = 71.0
	var t := Time.get_ticks_msec()
	main.start_with(s)
	print("  %s: сцена построена за %d мс" % [name, Time.get_ticks_msec() - t])
	if how != "new":
		s.intel.event = {"type": s.level["pool"].back(), "phase": "active", "t": 9.0, "dur": 20.0, "acc": {}}
	if how in ["top", "fire"]:
		main.world.rig.set_mode("surface", true)
	if how == "scan":
		main.world.rig.set_mode("scan", true)
	if how == "fire":
		s.rules.fires += 1
	for i in 30:
		main.world.step(0.1, 0.1)
	if how in ["win", "lose"]:
		Campaign.file = "user://shot_campaign.json"
		s.intel.by_cause = {"clearing": 41.0, "traffic": 27.0, "heat": 19.0, "entrance": 8.0}
		s.stats["peak"] = 41.0
		s.finish(how == "win")
	if how == "goal":
		main.hud.screens.show_level(id, "game", s)
	if how == "site":
		main.world.rig.set_mode("surface", true)
		_aim(main, Vector3(88, 2, -48), 75.0, 20.0, 30.0)
	if how == "nur":
		main.world.rig.set_mode("surface", true)
		_aim(main, Vector3(-74, 2, -50), 75.0, -20.0, 30.0)
	if how == "fire":
		_aim(main, Vector3(66, 6, -50), 130.0, 20.0, 25.0)
	if how == "far":
		main.world.rig.set_mode("surface", true)
		_aim(main, Vector3(0, 0, 0), 400.0, 40.0, 18.0)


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


func _deep(main: Node, what: String) -> void:
	var rig: CameraRig = main.world.rig
	if what.is_valid_int():
		rig.target = Vector3(0, DeepMap.floor_y(what.to_int()), -6)
		rig.dist = 170.0 if what.length() > 1 and what[0] == "0" else 300.0
		rig._limit()
	else:
		rig.target = Vector3(0, -30, -6)
	rig._t = rig.target
	rig._d = rig.dist
	var r: DeepRules = main.sim.rules
	match what:
		"people", "science", "deals", "notes": main.hud.deep.open(what)
		"event": DeepCards.event(main.hud.screens, main.sim, "lange1")
		"act": DeepCards.act(main.hud.screens, 3)
		"end":
			r.ending = "end_knock"
			DeepCards.ending(main.hud.screens, main.sim)
		"away": DeepCards.away(main.hud.screens, 29000.0, {"money": 320.0, "sci": 85.0, "mat": 140.0})
		"empty", "room", "rock":
			for f in r.depth():
				for c in DeepData.COLS:
					var open := r.is_open(f, c) and c != DeepRules.SHAFT
					var full := not r.room_at(f, c).is_empty()
					if what == "empty" and open and not full or what == "room" and full and r.slots(r.room_at(f, c)) > 0 and f > 0 or what == "rock" and r.known[DeepRules._i(f, c)] == 1 and not r.is_open(f, c) and r.find[DeepRules._i(f, c)] != "":
						main.hud.pick_cell(Vector2i(f, c))
						return
