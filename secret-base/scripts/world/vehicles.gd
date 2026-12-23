class_name Vehicles
extends Node3D
## Движение по шоссе и маршруты базы. Машина (агент) исполняет список фаз:
## {path, speed}, {wait}, {lift, spin}, {call}.

const SPEED := 10.5
const GATE_WEST := 51.5 # шлагбаумы посадочного участка
const GATE_EAST := 190.0
const CELL := 15.0 # дальше этого расстояния машины друг друга не видят

static var _meshes := {}

var world: WorldView
var agents: Array = []
var use_tunnel := false
var _lanes := {} # машины по участкам шоссе, чтобы не сравнивать каждую с каждой
var closed := false # трасса перекрыта под посадку
var _spawn_e := 0.0
var _spawn_w := 1.5
var _rng := RandomNumberGenerator.new()
var _lift_user: Variant = null
var _path_e: PackedVector3Array
var _path_w: PackedVector3Array


func _ready() -> void:
	rebuild_paths()


static func clear_cache() -> void:
	_meshes.clear()


## Модели смотрят в +X.
static func mesh(kind: String) -> Mesh:
	if _meshes.has(kind):
		return _meshes[kind]
	var k := Kit.new()
	match kind:
		"truck_a": _truck(k, "blue", "white")
		"truck_b": _truck(k, "red", "grey")
		"truck_h": _truck(k, "olive", "tarp")
		"dump":
			_cab(k, "orange", 2.3)
			k.box("dark", Vector3(-0.4, 0.75, 0), Vector3(6.4, 0.35, 1.5))
			k.box("orange", Vector3(-1.4, 1.75, 0), Vector3(4.4, 1.5, 2.4), Vector3(0, 0, -3))
			k.box("gravel", Vector3(-1.4, 2.5, 0), Vector3(3.9, 0.4, 2.0), Vector3(0, 0, -3))
			_wheels(k, [2.1, -1.4, -2.6], 1.1)
		"tanker":
			_cab(k, "white", 2.6)
			k.box("dark", Vector3(-0.6, 0.75, 0), Vector3(7.0, 0.35, 1.5))
			k.cyl("grey", Vector3(-1.4, 2.0, 0), 1.15, 5.2, "x", 16)
			k.box("orange", Vector3(-1.4, 2.0, 0), Vector3(5.0, 0.3, 2.36))
			_wheels(k, [2.4, -2.0, -3.2], 1.1)
		"plow":
			_cab(k, "orange", 1.9)
			k.box("dark", Vector3(-0.4, 0.75, 0), Vector3(5.6, 0.35, 1.5))
			k.box("yellow", Vector3(-1.4, 1.7, 0), Vector3(3.2, 1.4, 2.2))
			k.box("orange", Vector3(3.8, 0.75, 0), Vector3(0.25, 1.4, 3.6), Vector3(0, 18, 0))
			k.box("g_amber", Vector3(1.6, 3.05, 0), Vector3(0.4, 0.2, 1.0))
			_wheels(k, [1.7, -1.6, -2.6], 1.1)
		"police":
			_car(k, "white")
			k.box("blue", Vector3(0, 0.75, 0), Vector3(3.9, 0.22, 1.74))
			k.box("g_blue", Vector3(-0.2, 1.66, 0.35), Vector3(0.3, 0.16, 0.5))
			k.box("g_red", Vector3(-0.2, 1.66, -0.35), Vector3(0.3, 0.16, 0.5))
		"ambulance":
			k.box("white", Vector3(-0.4, 1.4, 0), Vector3(3.6, 1.9, 1.9))
			k.box("white", Vector3(1.9, 1.05, 0), Vector3(1.2, 1.2, 1.8))
			k.box("red", Vector3(-0.4, 1.4, 0), Vector3(3.62, 0.3, 1.94))
			k.box("g_blue", Vector3(0.9, 2.45, 0), Vector3(0.4, 0.2, 1.3))
			_wheels(k, [1.6, -1.4], 0.85)
		"bus":
			k.box("sand", Vector3(0, 1.65, 0), Vector3(7.8, 2.2, 2.2))
			k.box("glass", Vector3(0.1, 2.05, 0), Vector3(7.7, 0.8, 2.26))
			k.box("red", Vector3(0, 0.85, 0), Vector3(7.84, 0.3, 2.24))
			_wheels(k, [2.6, -2.4], 1.0)
		"bike":
			k.cyl("dark", Vector3(-0.5, 0.36, 0), 0.36, 0.06, "z", 12)
			k.cyl("dark", Vector3(0.5, 0.36, 0), 0.36, 0.06, "z", 12)
			k.beam("red", Vector3(-0.5, 0.36, 0), Vector3(0.35, 0.85, 0), 0.07)
			k.beam("teal", Vector3(-0.2, 0.9, 0), Vector3(0.12, 1.45, 0), 0.34)
			k.ball("orange", Vector3(0.22, 1.68, 0), Vector3(0.32, 0.32, 0.3))
		_:
			_car(k, {"car_r": "red", "car_b": "blue", "car_g": "grey", "car_w": "white", "car_y": "yellow"}.get(kind, "teal"))
	_meshes[kind] = k.mesh()
	return _meshes[kind]


