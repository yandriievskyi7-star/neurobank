class_name Backdrop
extends Node3D
## Мир за игровым полем: кольца рельефа с растущей ячейкой, дальний лес, порталы шоссе.

## [полуразмер X, полуразмер Z, ячейка]; первое — граница игрового поля.
const RINGS := [[112.0, 64.0, 0.0], [160.0, 112.0, 4.0], [256.0, 208.0, 8.0], [512.0, 448.0, 16.0], [1024.0, 960.0, 32.0]]

var tris := 0
var trees := 0
var _trees: MultiMeshInstance3D


func _ready() -> void:
	_rings()
	_portals()
	_forest()


func _rings() -> void:
	var v := PackedVector3Array()
	var idx := PackedInt32Array()
	for r in range(1, RINGS.size()):
		var x1: float = RINGS[r][0]
		var z1: float = RINGS[r][1]
		var c: float = RINGS[r][2]
		var x0: float = RINGS[r - 1][0]
		var z0: float = RINGS[r - 1][1]
		var nx := int(x1 * 2 / c) + 1
		var nz := int(z1 * 2 / c) + 1
		var base := v.size()
		var last := r == RINGS.size() - 1
		for j in nz:
			for i in nx:
				var x := -x1 + i * c
				var z := -z1 + j * c
				var y := Layout.height(x, z)
				# Нечётные вершины внешней кромки ложатся на ребро следующего, более крупного кольца.
				if not last:
					if (j == 0 or j == nz - 1) and i % 2 == 1:
						y = (Layout.height(x - c, z) + Layout.height(x + c, z)) * 0.5
					elif (i == 0 or i == nx - 1) and j % 2 == 1:
						y = (Layout.height(x, z - c) + Layout.height(x, z + c)) * 0.5
				v.append(Vector3(x, y, z))
		for j in nz - 1:
			for i in nx - 1:
				var cx := -x1 + (i + 0.5) * c
				var cz := -z1 + (j + 0.5) * c
				if absf(cx) < x0 and absf(cz) < z0:
					continue
				var a := base + j * nx + i
				if (i + j) % 2 == 0:
					idx.append_array([a, a + 1, a + nx, a + 1, a + nx + 1, a + nx])
				else:
					idx.append_array([a, a + 1, a + nx + 1, a, a + nx + 1, a + nx])
	tris = idx.size() / 3
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/terrain_far.gdshader")
	Layout.paint(mat)
	m.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Порталы в гряде: машины въезжают в них и исчезают в темноте.
func _portals() -> void:
	var k := Kit.new()
	var z := Layout.ROAD_Z
	for s in [-1, 1]:
		var x: float = s * Layout.ROAD_END
		k.box("concrete", Vector3(x - s * 5.0, 9.0, z), Vector3(2.4, 2.2, 15.0))
		for q in [-1, 1]:
			k.box("concrete", Vector3(x - s * 5.0, 4.0, z + q * 6.3), Vector3(2.4, 8.0, 2.4))
			k.box("concrete_dark", Vector3(x + s * 3.0, 4.0, z + q * 5.2), Vector3(16.0, 8.0, 0.4))
		k.box("concrete_dark", Vector3(x + s * 3.0, 8.0, z), Vector3(16.0, 0.4, 10.8))
		k.box("black", Vector3(x + s * 10.0, 4.0, z), Vector3(0.4, 8.0, 10.8))
		for i in 3:
			k.box("g_warm", Vector3(x - s * 2.0 + s * i * 4.0, 7.6, z), Vector3(1.8, 0.14, 0.4))
	k.put(self, Vector3.ZERO, false)


func _forest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var n := Layout.noise()
	var items: Array[Transform3D] = []
	for i in 32000:
		var x := rng.randf_range(-440.0, 440.0)
		var z := rng.randf_range(-400.0, 400.0)
		var out := Vector2(maxf(absf(x) - Layout.HALF_X, 0.0), maxf(absf(z) - Layout.HALF_Z, 0.0)).length()
		if out < 1.0 or absf(z - Layout.ROAD_Z) < 11.0:
			continue
		# Чем дальше, тем реже, зато крупнее.
		if rng.randf() > lerpf(1.0, 0.35, smoothstep(60.0, 330.0, out)):
			continue
		if n.get_noise_2d(x * 0.9 + 700.0, z * 0.9) + 0.16 + float(Layout.biome["trees"]) < rng.randf_range(-0.05, 0.5):
			continue
		var h := Layout.height(x, z)
		if h > 46.0 or absf(Layout.height(x + 3.0, z) - h) > 3.0:
			continue
		var s := rng.randf_range(0.8, 1.4) * lerpf(1.0, 1.7, smoothstep(60.0, 330.0, out))
		items.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(x, h - 0.3, z)))
	trees = items.size()
	_trees = (get_parent() as Diorama)._scatter(_far_tree(), items)
	_trees.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Доля дальнего леса: на слабой машине он реже. Деревья лежат в случайном порядке, поэтому редеют ровно.
func thin(k: float) -> void:
	_trees.multimesh.visible_instance_count = int(trees * k)


## Ель на 10 треугольников вместо 35.
func _far_tree() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	(get_parent() as Diorama)._cone(st, 0.3, 1.35, 2.9, 0.0, Color(0.105, 0.17, 0.115), 5)
	(get_parent() as Diorama)._cone(st, 2.0, 0.95, 2.8, 0.0, Color(0.14, 0.215, 0.135), 5)
	st.generate_normals()
	return st.commit()
