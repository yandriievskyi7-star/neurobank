class_name Structures
extends RefCounted
## Наземные объекты: по уровню на вид. Локальный ноль — центр площадки на земле.

const PADS := {
	"garage": [Rect2(-74, -28.5, 16, 18.3), Color(0.30, 0.305, 0.31)],
	"exchanger": [Rect2(43, -29, 9, 13), Color(0.27, 0.28, 0.24)],
	"snowplow": [Rect2(-95.5, -46, 15, 12), Color(0.29, 0.295, 0.30)],
	"logistics": [Rect2(80, -35, 28, 25), Color(0.29, 0.295, 0.30)],
	"sto": [Rect2(-108, -29, 28, 19), Color(0.27, 0.275, 0.285)],
	"crusher": [Rect2(56, -47, 25, 19), Color(0.37, 0.345, 0.31)],
	"sawmill": [Rect2(84, -53.5, 26, 15), Color(0.31, 0.255, 0.18)],
}


static func build(id: String, lvl: int, view: WorldView) -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(Layout.SITES[id][0].x, 0, Layout.SITES[id][0].z)
	match id:
		"camo": _camo(root, lvl, view)
		"garage": _garage(root, lvl, view)
		"exchanger": _exchanger(root, lvl, view)
		"snowplow": _snowplow(root, lvl)
		"logistics": _logistics(root, lvl)
		"runway": _runway(root)
		"sto": _sto(root, lvl)
		"crusher": _crusher(root, lvl, view)
		"sawmill": _sawmill(root, lvl, view)
		"nursery": _nursery(root, lvl)
	return root


static func building(k: Kit, c: Vector3, s: Vector3, wall: String, roof: String) -> void:
	k.box(wall, c + Vector3(0, s.y / 2, 0), s)
	k.box("concrete_dark", c + Vector3(0, 0.2, 0), Vector3(s.x + 0.16, 0.4, s.z + 0.16))
	k.box(roof, c + Vector3(0, s.y + 0.12, 0), Vector3(s.x + 0.5, 0.24, s.z + 0.5))
	for q in [-1, 1]:
		k.box(roof, c + Vector3(q * (s.x / 2 + 0.17), s.y + 0.35, 0), Vector3(0.16, 0.5, s.z + 0.5))
		k.box(roof, c + Vector3(0, s.y + 0.35, q * (s.z / 2 + 0.17)), Vector3(s.x + 0.5, 0.5, 0.16))


static func shutter(k: Kit, c: Vector3, w: float, h: float, mat: String) -> void:
	k.box("dark", c + Vector3(0, h / 2, -0.02), Vector3(w + 0.4, h + 0.3, 0.1))
	for i in int(h / 0.4):
		k.box(mat, c + Vector3(0, 0.2 + i * 0.4, 0.05), Vector3(w, 0.34, 0.08))


static func sign_text(root: Node3D, text: String, pos: Vector3, h: float, c := Color(0.95, 0.95, 0.92)) -> void:
	var l := Diorama.text_label(text, h, c)
	# Вывески рассчитаны на русский текст, короткие слова могут занять чуть больше.
	var room := l.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size).x * h / l.font_size
	Loc.fit(l, Loc.t(text), h, maxf(room, h * 4.6))
	l.position = pos
	root.add_child(l)


