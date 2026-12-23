class_name WorldView
extends Node3D
## Отражает состояние Simulation на сцене. Сама ничего в игре не меняет.

const BASE_ROOMS: Array[String] = ["barracks", "canteen", "medbay", "command", "warehouse", "hangar", "generator"]
const SKIN := -0.06 # обделка чуть утоплена, чтобы не мерцать на грани разреза
const LEVEL_A: Array[String] = ["barracks", "canteen", "medbay", "command"]
const LEVEL_B: Array[String] = ["warehouse", "hangar", "generator"]
const SPOTS := {
	"spoil": Vector3(62, 3, -22), "heat": Vector3(34, 34, -2), "entrance": Vector3(-48, 5, -19),
	"tracks": Vector3(-58, 1, -26), "jam": Vector3(-84, 1, -6), "traffic": Vector3(-66, 7, -20), "grid": Vector3(47, 2, -34), "clearing": Layout.CLEARING,
}

var sim: Simulation
var rig := CameraRig.new()
var diorama := Diorama.new()
var vehicles := Vehicles.new()
var walkers: Array = []
var movers: Array = []
var spinners: Array = []
var camo_door: Node3D
var garage_door: Node3D
var dust: CPUParticles3D
var lift_y := 0.0
var lift_spin := 0.0
var lift_target_door := 0.0
var frame_dt := 0.0
var selected := ""

var _under := Node3D.new() # всё, что видно только в разрезе
var _rooms := {}
var _sites := {}
var _digs := {}
var _links: Node3D
var _frame: MeshInstance3D
var _labels := {}
var _marks := {}
var _spots := {}
var _platform: MeshInstance3D
var _cage: MeshInstance3D
var _heap: Node3D
var _smoke: CPUParticles3D
var _snow: CPUParticles3D
var _drone: Node3D
var _drone_k := 0.0
var _plane: Node3D
var _gates: Array[Node3D] = []
var _block: Node3D
var _sun: DirectionalLight3D
var day := Daylight.new()
var rich := false # высокая графика: тени в залах
var quality := 1
var _areas: Array[Area3D] = []
var _place: ForestView # то, что есть только в этом биоме
var deep: DeepView # подземелье длинной игры вместо готовых залов
var _old := Node3D.new() # ствол и клеть обычной игры
var _time := 0.0
var _bike_t := 6.0
var _door := 0.0


func _ready() -> void:
	_environment()
	add_child(diorama)
	add_child(_under)
	_under.position.z = SKIN
	add_child(rig)
	rig.sun = _sun
	rig.env = (get_node("Env") as WorldEnvironment).environment
	day.sun = _sun
	day.env = rig.env
	add_child(day)
	for x in [-84, -56, 58, 78, 98]:
		day.add_lamp(self, Vector3(x, 5.6, Layout.ROAD_Z - 3.4))
	day.add_lamp(self, Vector3(-94, 6.0, -13))
	day.add_lamp(self, Vector3(68, 7.0, -30))
	vehicles.world = self
	add_child(vehicles)
	_permanent()


func _environment() -> void:
	var e := Environment.new()
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/studio_sky.gdshader")
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	e.sky.sky_material = sky_mat
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.74, 0.92)
	e.ambient_light_energy = 0.44
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.12
	e.tonemap_white = 2.2
	e.ssao_enabled = true
	e.ssao_radius = 3.0
	e.ssao_intensity = 2.4
	e.ssao_power = 1.5
	e.glow_enabled = true
	e.glow_intensity = 0.55
	e.glow_bloom = 0.02
	e.glow_hdr_threshold = 1.15
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_light_color = Color(0.40, 0.455, 0.51)
	e.fog_density = 1.0
	e.fog_depth_curve = 0.85
	e.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.name = "Env"
	we.environment = e
	add_child(we)

	# Солнце сзади-слева: грань разреза остаётся в тени, и залы светятся сами.
	_sun = DirectionalLight3D.new()
	_sun.light_color = Color(1.0, 0.90, 0.74)
	_sun.light_energy = 2.05
	_sun.shadow_enabled = true
	_sun.light_angular_distance = 1.2
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.directional_shadow_max_distance = 900.0
	_sun.shadow_bias = 0.06
	_sun.shadow_normal_bias = 1.4
	_sun.shadow_blur = 1.3
	_sun.shadow_opacity = 0.86
	add_child(_sun)
	_sun.look_at_from_position(Vector3(-60, 90, -42), Vector3.ZERO)


