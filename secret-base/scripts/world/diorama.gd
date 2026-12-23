class_name Diorama
extends Node3D
## Неподвижная часть макета: рельеф, грань разреза, боковины, дороги, лес.

const MAX_HOLES := 20

var terrain_mat: ShaderMaterial
var face_mat: ShaderMaterial
var bypass_old: Node3D
var bypass_marks: Node3D # разметка объезда: с тоннелем он закрыт
var bypass_shut: Node3D
var far: Backdrop
var ruler := Node3D.new()
var _woods: Array[MultiMeshInstance3D] = [] # живой лес у базы, первыми стоят самые дальние от делянки
var _gone: MultiMeshInstance3D # пни или голые стволы на месте срубленных, в обратном порядке
var _leafy: MultiMeshInstance3D
var _pads: Array[Vector4] = []
var _pad_colors: Array[Vector4] = []


func _ready() -> void:
	terrain_mat = _shader("terrain")
	face_mat = _shader("cutface")
	_terrain()
	_cut_face()
	far = Backdrop.new()
	add_child(far)
	_roads()
	_forest()
	_ruler()


func _shader(file: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % file)
	if file == "terrain":
		Layout.paint(m)
	return m


func _terrain() -> void:
	var nx := int(Layout.HALF_X * 2 / Layout.CELL) + 1
	var nz := int(Layout.HALF_Z * 2 / Layout.CELL) + 1
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	# Высоты с запасом в клетку: наклоны берутся из них же.
	var w := nx + 2
	var hs := PackedFloat32Array()
	for j in nz + 2:
		for i in w:
			hs.append(Layout.height(-Layout.HALF_X + (i - 1) * Layout.CELL, -Layout.HALF_Z + (j - 1) * Layout.CELL))
	for j in nz:
		for i in nx:
			var q := (j + 1) * w + i + 1
			verts.append(Vector3(-Layout.HALF_X + i * Layout.CELL, hs[q], -Layout.HALF_Z + j * Layout.CELL))
			norms.append(Vector3(hs[q - 1] - hs[q + 1], 2.0 * Layout.CELL, hs[q - w] - hs[q + w]).normalized())
	for j in nz - 1:
		for i in nx - 1:
			var a := j * nx + i
			# Диагональ чередуем, чтобы грани не выстраивались в полосы.
			if (i + j) % 2 == 0:
				idx.append_array([a, a + 1, a + nx, a + 1, a + nx + 1, a + nx])
			else:
				idx.append_array([a, a + 1, a + nx + 1, a, a + nx + 1, a + nx])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_INDEX] = idx
	_mesh(arr, terrain_mat)


func _mesh(arr: Array, mat: Material) -> MeshInstance3D:
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	add_child(mi)
	return mi