## Штольня. lvl 0 — голый портал с прожектором, 1 — сеть и створка, 2 — сдвижная скала.
static func _camo(root: Node3D, lvl: int, view: WorldView) -> void:
	var k := Kit.new()
	# Внутренний ход до ствола.
	k.box("concrete_dark", Vector3(5.5, 4.95, 0), Vector3(12, 0.3, 4.8))
	k.box("concrete_dark", Vector3(5.5, 2.4, -2.3), Vector3(12, 4.8, 0.2))
	k.box("concrete_dark", Vector3(5.5, 2.4, 2.3), Vector3(12, 4.8, 0.2))
	k.box("floor", Vector3(5.5, 0.0, 0), Vector3(12, 0.12, 4.4))
	k.box("black", Vector3(11.4, 2.4, 0), Vector3(0.2, 4.8, 4.6))
	for i in 3:
		k.box("g_warm", Vector3(2.0 + i * 3.5, 4.7, 0), Vector3(0.9, 0.12, 0.3))
	if lvl == 0:
		for s in [-1, 1]:
			k.box("concrete", Vector3(-0.4, 2.6, s * 2.6), Vector3(1.4, 5.2, 0.8))
			k.box("yellow", Vector3(-1.12, 1.4, s * 2.6), Vector3(0.06, 0.5, 0.8))
		k.box("concrete", Vector3(-0.4, 5.4, 0), Vector3(1.6, 0.9, 6.0))
		k.box("g_red", Vector3(-1.25, 5.4, 0), Vector3(0.08, 0.3, 0.9))
		for i in 3:
			k.box("wood", Vector3(-4.0 - i * 0.3, 0.3 + i * 0.35, 4.2), Vector3(3.0, 0.3, 0.3))
		k.box("orange", Vector3(-6.5, 1.3, 4.6), Vector3(4.4, 2.4, 2.2))
		k.box("g_window", Vector3(-6.5, 1.6, 5.72), Vector3(1.2, 0.8, 0.05))
	else:
		var d := Kit.new()
		if lvl == 1:
			for s in [-1, 1]:
				k.box("rock", Vector3(-0.2, 2.6, s * 2.8), Vector3(1.4, 5.3, 1.0))
			k.box("rock", Vector3(-0.2, 5.3, 0), Vector3(1.6, 0.8, 6.4))
			d.box("olive", Vector3(0, 2.4, 0), Vector3(0.3, 4.8, 4.8))
			d.box("green", Vector3(-0.2, 1.4, 0.7), Vector3(0.1, 1.3, 2.0))
			d.box("rock", Vector3(-0.2, 3.4, -1.0), Vector3(0.1, 1.4, 1.8))
			# Маскировочная сеть на столбах.
			for i in 4:
				for j in 3:
					k.box("tarp" if (i + j) % 2 == 0 else "green", Vector3(-2.2 - i * 1.6, 5.1 - i * 0.25 + (j % 2) * 0.12, (j - 1) * 2.4), Vector3(1.7, 0.08, 2.5), Vector3(0, 0, 8))
			for z in [-3.4, 3.4]:
				k.cyl("wood", Vector3(-7.6, 2.0, z), 0.09, 4.0, "y", 6)
		else:
			var rng := RandomNumberGenerator.new()
			rng.seed = 5
			for i in 26:
				var s := rng.randf_range(1.0, 2.1)
				d.box("rock" if i % 3 else "concrete_dark", Vector3(rng.randf_range(-0.6, 0.3), rng.randf_range(0.4, 5.0), rng.randf_range(-2.6, 2.6)),
					Vector3(s, s * 0.9, s), Vector3(rng.randf() * 90, rng.randf() * 90, rng.randf() * 90))
			for s in [-1, 1]:
				for i in 5:
					var q := rng.randf_range(1.2, 2.4)
					k.box("rock", Vector3(rng.randf_range(-1.2, 0.6), 0.6 + i * 1.2, s * rng.randf_range(3.2, 4.4)), Vector3.ONE * q, Vector3(rng.randf() * 90, rng.randf() * 90, 0))
			for i in 5:
				k.box("rock", Vector3(-0.4, 5.9, -2.8 + i * 1.4), Vector3.ONE * 1.9, Vector3(i * 23, i * 41, 0))
		var door := d.put(root, Vector3(-0.3, 0, 0))
		view.camo_door = door
	k.put(root)
	if lvl == 0:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(-3, 4.5, 0)
		lamp.light_color = Color(1.0, 0.75, 0.45)
		lamp.omni_range = 9.0
		lamp.light_energy = 2.0
		root.add_child(lamp)


static func _garage(root: Node3D, lvl: int, view: WorldView) -> void:
	# Ноль площадки (-66, -21), платформа на (-66, -20).
	var k := Kit.new()
	var w := 15.0
	var z0 := -7.4
	var z1 := 7.0
	var h := 6.6
	k.box("sand", Vector3(0, h / 2, z0), Vector3(w, h, 0.4))
	k.box("sand", Vector3(-w / 2, h / 2, -0.2), Vector3(0.4, h, z1 - z0))
	k.box("sand", Vector3(w / 2, h / 2, -0.2), Vector3(0.4, h, z1 - z0))
	for s in [-1, 1]:
		k.box("sand", Vector3(s * 5.4, h / 2, z1), Vector3(4.2, h, 0.4))
	k.box("sand", Vector3(0, h - 0.6, z1), Vector3(w, 1.2, 0.4))
	k.box("concrete_dark", Vector3(0, 0.25, z0 - 0.05), Vector3(w + 0.1, 0.5, 0.5))
	# Крыша со световым фонарём, сквозь который видно платформу.
	k.box("steel", Vector3(-5.4, h + 0.15, -0.2), Vector3(4.6, 0.3, z1 - z0 + 0.8))
	k.box("steel", Vector3(5.4, h + 0.15, -0.2), Vector3(4.6, 0.3, z1 - z0 + 0.8))
	k.box("steel", Vector3(0, h + 0.15, z0 + 1.4), Vector3(6.4, 0.3, 3.4))
	k.box("steel", Vector3(0, h + 0.15, z1 - 1.4), Vector3(6.4, 0.3, 3.4))
	for i in 4:
		k.box("grey", Vector3(0, h + 0.4, -3.2 + i * 2.0), Vector3(6.4, 0.16, 0.16))
	k.box("greenhouse", Vector3(0, h + 0.3, -0.2), Vector3(6.4, 0.08, 8.0))
	k.box("teal", Vector3(0, h + 0.75, z1 + 0.1), Vector3(9.0, 1.3, 0.3))
	for s in [-1, 1]:
		k.box("g_window", Vector3(s * 5.4, 3.6, z1 + 0.22), Vector3(2.4, 1.0, 0.05))
		k.box("yellow", Vector3(s * 3.4, 1.6, z1 + 0.3), Vector3(0.25, 3.2, 0.3))
	k.box("orange", Vector3(-9.4, 0.7, 4.0), Vector3(1.6, 1.4, 1.6))
	for i in 3:
		k.cyl("tire", Vector3(9.2, 0.25 + i * 0.4, 3.2), 0.7, 0.36, "y", 12)
	if lvl > 1:
		building(k, Vector3(10.6, 0, -3.0), Vector3(5.2, 4.6, 7.5), "concrete", "steel")
		k.box("g_window", Vector3(10.6, 2.6, 0.8), Vector3(3.2, 1.0, 0.06))
		k.cyl("grey", Vector3(9.6, 5.4, -4.5), 0.5, 1.2, "y", 12)
	k.put(root)
	sign_text(root, "ГАРАЖ № 7", Vector3(0, h + 0.75, z1 + 0.28), 0.95)
	Interiors.lamp(root, Vector3(0, 5.4, 1.0), Layout.LIGHTS["garage"], 12.0, 2.2)
	var d := Kit.new()
	for i in 13:
		d.box("grey" if i % 2 else "white", Vector3(0, 0.22 + i * 0.41, 0), Vector3(6.6, 0.36, 0.14))
	view.garage_door = d.put(root, Vector3(0, 0, z1))


