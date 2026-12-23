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
	return m


func _terrain() -> void:
	var nx := int(Layout.HALF_X * 2 / Layout.CELL) + 1
	var nz := int(Layout.HALF_Z * 2 / Layout.CELL) + 1
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	for j in nz:
		for i in nx:
			var x := -Layout.HALF_X + i * Layout.CELL
			var z := -Layout.HALF_Z + j * Layout.CELL
			verts.append(Vector3(x, Layout.height(x, z), z))
			var e := Layout.CELL
			norms.append(Vector3(
				Layout.height(x - e, z) - Layout.height(x + e, z), 2.0 * e,
				Layout.height(x, z - e) - Layout.height(x, z + e)).normalized())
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
	for i in 5200:
		var x := rng.randf_range(-Layout.HALF_X + 2, Layout.HALF_X - 2)
		var z := rng.randf_range(-Layout.HALF_Z + 2, Layout.HALF_Z - 2)
		var h := Layout.height(x, z)
		var steep := absf(Layout.height(x + 1.5, z) - h) + absf(Layout.height(x, z + 1.5) - h)
		var open := Layout.flat_mask(x, z)
		var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.35)), Vector3(x, h - 0.15, z))
		var density := noise.get_noise_2d(x * 1.6 + 700.0, z * 1.6) + 0.12
		if h < 15.0 and steep < 2.6 and open > 0.97 and density > rng.randf_range(-0.05, 0.55):
			trees.append(t)
		elif steep > 0.9 and steep < 4.0 and rng.randf() < 0.10 and open > 0.9:
			rocks.append(t)
	_scatter(_tree_mesh(), trees)
	_scatter(_rock_mesh(), rocks)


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
	k.put(self, Vector3.ZERO, false)
	for i in 5:
		var l := text_label("0 м" if i == 0 else "−%d м" % (i * 10), 1.5, Color(0.72, 0.76, 0.80))
		l.position = Vector3(-104.2, -i * 10.0 - (0.9 if i == 0 else 0.0), 0.2)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		add_child(l)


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