## Вертикальная стенка от поверхности до дна вдоль ломаной; UV.x — глубина.
func _wall(points: PackedVector3Array, normal: Vector3, mat: Material) -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for p in points:
		v.append(p)
		v.append(Vector3(p.x, Layout.DEEP, p.z))
		n.append(normal)
		n.append(normal)
		uv.append(Vector2(0, 0))
		uv.append(Vector2(p.y - Layout.DEEP, 0))
	for i in points.size() - 1:
		var a := i * 2
		# По часовой стрелке со стороны нормали: точки идут слева направо для смотрящего.
		idx.append_array([a, a + 2, a + 1, a + 2, a + 3, a + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	_mesh(arr, mat)


func _line(from: Vector2, to: Vector2) -> PackedVector3Array:
	var pts := PackedVector3Array()
	var n := int(from.distance_to(to) / Layout.CELL)
	for i in n + 1:
		var p := from.lerp(to, float(i) / n)
		pts.append(Vector3(p.x, Layout.height(p.x, p.y), p.y))
	return pts


func _cut_face() -> void:
	# Разрез тянется за пределы кадра во все стороны: у земли нет ни боков, ни дна.
	var pts := PackedVector3Array()
	var x := -1024.0
	while x <= 1024.0:
		pts.append(Vector3(x, Layout.height(x, 0.0), 0.0))
		x += Layout.CELL if x >= -Layout.HALF_X and x < Layout.HALF_X else (4.0 if absf(x) < 256.0 else 16.0)
	_wall(pts, Vector3.BACK, face_mat)


func _roads() -> void:
	var x := Layout.ROAD_END + 8.0
	var z := Layout.ROAD_Z
	var k := Kit.new()
	k.box("asphalt", Vector3(0, 0.0, z), Vector3(x * 2, 0.16, 8.4))
	# Участок под горой до постройки тоннеля закрыт рельефом.
	for side in [-1, 1]:
		k.box("line", Vector3(0, 0.09, z + side * 3.9), Vector3(x * 2, 0.02, 0.16))
	k.box("yellow", Vector3(0, 0.09, z - 0.14), Vector3(x * 2, 0.02, 0.1))
	k.box("yellow", Vector3(0, 0.09, z + 0.14), Vector3(x * 2, 0.02, 0.1))
	for i in range(-81, 82):
		for side in [-1, 1]:
			k.box("line", Vector3(i * 3.0, 0.09, z + side * 2.05), Vector3(1.4, 0.02, 0.09))
	k.put(self)

	# Отбойники и фонари вдоль открытых участков.
	var r := Kit.new()
	for s in [-1, 1]:
		for i in range(0, 14):
			var px: float = s * (54.0 + i * 4.0)
			if absf(px) > Layout.HALF_X - 1 or (s < 0 and px > -76.0 and px < -50.0):
				continue
			r.box("steel", Vector3(px, 0.4, z + 4.6), Vector3(0.14, 0.8, 0.14))
			r.box("grey", Vector3(px + s * 2.0, 0.65, z + 4.6), Vector3(4.0, 0.28, 0.08))
	for lx in [-104, -84, -56, 58, 78, 98]:
		r.cyl("steel", Vector3(lx, 3.2, z - 5.6), 0.09, 6.4, "y", 6)
		r.box("steel", Vector3(lx, 6.35, z - 4.8), Vector3(0.1, 0.1, 1.7))
		r.box("g_warm", Vector3(lx, 6.25, z - 4.1), Vector3(0.3, 0.1, 0.8))
	r.put(self)

	bypass_old = Node3D.new()
	add_child(bypass_old)
	var pts := Layout.bypass_points()
	_ribbon(bypass_old, pts, 4.2, 0.05, "asphalt_old")
	bypass_marks = Node3D.new()
	bypass_old.add_child(bypass_marks)
	_dashes(bypass_marks, pts)
	_shut(pts)
	# Проезд к штольне.
	var d := Kit.new()
	d.box("asphalt_old", Vector3(-49.5, 0.04, -19), Vector3(9.0, 0.06, 4.0))
	d.put(bypass_old)


func _ribbon(parent: Node, pts: PackedVector3Array, half: float, y: float, mat: String) -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	for i in pts.size():
		var dir := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var side := Vector3(-dir.z, 0, dir.x) * half
		v.append(pts[i] - side + Vector3.UP * y)
		v.append(pts[i] + side + Vector3.UP * y)
		n.append(Vector3.UP)
		n.append(Vector3.UP)
		if i < pts.size() - 1:
			var a := i * 2
			idx.append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_INDEX] = idx
	var mi := _mesh(arr, Pal.mat(mat))
	mi.reparent(parent)


## Блоки поперёк объезда: с запада сразу за поворотом к штольне, с востока у съезда.
func _shut(pts: PackedVector3Array) -> void:
	bypass_shut = Node3D.new()
	add_child(bypass_shut)
	var k := Kit.new()
	for z in [-28.0, -13.0]:
		var best := 0
		for i in pts.size() - 1:
			if (pts[i].x < 0.0) == (z < -20.0) and absf(pts[i].z - z) < absf(pts[best].z - z) or (pts[best].x < 0.0) != (z < -20.0):
				best = i
		var dir := (pts[best + 1] - pts[best]).normalized()
		var side := Vector3(-dir.z, 0, dir.x)
		for j in 4:
			k.box("concrete" if j % 2 else "red", pts[best] + side * (j * 2.1 - 3.15) + Vector3.UP * 0.5, Vector3(0.8, 1.0, 1.9), Vector3(0, rad_to_deg(atan2(-dir.z, dir.x)), 0))
	k.put(bypass_shut)
	bypass_shut.visible = false


## Тоннель открыт: объезд закрыт блоками и без разметки.
func set_bypass(open: bool) -> void:
	bypass_marks.visible = open
	bypass_shut.visible = not open


func _dashes(parent: Node, pts: PackedVector3Array) -> void:
	var k := Kit.new()
	for i in range(3, pts.size() - 4, 3):
		k.beam("line", pts[i] + Vector3.UP * 0.06, pts[i + 1] + Vector3.UP * 0.06, 0.09)
	k.put(parent, Vector3.ZERO, false)


func _forest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var noise := Layout.noise()
	var trees: Array[Transform3D] = []
	var rocks: Array[Transform3D] = []
	var b := Layout.biome
	for i in int(b["tries"]):
		var x := rng.randf_range(-Layout.HALF_X + 2, Layout.HALF_X - 2)
		var z := rng.randf_range(-Layout.HALF_Z + 2, Layout.HALF_Z - 2)
		# Сначала дешёвые отказы: высота и маска дорог стоят дорого.
		var wood := noise.get_noise_2d(x * 1.6 + 700.0, z * 1.6) + 0.12 + float(b["trees"]) > rng.randf_range(-0.05, 0.55)
		var stone := rng.randf() < 0.10
		if not wood and not stone:
			continue
		var h := Layout.height(x, z)
		var steep := absf(Layout.height(x + 1.5, z) - h) + absf(Layout.height(x, z + 1.5) - h)
		var open := Layout.flat_mask(x, z)
		var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.35)), Vector3(x, h - 0.15, z))
		if wood and h < b["high"] and steep < b["steep"] and open > 0.97:
			trees.append(t)
		elif stone and steep > 0.9 and steep < 4.0 and open > 0.9:
			rocks.append(t)
	_scatter(_rock_mesh(), rocks)
	if Layout.biome_id != "forest":
		_scatter(_tree_mesh(), trees)
		return
	# Рубят от делянки: просека растёт пятном, а не редеет равномерно.
	var keyed: Array = trees.map(func(t: Transform3D) -> Array: return [t.origin.distance_to(Layout.CLEARING) + rng.randf() * 110.0, t, rng.randf() < b["birch"]])
	keyed.sort_custom(func(p: Array, q: Array) -> bool: return p[0] > q[0])
	var firs: Array[Transform3D] = []
	var leafy: Array[Transform3D] = []
	var cut: Array[Transform3D] = []
	for t in keyed:
		(leafy if t[2] else firs).append(t[1])
		cut.push_front(t[1])
	_leafy = _scatter(_birch_mesh(), leafy)
	_woods = [_scatter(_tree_mesh(), firs), _leafy]
	_gone = _scatter(_bare_mesh() if Layout.shape.get("birch", 0.0) > 0.5 else _stump_mesh(), cut)