static func _exchanger(root: Node3D, lvl: int, view: WorldView) -> void:
	# Блок стоит у восточного подножия, трубы спускаются от вентиляции.
	var k := Kit.new()
	k.box("concrete", Vector3(3, 0.2, 0), Vector3(8.0, 0.4, 11.0))
	for i in lvl:
		var z := -3.4 + i * 3.4
		k.box("white", Vector3(1.6, 1.9, z), Vector3(4.2, 3.0, 2.6))
		for f in 8:
			k.box("steel", Vector3(0.0 + f * 0.46, 1.9, z + 1.36), Vector3(0.1, 2.4, 0.1))
		k.cyl("dark", Vector3(1.6, 3.5, z), 1.0, 0.24, "y", 18)
		var fan := Kit.new()
		for b in 4:
			fan.box("grey", Vector3.ZERO, Vector3(1.7, 0.06, 0.26), Vector3(0, b * 45.0, 0))
		view.spinners.append({"node": fan.put(root, Vector3(1.6, 3.7, z)), "axis": Vector3.UP, "speed": 7.0})
	k.put(root)
	# Теплотрасса по склону к оголовку.
	var p := Kit.new()
	var top := Vector3(Layout.VENT_X, Layout.height(Layout.VENT_X, -2) + 1.4, -2.4)
	var prev := top
	for i in range(1, 11):
		var q := top.lerp(Vector3(45.5, 0, -20), i / 10.0)
		q.y = Layout.height(q.x, q.z) + 0.7
		p.beam("grey", prev, q, 0.8)
		p.box("concrete_dark", q - Vector3(0, 0.6, 0), Vector3(0.4, 1.2, 0.4))
		prev = q
	p.beam("grey", prev, Vector3(46.5, 1.8, -23), 0.8)
	p.put(root, -root.position)
	if lvl > 1:
		var g := Kit.new()
		for i in (1 if lvl == 2 else 2):
			var c := Vector3(9.5, 0, -8.0 - i * 6.0)
			g.box("plant", c + Vector3(0, 0.55, -1.2), Vector3(8.4, 0.7, 1.1))
			g.box("plant", c + Vector3(0, 0.55, 1.2), Vector3(8.4, 0.7, 1.1))
			g.box("dirt", c + Vector3(0, 0.12, 0), Vector3(9.0, 0.24, 4.6))
			g.box("greenhouse", c + Vector3(0, 1.3, 0), Vector3(9.0, 2.2, 4.6))
			g.prism("greenhouse", c + Vector3(0, 3.1, 0), Vector3(4.6, 1.4, 9.0), Vector3(0, 90, 0))
			for r in 5:
				g.box("white", c + Vector3(-4.5 + r * 2.25, 1.3, 2.32), Vector3(0.1, 2.3, 0.1))
				g.box("white", c + Vector3(-4.5 + r * 2.25, 1.3, -2.32), Vector3(0.1, 2.3, 0.1))
			Interiors.lamp(root, c + Vector3(0, 2.0, 0), Color(1.0, 0.65, 0.85), 7.0, 1.6)
		g.put(root)