func _permanent() -> void:
	_under.add_child(_old)
	Interiors.shaft(_old)
	for y in [-27.0, -16.0, -6.0]:
		Interiors.lamp(_old, Vector3(-41, y, -4), Layout.LIGHTS["shaft"], 10.0, 1.5)
	_cage = Interiors.shaft_cage()
	_cage.position = Vector3(-41, -20, -4.6)
	_old.add_child(_cage)

	_platform = Interiors.platform()
	_platform.position = Vector3(-66, 0, -20)
	add_child(_platform)

	_heap = Structures.spoil_heap()
	_heap.position = Layout.PILE
	add_child(_heap)

	_smoke = Structures.particles(Color(0.86, 0.86, 0.86, 0.5), 90, 6.5, Vector3(0.45, 1, 0.05), 8.0)
	_smoke.position = Vector3(Layout.VENT_X, _vent_top() + 1.6, -1.3)
	_smoke.emitting = false
	add_child(_smoke)

	_snow = CPUParticles3D.new()
	_snow.amount = 3400
	_snow.lifetime = 9.0
	_snow.preprocess = 0.0
	_snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_snow.emission_box_extents = Vector3(230, 1, 170)
	_snow.direction = Vector3(0.3, -1, 0.1)
	_snow.initial_velocity_min = 6.0
	_snow.initial_velocity_max = 9.0
	_snow.gravity = Vector3.ZERO
	_snow.position.y = 66.0
	_snow.emitting = false
	_snow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var flake := QuadMesh.new()
	flake.size = Vector2(0.38, 0.38)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.95, 0.97, 1.0)
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	fm.billboard_keep_scale = true
	flake.material = fm
	_snow.mesh = flake
	add_child(_snow)

	_drone = Structures.drone()
	_drone.visible = false
	add_child(_drone)
	_plane = Structures.cargo_plane()
	_plane.visible = false
	add_child(_plane)

	_block = Node3D.new()
	add_child(_block)
	var k := Kit.new()
	for s in [-1, 1]:
		for i in 4:
			k.box("concrete" if i % 2 else "red", Vector3(s * 50.8, 0.5, -9.0 + i * 2.0), Vector3(0.7, 1.0, 1.9))
	k.put(_block)

	for id in SPOTS:
		_spots[id] = _spot(SPOTS[id])


func _vent_top() -> float:
	return minf(Layout.height(Layout.VENT_X, -1.0), Layout.height(Layout.VENT_X, 0.0)) + 1.2