static func _wheels(k: Kit, xs: Array, z: float) -> void:
	for x: float in xs:
		for s in [-1, 1]:
			k.cyl("tire", Vector3(x, 0.45, s * (z - 0.12)), 0.45, 0.34, "z", 10)


static func _cab(k: Kit, c: String, x: float) -> void:
	k.box(c, Vector3(x, 1.75, 0), Vector3(1.9, 2.3, 2.3))
	k.box("glass", Vector3(x + 0.5, 2.25, 0), Vector3(1.0, 0.8, 2.34))
	k.box("dark", Vector3(x + 0.95, 0.75, 0), Vector3(0.2, 0.5, 2.3))
	k.box(c, Vector3(x - 0.2, 3.05, 0), Vector3(1.4, 0.35, 2.1), Vector3(0, 0, -14))
	for s in [-1.0, 1.0]:
		k.box("dark", Vector3(x + 0.85, 2.3, s * 1.32), Vector3(0.1, 0.55, 0.22))
	for s in [-0.8, 0.8]:
		k.box("g_head", Vector3(x + 1.0, 1.05, s), Vector3(0.1, 0.22, 0.4))


static func _truck(k: Kit, cab: String, body: String) -> void:
	_cab(k, cab, 3.0)
	k.box("dark", Vector3(-0.4, 0.75, 0), Vector3(7.6, 0.3, 1.5))
	k.box(body, Vector3(-1.2, 2.2, 0), Vector3(6.0, 2.6, 2.4))
	k.box("dark", Vector3(-4.24, 2.2, 0), Vector3(0.06, 2.3, 2.1))
	for s in [-0.9, 0.9]:
		k.box("g_red", Vector3(-4.26, 0.95, s), Vector3(0.06, 0.18, 0.3))
	_wheels(k, [2.8, -2.2, -3.3], 1.1)


static func _car(k: Kit, c: String) -> void:
	k.box(c, Vector3(0, 0.75, 0), Vector3(3.8, 0.65, 1.7))
	k.box("glass", Vector3(-0.35, 1.3, 0), Vector3(1.7, 0.55, 1.5))
	k.box("glass", Vector3(0.62, 1.2, 0), Vector3(0.75, 0.1, 1.44), Vector3(0, 0, -38))
	k.box(c, Vector3(-0.35, 1.58, 0), Vector3(1.6, 0.08, 1.46))
	k.box(c, Vector3(1.35, 1.06, 0), Vector3(1.15, 0.1, 1.6), Vector3(0, 0, -7))
	k.box("dark", Vector3(1.93, 0.55, 0), Vector3(0.14, 0.24, 1.72))
	k.box("dark", Vector3(-1.93, 0.55, 0), Vector3(0.14, 0.24, 1.72))
	for x in [1.15, -1.15]:
		k.box("dark", Vector3(x, 0.72, 0), Vector3(1.06, 0.36, 1.74))
	for s in [-0.6, 0.6]:
		k.box("g_head", Vector3(1.91, 0.8, s), Vector3(0.05, 0.16, 0.32))
		k.box("g_red", Vector3(-1.91, 0.85, s), Vector3(0.05, 0.14, 0.3))
	_wheels(k, [1.15, -1.15], 0.85)