static func _snowplow(root: Node3D, lvl: int) -> void:
	var k := Kit.new()
	building(k, Vector3(0, 0, -1.6), Vector3(12.0, 4.6, 6.4), "grey", "orange")
	for i in 3:
		shutter(k, Vector3(-3.9 + i * 3.9, 0, 1.62), 3.0, 3.4, "white" if i else "dark")
	k.cone("line", Vector3(5.4, 1.2, 4.2), 2.2, 0.0, 2.4)
	k.put(root)
	sign_text(root, "ДОРОЖНАЯ СЛУЖБА", Vector3(0, 4.15, 1.7), 0.62, Color(0.15, 0.16, 0.18))
	for i in lvl:
		var p := MeshInstance3D.new()
		p.mesh = Vehicles.mesh("plow")
		p.position = Vector3(-4.5 + i * 4.0, 0, 4.6)
		root.add_child(p)


static func _logistics(root: Node3D, lvl: int) -> void:
	var k := Kit.new()
	# Велопарковка, навес и карта маршрута; сама дорожка идёт вдоль шоссе.
	k.box("teal", Vector3(0, 0.05, 13.3), Vector3(35.6, 0.08, 1.7))
	for i in 9:
		k.box("line", Vector3(-16 + i * 4.0, 0.1, 13.3), Vector3(1.2, 0.02, 0.1))
	k.at(Vector3(-9, 0, 9.6))
	k.box("steel", Vector3(0, 2.7, 0), Vector3(6.4, 0.14, 2.4), Vector3(5, 0, 0))
	for x in [-3, 3]:
		k.box("steel", Vector3(x, 1.35, -0.9), Vector3(0.12, 2.7, 0.12))
	for i in 6:
		k.cyl("dark", Vector3(-2.5 + i, 0.4, 0.45), 0.36, 0.06, "x", 12)
		k.cyl("dark", Vector3(-2.5 + i, 0.4, -0.55), 0.36, 0.06, "x", 12)
		k.beam(["red", "blue", "yellow"][i % 3], Vector3(-2.5 + i, 0.4, 0.45), Vector3(-2.5 + i, 0.85, -0.3), 0.08)
	k.at(Vector3.ZERO)
	if lvl > 1:
		building(k, Vector3(3, 0, -4.0), Vector3(18, 5.6, 9.0), "white", "steel")
		k.box("teal", Vector3(3, 5.0, 0.56), Vector3(18.05, 0.8, 0.06))
		for i in 4:
			shutter(k, Vector3(-3.6 + i * 4.4, 0.5, 0.55), 3.2, 3.2, "grey")
			k.box("tire", Vector3(-3.6 + i * 4.4, 0.5, 0.8), Vector3(3.4, 0.4, 0.3))
		var cs: Array[String] = ["red", "blue", "orange", "teal", "grey", "olive"]
		for i in 7:
			k.box(cs[i % 6], Vector3(-11.2, 1.25 + (i / 4) * 2.45, -8.0 + (i % 4) * 2.7), Vector3(5.8, 2.4, 2.4))
	k.put(root)
	if lvl > 1:
		sign_text(root, "ПЕРЕВАЛ ЛОГИСТИК", Vector3(3, 5.0, 0.64), 0.6)
		for i in 2:
			var t := MeshInstance3D.new()
			t.mesh = Vehicles.mesh("truck_b" if i else "truck_a")
			t.position = Vector3(0.8 + i * 4.4, 0, 5.4)
			t.rotation.y = PI
			root.add_child(t)


static func _runway(root: Node3D) -> void:
	var k := Kit.new()
	for s in [-1, 1]:
		for i in 4:
			k.box("line", Vector3(s * 26.0, 0.12, -2.9 + i * 1.9), Vector3(3.6, 0.02, 0.8))
	for i in 7:
		k.box("line", Vector3(-18 + i * 6.0, 0.12, 0), Vector3(3.0, 0.02, 0.36))
	for i in 15:
		for s in [-1, 1]:
			k.box("g_blue" if i % 14 else "g_green", Vector3(-28 + i * 4.0, 0.22, s * 4.4), Vector3(0.26, 0.26, 0.26))
	k.put(root)