func _spot(pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.visible = false
	add_child(root)
	var t := TorusMesh.new()
	t.inner_radius = 0.88
	t.outer_radius = 1.0
	t.rings = 40
	t.ring_segments = 4
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.no_depth_test = true
	m.albedo_color = Color(1.0, 0.35, 0.2)
	t.material = m
	for i in 2:
		var mi := MeshInstance3D.new()
		mi.mesh = t
		mi.name = "Ring%d" % i
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	var l := Diorama.text_label("", 3.4, Color(1.0, 0.78, 0.66))
	l.name = "Text"
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.outline_size = 14
	l.outline_modulate = Color(0.02, 0.05, 0.06, 0.9)
	l.position = Vector3(0, 0, -11.5)
	root.add_child(l)
	return root


## Области для выбора объектов мышью.
func _area(id: String) -> void:
	var box := bounds(id)
	var a := Area3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = box.size
	c.shape = s
	a.add_child(c)
	a.position = box.get_center()
	a.set_meta("item", id)
	add_child(a)
	_areas.append(a)


static func bounds(id: String) -> AABB:
	if Layout.ROOMS.has(id):
		var r: Rect2 = Layout.ROOMS[id]
		return AABB(Vector3(r.position.x, r.position.y, -Layout.ROOM_DEPTH), Vector3(r.size.x, r.size.y, Layout.ROOM_DEPTH))
	var c: Vector3 = Layout.SITES[id][0]
	var z: Vector3 = Layout.SITES[id][1]
	return AABB(c - z / 2, z)


func pick(screen: Vector2) -> String:
	var r := rig.ray(screen)
	var q := PhysicsRayQueryParameters3D.create(r[0], r[1])
	q.collide_with_areas = true
	q.collide_with_bodies = false
	var skip: Array[RID] = []
	for i in 6:
		q.exclude = skip
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			return ""
		var id: String = hit["collider"].get_meta("item", "")
		var deep := Layout.ROOMS.has(id) or id == "tunnel"
		if not deep or rig.mode == "cut":
			return id
		skip.append(hit["rid"])
	return ""


# --- Привязка к симуляции ---

func bind(s: Simulation) -> void:
	sim = s
	s.build_started.connect(_on_started)
	s.build_finished.connect(_on_finished)
	s.truck_moved.connect(_on_truck)
	s.accident.connect(vehicles.ambulance)
	s.intel_changed.connect(_on_intel)
	if Layout.use(s.level):
		remove_child(diorama)
		diorama.queue_free()
		diorama = Diorama.new()
		add_child(diorama)
		_smoke.position.y = _vent_top() + 1.6
		set_quality(quality)
	day.haze = Layout.biome["haze"]
	day.haze_k = Layout.biome["haze_k"]
	for a in _areas:
		a.queue_free()
	_areas.clear()
	for id: String in s.level["items"]:
		_area(id)
	if _place:
		_place.queue_free()
		_place = null
	if s.rules is ForestRules:
		_place = ForestView.new()
		add_child(_place)
		_place.setup(self, s)
	if deep:
		deep.queue_free()
		deep = null
	var is_deep := s.rules is DeepRules
	_old.visible = not is_deep
	diorama.ruler.visible = not is_deep
	diorama.face_mat.set_shader_parameter("deep", is_deep)
	diorama.face_mat.set_shader_parameter("dark", Vector2(-42, -120))
	rig.set_deep(is_deep)
	if is_deep:
		deep = DeepView.new()
		_under.add_child(deep)
		deep.setup(self, s)
		deep.attach()
		s.rules.changed.connect(func(what: String) -> void:
			if what == "rooms":
				_vent_pipe())
	vehicles.clear()
	set_lift(0.0, 0.0)
	lift_target_door = 0.0
	sync()
	day.snap(_hour())
	# Поток не должен начинаться с пустой дороги.
	for i in 420:
		vehicles.step(0.1, 0.0)


## Полная пересборка сцены по состоянию: новая игра и загрузка.
func sync() -> void:
	for d in [_rooms, _sites, _digs]:
		for id in d:
			d[id].queue_free()
		d.clear()
	walkers.clear()
	movers.clear()
	spinners.clear()
	vehicles.use_tunnel = sim.level_of("tunnel") > 0
	vehicles.rebuild_paths()
	_block.visible = not vehicles.use_tunnel
	diorama.set_bypass(not vehicles.use_tunnel)
	# Объекта может не быть на уровне: следы прошлой партии убираем сами.
	_platform.visible = false
	_make_gates(false)
	diorama.terrain_mat.set_shader_parameter("lift_hole", Vector4.ZERO)
	for id: String in sim.level["items"]:
		_rebuild(id)
	if deep:
		_vent_pipe()
		deep.relabel()
	for b in sim.builds:
		_on_started(b["id"])
	_refresh_cut()
	_refresh_marks()


## Труба вентиляции на вершину: в «Глубине» она кончается над залами.
func _vent_pipe() -> void:
	if sim.level_of("generator") > 0 and _sites.has("vent"):
		return
	var v: Node3D = null
	if sim.level_of("generator") > 0:
		v = Node3D.new()
		v.position.z = SKIN
		Interiors.vent(v, _vent_top(), DeepMap.TOP + DeepMap.H if deep else Layout.VENT.position.y)
		var k := Kit.new()
		k.cyl("concrete", Vector3(Layout.VENT_X, _vent_top(), -1.3), 1.5, 2.0, "y", 18)
		k.cyl("dark", Vector3(Layout.VENT_X, _vent_top() + 1.02, -1.3), 1.1, 0.06, "y", 18)
		k.put(v)
	_set_node(_sites, "vent", v, self)
	if deep:
		_refresh_cut()


func _rebuild(id: String) -> void:
	var lvl := sim.level_of(id)
	if Layout.ROOMS.has(id):
		_set_node(_rooms, id, Interiors.build(id, lvl, self, _open_right(id)) if lvl > 0 else null, _under)
		if id == "generator":
			_vent_pipe()
		return
	match id:
		"tunnel":
			var t: Node3D = null
			if lvl > 0:
				t = Node3D.new()
				Interiors.tunnel(t, lvl)
				t.position.z = SKIN
			_set_node(_sites, id, t, self)
		"garage":
			var g: Node3D = null
			if lvl > 0:
				g = Structures.build(id, lvl, self)
				var shaft_root := Node3D.new()
				shaft_root.position = -g.position + Vector3(0, 0, SKIN)
				Interiors.lift_shaft(shaft_root, deep == null)
				g.add_child(shaft_root)
			_set_node(_sites, id, g, self)
			_platform.visible = lvl > 0
			diorama.terrain_mat.set_shader_parameter("lift_hole", Vector4(-66, -20, 5.95 if lvl > 0 else 0.0, 0))
		"camo":
			_set_node(_sites, id, Structures.build(id, lvl, self), self)
		_:
			_set_node(_sites, id, Structures.build(id, lvl, self) if lvl > 0 else null, self)
	if id == "runway":
		_make_gates(lvl > 0)
	if lvl == 0:
		if id == "crusher":
			dust = null


func _set_node(store: Dictionary, id: String, node: Node3D, parent: Node) -> void:
	if store.has(id):
		store[id].queue_free()
		store.erase(id)
	if node:
		parent.add_child(node)
		store[id] = node


## Справа есть готовый зал — в стене проём, иначе гермодверь.
func _open_right(id: String) -> bool:
	var line := LEVEL_A if id in LEVEL_A else LEVEL_B
	for i in range(line.find(id) + 1, line.size()):
		if sim.level_of(line[i]) > 0:
			return true
	return false


func _on_started(id: String) -> void:
	var b := sim.build_of(id)
	if b.is_empty():
		return
	var root := Node3D.new()
	if _is_dig(id):
		_timber(id, root)
		var cave := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.flip_faces = true
		bm.material = Pal.mat("rock")
		cave.mesh = bm
		cave.name = "Cave"
		root.add_child(cave)
		var d := Interiors.digger()
		d.name = "Digger"
		root.add_child(d)
		Interiors.lamp(root, Vector3.ZERO, Color(1.0, 0.70, 0.40), 16.0, 5.5).name = "Lamp"
	if not Layout.ROOMS.has(id) and id != "tunnel" and id != "runway":
		var box := bounds(id)
		var s := Structures.scaffold(box.size)
		s.position = Vector3(box.get_center().x, 0, box.get_center().z)
		s.name = "Scaffold"
		root.add_child(s)
	_set_node(_digs, id, root, self)
	_refresh_marks()


## Крепь по всей длине выработки: рамы открываются по мере проходки.
func _timber(id: String, root: Node3D) -> void:
	var full := _dig_rect(id, 1.0)
	var deep := id == "garage"
	var frames := Node3D.new()
	frames.name = "Frames"
	root.add_child(frames)
	var span := full.size.y if deep else full.size.x
	for i in int(span / 4.0):
		var at := 2.0 + i * 4.0
		var k := Kit.new()
		if deep:
			var y := full.end.y - at
			for z in [-0.8, -26.0]:
				k.box("wood", Vector3(full.get_center().x, y, z), Vector3(full.size.x - 0.4, 0.4, 0.4))
			for x in [full.position.x + 0.3, full.end.x - 0.3]:
				k.box("wood", Vector3(x, y, -13.4), Vector3(0.4, 0.4, 25.2))
			k.box("g_amber", Vector3(full.position.x + 1.0, y + 0.5, -25.6), Vector3(0.6, 0.25, 0.25))
		else:
			var x := full.position.x + at
			var top := full.position.y + full.size.y - 0.35
			for z in [-0.9, -11.8]:
				k.box("wood", Vector3(x, full.position.y + full.size.y * 0.5, z), Vector3(0.42, full.size.y - 0.3, 0.42))
			k.box("wood", Vector3(x, top, -6.3), Vector3(0.45, 0.45, 11.4))
			k.box("wood", Vector3(x + 2.0, top + 0.15, -9.0), Vector3(3.6, 0.12, 0.5))
			k.box("wood", Vector3(x + 2.0, top + 0.15, -4.0), Vector3(3.6, 0.12, 0.5))
			k.ball("g_warm", Vector3(x, top - 0.55, -10.8), Vector3(0.5, 0.5, 0.5))
			k.beam("dark", Vector3(x, top - 0.3, -10.8), Vector3(x + 4.0, top - 0.3, -10.8), 0.06)
			for zz in [-2.6, -3.9]:
				k.box("steel", Vector3(x, full.position.y + 0.12, zz), Vector3(4.0, 0.12, 0.12))
			k.box("wood", Vector3(x, full.position.y + 0.05, -3.25), Vector3(0.4, 0.08, 2.2))
		var f := k.put(frames, Vector3.ZERO, false)
		f.visible = false
		f.set_meta("at", at)
	if deep:
		return
	var c := Kit.new()
	c.box("steel", Vector3(0, 0.95, 0), Vector3(2.0, 0.9, 1.3))
	c.ball("gravel", Vector3(0, 1.4, 0), Vector3(1.8, 0.9, 1.2))
	for x in [-0.6, 0.6]:
		for z in [-0.65, 0.65]:
			c.cyl("dark", Vector3(x, 0.35, z), 0.28, 0.12, "z", 8)
	c.put(root).name = "Cart"
	var puff := Structures.particles(Color(0.50, 0.47, 0.43, 0.35), 18, 1.6, Vector3(-1, 0.6, 0), 2.2)
	puff.name = "Dust"
	root.add_child(puff)


func _is_dig(id: String) -> bool:
	return sim.level_of(id) == 0 and (Layout.ROOMS.has(id) or id == "tunnel" or id == "garage")


func _on_finished(id: String) -> void:
	_set_node(_digs, id, null, self)
	_rebuild(id)
	if Layout.ROOMS.has(id) and sim.level_of(id) == 1:
		for other in (LEVEL_A if id in LEVEL_A else LEVEL_B):
			if other != id and sim.level_of(other) > 0:
				_rebuild(other)
	if id == "tunnel":
		vehicles.use_tunnel = true
		vehicles.rebuild_paths()
		_block.visible = false
		diorama.set_bypass(false)
	_refresh_cut()
	_refresh_marks()
	_flash(id)


func _on_truck(kind: String) -> void:
	match kind:
		"in": vehicles.hidden_truck(true)
		"out": vehicles.hidden_truck(false)
		"dummy": vehicles.dummies()


func _on_intel() -> void:
	if sim.intel.is_active("inspection"):
		var s := sim
		vehicles.patrol(2, func() -> bool: return not s.intel.is_active("inspection"))


# --- Разрез ---

## Текущий контур проходки: залы растут от ствола, шахта — сверху вниз, тоннель — с запада.
func _dig_rect(id: String, p: float) -> Rect2:
	var q := clampf(p / 0.85, 0.03, 1.0)
	if id == "tunnel":
		return Rect2(-46.5, 0, 93.0 * q, Layout.TUNNEL_H)
	if id == "garage":
		var r := Layout.LIFT
		return Rect2(r.position.x, r.end.y - r.size.y * q, r.size.x, r.size.y * q)
	var r: Rect2 = Layout.ROOMS[id]
	return Rect2(r.position, Vector2(r.size.x * q, r.size.y))


func _refresh_cut() -> void:
	var holes: Array = [] if deep else [[Layout.SHAFT, Layout.LIGHTS["shaft"] * 0.8, 2.0]]
	var plans: Array = []
	for id in BASE_ROOMS:
		if not deep and sim.level_of(id) > 0:
			holes.append([Layout.ROOMS[id], Layout.LIGHTS[id], 2.0])
	if sim.level_of("garage") > 0:
		holes.append([Layout.LIFT, Layout.LIGHTS["garage"] * 0.8, 2.0])
		if not deep:
			holes.append([Layout.LIFT_CORRIDOR, Layout.LIGHTS["garage"] * 0.8, 2.0])
	if sim.level_of("generator") > 0:
		var pipe := Layout.VENT
		if deep:
			pipe = Rect2(pipe.position.x, DeepMap.TOP + DeepMap.H, pipe.size.x, pipe.end.y - DeepMap.TOP - DeepMap.H)
		holes.append([pipe, Color.BLACK, 2.0])
	var tun := Vector4.ZERO
	if sim.level_of("tunnel") > 0:
		holes.append([Rect2(-70, 0.0, 140, Layout.TUNNEL_H), Layout.LIGHTS["tunnel"], 2.0])
		tun = Vector4(-70, 70, Layout.TUNNEL_H + 0.3, 1)
	for r in _link_rects():
		holes.append([r, Color(1.0, 0.75, 0.45) * 0.5, 2.0])
	for id in _digs:
		if _is_dig(id):
			var b := sim.build_of(id)
			var r := _dig_rect(id, b["t"] / b["dur"] if not b.is_empty() else 1.0)
			holes.append([r, Color(1.0, 0.55, 0.2), 1.0])
			if id == "tunnel":
				tun = Vector4(-70, r.end.x, Layout.TUNNEL_H, 1)
	RenderingServer.global_shader_parameter_set("tunnel_hole", tun)
	for id: String in sim.level["items"]:
		var rect := Rect2()
		if Layout.ROOMS.has(id):
			rect = Layout.ROOMS[id]
		elif id == "garage":
			rect = Layout.LIFT
		elif id == "tunnel":
			rect = Rect2(-Layout.TUNNEL_X, 0, Layout.TUNNEL_X * 2, Layout.TUNNEL_H)
		else:
			continue
		if id == selected:
			plans.append([rect, 2.0])
		elif sim.level_of(id) == 0:
			plans.append([rect, 1.0])
	diorama.set_holes(holes, plans)


## Ходы между готовыми залами каждого горизонта.
func _link_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if deep:
		return out
	for line in [LEVEL_A, LEVEL_B]:
		var x := Layout.SHAFT.end.x
		for id in line:
			if sim.level_of(id) == 0 and not sim.is_building(id):
				continue
			var r: Rect2 = Layout.ROOMS[id]
			out.append(Rect2(x, r.position.y, r.position.x - x, 3.6))
			x = r.end.x
	return out


func _refresh_marks() -> void:
	if _links:
		_links.queue_free()
	_links = Node3D.new()
	_under.add_child(_links)
	for r in _link_rects():
		Interiors.link(_links, r)

	var pads: Array = []
	for id in Structures.PADS:
		if sim.level_of(id) > 0 or sim.is_building(id):
			pads.append(Structures.PADS[id])
	pads.append([Rect2(55, -29, 14, 14), Color(0.33, 0.31, 0.28)])
	diorama.set_pads(pads)

	for id in _labels:
		_labels[id].queue_free()
	_labels.clear()
	for id in _marks:
		_marks[id].queue_free()
	_marks.clear()
	for id: String in sim.level["items"]:
		if Layout.ROOMS.has(id):
			var r: Rect2 = Layout.ROOMS[id]
			var l := Diorama.text_label("", 1.05, Color.WHITE)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			l.position = Vector3(r.position.x + 0.1, r.end.y + 1.35, 0.2)
			add_child(l)
			_labels[id] = l
		elif sim.level_of(id) == 0 and id != "tunnel" and id != "camo":
			_marks[id] = _ground_mark(id)
	_update_labels()


func _update_labels() -> void:
	for id in _labels:
		var l: Label3D = _labels[id]
		var b := sim.build_of(id)
		var lvl := sim.level_of(id)
		var text := Loc.up(Loc.t(Catalog.item(id)["name"]))
		if not b.is_empty():
			text += "  " + Loc.percent(floorf(100.0 * b["t"] / b["dur"]))
			l.modulate = Color(1.0, 0.72, 0.35)
		elif lvl > 0:
			l.modulate = Color(0.86, 0.89, 0.92)
		else:
			l.modulate = Color(0.42, 0.56, 0.64)
		l.text = text
		if l.text != l.get_meta("fit", ""):
			l.set_meta("fit", text)
			Loc.fit(l, text, 1.05, (Layout.ROOMS[id] as Rect2).size.x)


## Разметка пустой площадки: уголки и подпись на земле.
func _ground_mark(id: String) -> Node3D:
	var root := Node3D.new()
	var box := bounds(id)
	var k := Kit.new()
	var hx := box.size.x / 2
	var hz := box.size.z / 2
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			k.box("line", Vector3(sx * (hx - 1.0), 0, sz * hz), Vector3(2.0, 0.04, 0.18))
			k.box("line", Vector3(sx * hx, 0, sz * (hz - 1.0)), Vector3(0.18, 0.04, 2.0))
	k.put(root, Vector3.ZERO, false)
	root.position = Vector3(box.get_center().x, 0.16, box.get_center().z)
	if id != "runway":
		var title := Loc.up(Loc.t(Catalog.item(id)["name"]))
		var l := Diorama.text_label(title, 1.25, Color(0.92, 0.93, 0.88, 0.8))
		var words := Array(title.split(" "))
		words.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
		Loc.fit(l, words[0], 1.25, box.size.x - 2.2)
		l.width = (box.size.x - 2.0) / l.pixel_size
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.rotation_degrees.x = -90
		l.position.y = 0.05
		root.add_child(l)
	add_child(root)
	return root


func select(id: String) -> void:
	selected = id
	if _frame:
		_frame.queue_free()
		_frame = null
	if id != "" and not Layout.ROOMS.has(id):
		var box := bounds(id)
		var k := Kit.new()
		var c := box.get_center()
		var h := box.size / 2
		for sx in [-1, 1]:
			for sz in [-1, 1]:
				k.box("g_amber", Vector3(c.x + sx * (h.x - 1.2), 0.2, c.z + sz * h.z), Vector3(2.4, 0.16, 0.16))
				k.box("g_amber", Vector3(c.x + sx * h.x, 0.2, c.z + sz * (h.z - 1.2)), Vector3(0.16, 0.16, 2.4))
				k.box("g_amber", Vector3(c.x + sx * h.x, 1.0, c.z + sz * h.z), Vector3(0.16, 1.6, 0.16))
		_frame = k.put(self, Vector3.ZERO, false)
	_refresh_cut()


func focus(id: String) -> void:
	var box := bounds(id)
	if (Layout.ROOMS.has(id) or id == "tunnel") and rig.mode != "cut":
		rig.set_mode("cut")
	rig.focus(box.get_center())


func _flash(id: String) -> void:
	var box := bounds(id)
	var l := Interiors.lamp(self, box.get_center() + Vector3(0, 0, 4), Color(1, 0.95, 0.8), maxf(box.size.x, 20.0), 6.0)
	var t := create_tween()
	t.tween_property(l, "light_energy", 0.0, 1.0)
	t.tween_callback(l.queue_free)


func set_lift(y: float, spin: float) -> void:
	lift_y = y
	lift_spin = spin
	_platform.position.y = y
	_platform.rotation.y = spin


# --- Кадр ---

func step(dt: float, real_dt: float) -> void:
	_time += dt
	frame_dt = 0.0
	# Очередь у поста во время проверки только видна, уликой она не считается.
	var jam: float = clampf((sim.traffic.load_factor + (0.25 if sim.intel.is_active("inspection") else 0.0) - 0.7) / 0.7, 0.0, 1.0)
	vehicles.closed = sim.runway_time > 0.0
	# Дробим шаг, чтобы на 4x машины не проскакивали друг друга.
	var parts := maxi(1, ceili(dt / 0.05))
	for i in parts:
		frame_dt = dt / parts
		vehicles.step(dt / parts, jam)
	_animate(dt)
	_doors(dt)
	_update_digs()
	_weather(dt)
	day.step(_hour(), real_dt)
	_intel(dt)
	if _place:
		_place.step(sim, dt)
	if deep:
		deep.step(dt)
	_land()
	_under.visible = rig.clip < 70.0
	for id in _labels:
		_labels[id].visible = rig.clip < 1.0
	for id in _marks:
		_marks[id].visible = rig.mode != "scan"
	if _frame:
		_frame.visible = fmod(Time.get_ticks_msec() / 1000.0, 1.0) < 0.8
	if real_dt > 0.0:
		_update_labels()
		if deep:
			deep.refresh_names()


## Качество: 0 — слабая машина, 2 — всё включено.
func set_quality(i: int) -> void:
	quality = i
	rich = i == 2
	for l: OmniLight3D in get_tree().get_nodes_in_group("hall_lamp"):
		l.shadow_enabled = rich
	diorama.far.thin([0.35, 0.8, 1.0][i])
	var flakes: int = [1200, 3400, 4600][i]
	if _snow.amount != flakes:
		_snow.amount = flakes


func _hour() -> float:
	return fmod(sim.time, Catalog.DAY) / Catalog.DAY * 24.0


func _animate(dt: float) -> void:
	for list in [walkers, movers, spinners]:
		for i in range(list.size() - 1, -1, -1):
			if not is_instance_valid(list[i]["node"]) or list[i]["node"].is_queued_for_deletion():
				list.remove_at(i)
	for w in walkers:
		w["t"] += dt
		var a: Vector3 = w["a"]
		var b: Vector3 = w["b"]
		var leg: float = a.distance_to(b) / w["speed"]
		var u := pingpong(float(w["t"]) / leg, 1.0)
		var man: Node3D = w["node"]
		man.position = a.lerp(b, smoothstep(0.0, 1.0, u)) + Vector3.UP * absf(sin(w["t"] * 7.0)) * 0.05
		if man.get_child_count() == 2:
			var back := int(float(w["t"]) / leg) % 2 == 1
			man.rotation.y = lerp_angle(man.rotation.y, atan2(-(b.z - a.z), b.x - a.x) + (PI if back else 0.0), minf(1.0, dt * 8.0))
			var swing := sin(w["t"] * 7.0) * 0.55 * minf(1.0, (1.0 - absf(u * 2.0 - 1.0)) * 6.0)
			(man.get_child(0) as Node3D).rotation.z = swing
			(man.get_child(1) as Node3D).rotation.z = -swing
	for m in movers:
		m["t"] += dt * m["speed"]
		var u := smoothstep(0.0, 1.0, pingpong(float(m["t"]), 1.0))
		var v := lerpf(m["from"], m["to"], u)
		if m.has("spin"):
			m["node"].rotation.y = v
		else:
			m["node"].position = Vector3(v, m["node"].position.y, m["node"].position.z)
			if m.has("turn"):
				m["node"].rotation.y = lerp_angle(m["node"].rotation.y, 0.0 if int(m["t"]) % 2 == 0 else PI, minf(1.0, dt * 6.0))
	for s in spinners:
		s["node"].rotate(s["axis"], s["speed"] * dt)
	_cage.position.y = lerpf(-31.9, -13.9, smoothstep(0.15, 0.85, pingpong(_time * 0.09, 1.0)))
	for p in [_smoke, _snow, dust]:
		if p and is_instance_valid(p):
			p.speed_scale = clampf(dt / maxf(get_process_delta_time(), 0.001), 0.0, 4.0)
	if dust and is_instance_valid(dust):
		dust.emitting = sim.economy.pile > 1.0


func _doors(dt: float) -> void:
	_door = move_toward(_door, lift_target_door, dt * 0.8)
	if garage_door and is_instance_valid(garage_door):
		garage_door.position.y = _door * 4.7
		garage_door.scale.y = 1.0 - _door * 0.85
	if camo_door and is_instance_valid(camo_door):
		var near := false
		for a in vehicles.agents:
			var p: Vector3 = a["node"].position
			if a["node"].visible and p.x > -60.0 and p.x < -40.0 and absf(p.z + 19.0) < 5.0 and p.y > -1.0:
				near = true
		camo_door.position.z = move_toward(camo_door.position.z, 5.2 if near else 0.0, dt * 6.0)


func _update_digs() -> void:
	if _digs.is_empty():
		return
	var cut := false
	for id in _digs:
		var b := sim.build_of(id)
		if b.is_empty():
			continue
		var p: float = b["t"] / b["dur"]
		var root: Node3D = _digs[id]
		var jib := root.get_node_or_null("Scaffold/Jib")
		if jib:
			jib.rotation.y = sin(_time * 0.35) * 1.2
		if not root.has_node("Cave"):
			continue
		cut = true
		var r := _dig_rect(id, p)
		var depth := 28.0 if id == "garage" else 12.6
		var cave: MeshInstance3D = root.get_node("Cave")
		cave.scale = Vector3(r.size.x, r.size.y, depth)
		cave.position = Vector3(r.get_center().x, r.get_center().y, -depth / 2 - 0.02)
		cave.visible = rig.clip < 70.0
		var d: MeshInstance3D = root.get_node("Digger")
		var shake := sin(_time * 31.0) * 0.05
		if id == "garage":
			d.position = Vector3(r.get_center().x + sin(_time * 0.5) * 2.5, r.position.y + 0.05, -5.0)
		else:
			d.position = Vector3(r.end.x - 3.0 + shake, r.position.y, -6.0 + sin(_time * 0.6) * 1.6)
		d.visible = r.size.x > 6.0 and cave.visible
		var length := r.size.y if id == "garage" else r.size.x
		for f: Node3D in root.get_node("Frames").get_children():
			f.visible = cave.visible and float(f.get_meta("at")) < length - 1.0
		var cart: Node3D = root.get_node_or_null("Cart")
		if cart:
			cart.position = Vector3(lerpf(r.position.x + 1.6, maxf(r.end.x - 7.0, r.position.x + 1.6), smoothstep(0.1, 0.9, pingpong(_time * 0.16, 1.0))), r.position.y, -3.25)
			cart.visible = cave.visible and r.size.x > 9.0
			var puff: CPUParticles3D = root.get_node("Dust")
			puff.position = Vector3(r.end.x - 0.8, r.position.y + 2.2, -6.0)
			puff.visible = cave.visible
			puff.emitting = not sim.quiet
		(root.get_node("Lamp") as OmniLight3D).position = Vector3(maxf(r.end.x - 4.0, r.position.x + 1.0) if id != "garage" else r.get_center().x, r.position.y + 5.0, -3.0)
	if cut:
		_refresh_cut()


func _weather(dt: float) -> void:
	RenderingServer.global_shader_parameter_set("snow_amount", sim.snow)
	_snow.emitting = sim.snowing > 0.0 and rig.mode != "scan"
	var scale_v := pow(maxf(sim.economy.pile, 0.0) / 70.0, 1.0 / 3.0)
	_heap.scale = Vector3.ONE * clampf(scale_v, 0.05, 1.75)
	_heap.get_node("Tarp").visible = sim.intel.tarp > 0.0
	_heap.get_node("Heap").visible = sim.intel.tarp <= 0.0
	var hot: float = sim.intel.evidence["heat"]
	_smoke.emitting = sim.level_of("generator") > 0 and hot > 0.03
	_smoke.color = Color(1, 1, 1, clampf(0.25 + hot, 0.0, 1.0))
	_smoke.scale_amount_max = 0.9 + hot * 2.0
	if sim.level_of("logistics") > 0:
		_bike_t -= dt
		if _bike_t <= 0.0 and not vehicles.closed:
			_bike_t = 14.0
			vehicles.cyclists()


func _intel(dt: float) -> void:
	var ev := sim.intel.event
	var sweep := -999.0
	if sim.intel.is_active("satellite"):
		var u := 1.0 - float(ev["t"]) / float(ev["dur"])
		sweep = lerpf(-118.0, 130.0, fmod(u * 2.0, 1.0))
	RenderingServer.global_shader_parameter_set("sweep_x", sweep)

	var flying: bool = not ev.is_empty() and ev["type"] == "drone" and (ev["phase"] == "active" or ev["t"] < 4.0)
	_drone_k = move_toward(_drone_k, 1.0 if flying else 0.0, dt * 0.35)
	_drone.visible = _drone_k > 0.01
	if _drone.visible:
		var x := 52.0 * sin(_time * 0.33)
		var z := -14.0 + 15.0 * sin(_time * 0.47 + 1.0)
		var aim := Vector3(x, maxf(Layout.height(x, z), 6.0) + 19.0, z)
		var pos := Vector3(160, 85, -70).lerp(aim, smoothstep(0.0, 1.0, _drone_k))
		_drone.rotation.z = clampf((_drone.position.x - pos.x) * 0.4, -0.25, 0.25)
		_drone.position = pos

	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 260.0)
	var taken: Array[Rect2] = []
	for id in _spots:
		var v: float = sim.intel.evidence.get(id, 0.0)
		var s: Node3D = _spots[id]
		s.visible = rig.mode == "scan" and v > 0.04
		if s.visible:
			var size := 4.0 + v * 7.0
			s.get_node("Ring0").scale = Vector3(size, 1, size)
			s.get_node("Ring1").scale = Vector3.ONE * size * lerpf(0.35, 0.95, pulse)
			(s.get_node("Text") as Label3D).text = "%s %s" % [Loc.t(Intel.INFO[id]["name"]), Loc.percent(v * 100)]
			# Подпись ищет место выше круга, пока не перестанет задевать соседние.
			var label: Label3D = s.get_node("Text")
			var box := label.get_aabb().size
			var z := -size - 2.5
			var r := Rect2(s.position.x - box.x * 0.5, s.position.z + z - 2.2, box.x, 4.4)
			for n in 6:
				var hit := taken.filter(func(q: Rect2) -> bool: return q.intersects(r))
				if hit.is_empty():
					break
				var up: float = r.end.y - (hit[0] as Rect2).position.y + 0.3
				r.position.y -= up
				z -= up
			taken.append(r)
			label.position.z = z


