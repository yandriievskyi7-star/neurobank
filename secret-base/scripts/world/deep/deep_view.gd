class_name DeepView
extends Node3D
## Подземная часть «Глубины»: ствол, выработки, залы, забои и люди. Показывает DeepRules, ничего не меняет.

var world: WorldView
var sim: Simulation
var rules: DeepRules
var picked := Vector2i(-1, -1)
var free_mark := false # подсветить, куда можно копать

var _grid := Image.create_empty(DeepData.COLS, DeepData.FLOORS, false, Image.FORMAT_RGBAF)
var _mark := Image.create_empty(DeepData.COLS, DeepData.FLOORS, false, Image.FORMAT_RGBAF)
var _grid_tex := ImageTexture.create_from_image(_grid)
var _mark_tex := ImageTexture.create_from_image(_mark)
var _floors := {} # номер горизонта -> узел со всем, что на нём стоит
var _keys := {} # чем горизонт был, когда его строили
var _labels := {} # id зала -> подпись
var _marks: Array[Node3D] = []
var _faces := {} # участок -> узел забоя
var _cage: MeshInstance3D
var _busy := {} # id зала -> сколько людей в кадре
var _t := 0.0


func setup(w: WorldView, s: Simulation) -> void:
	world = w
	sim = s
	rules = s.rules
	rules.changed.connect(func(_what: String) -> void: sync())
	_cage = Interiors.shaft_cage()
	add_child(_cage)
	sync()


func attach() -> void:
	var m := world.diorama.face_mat
	m.set_shader_parameter("deep", true)
	m.set_shader_parameter("grid_tex", _grid_tex)
	m.set_shader_parameter("mark_tex", _mark_tex)


## Перестраиваются только горизонты, на которых что-то изменилось.
func sync() -> void:
	for f in DeepData.FLOORS:
		var key := _key(f)
		if _keys.get(f, "") == key:
			continue
		_keys[f] = key
		if _floors.has(f):
			_floors[f].queue_free()
			_floors.erase(f)
		if key != "":
			_floors[f] = _floor(f)
			add_child(_floors[f])
	_name_rooms()
	_scale_marks()
	_dig_nodes()
	paint()


func _key(f: int) -> String:
	var out := ""
	for c in DeepData.COLS:
		out += str(rules.dug[DeepRules._i(f, c)])
	if not "1" in out:
		return ""
	for r in rules.rooms:
		if r["f"] == f:
			out += "|%s%d.%d.%d" % [r["kind"], r["c"], r["lvl"], rules.crew(r["id"]).size()]
	return out + ("~" if f == rules.depth() - 1 else "")


func _floor(f: int) -> Node3D:
	var root := Node3D.new()
	root.position.y = DeepMap.floor_y(f)
	for c in DeepData.COLS:
		if not rules.is_open(f, c):
			continue
		var r := rules.room_at(f, c)
		var node: Node3D
		if c == DeepRules.SHAFT:
			node = DeepInteriors.shaft(f, f == rules.depth() - 1, rules.is_open(f, c - 1), rules.is_open(f, c + 1))
		elif r.is_empty() or r["lvl"] == 0:
			node = DeepInteriors.cave(DeepMap.W, f * 31 + c, rules.is_open(f, c - 1), rules.is_open(f, c + 1))
			if not r.is_empty():
				node.add_child(_scaffold())
		elif r["c"] == c:
			var w: float = DeepMap.rect(f, c, r["w"]).size.x
			node = DeepInteriors.build(r["kind"], w, r["lvl"], rules.is_open(f, c - 1), rules.is_open(f, c + r["w"]), world)
			var crew := rules.crew(r["id"])
			for i in mini(crew.size(), 4):
				var a := Vector3(1.6 + i * w * 0.2, 0, -2.2 - 0.9 * (i % 3))
				var b := Vector3(w - 1.8 - i * w * 0.13, 0, a.z)
				Interiors.person(node, world, a if i % 2 == 0 else b, b if i % 2 == 0 else a, {"tech": "orange", "sci": "white", "guard": "olive", "dig": "yellow"}[DeepData.ROOMS[r["kind"]]["crew"]], 0.8 + 0.15 * i)
		else:
			continue
		node.position.x = DeepMap.left(c)
		root.add_child(node)
	return root


func _scaffold() -> Node3D:
	var n := Node3D.new()
	var k := Kit.new()
	for x in [2.0, 6.0, 10.0]:
		for z in [-3.0, -8.0]:
			k.box("yellow", Vector3(x, 3.4, z), Vector3(0.14, 6.8, 0.14))
	for y in [2.4, 4.8]:
		k.box("wood", Vector3(6.0, y, -5.5), Vector3(9.0, 0.14, 5.4))
	k.box("concrete", Vector3(4.0, 0.7, -5.5), Vector3(3.0, 1.4, 2.0))
	k.box("g_head", Vector3(9.6, 5.8, -3.0), Vector3(0.5, 0.4, 0.2))
	k.put(n)
	return n