static func _sto(root: Node3D, lvl: int) -> void:
	var k := Kit.new()
	# Навес с колонками.
	k.at(Vector3(-6.5, 0, 4.4))
	k.box("white", Vector3(0, 4.3, 0), Vector3(11.0, 0.5, 5.6))
	k.box("red", Vector3(0, 4.3, 2.83), Vector3(11.0, 0.52, 0.08))
	k.box("g_window", Vector3(0, 4.02, 0), Vector3(8.0, 0.06, 2.6))
	for x in [-3.6, 0, 3.6]:
		k.box("grey", Vector3(x, 2.05, 0), Vector3(0.3, 4.1, 0.3))
		k.box("concrete", Vector3(x, 0.12, 0), Vector3(1.4, 0.24, 3.0))
		k.box("red", Vector3(x + 0.35, 0.95, 0.8), Vector3(0.55, 1.4, 0.45))
		k.box("g_screen", Vector3(x + 0.35, 1.3, 1.04), Vector3(0.4, 0.3, 0.04))
	k.at(Vector3.ZERO)
	# Боксы СТО.
	building(k, Vector3(6.4, 0, -2.6), Vector3(12.0, 4.8, 7.0), "white", "red")
	for i in 3:
		shutter(k, Vector3(2.4 + i * 3.6, 0, 0.92), 2.8, 3.3, "grey" if i != 1 else "dark")
	k.cyl("steel", Vector3(13.0, 4.4, 5.8), 0.16, 8.8, "y", 8)
	k.box("red", Vector3(13.0, 8.2, 5.8), Vector3(2.6, 2.6, 0.4))
	for i in 5:
		k.cyl("tire", Vector3(12.9, 0.3 + (i % 3) * 0.4, -1.4 + (i / 3) * 1.4), 0.62, 0.36, "y", 12)
	if lvl > 1:
		building(k, Vector3(-6.6, 0, -4.0), Vector3(10.5, 4.2, 4.6), "blue", "grey")
		k.box("glass", Vector3(-6.6, 1.9, -1.66), Vector3(9.0, 2.9, 0.08))
		for i in 3:
			k.cyl("teal", Vector3(-9.6 + i * 3.0, 1.6, -1.5), 0.32, 2.8, "y", 10)
	if lvl > 2:
		building(k, Vector3(2.0, 0, -10.5), Vector3(24.0, 7.0, 5.0), "sand", "wood")
		for fl in 2:
			for i in 9:
				k.box("g_window" if (i * 5 + fl * 3) % 4 else "glass", Vector3(-8.4 + i * 2.6, 2.0 + fl * 3.1, -7.96), Vector3(1.4, 1.5, 0.08))
		k.box("wood", Vector3(2.0, 3.7, -7.6), Vector3(24.0, 0.18, 1.0))
	k.put(root)
	sign_text(root, "СТО", Vector3(6.4, 4.25, 0.98), 0.8, Color(0.75, 0.16, 0.12))
	sign_text(root, "24", Vector3(13.0, 8.2, 6.05), 1.5)
	if lvl > 1:
		sign_text(root, "МОЙКА", Vector3(-6.6, 3.75, -1.62), 0.62)
	if lvl > 2:
		sign_text(root, "МОТЕЛЬ «ПЕРЕВАЛ»", Vector3(2.0, 7.9, -7.9), 1.0, Color(1.0, 0.78, 0.45))
	Interiors.lamp(root, Vector3(-6.5, 3.4, 4.6), Color(1.0, 0.9, 0.75), 9.0, 1.5)


## Навес с пилой, штабеля брёвен и досок; второй уровень — ещё навес и кран.
static func _sawmill(root: Node3D, lvl: int, view: WorldView) -> void:
	var k := Kit.new()
	for i in lvl:
		k.at(Vector3(-5.5 + i * 11.5, 0, -1.6))
		for x in [-4.2, 0.0, 4.2]:
			for z in [-2.4, 2.4]:
				k.box("wood", Vector3(x, 1.9, z), Vector3(0.3, 3.8, 0.3))
		k.prism("steel" if i else "red", Vector3(0, 4.6, 0), Vector3(6.4, 1.6, 9.6), Vector3(0, 90, 0))
		k.box("steel", Vector3(0, 1.0, 0), Vector3(7.4, 0.3, 1.5))
		for x in [-3.0, 3.0]:
			k.box("dark", Vector3(x, 0.45, 0), Vector3(0.3, 0.9, 1.3))
		k.cyl("wood", Vector3(-1.6, 1.5, 0), 0.42, 4.2, "x", 9)
		var saw := Kit.new()
		saw.cyl("grey", Vector3.ZERO, 1.0, 0.07, "z", 20)
		saw.box("dark", Vector3.ZERO, Vector3(1.5, 0.14, 0.12))
		view.spinners.append({"node": saw.put(root, Vector3(-4.6 + i * 11.5, 1.6, -1.1)), "axis": Vector3.BACK, "speed": 11.0})
	k.at(Vector3.ZERO)
	# Брёвна пирамидой и доски на прокладках.
	for s in (2 if lvl == 1 else 3):
		for row in 3:
			for i in 4 - row:
				k.cyl("wood" if (i + row) % 2 else "dirt", Vector3(-8.0 + s * 7.2, 0.42 + row * 0.7, 3.2 + i * 0.84 + row * 0.42), 0.42, 5.6, "x", 8)
	for s in lvl + 1:
		for row in 4:
			k.box("sand" if row % 2 else "wood", Vector3(8.6 - s * 0.2, 0.3 + row * 0.42, 1.4 + s * 2.4), Vector3(4.6, 0.3, 1.8))
	building(k, Vector3(-10.0, 0, -4.8), Vector3(3.4, 2.7, 2.6), "green", "grey")
	k.box("g_window", Vector3(-10.0, 1.6, -3.47), Vector3(1.2, 0.8, 0.05))
	k.cone("sand", Vector3(1.2, 0.9, -5.0), 1.8, 0.1, 1.8, Vector3.ZERO, 10)
	if lvl > 1:
		k.box("yellow", Vector3(0.2, 3.6, 5.0), Vector3(0.4, 7.2, 0.4))
		k.beam("yellow", Vector3(-4.0, 7.2, 5.0), Vector3(6.4, 7.6, 5.0), 0.35)
		k.box("dark", Vector3(4.8, 5.8, 5.0), Vector3(0.08, 3.2, 0.08))
		k.cyl("wood", Vector3(4.8, 4.1, 5.0), 0.4, 4.2, "z", 8)
	k.put(root)
	sign_text(root, "ЛЕСОПИЛКА", Vector3(-5.5, 3.1, 1.0), 0.95)