func _make_gates(on: bool) -> void:
	for g in _gates:
		g.queue_free()
	_gates.clear()
	if not on:
		return
	for x in [51.5, Vehicles.GATE_EAST]:
		var post := Node3D.new()
		post.position = Vector3(x, 1.1, -0.9)
		add_child(post)
		var k := Kit.new()
		for i in 5:
			k.box("red" if i % 2 == 0 else "white", Vector3(0, 0, -1.0 - i * 2.0), Vector3(0.22, 0.3, 2.0))
		var arm := k.put(post)
		arm.name = "Arm"
		var b := Kit.new()
		b.box("yellow", Vector3(0, -0.5, 0.2), Vector3(0.7, 1.4, 0.7))
		b.put(post)
		_gates.append(post)


## Посадка целиком выводится из таймера симуляции, поэтому переживает загрузку.
func _land() -> void:
	var t := Simulation.RUNWAY_TIME - sim.runway_time
	_plane.visible = sim.runway_time > 0.0
	for g in _gates:
		var arm: Node3D = g.get_node("Arm")
		arm.rotation.x = lerpf(arm.rotation.x, 0.0 if _plane.visible else 1.35, 0.1)
	if not _plane.visible:
		return
	var pos := Vector3.ZERO
	var yaw := PI
	var tilt := 0.0
	if t < 8.0:
		var u := t / 8.0
		pos = Vector3(lerpf(330.0, 104.0, u), 62.0 * pow(1.0 - u, 1.6), 0)
		tilt = 0.06
	elif t < 12.0:
		var u := (t - 8.0) / 4.0
		pos = Vector3(lerpf(104.0, 64.0, 1.0 - pow(1.0 - u, 2.0)), 0, 0)
	elif t < 16.0:
		pos = Vector3(64, 0, 0)
	elif t < 18.5:
		pos = Vector3(64, 0, 0)
		yaw = PI - PI * smoothstep(0.0, 1.0, (t - 16.0) / 2.5)
	else:
		var u := (t - 18.5) / 5.5
		pos = Vector3(64.0 + 250.0 * u * u, 70.0 * pow(maxf(0.0, u - 0.35) / 0.65, 1.7), 0)
		yaw = 0.0
		tilt = 0.18 * smoothstep(0.3, 0.6, u)
	_plane.position = pos + Vector3(0, 0.1, Layout.ROAD_Z)
	_plane.rotation = Vector3(0, yaw, tilt)
	for s in ["Prop-1", "Prop1"]:
		_plane.get_node(s).rotation.x = t * 40.0
