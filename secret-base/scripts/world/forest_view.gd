class_name ForestView
extends Node3D
## Лес на сцене: полог по показаниям, пни или голые стволы, тропы и лесник, пожар.

## Тропы в том же порядке, что ForestRules.TRAILS: отвал, вход, делянка.
const PATHS := [
	[Vector2(111, -61), Vector2(83, -59), Vector2(80.5, -46), Vector2(80.5, -31), Vector2(74, -25)],
	[Vector2(-111, -32), Vector2(-92, -32), Vector2(-76, -32), Vector2(-61, -33), Vector2(-57.5, -23)],
	[Vector2(111, -61), Vector2(86, -60), Vector2(66, -58), Vector2(40, -61), Vector2(8, -62)],
]
const FIRE_TIME := 14.0

var view: WorldView
var rules: ForestRules
var _trails: Array[Node3D] = []
var _paths: Array[PackedVector3Array] = []
var _man := Node3D.new()
var _legs: Array[Node3D] = []
var _flames: CPUParticles3D
var _smoke: CPUParticles3D
var _fires := 0
var _fire_t := 0.0
var _t := 0.0
var _shown := -1.0
var _fall := false


func setup(v: WorldView, sim: Simulation) -> void:
	view = v
	rules = sim.rules
	_fires = rules.fires
	_fall = sim.level["params"].has("fall")
	var trail: bool = sim.level["params"].get("trail", false)
	for p: Array in PATHS:
		var c := Curve3D.new()
		for i in p.size():
			var tan: Vector2 = (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]) / 6.0
			c.add_point(Vector3(p[i].x, 0, p[i].y), Vector3(-tan.x, 0, -tan.y), Vector3(tan.x, 0, tan.y))
		c.bake_interval = 1.6
		var pts := c.get_baked_points()
		for i in pts.size():
			pts[i].y = Layout.height(pts[i].x, pts[i].z) + 0.08
		_paths.append(pts)
		var root := Node3D.new()
		add_child(root)
		_trails.append(root)
		var k := Kit.new()
		for i in pts.size() - 1:
			var d := pts[i + 1] - pts[i]
			k.box("dirt", (pts[i] + pts[i + 1]) * 0.5, Vector3(d.length() + 0.3, 0.12, 1.5), Vector3(0, -rad_to_deg(atan2(d.z, d.x)), rad_to_deg(asin(d.y / maxf(d.length(), 0.01)))))
			if i % 7 == 3:
				var side := Vector3(-d.z, 0, d.x).normalized() * 1.3
				k.box("wood", pts[i] + side + Vector3.UP * 0.7, Vector3(0.18, 1.5, 0.18))
				k.box("g_green", pts[i] + side + Vector3.UP * 1.5, Vector3(0.3, 0.3, 0.3))
		k.put(root, Vector3.ZERO, false)
		root.set_meta("on", trail)
	_ranger()
	_flames = Structures.particles(Color(0.95, 0.20, 0.02, 1.0), 170, 1.3, Vector3(0.1, 1, 0), 3.6)
	_flames.initial_velocity_min = 3.0
	_flames.initial_velocity_max = 7.0
	var lick := Curve.new() # язык пламени кверху сужается
	lick.add_point(Vector2(0, 1.0))
	lick.add_point(Vector2(1, 0.15))
	_flames.scale_amount_curve = lick
	_flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_flames.emission_box_extents = Vector3(16, 0.5, 6)
	_smoke = Structures.particles(Color(0.13, 0.12, 0.12, 0.7), 80, 7.0, Vector3(0.4, 1, 0), 11.0)
	_smoke.initial_velocity_min = 3.0
	_smoke.initial_velocity_max = 5.0
	_smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_smoke.emission_box_extents = Vector3(16, 0.5, 6)
	for f in [_flames, _smoke]:
		f.position = Layout.CLEARING
		f.emitting = false
		add_child(f)