func _name_rooms() -> void:
	for id in _labels.keys():
		if rules.room_by(id).is_empty():
			_labels[id].queue_free()
			_labels.erase(id)
	for r in rules.rooms:
		if _labels.has(r["id"]):
			continue
		var l := Diorama.text_label("", 1.05, Color.WHITE)
		var q := DeepMap.rect(r["f"], r["c"], r["w"])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.position = Vector3(q.position.x + 0.3, q.end.y + 1.2, 0.2)
		add_child(l)
		_labels[r["id"]] = l


func refresh_names() -> void:
	for id in _labels:
		var r := rules.room_by(id)
		if r.is_empty():
			continue
		var l: Label3D = _labels[id]
		var text := Loc.up(Loc.t(DeepData.ROOMS[r["kind"]]["name"]))
		if r["w"] == 1:
			text = Loc.t(DeepData.ROOMS[r["kind"]]["name"])
		if rules.building(r):
			text += "  " + Loc.percent(floorf(100.0 * r["t"] / r["dur"]))
			l.modulate = Color(1.0, 0.72, 0.35)
		elif rules.slots(r) > 0 and rules.crew(r["id"]).is_empty():
			text += "  " + Loc.t("нет людей")
			l.modulate = Color(0.95, 0.45, 0.35)
		else:
			text += "  %d" % r["lvl"]
			l.modulate = Color(0.86, 0.89, 0.92)
		if l.text != text:
			l.text = text
			Loc.fit(l, text, 1.05, DeepMap.rect(r["f"], r["c"], r["w"]).size.x - 0.6)


## Отметки глубины слева и названия пластов.
func _scale_marks() -> void:
	if _marks.size() == mini(rules.depth() + 1, DeepData.FLOORS):
		return
	for m in _marks:
		m.queue_free()
	_marks.clear()
	for f in mini(rules.depth() + 1, DeepData.FLOORS):
		var root := Node3D.new()
		var l := Diorama.text_label(Loc.t("−%d м") % DeepData.metres(f), 1.7, Color(0.62, 0.67, 0.72))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.position = Vector3(-54.5, DeepMap.floor_y(f) + 3.6, 0.2)
		root.add_child(l)
		if f % 5 == 0:
			var n := Diorama.text_label(Loc.up(Loc.t(DeepData.LAYERS[DeepData.layer(f)]["name"])), 2.0, Color(0.80, 0.84, 0.88))
			n.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			n.position = Vector3(55.0, DeepMap.floor_y(f) + 7.0, 0.2)
			root.add_child(n)
		add_child(root)
		_marks.append(root)


func relabel() -> void:
	for m in _marks:
		m.queue_free()
	_marks.clear()
	for id in _labels:
		_labels[id].text = ""
	_scale_marks()


func _dig_nodes() -> void:
	var now := {}
	for x in rules.faces:
		var at := Vector2i(x["f"], x["c"])
		now[at] = true
		if _faces.has(at):
			continue
		var root := Node3D.new()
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
		var dust := Structures.particles(Color(0.55, 0.50, 0.44, 0.55), 26, 1.6, Vector3(0, 0.6, 0.4), 3.0)
		dust.name = "Dust"
		root.add_child(dust)
		add_child(root)
		_faces[at] = root
	for at in _faces.keys():
		if not now.has(at):
			_faces[at].queue_free()
			_faces.erase(at)


## Растёт ли забой слева направо.
func _from_left(x: Dictionary) -> bool:
	return x["c"] != DeepRules.SHAFT and rules.is_open(x["f"], x["c"] - 1)


func paint() -> void:
	_grid.fill(Color(0, 0, 0, 0))
	_mark.fill(Color(0, 0, 0, 0))
	for f in DeepData.FLOORS:
		for c in DeepData.COLS:
			var i := DeepRules._i(f, c)
			if rules.dug[i] == 1:
				var r := rules.room_at(f, c)
				var lit := Color(1.0, 0.72, 0.42) * 0.35
				if c == DeepRules.SHAFT:
					lit = Color(0.95, 0.75, 0.5) * 0.6
				elif not r.is_empty() and r["lvl"] > 0:
					lit = DeepInteriors.LOOK[r["kind"]][0]
				_grid.set_pixel(c, f, Color(lit.r, lit.g, lit.b, 1.0))
			elif rules.known[i] == 1:
				var bits := 0
				var tint := Color.BLACK
				if rules.find[i] != "" and c != DeepRules.SHAFT:
					tint = DeepData.FINDS[rules.find[i]]["color"]
					bits = 1
				if rules.is_open(f, c - 1) or rules.is_open(f, c + 1) or c == DeepRules.SHAFT and f == rules.depth():
					bits += 2
				if i in rules.plan:
					bits += 8
				_mark.set_pixel(c, f, Color(tint.r, tint.g, tint.b, bits))
	if picked.x >= 0:
		var cells := [picked]
		var r := rules.room_at(picked.x, picked.y)
		if not r.is_empty():
			cells = range(r["w"]).map(func(n: int) -> Vector2i: return Vector2i(r["f"], r["c"] + n))
		for at: Vector2i in cells:
			var was := _mark.get_pixel(at.y, at.x)
			_mark.set_pixel(at.y, at.x, Color(was.r, was.g, was.b, float(int(was.a) & 9) + 4.0))
	for x in rules.faces:
		_paint_face(x)
	_grid_tex.update(_grid)
	_mark_tex.update(_mark)
	var y := DeepMap.floor_y(maxi(rules.depth(), 2))
	world.diorama.face_mat.set_shader_parameter("dark", Vector2(y - 4.0, y - 42.0))
	world.rig.deepest = y - 6.0