# --- Пути ---

func rebuild_paths() -> void:
	var x := Layout.ROAD_END + 5.0
	if use_tunnel:
		_path_e = PackedVector3Array([Vector3(-x, 0.1, Layout.LANE_EAST), Vector3(x, 0.1, Layout.LANE_EAST)])
		_path_w = PackedVector3Array([Vector3(x, 0.1, Layout.LANE_WEST), Vector3(-x, 0.1, Layout.LANE_WEST)])
	else:
		_path_e = PackedVector3Array([Vector3(-x, 0.1, Layout.LANE_EAST)])
		_path_e.append_array(offset(Layout.bypass_points(), 2.0))
		_path_e.append(Vector3(x, 0.1, Layout.LANE_EAST))
		var rev := Layout.bypass_points().duplicate()
		rev.reverse()
		_path_w = PackedVector3Array([Vector3(x, 0.1, Layout.LANE_WEST)])
		_path_w.append_array(offset(rev, 2.0))
		_path_w.append(Vector3(-x, 0.1, Layout.LANE_WEST))


## Сдвиг ломаной вправо по ходу движения.
static func offset(pts: PackedVector3Array, d: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in pts.size():
		var dir := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		out.append(pts[i] + Vector3(-dir.z, 0, dir.x) * d + Vector3.UP * 0.1)
	return out


static func smooth(pts: Array[Vector3]) -> PackedVector3Array:
	var c := Curve3D.new()
	for i in pts.size():
		var t := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]) / 6.0
		if i == 0 or i == pts.size() - 1:
			t = Vector3.ZERO
		c.add_point(pts[i], -t, t)
	c.bake_interval = 1.0
	return c.get_baked_points()