## Гряды с саженцами: мелкие впереди, подросшие сзади.
static func _nursery(root: Node3D, lvl: int) -> void:
	var k := Kit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for z in (3 if lvl == 1 else 5):
		var y := 3.6 - z * 2.0
		k.box("dirt", Vector3(-1.5, 0.14, y), Vector3(15.0, 0.28, 1.2))
		for i in 11:
			var h := 0.7 + z * 0.35 + rng.randf() * 0.3
			k.cone("plant" if (i + z) % 3 else "green", Vector3(-8.4 + i * 1.4, 0.2 + h * 0.6, y), h * 0.42, 0.0, h * 1.3, Vector3.ZERO, 6)
	for x in ([7.8] if lvl == 1 else [7.8, -7.0]):
		var c := Vector3(x, 0, 0.6 if x > 0.0 else -6.6)
		k.box("greenhouse", c + Vector3(0, 1.0, 0), Vector3(3.6, 2.0, 7.0 if x > 0.0 else 2.6))
		k.box("plant", c + Vector3(0, 0.5, 0), Vector3(2.6, 0.8, 6.0 if x > 0.0 else 1.8))
		for s in [-1.8, 0.0, 1.8]:
			k.box("white", c + Vector3(s, 2.05, 0), Vector3(0.12, 0.12, 7.0 if x > 0.0 else 2.6))
	k.cyl("teal", Vector3(8.4, 3.1, -4.4), 1.1, 1.8, "y", 14)
	for x in [-0.7, 0.7]:
		for z in [-0.7, 0.7]:
			k.box("steel", Vector3(8.4 + x, 1.1, -4.4 + z), Vector3(0.16, 2.2, 0.16))
	k.put(root)
	sign_text(root, "ПИТОМНИК", Vector3(7.8, 2.6, 4.2), 0.7)


static func _crusher(root: Node3D, lvl: int, view: WorldView) -> void:
	var k := Kit.new()
	var lines := 1 if lvl < 2 else 2
	for i in lines:
		k.at(Vector3(0, 0, 3.2 - i * 8.6))
		# Бункер и дробилка на раме.
		for x in [-3.4, 0.4]:
			for z in [-1.6, 1.6]:
				k.box("steel", Vector3(x, 1.7, z), Vector3(0.3, 3.4, 0.3))
		k.box("orange", Vector3(-1.5, 4.2, 0), Vector3(5.0, 1.8, 3.6))
		k.cone("yellow", Vector3(-1.8, 6.2, 0), 1.7, 3.1, 2.2, Vector3.ZERO, 4)
		k.cyl("dark", Vector3(-0.4, 4.2, 1.95), 1.0, 0.35, "z", 18)
		k.box("steel", Vector3(-1.5, 3.3, 2.3), Vector3(5.6, 0.12, 1.0))
		for x in [-4.2, -1.5, 1.2]:
			k.box("yellow", Vector3(x, 3.85, 2.75), Vector3(0.07, 1.0, 0.07))
		k.box("yellow", Vector3(-1.5, 4.35, 2.75), Vector3(5.6, 0.07, 0.07))
		# Наклонные конвейеры.
		k.beam("steel", Vector3(0.5, 2.4, 0), Vector3(9.0, 6.2, 0), 0.9)
		k.beam("tire", Vector3(0.5, 2.95, 0), Vector3(9.0, 6.75, 0), 0.5)
		k.beam("steel", Vector3(6.4, 0, -0.9), Vector3(6.4, 4.8, 0), 0.22)
		k.beam("steel", Vector3(6.4, 0, 0.9), Vector3(6.4, 4.8, 0), 0.22)
		k.cone("gravel", Vector3(9.8, 1.9, 0), 3.4, 0.2, 3.8, Vector3.ZERO, 12)
		var fly := Kit.new()
		fly.cyl("yellow", Vector3.ZERO, 0.8, 0.12, "z", 6)
		fly.box("dark", Vector3(0, 0, 0.08), Vector3(1.4, 0.16, 0.06))
		view.spinners.append({"node": fly.put(root, Vector3(-0.4, 4.2, 3.2 - i * 8.6 + 2.2)), "axis": Vector3.BACK, "speed": 6.0})
	k.at(Vector3.ZERO)
	if lvl > 2:
		k.at(Vector3(-9.6, 0, -5.0))
		for x in [-1.8, 1.8]:
			for z in [-1.8, 1.8]:
				k.box("steel", Vector3(x, 4.2, z), Vector3(0.3, 8.4, 0.3))
		k.box("teal", Vector3(0, 8.8, 0), Vector3(4.6, 2.4, 4.6))
		k.box("orange", Vector3(0, 6.4, 0), Vector3(4.0, 0.6, 4.0), Vector3(0, 0, 9))
		k.beam("steel", Vector3(0, 9.6, 0), Vector3(8.0, 5.0, -0.4), 0.8)
		k.at(Vector3.ZERO)
	# Бытовка и экскаватор.
	building(k, Vector3(-8.4, 0, 5.4), Vector3(4.6, 2.6, 2.4), "blue", "grey")
	k.box("g_window", Vector3(-8.4, 1.6, 6.63), Vector3(1.4, 0.8, 0.05))
	k.put(root)
	var e := MeshInstance3D.new()
	e.mesh = excavator()
	e.position = Vector3(-6.6, 0, 1.0)
	e.rotation.y = deg_to_rad(-25)
	root.add_child(e)
	view.movers.append({"node": e, "axis": Vector3.UP, "from": -0.9, "to": 0.5, "speed": 0.25, "t": 0.0, "spin": true})
	var dust := particles(Color(0.62, 0.58, 0.52, 0.35), 26, 2.6, Vector3(0.6, 1.0, 0.2), 1.5)
	dust.position = Vector3(-1.5, 6.8, 3.2)
	root.add_child(dust)
	view.dust = dust