func _paint_face(x: Dictionary) -> void:
	var p: float = clampf(x["t"] / x["dur"], 0.02, 0.99)
	_grid.set_pixel(x["c"], x["f"], Color(1.0, 0.55, 0.2, (0.1 if _from_left(x) or x["c"] == DeepRules.SHAFT else 0.5) + 0.35 * p))


func step(dt: float) -> void:
	_t += dt
	var low := DeepMap.floor_y(rules.depth() - 1)
	_cage.position = Vector3(0, lerpf(low, DeepMap.TOP, smoothstep(0.1, 0.9, pingpong(_t * 4.0 / maxf(12.0, DeepMap.TOP - low), 1.0))), -4.6)
	for x in rules.faces:
		var at := Vector2i(x["f"], x["c"])
		if not _faces.has(at):
			continue
		_paint_face(x)
		_show_face(x, _faces[at])
	if not rules.faces.is_empty():
		_grid_tex.update(_grid)
	# Чего не видно, то и не рисуем: на полной базе это десятки залов.
	var mid := world.rig.target.y
	var reach := world.rig.dist * 0.24 + 16.0
	for f in _floors:
		_floors[f].visible = absf(DeepMap.floor_y(f) + 4.0 - mid) < reach


func _show_face(x: Dictionary, root: Node3D) -> void:
	var p: float = clampf(x["t"] / x["dur"], 0.02, 0.99)
	var r := DeepMap.rect(x["f"], x["c"])
	var working := rules.dig_speed(sim) > 0.0
	var shake := sin(_t * 31.0) * 0.05 if working else 0.0
	var cave: MeshInstance3D = root.get_node("Cave")
	var d: Node3D = root.get_node("Digger")
	var lamp: OmniLight3D = root.get_node("Lamp")
	var dust: CPUParticles3D = root.get_node("Dust")
	dust.emitting = working
	if x["c"] == DeepRules.SHAFT:
		var h := DeepMap.STEP * p
		var top := r.position.y + DeepMap.STEP
		cave.scale = Vector3(r.size.x, h, 9.0)
		cave.position = Vector3(0, top - h / 2, -4.55)
		d.position = Vector3(sin(_t * 0.6) * 1.2, top - h + shake, -5.0)
		d.rotation.z = -0.5
		lamp.position = Vector3(0, top - h + 4.0, -3.0)
		dust.position = Vector3(0, top - h + 0.6, -5.0)
		return
	var left := _from_left(x)
	var w := r.size.x * p
	var x0 := r.position.x if left else r.end.x - w
	cave.scale = Vector3(w, r.size.y, 12.6)
	cave.position = Vector3(x0 + w / 2, r.get_center().y, -6.32)
	var edge := x0 + w if left else x0
	var dir := 1.0 if left else -1.0
	d.scale.x = dir
	d.position = Vector3(edge - dir * (3.0 + shake), r.position.y, -6.0 + sin(_t * 0.6) * 1.6)
	d.visible = w > 5.0
	lamp.position = Vector3(edge - dir * minf(4.0, w * 0.6), r.position.y + 5.0, -3.0)
	dust.position = Vector3(edge - dir * 0.8, r.position.y + 2.2, -6.0)


func pick(screen: Vector2) -> Vector2i:
	if world.rig.mode != "cut":
		return Vector2i(-1, -1)
	var r := world.rig.ray(screen)
	var hit: Variant = Plane(Vector3.BACK, 0.0).intersects_segment(r[0], r[1])
	if hit == null or hit.y > -11.0:
		return Vector2i(-1, -1)
	return DeepMap.cell(Vector2(hit.x, hit.y))


func select(at: Vector2i) -> void:
	picked = at
	paint()


func focus(at: Vector2i) -> void:
	var r := DeepMap.rect(at.x, at.y)
	if world.rig.mode != "cut":
		world.rig.set_mode("cut")
	world.rig.focus(Vector3(r.get_center().x * 0.6, r.get_center().y, -4))