func _bypass_part(until_z: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for p in offset(Layout.bypass_points(), 2.0):
		if p.z < until_z:
			break
		out.append(p)
	return out


func _adit_in() -> PackedVector3Array:
	var pts := PackedVector3Array([Vector3(-Layout.ROAD_END - 5, 0.1, Layout.LANE_EAST)])
	pts.append_array(PackedVector3Array(_bypass_part(-15.0)))
	pts.append_array(smooth([pts[pts.size() - 1], Vector3(-50.5, 0.1, -18.6), Vector3(-46, 0.1, -19), Vector3(-39, 0.1, -19)]))
	return pts


func _adit_out() -> PackedVector3Array:
	var pts := smooth([Vector3(-39, 0.1, -19), Vector3(-47, 0.1, -19), Vector3(-54, 0.1, -17.5), Vector3(-57, 0.1, -12), Vector3(-62, 0.1, -8.2), Vector3(-70, 0.1, Layout.LANE_WEST)])
	pts.append(Vector3(-Layout.ROAD_END - 5, 0.1, Layout.LANE_WEST))
	return pts


# --- Агенты ---

func spawn(kind: String, phases: Array) -> Dictionary:
	var n := MeshInstance3D.new()
	n.mesh = mesh(kind)
	n.visible = false
	add_child(n)
	var a := {"node": n, "phases": phases, "i": 0, "s": 0.0, "seg": 0, "t": 0.0, "v": 0.0, "kind": kind, "road": false}
	agents.append(a)
	return a


func step(dt: float, jam: float) -> void:
	_lanes.clear()
	for a in agents:
		if a["node"].visible:
			_lanes.get_or_add(floori(a["node"].position.x / CELL), []).append(a)
	_traffic(dt, jam)
	for a in agents.duplicate():
		_step_agent(a, dt, jam)


func _traffic(dt: float, jam: float) -> void:
	_spawn_e -= dt
	_spawn_w -= dt
	if agents.size() > 100:
		return
	var gap := lerpf(3.4, 1.5, clampf(jam, 0.0, 1.0))
	if _spawn_e <= 0.0 and _free(_path_e[0]):
		_spawn_e = _rng.randf_range(0.6, 1.4) * gap
		_road_agent(_path_e)
	if _spawn_w <= 0.0 and not closed and _free(_path_w[0]):
		_spawn_w = _rng.randf_range(0.6, 1.4) * gap
		_road_agent(_path_w)


func _road_agent(path: PackedVector3Array) -> void:
	var kinds: Array[String] = ["car_r", "car_b", "car_g", "car_w", "car_y", "truck_a", "truck_b", "tanker", "bus", "car_g"]
	if world.sim.level_of("crusher") > 0:
		kinds.append_array(["dump", "dump"])
	if world.sim.level_of("snowplow") > 0 and world.sim.snow > 0.15:
		kinds.append_array(["plow", "plow", "plow"])
	spawn(kinds[_rng.randi() % kinds.size()], [{"path": path, "speed": SPEED * _rng.randf_range(0.92, 1.1)}])["road"] = true


func _free(p: Vector3) -> bool:
	var c := floori(p.x / CELL)
	for i in range(c - 1, c + 2):
		for a in _lanes.get(i, []):
			if a["node"].position.distance_squared_to(p) < 130.0:
				return false
	return true


func _step_agent(a: Dictionary, dt: float, jam: float) -> void:
	if a["i"] >= a["phases"].size():
		_drop(a)
		return
	var ph: Dictionary = a["phases"][a["i"]]
	var n: MeshInstance3D = a["node"]
	if ph.has("path"):
		var path: PackedVector3Array = ph["path"]
		if not n.visible:
			n.position = path[0]
			n.visible = true
			_face(n, path[mini(1, path.size() - 1)] - path[0], 1.0)
		var want: float = ph["speed"]
		if n.position.y > -1.0:
			want *= lerpf(1.0, 0.28, clampf(jam, 0.0, 1.0))
		if closed and a["road"] and n.position.x > GATE_WEST - 4.0 and n.position.x < GATE_EAST + 2.0:
			want = SPEED * 2.4 # участок под посадку надо освободить за восемь секунд
		want = minf(want, _headway(a, n))
		a["v"] = move_toward(a["v"], want, (26.0 if want < a["v"] else 9.0) * dt)
		var left: float = a["v"] * dt
		while left > 0.0 and a["seg"] < path.size() - 1:
			var target := path[a["seg"] + 1]
			var d := n.position.distance_to(target)
			if d <= left:
				n.position = target
				left -= d
				a["seg"] += 1
			else:
				n.position = n.position.move_toward(target, left)
				left = 0.0
		if a["seg"] < path.size() - 1 and not ph.get("reverse", false):
			_face(n, path[a["seg"] + 1] - n.position, minf(1.0, dt * 7.0))
		# У кромки макета машины вырастают и исчезают, а не свисают с края.
		n.scale = Vector3.ONE * clampf((Layout.ROAD_END + 6.0 - absf(n.position.x)) / 5.0, 0.02, 1.0)
		if a["seg"] >= path.size() - 1:
			_next(a)
	elif ph.has("wait"):
		a["v"] = 0.0
		a["t"] += dt
		if a["t"] >= ph["wait"]:
			_next(a)
	elif ph.has("lift"):
		a["v"] = 0.0
		var y := move_toward(world.lift_y, ph["lift"], dt * 7.0)
		world.set_lift(y, move_toward(world.lift_spin, ph["spin"], dt * 0.75))
		n.position.y = y + 0.1
		n.rotation.y = ph["yaw"] + (world.lift_spin - ph["spin0"])
		if is_equal_approx(y, ph["lift"]) and is_equal_approx(world.lift_spin, ph["spin"]):
			_next(a)
	elif ph.has("call"):
		(ph["call"] as Callable).call()
		_next(a)
	elif ph.has("until"):
		a["v"] = 0.0
		if (ph["until"] as Callable).call():
			_next(a)


func _next(a: Dictionary) -> void:
	a["i"] += 1
	a["seg"] = 0
	a["t"] = 0.0


func _face(n: Node3D, dir: Vector3, w: float) -> void:
	if Vector2(dir.x, dir.z).length_squared() > 0.0001:
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-dir.z, dir.x), w)