static func excavator() -> Mesh:
	var k := Kit.new()
	for s in [-1.0, 1.0]:
		k.box("tire", Vector3(0, 0.45, s), Vector3(3.8, 0.9, 0.7))
	k.box("yellow", Vector3(-0.3, 1.6, 0), Vector3(3.0, 1.3, 2.3))
	k.box("glass", Vector3(0.6, 2.5, 0.65), Vector3(1.3, 1.4, 1.0))
	k.beam("yellow", Vector3(1.1, 2.0, -0.3), Vector3(3.8, 4.6, -0.3), 0.5)
	k.beam("yellow", Vector3(3.8, 4.6, -0.3), Vector3(5.4, 2.0, -0.3), 0.4)
	k.box("dark", Vector3(5.2, 1.5, -0.3), Vector3(1.1, 1.0, 1.3), Vector3(0, 0, 25))
	return k.mesh()


static func particles(c: Color, amount: int, life: float, dir: Vector3, size: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.direction = dir
	p.spread = 14.0
	p.initial_velocity_min = 1.4
	p.initial_velocity_max = 2.6
	p.gravity = Vector3(0.35, 0.25, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(1, 1.0))
	p.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(c.r, c.g, c.b, 0.0))
	fade.set_color(1, Color(c.r, c.g, c.b, 0.0))
	fade.add_point(0.15, c)
	p.color_ramp = fade
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true # иначе невылетевшие частицы видны в полный размер
	m.vertex_color_use_as_albedo = true
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(1, 1, 1, 0))
	g.gradient = gr
	m.albedo_texture = g
	q.material = m
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## Отвал породы: набор конусов, растёт вместе с тоннажем.
static func spoil_heap() -> Node3D:
	var root := Node3D.new()
	var k := Kit.new()
	k.cone("gravel", Vector3(0, 1.5, 0), 5.2, 0.4, 3.0, Vector3.ZERO, 11)
	k.cone("rock", Vector3(-3.6, 1.0, 1.8), 3.6, 0.3, 2.0, Vector3.ZERO, 9)
	k.cone("dirt", Vector3(3.4, 1.1, -1.4), 3.8, 0.3, 2.2, Vector3.ZERO, 10)
	k.put(root).name = "Heap"
	var t := Kit.new()
	t.cone("tarp", Vector3(0, 1.62, 0), 5.5, 0.5, 3.2, Vector3.ZERO, 11)
	t.cone("olive", Vector3(-3.6, 1.1, 1.8), 3.9, 0.4, 2.2, Vector3.ZERO, 9)
	t.cone("tarp", Vector3(3.4, 1.2, -1.4), 4.1, 0.4, 2.4, Vector3.ZERO, 10)
	t.put(root).name = "Tarp"
	return root


