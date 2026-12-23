class_name Kit
extends RefCounted
## Собирает составную модель из примитивов в один MeshInstance3D (по поверхности на материал),
## чтобы диорама из тысяч деталей укладывалась в небольшое число отрисовок.

var xform := Transform3D.IDENTITY
var _tools := {}

static var _box: BoxMesh
static var _cyl := {}
static var _prism: PrismMesh
static var _sphere: SphereMesh


## Сместить начало координат для следующих деталей.
func at(pos: Vector3, yaw_deg := 0.0, scale := 1.0) -> Kit:
	xform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)).scaled(Vector3.ONE * scale), pos)
	return self


func box(m: String, c: Vector3, size: Vector3, rot := Vector3.ZERO) -> Kit:
	if _box == null:
		_box = BoxMesh.new()
	return _add(m, _box, c, size, rot)


## Цилиндр вдоль оси "y", "x" или "z".
func cyl(m: String, c: Vector3, r: float, h: float, axis := "y", seg := 14) -> Kit:
	if not _cyl.has(seg):
		var cm := CylinderMesh.new()
		cm.top_radius = 1.0
		cm.bottom_radius = 1.0
		cm.height = 1.0
		cm.radial_segments = seg
		cm.rings = 0
		_cyl[seg] = cm
	var rot := Vector3.ZERO
	if axis == "x":
		rot.z = 90.0
	elif axis == "z":
		rot.x = 90.0
	return _add(m, _cyl[seg], c, Vector3(r, h, r), rot)


func cone(m: String, c: Vector3, r_bottom: float, r_top: float, h: float, rot := Vector3.ZERO, seg := 14) -> Kit:
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bottom
	cm.height = h
	cm.radial_segments = seg
	cm.rings = 0
	return _add(m, cm, c, Vector3.ONE, rot)


## Двускатная призма: ребро вдоль Z.
func prism(m: String, c: Vector3, size: Vector3, rot := Vector3.ZERO, lean := 0.5) -> Kit:
	if lean != 0.5:
		var pm := PrismMesh.new()
		pm.left_to_right = lean
		pm.size = size
		return _add(m, pm, c, Vector3.ONE, rot)
	if _prism == null:
		_prism = PrismMesh.new()
	return _add(m, _prism, c, size, rot)


func ball(m: String, c: Vector3, size: Vector3) -> Kit:
	if _sphere == null:
		_sphere = SphereMesh.new()
		_sphere.radius = 0.5
		_sphere.height = 1.0
		_sphere.radial_segments = 12
		_sphere.rings = 6
	return _add(m, _sphere, c, size, Vector3.ZERO)


## Балка между двумя точками.
func beam(m: String, a: Vector3, b: Vector3, w: float) -> Kit:
	var d := b - a
	var up := Vector3.UP if absf(d.normalized().y) < 0.99 else Vector3.RIGHT
	var basis := Basis.looking_at(d, up).scaled_local(Vector3(w, w, d.length()))
	if _box == null:
		_box = BoxMesh.new()
	_tool(m).append_from(_box, 0, xform * Transform3D(basis, (a + b) * 0.5))
	return self


func _add(m: String, mesh: Mesh, c: Vector3, size: Vector3, rot: Vector3) -> Kit:
	var b := Basis.IDENTITY
	if rot != Vector3.ZERO:
		b = Basis.from_euler(rot * PI / 180.0)
	_tool(m).append_from(mesh, 0, xform * Transform3D(b.scaled_local(size), c))
	return self


func _tool(m: String) -> SurfaceTool:
	if not _tools.has(m):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[m] = st
	return _tools[m]


func mesh() -> ArrayMesh:
	var out := ArrayMesh.new()
	for m in _tools:
		var st: SurfaceTool = _tools[m]
		st.set_material(Pal.mat(m))
		st.commit(out)
	return out


func put(parent: Node, pos := Vector3.ZERO, shadows := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh()
	mi.position = pos
	if not shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func clear() -> void:
	_box = null
	_cyl.clear()
	_prism = null
	_sphere = null