## Допустимая скорость с учётом машины впереди и шлагбаума полосы.
func _headway(a: Dictionary, n: Node3D) -> float:
	var fwd := n.basis.x.normalized()
	var best := 99.0
	var c := floori(n.position.x / CELL)
	for i in range(c - 1, c + 2):
		for b in _lanes.get(i, []):
			var other: Node3D = b["node"]
			var d: Vector3 = other.position - n.position
			var ahead := d.dot(fwd)
			if ahead <= 0.5 or ahead > 15.0 or absf(d.y) > 3.0 or absf(d.cross(fwd).y) >= 1.7:
				continue
			if other.basis.x.dot(fwd) > 0.0:
				best = minf(best, maxf(0.0, (ahead - 9.0) * 2.2))
	if closed and a["road"] and fwd.x > 0.7 and n.position.x > 38.0 and n.position.x < GATE_WEST - 4.0:
		best = minf(best, maxf(0.0, (46.0 - n.position.x) * 1.5))
	if closed and a["road"] and fwd.x < -0.7 and n.position.x > GATE_EAST + 2.0 and n.position.x < GATE_EAST + 14.0:
		best = minf(best, maxf(0.0, (n.position.x - GATE_EAST - 5.0) * 1.5))
	return best


func _drop(a: Dictionary) -> void:
	if _lift_user == a:
		_lift_user = null
	a["node"].queue_free()
	agents.erase(a)


func clear() -> void:
	for a in agents:
		a["node"].queue_free()
	agents.clear()
	_lift_user = null


# --- Рейсы базы ---

func hidden_truck(inbound: bool) -> void:
	var via_lift: bool = world.sim.level_of("garage") > 0 and _lift_user == null and not world.sim.quiet
	if via_lift:
		_lift_run(inbound)
	elif inbound:
		spawn("truck_h", [{"path": _adit_in(), "speed": SPEED}])
	else:
		spawn("truck_h", [{"path": _adit_out(), "speed": SPEED * 0.9}])


func dummies() -> void:
	for i in 3:
		spawn("truck_b" if i % 2 else "truck_a", [{"wait": i * 1.6}, {"path": _adit_out(), "speed": SPEED}])


func ambulance() -> void:
	spawn("ambulance", [{"path": _adit_in(), "speed": SPEED * 1.4}, {"wait": 2.0}, {"path": _adit_out(), "speed": SPEED * 1.4}])


## Патруль едет к гаражу (или СТО), стоит всю проверку и уезжает.
func patrol(count: int, done: Callable) -> void:
	var gx := Layout.GARAGE.x if world.sim.level_of("garage") > 0 else -86.0
	for i in count:
		var px := gx - 5.0 + i * 5.5
		var into := smooth([Vector3(px - 14, 0.1, Layout.LANE_EAST), Vector3(px - 6, 0.1, -6), Vector3(px, 0.1, -11.4)])
		var path := PackedVector3Array([Vector3(-Layout.ROAD_END - 5, 0.1, Layout.LANE_EAST)])
		path.append_array(into)
		var out := smooth([Vector3(px, 0.1, -11.4), Vector3(px - 5, 0.1, -9.5), Vector3(px - 12, 0.1, Layout.LANE_WEST)])
		out.append(Vector3(-Layout.ROAD_END - 5, 0.1, Layout.LANE_WEST))
		spawn("police", [{"wait": i * 1.2}, {"path": path, "speed": SPEED * 1.2}, {"until": done}, {"path": out, "speed": SPEED}])