## Леса, забор и кран на время стройки.
static func scaffold(size: Vector3) -> Node3D:
	var root := Node3D.new()
	var k := Kit.new()
	var hx := size.x / 2
	var hz := size.z / 2
	var h := minf(size.y, 7.0)
	var nx := maxi(2, int(size.x / 4.0))
	for i in nx + 1:
		var x := -hx + size.x * i / nx
		for z in [-hz, hz]:
			k.box("orange", Vector3(x, h / 2, z), Vector3(0.12, h, 0.12))
	for y in [h * 0.5, h]:
		for z in [-hz, hz]:
			k.box("orange", Vector3(0, y, z), Vector3(size.x, 0.1, 0.1))
			k.box("wood", Vector3(0, y - 0.1, z), Vector3(size.x, 0.08, 0.8))
		for x in [-hx, hx]:
			k.box("orange", Vector3(x, y, 0), Vector3(0.1, 0.1, size.z))
	k.at(Vector3(hx + 0.6, 0, -hz))
	k.box("concrete", Vector3(0, 0.4, 0), Vector3(2.0, 0.8, 2.0))
	k.box("yellow", Vector3(0, 7.5, 0), Vector3(0.55, 15.0, 0.55))
	k.put(root)
	var j := Kit.new()
	j.box("yellow", Vector3(-4.0, 0, 0), Vector3(12.0, 0.45, 0.45))
	j.box("concrete_dark", Vector3(2.4, -0.4, 0), Vector3(1.4, 1.1, 0.9))
	j.beam("yellow", Vector3(0, 1.8, 0), Vector3(-9.5, 0.2, 0), 0.1)
	j.box("yellow", Vector3(0, 0.9, 0), Vector3(0.4, 1.8, 0.4))
	j.box("dark", Vector3(-7.5, -2.6, 0), Vector3(0.05, 5.0, 0.05))
	j.box("wood", Vector3(-7.5, -5.3, 0), Vector3(1.6, 0.5, 1.0))
	j.put(root, Vector3(hx + 0.6, 15.0, -hz)).name = "Jib"
	return root


static func cargo_plane() -> Node3D:
	var root := Node3D.new()
	var k := Kit.new()
	k.cyl("olive", Vector3(0, 2.4, 0), 1.35, 10.0, "x", 14)
	k.cone("olive", Vector3(5.8, 2.3, 0), 1.35, 0.45, 1.8, Vector3(0, 0, -90), 14)
	k.cone("olive", Vector3(-6.6, 2.9, 0), 0.5, 1.35, 3.4, Vector3(0, 0, -76), 14)
	k.box("glass", Vector3(5.5, 2.95, 0), Vector3(1.1, 0.55, 1.6))
	k.box("olive_dark", Vector3(0.6, 3.8, 0), Vector3(2.5, 0.26, 17.0))
	k.box("olive_dark", Vector3(-7.4, 5.0, 0), Vector3(1.7, 3.4, 0.24))
	k.box("olive_dark", Vector3(-7.6, 6.6, 0), Vector3(1.6, 0.2, 6.4))
	for s in [-1, 1]:
		k.cyl("grey", Vector3(1.4, 3.4, s * 4.2), 0.5, 2.6, "x", 12)
		k.box("dark", Vector3(-0.4, 0.8, s * 1.2), Vector3(1.8, 0.7, 0.5))
		k.cyl("tire", Vector3(0.2, 0.45, s * 1.3), 0.45, 0.35, "z", 10)
		k.cyl("tire", Vector3(-1.0, 0.45, s * 1.3), 0.45, 0.35, "z", 10)
		k.box("g_red" if s < 0 else "g_green", Vector3(0.6, 3.8, s * 8.5), Vector3(0.3, 0.2, 0.2))
	k.cyl("tire", Vector3(4.4, 0.4, 0), 0.4, 0.4, "z", 10)
	k.box("dark", Vector3(4.4, 0.9, 0), Vector3(0.2, 1.0, 0.2))
	k.put(root)
	for s in [-1, 1]:
		var p := Kit.new()
		for b in 3:
			p.box("dark", Vector3.ZERO, Vector3(0.06, 3.6, 0.22), Vector3(b * 60.0, 0, 0))
		p.put(root, Vector3(2.8, 3.4, s * 4.2)).name = "Prop%d" % s
	return root


static func drone() -> Node3D:
	var root := Node3D.new()
	var k := Kit.new()
	k.box("dark", Vector3.ZERO, Vector3(2.2, 0.6, 1.3))
	k.ball("glass", Vector3(0.4, -0.45, 0), Vector3(0.8, 0.7, 0.8))
	k.box("g_red", Vector3(-0.9, 0.34, 0), Vector3(0.3, 0.12, 0.3))
	for x in [-1.6, 1.6]:
		for z in [-1.6, 1.6]:
			k.beam("steel", Vector3.ZERO, Vector3(x, 0.15, z), 0.16)
			k.cyl("grey", Vector3(x, 0.35, z), 0.95, 0.05, "y", 14)
	k.put(root)
	var c := Kit.new()
	c.cone("cone", Vector3(0, -11, 0), 6.5, 0.3, 21.0, Vector3.ZERO, 20)
	c.put(root, Vector3.ZERO, false)
	return root