## Сколько леса стоит, доля 0..1.
func set_canopy(k: float) -> void:
	for w in _woods:
		w.multimesh.visible_instance_count = roundi(w.multimesh.instance_count * _stand(k))
	if _gone:
		_gone.multimesh.visible_instance_count = roundi(_gone.multimesh.instance_count * (1.0 - _stand(k)))


## Просека у делянки занимает полкарты уже на половине полога, поэтому на глаз лес убывает медленнее числа.
func _stand(k: float) -> float:
	return pow(k, 0.55)


func set_autumn(k: float) -> void:
	if _leafy:
		(_leafy.material_override as ShaderMaterial).set_shader_parameter("leaf", Vector4(0.52, 0.27, 0.05, k))


func _scatter(mesh: Mesh, items: Array[Transform3D]) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = items.size()
	for i in items.size():
		mm.set_instance_transform(i, items[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _shader("clipped_prop")
	add_child(mi)
	return mi


func _tree_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	_cone(st, 0.0, 0.22, 1.0, 0.18, Color(0.20, 0.145, 0.10))
	_cone(st, 0.7, 1.35, 2.5, 0.0, Color(0.105, 0.17, 0.115))
	_cone(st, 1.9, 1.02, 2.1, 0.0, Color(0.125, 0.20, 0.13))
	_cone(st, 3.0, 0.68, 1.7, 0.0, Color(0.15, 0.23, 0.145))
	st.generate_normals()
	return st.commit()


func _birch_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	_cone(st, 0.0, 0.16, 2.0, 0.12, Color(0.52, 0.51, 0.47), 5)
	_blob(st, Vector3(0, 3.0, 0), 1.25, 1.55, Color(0.150, 0.235, 0.085))
	_blob(st, Vector3(0.55, 2.3, 0.3), 0.8, 0.8, Color(0.125, 0.205, 0.075))
	st.generate_normals()
	return st.commit()


func _stump_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	_cone(st, 0.0, 0.34, 0.6, 0.28, Color(0.22, 0.155, 0.10))
	_cone(st, 0.6, 0.28, 0.02, 0.0, Color(0.52, 0.38, 0.22))
	st.generate_normals()
	return st.commit()


func _bare_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	_cone(st, 0.0, 0.16, 4.2, 0.03, Color(0.50, 0.48, 0.44), 5)
	for i in 4:
		var a := i * 2.4
		var y := 1.6 + i * 0.5
		var d := Vector3(cos(a), 0.9, sin(a)) * 1.1
		var n := Vector3(-sin(a), 0, cos(a)) * 0.07
		st.set_color(Color(0.36, 0.33, 0.29))
		for p in [Vector3(0, y, 0) - n, Vector3(0, y, 0) + n, Vector3(0, y, 0) + d, Vector3(0, y, 0) + n, Vector3(0, y, 0) - n, Vector3(0, y, 0) + d]:
			st.add_vertex(p)
	st.generate_normals()
	return st.commit()


## Гранёная крона: пояса по шесть граней.
func _blob(st: SurfaceTool, c: Vector3, r: float, h: float, color: Color) -> void:
	st.set_color(color)
	var rows := [-1.0, -0.45, 0.35, 1.0]
	for j in 3:
		for i in 6:
			var q: Array[Vector3] = []
			for e: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var y: float = rows[e[1]]
				var a := TAU * (float(e[0]) + 0.5 * (int(e[1]) % 2)) / 6.0
				var w := sqrt(maxf(0.0, 1.0 - y * y)) * r
				q.append(c + Vector3(cos(a) * w, y * h, sin(a) * w))
			if j < 2:
				for p in [q[0], q[1], q[2], q[0], q[2], q[3]]:
					st.add_vertex(p)
			else:
				for p in [q[0], q[1], q[2]]:
					st.add_vertex(p)


func _rock_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	_cone(st, -0.2, 1.0, 0.9, 0.55, Color(0.29, 0.30, 0.31), 5)
	_cone(st, 0.7, 0.55, 0.25, 0.0, Color(0.33, 0.34, 0.35), 5)
	st.generate_normals()
	return st.commit()


func _cone(st: SurfaceTool, y: float, r: float, h: float, top: float, c: Color, seg := 7) -> void:
	st.set_color(c)
	for i in seg:
		var a := TAU * i / seg
		var b := TAU * (i + 1) / seg
		var p0 := Vector3(cos(a) * r, y, sin(a) * r)
		var p1 := Vector3(cos(b) * r, y, sin(b) * r)
		var q0 := Vector3(cos(a) * top, y + h, sin(a) * top)
		var q1 := Vector3(cos(b) * top, y + h, sin(b) * top)
		for p in ([p0, p1, q0] if top == 0.0 else [p0, p1, q0, p1, q1, q0]):
			st.add_vertex(p)


## Шкала глубин у левого края среза.
func _ruler() -> void:
	var k := Kit.new()
	k.box("grey", Vector3(-106, -20, 0.12), Vector3(0.12, 40.0, 0.05))
	for i in 9:
		k.box("grey", Vector3(-105.4 if i % 2 == 0 else -105.7, -i * 5.0, 0.12), Vector3(1.2 if i % 2 == 0 else 0.6, 0.12, 0.05))
	add_child(ruler)
	k.put(ruler, Vector3.ZERO, false)
	for i in 5:
		var l := text_label("0 м" if i == 0 else "−%d м" % (i * 10), 1.5, Color(0.72, 0.76, 0.80))
		l.position = Vector3(-104.2, -i * 10.0 - (0.9 if i == 0 else 0.0), 0.2)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		ruler.add_child(l)


## Плоская надпись высотой примерно h единиц сцены.
static func text_label(text: String, h: float, c: Color) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = load("res://assets/fonts/Inter-SemiBold.otf")
	l.font_size = 64
	l.pixel_size = h / 64.0
	l.outline_size = 0
	l.modulate = c
	l.shaded = false
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return l


func set_pads(list: Array) -> void:
	_pads.clear()
	_pad_colors.clear()
	for i in 12:
		if i < list.size():
			var r: Rect2 = list[i][0]
			var c: Color = list[i][1]
			_pads.append(Vector4(r.position.x, r.position.y, r.end.x, r.end.y))
			_pad_colors.append(Vector4(c.r, c.g, c.b, 1.0))
		else:
			_pads.append(Vector4.ZERO)
			_pad_colors.append(Vector4.ZERO)
	terrain_mat.set_shader_parameter("pads", _pads)
	terrain_mat.set_shader_parameter("pad_color", _pad_colors)


## holes: [[Rect2, Color, kind], ...]; plans: [[Rect2, state], ...]
func set_holes(holes: Array, plans: Array) -> void:
	var hr: Array[Vector4] = []
	var hl: Array[Vector4] = []
	var pr: Array[Vector4] = []
	var ps: Array[float] = []
	for i in MAX_HOLES:
		if i < holes.size():
			var r: Rect2 = holes[i][0]
			var c: Color = holes[i][1]
			hr.append(Vector4(r.position.x, r.position.y, r.end.x, r.end.y))
			hl.append(Vector4(c.r, c.g, c.b, holes[i][2]))
		else:
			hr.append(Vector4.ZERO)
			hl.append(Vector4.ZERO)
		if i < plans.size():
			var q: Rect2 = plans[i][0]
			pr.append(Vector4(q.position.x, q.position.y, q.end.x, q.end.y))
			ps.append(plans[i][1])
		else:
			pr.append(Vector4.ZERO)
			ps.append(0.0)
	face_mat.set_shader_parameter("holes", hr)
	face_mat.set_shader_parameter("hole_light", hl)
	face_mat.set_shader_parameter("plans", pr)
	face_mat.set_shader_parameter("plan_state", ps)