func cyclists() -> void:
	var y := 0.12
	for a in agents:
		if a["kind"] == "bike":
			return
	for i in 4:
		var path := smooth([Vector3(111, y, -11.7), Vector3(78, y, -11.7), Vector3(50, y, -11.4)])
		if use_tunnel:
			path.append(Vector3(-50, y + 0.15, -11.4))
			path.append(Vector3(-56, y, -11.4))
		spawn("bike", [{"wait": i * 1.1}, {"path": path, "speed": 4.2}])


func _lift_run(inbound: bool) -> void:
	var g := Layout.GARAGE + Vector3(0, 0.1, 1.0)
	var deep := -Layout.LIFT.size.y - 0.8
	var end_x := -30.0 if world.sim.level_of("warehouse") > 0 else -41.0
	var up := func() -> void: world.lift_target_door = 1.0
	var down := func() -> void: world.lift_target_door = 0.0
	var a: Dictionary
	if inbound:
		var enter := PackedVector3Array([Vector3(-Layout.ROAD_END - 5, 0.1, Layout.LANE_EAST)])
		enter.append_array(smooth([Vector3(-78, 0.1, Layout.LANE_EAST), Vector3(-70, 0.1, -5), Vector3(-66.4, 0.1, -9), Vector3(-66, 0.1, -13), g]))
		var leave := smooth([Vector3(-66, deep + 0.1, -20), Vector3(-66, deep + 0.1, -12), Vector3(-62.5, deep + 0.1, -7.6), Vector3(-56, deep + 0.1, -7), Vector3(end_x, deep + 0.1, -7)])
		a = spawn("truck_h", [
			{"call": up}, {"path": enter, "speed": SPEED}, {"call": down}, {"wait": 1.0},
			{"lift": deep, "spin": PI, "spin0": 0.0, "yaw": PI / 2}, {"wait": 0.4},
			{"path": leave, "speed": 6.0}, {"until": _raise.bind(0.0)},
		])
	else:
		var come := smooth([Vector3(end_x, deep + 0.1, -7), Vector3(-56, deep + 0.1, -7), Vector3(-62.5, deep + 0.1, -7.6), Vector3(-66, deep + 0.1, -12), Vector3(-66, deep + 0.1, -20)])
		var out := smooth([g, Vector3(-66, 0.1, -13), Vector3(-67.5, 0.1, -9.6), Vector3(-74, 0.1, Layout.LANE_WEST)])
		out.append(Vector3(-Layout.ROAD_END - 5, 0.1, Layout.LANE_WEST))
		a = spawn("truck_h", [
			{"until": _raise.bind(deep)}, {"path": come, "speed": 6.0}, {"wait": 0.6},
			{"lift": 0.0, "spin": PI, "spin0": 0.0, "yaw": PI / 2}, {"call": up}, {"wait": 1.0},
			{"path": out, "speed": SPEED}, {"call": down}, {"until": _raise.bind(0.0)},
		])
	_lift_user = a


## Пустая платформа едет на нужную отметку и возвращается в исходный поворот.
func _raise(y: float) -> bool:
	var dt := world.frame_dt
	world.set_lift(move_toward(world.lift_y, y, dt * 9.0), move_toward(world.lift_spin, 0.0, dt * 1.2))
	return is_equal_approx(world.lift_y, y) and is_equal_approx(world.lift_spin, 0.0)