## Лесник с собакой, крупнее людей в залах: его надо найти глазами с высоты.
func _ranger() -> void:
	add_child(_man)
	_man.scale = Vector3.ONE * 1.7
	_man.visible = false
	var k := Kit.new()
	k.box("green", Vector3(0, 1.15, 0), Vector3(0.34, 0.72, 0.5))
	k.ball("skin", Vector3(0, 1.72, 0), Vector3(0.33, 0.36, 0.33))
	k.cyl("olive_dark", Vector3(0, 1.88, 0), 0.34, 0.06, "y", 10)
	k.cyl("olive_dark", Vector3(0, 1.98, 0), 0.2, 0.2, "y", 10)
	k.box("wood", Vector3(-0.24, 1.2, 0.1), Vector3(0.08, 1.2, 0.08), Vector3(25, 0, 0))
	k.box("orange", Vector3(-0.2, 1.15, 0), Vector3(0.18, 0.5, 0.4))
	# Собака.
	k.box("wood", Vector3(1.3, 0.5, 0.5), Vector3(0.75, 0.3, 0.28))
	k.box("wood", Vector3(1.75, 0.75, 0.5), Vector3(0.32, 0.28, 0.24))
	k.box("wood", Vector3(0.88, 0.7, 0.5), Vector3(0.1, 0.35, 0.08), Vector3(0, 0, 25))
	for x in [1.05, 1.55]:
		for z in [0.4, 0.6]:
			k.box("wood", Vector3(x, 0.2, z), Vector3(0.09, 0.4, 0.09))
	k.put(_man)
	for s in [-1, 1]:
		var leg := Kit.new()
		leg.box("olive_dark", Vector3(0, -0.36, 0), Vector3(0.2, 0.78, 0.18))
		_legs.append(leg.put(_man, Vector3(0, 0.82, s * 0.13), false))
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(1.0, 2.2, 0)
	lamp.light_color = Color(1.0, 0.85, 0.55)
	lamp.omni_range = 9.0
	lamp.light_energy = 1.2
	_man.add_child(lamp)


func step(sim: Simulation, dt: float) -> void:
	_t += dt
	if absf(rules.canopy - _shown) > 0.2:
		_shown = rules.canopy
		view.diorama.set_canopy(_shown / 100.0)
	view.diorama.set_autumn(clampf((sim.time / Catalog.DAY - float(sim.level["params"]["fall"][0]) + 1.0) / 1.5, 0.0, 1.0) if _fall else 0.0)
	for i in _trails.size():
		_trails[i].visible = _trails[i].get_meta("on") and i == rules.trail
	var ev := sim.intel.event
	_man.visible = not ev.is_empty() and ev["type"] == "ranger" and (ev["phase"] == "active" or ev["t"] < 6.0)
	if _man.visible:
		var pts := _paths[rules.trail if _trails[0].get_meta("on") else 2]
		var left: float = ev["t"] + (float(Intel.EVENTS["ranger"]["dur"]) if ev["phase"] == "warn" else 0.0)
		var u := clampf(1.0 - left / (float(Intel.EVENTS["ranger"]["dur"]) + 6.0), 0.0, 1.0)
		var back := u > 0.5
		var at := pingpong(u * 2.0, 1.0) * (pts.size() - 1.01)
		var i := int(at)
		_man.position = pts[i].lerp(pts[i + 1], at - i)
		var d := pts[i + 1] - pts[i]
		_man.rotation.y = atan2(-d.z, d.x) + (PI if back else 0.0)
		for s in 2:
			_legs[s].rotation.z = sin(_t * 8.0) * 0.5 * (1 if s else -1)
	if rules.fires != _fires:
		_fires = rules.fires
		_fire_t = FIRE_TIME
	_fire_t = maxf(0.0, _fire_t - dt)
	_flames.emitting = _fire_t > 0.0
	_smoke.emitting = _fire_t > 0.0
