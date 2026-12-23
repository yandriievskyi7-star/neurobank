class_name Interiors
extends RefCounted
## Обстановка подземных залов. Локальные координаты: x 0..w, y 0..h, z 0..−13 (вглубь).

const D := Layout.ROOM_DEPTH


## Возвращает узел зала; людей и подвижные части кладёт в списки view.
static func build(id: String, lvl: int, view: WorldView, open_right: bool) -> Node3D:
	var r: Rect2 = Layout.ROOMS[id]
	var root := Node3D.new()
	root.position = Vector3(r.position.x, r.position.y, 0)
	var w := r.size.x
	var h := r.size.y
	var k := Kit.new()
	var wall: String = {"medbay": "white", "generator": "concrete_dark", "command": "steel"}.get(id, "wall")
	shell(k, w, h, wall, open_right)
	match id:
		"hangar": _hangar(k, root, w, h, lvl, view)
		"warehouse": _warehouse(k, root, w, h, lvl, view)
		"barracks": _barracks(k, w, h, lvl)
		"canteen": _canteen(k, w, h, lvl)
		"medbay": _medbay(k, w, h, lvl)
		"generator": _generator(k, root, w, h, lvl, view)
		"command": _command(k, w, h)
	k.put(root)
	var light: Color = Layout.LIGHTS[id]
	var n := maxi(1, int(w / 13.0))
	for i in n:
		var l := lamp(root, Vector3(w * (i + 0.5) / n, h - 1.6, -4.0), light, maxf(13.0, w / n * 1.2), 7.5)
		if i == n / 2:
			l.add_to_group("hall_lamp") # на высокой графике одна лампа зала даёт тени
			l.shadow_enabled = view.rich
	return root


static func lamp(parent: Node, pos: Vector3, c: Color, reach: float, energy: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = c
	l.omni_range = reach
	l.light_energy = energy
	l.omni_attenuation = 0.9
	l.light_specular = 0.2
	parent.add_child(l)
	return l


static func shell(k: Kit, w: float, h: float, wall: String, open_right: bool) -> void:
	k.box("floor", Vector3(w / 2, -0.25, -D / 2), Vector3(w + 0.8, 0.5, D))
	k.box("concrete_dark", Vector3(w / 2, h + 0.25, -D / 2), Vector3(w + 0.8, 0.5, D))
	k.box(wall, Vector3(w / 2, h / 2, -D - 0.2), Vector3(w + 0.8, h, 0.4))
	k.box("concrete_dark", Vector3(w / 2, 0.45, -D + 0.06), Vector3(w, 0.9, 0.12))
	for s in [0, 1]:
		var x: float = -0.2 if s == 0 else w + 0.2
		var opened: bool = s == 0 or open_right
		k.box(wall, Vector3(x, h / 2, -9.5), Vector3(0.4, h, 7.0))
		k.box(wall, Vector3(x, (h + 3.6) / 2, -3.0), Vector3(0.4, h - 3.6, 6.0))
		if not opened:
			k.box("steel", Vector3(x, 1.8, -3.0), Vector3(0.3, 3.6, 6.0))
			k.box("yellow", Vector3(x - 0.17, 0.5, -3.0), Vector3(0.04, 0.35, 6.0))
	# Швы бетонной обделки и панели на задней стене.
	var seam := maxi(1, int(h / 2.4))
	for i in range(1, seam + 1):
		k.box("concrete_dark", Vector3(w / 2, h * i / (seam + 1), -D + 0.02), Vector3(w, 0.06, 0.06))
	for i in range(1, int(w / 2.0)):
		k.box("concrete_dark", Vector3(i * 2.0, h / 2, -D + 0.02), Vector3(0.05, h, 0.05))
	# Рёбра и светильники.
	var ribs := maxi(2, int(w / 4.0))
	for i in ribs + 1:
		var x := clampf(w * i / ribs, 0.2, w - 0.2)
		k.box("concrete", Vector3(x, h / 2, -D + 0.12), Vector3(0.4, h, 0.24))
		k.box("concrete", Vector3(x, h - 0.15, -D / 2), Vector3(0.4, 0.3, D))
	k.cyl("steel", Vector3(w / 2, h - 0.7, -D + 0.6), 0.22, w, "x", 8)
	k.cyl("red", Vector3(w / 2, h - 1.25, -D + 0.45), 0.1, w, "x", 6)


static func strips(k: Kit, w: float, h: float, glow: String, step: float) -> void:
	var n := maxi(1, int(w / step))
	for i in n:
		var x := w * (i + 0.5) / n
		k.box("dark", Vector3(x, h - 0.45, -5.5), Vector3(0.5, 0.14, 7.0))
		k.box(glow, Vector3(x, h - 0.55, -5.5), Vector3(0.3, 0.08, 6.6))


static func person(parent: Node, view: WorldView, a: Vector3, b: Vector3, coat: String, speed := 1.1) -> void:
	var k := Kit.new()
	k.box(coat, Vector3(0, 1.13, 0), Vector3(0.28, 0.66, 0.44))
	k.ball("skin", Vector3(0, 1.67, 0), Vector3(0.32, 0.36, 0.32))
	k.ball("yellow" if coat == "orange" else "dark", Vector3(-0.02, 1.76, 0), Vector3(0.37, 0.26, 0.37))
	for s in [-1, 1]:
		k.box(coat, Vector3(0.03, 1.12, s * 0.29), Vector3(0.16, 0.6, 0.14), Vector3(0, 0, s * 14.0))
		k.ball("skin", Vector3(0.03 + s * 0.08, 0.8, s * 0.29), Vector3(0.15, 0.15, 0.15))
	var n := k.put(parent, a)
	for s in [-1, 1]:
		var leg := Kit.new()
		leg.box("dark", Vector3(0, -0.36, 0), Vector3(0.2, 0.78, 0.17))
		leg.box("tire", Vector3(0.06, -0.74, 0), Vector3(0.32, 0.12, 0.18))
		leg.put(n, Vector3(0, 0.82, s * 0.12), false)
	view.walkers.append({"node": n, "a": a, "b": b, "speed": speed, "t": float(view.walkers.size()) * 1.7})


static func _hangar(k: Kit, root: Node3D, w: float, h: float, lvl: int, view: WorldView) -> void:
	strips(k, w, h, "g_cold", 5.0)
	# Разметка пола.
	k.box("yellow", Vector3(w / 2, 0.02, -1.1), Vector3(w - 2, 0.04, 0.18))
	k.box("yellow", Vector3(w / 2, 0.02, -11.9), Vector3(w - 2, 0.04, 0.18))
	for i in 9:
		k.box("line", Vector3(2 + i * 4.0, 0.02, -6.4), Vector3(1.8, 0.04, 0.14))
	# Большие ворота в торце и галерея.
	k.box("steel", Vector3(w / 2, 4.2, -D + 0.3), Vector3(13, 8.2, 0.3))
	for i in 7:
		k.box("concrete_dark", Vector3(w / 2 - 6 + i * 2.0, 4.2, -D + 0.5), Vector3(0.18, 8.2, 0.16))
	k.box("yellow", Vector3(w / 2, 0.5, -D + 0.52), Vector3(13, 0.5, 0.1))
	k.box("g_red", Vector3(w / 2, 8.7, -D + 0.5), Vector3(1.2, 0.25, 0.2))
	k.box("steel", Vector3(5, 6.2, -11.6), Vector3(10, 0.2, 2.2))
	for i in 6:
		k.box("yellow", Vector3(0.4 + i * 1.9, 6.75, -10.55), Vector3(0.07, 1.0, 0.07))
	k.box("yellow", Vector3(5, 7.25, -10.55), Vector3(10, 0.07, 0.07))
	k.box("g_window", Vector3(5, 8.4, -D + 0.3), Vector3(7, 1.2, 0.1))
	# Фермы.
	for i in 4:
		var x := 4.5 + i * 9.0
		k.box("steel", Vector3(x, h - 1.0, -D / 2), Vector3(0.25, 0.25, D))
	jet(k, Vector3(10.5, 0, -6.8), 0.0)
	k.at(Vector3.ZERO)
	_cart(k, Vector3(19.5, 0, -3.0))
	_cart(k, Vector3(20.8, 0, -10.2))
	for i in 4:
		k.box(["olive", "blue", "olive_dark", "wood"][i], Vector3(31.0 + (i % 2) * 1.9, 0.6 + (i / 2) * 1.2, -11.2), Vector3(1.7, 1.15, 1.6))
	if lvl > 1:
		jet(k, Vector3(27.0, 0, -6.6), 0.0)
		k.at(Vector3.ZERO)
		k.box("yellow", Vector3(w / 2, h - 1.7, -3.2), Vector3(w - 1, 0.35, 0.35))
		k.box("yellow", Vector3(w / 2, h - 1.7, -10.4), Vector3(w - 1, 0.35, 0.35))
		var c := Kit.new()
		c.box("orange", Vector3(0, h - 1.35, -6.8), Vector3(1.4, 0.7, 7.8))
		c.box("dark", Vector3(0, h - 2.2, -6.0), Vector3(1.0, 0.8, 1.0))
		c.cyl("dark", Vector3(0, h - 3.6, -6.0), 0.05, 2.2, "y", 5)
		c.box("yellow", Vector3(0, h - 4.8, -6.0), Vector3(0.4, 0.5, 0.4))
		view.movers.append({"node": c.put(root), "axis": Vector3.RIGHT, "from": 4.0, "to": w - 4.0, "speed": 0.13, "t": 0.0})
	else:
		k.box("olive_dark", Vector3(28, 0.9, -7), Vector3(5.5, 1.5, 2.6))
		k.box("olive", Vector3(27, 2.1, -7), Vector3(2.6, 1.1, 2.3))
		for i in 4:
			k.cyl("tire", Vector3(26 + i * 1.35, 0.5, -5.6), 0.5, 0.4, "z", 10)
	person(root, view, Vector3(4, 0, -4), Vector3(18, 0, -3), "orange")
	person(root, view, Vector3(33, 0, -5), Vector3(22, 0, -3.2), "blue", 0.9)
	person(root, view, Vector3(1.5, 6.3, -11.2), Vector3(8.5, 6.3, -11.2), "olive", 0.7)


## Условный серый борт: фюзеляж, крылья, кили.
static func jet(k: Kit, pos: Vector3, yaw: float) -> void:
	k.at(pos, yaw, 1.22)
	k.box("steel", Vector3(-0.6, 1.85, 0), Vector3(8.4, 1.1, 1.5))
	k.cone("steel", Vector3(4.9, 1.85, 0), 0.66, 0.06, 2.8, Vector3(0, 0, -90), 8)
	k.ball("glass", Vector3(2.5, 2.45, 0), Vector3(2.6, 0.95, 0.9))
	k.box("grey", Vector3(-1.4, 1.85, 0), Vector3(3.4, 0.18, 9.0))
	k.prism("grey", Vector3(1.2, 1.85, 0), Vector3(9.0, 1.9, 0.18), Vector3(90, 90, 0))
	k.box("grey", Vector3(-4.6, 1.9, 0), Vector3(1.7, 0.15, 4.4))
	for s in [-1, 1]:
		k.box("grey", Vector3(-4.2, 3.0, s * 0.95), Vector3(1.7, 1.9, 0.14), Vector3(s * 12, 0, 0))
		k.cyl("dark", Vector3(-5.0, 1.8, s * 0.42), 0.4, 0.8, "x", 10)
		k.box("dark", Vector3(-1.8, 0.75, s * 1.0), Vector3(0.16, 1.3, 0.16))
		k.cyl("tire", Vector3(-1.8, 0.35, s * 1.0), 0.35, 0.25, "z", 10)
	k.box("dark", Vector3(3.0, 0.75, 0), Vector3(0.14, 1.2, 0.14))
	k.cyl("tire", Vector3(3.0, 0.3, 0), 0.3, 0.22, "z", 10)


static func _cart(k: Kit, p: Vector3) -> void:
	k.box("yellow", p + Vector3(0, 0.7, 0), Vector3(1.9, 0.7, 1.1))
	k.box("dark", p + Vector3(0.3, 1.2, 0), Vector3(0.9, 0.35, 0.8))
	for s in [-0.6, 0.6]:
		k.cyl("tire", p + Vector3(s, 0.25, 0.5), 0.25, 0.2, "z", 8)


static func _warehouse(k: Kit, root: Node3D, w: float, h: float, lvl: int, view: WorldView) -> void:
	strips(k, w, h, "g_warm", 5.0)
	var crates: Array[String] = ["wood", "olive", "blue", "sand", "olive_dark", "teal"]
	var rows := [-11.4] if lvl == 1 else [-11.4, -7.6]
	for z: float in rows:
		for x in [1.2, 5.6, 10.0, 14.4, 18.8]:
			for zz in [-0.8, 0.8]:
				k.box("orange", Vector3(x, 3.1, z + zz), Vector3(0.16, 6.2, 0.16))
		for shelf in 3:
			var y := 0.25 + shelf * 2.1
			k.box("blue", Vector3(w / 2, y, z), Vector3(17.6, 0.14, 1.8))
			for i in 8:
				var pick := (i * 7 + shelf * 5 + int(-z)) % 9
				if pick == 8:
					continue
				k.box(crates[pick % 6], Vector3(2.3 + i * 2.2, y + 0.75, z), Vector3(1.5, 1.1 + 0.3 * (pick % 2), 1.4))
	for i in 5:
		k.cyl("teal" if i % 2 == 0 else "red", Vector3(16.5 + (i % 3) * 0.95, 0.6, -2.3 - (i / 3) * 0.95), 0.42, 1.2, "y", 10)
	k.box("yellow", Vector3(w / 2, 0.02, -5.0), Vector3(w - 1, 0.04, 0.14))
	# Погрузчик.
	var f := Kit.new()
	f.box("yellow", Vector3(0, 0.7, 0), Vector3(1.9, 0.8, 1.1))
	f.box("dark", Vector3(-0.3, 2.1, 0), Vector3(1.0, 0.1, 1.0))
	for s in [-0.45, 0.45]:
		f.box("dark", Vector3(-0.7, 1.6, s), Vector3(0.08, 1.0, 0.08))
		f.box("steel", Vector3(1.05, 1.3, s * 0.7), Vector3(0.12, 2.6, 0.12))
		f.cyl("tire", Vector3(0.6, 0.3, s * 1.15), 0.3, 0.2, "z", 8)
		f.cyl("tire", Vector3(-0.6, 0.3, s * 1.15), 0.3, 0.2, "z", 8)
	f.box("wood", Vector3(1.85, 0.9, 0), Vector3(1.2, 1.0, 1.1))
	view.movers.append({"node": f.put(root, Vector3(0, 0, -3.6)), "axis": Vector3.RIGHT, "from": 3.0, "to": 13.5, "speed": 0.22, "t": 0.0, "turn": true})
	person(root, view, Vector3(3, 0, -5.8), Vector3(17, 0, -5.8), "orange")


static func _barracks(k: Kit, w: float, h: float, lvl: int) -> void:
	strips(k, w, h, "g_warm", 6.0)
	k.box("wood", Vector3(w / 2, 0.02, -7), Vector3(w - 0.4, 0.05, 11))
	var n := 4 if lvl == 1 else 6
	for i in n:
		var x := 1.8 + i * (2.65 if lvl > 1 else 3.2)
		for t in 2:
			k.box("steel", Vector3(x, 0.65 + t * 1.7, -10.6), Vector3(1.4, 0.12, 3.6))
			k.box("white", Vector3(x, 0.85 + t * 1.7, -10.6), Vector3(1.3, 0.28, 3.5))
			k.box("olive", Vector3(x, 0.93 + t * 1.7, -9.9), Vector3(1.34, 0.26, 2.1))
		for s in [-0.68, 0.68]:
			for zz in [-8.85, -12.3]:
				k.box("steel", Vector3(x + s, 1.5, zz), Vector3(0.08, 3.0, 0.08))
	for i in 4:
		k.box("blue" if i % 2 == 0 else "teal", Vector3(14.0 + i * 0.75, 1.1, -5.5 - 0.0), Vector3(0.7, 2.2, 0.7))
	k.box("wood", Vector3(5.5, 0.9, -4.0), Vector3(2.6, 0.12, 1.3))
	k.box("dark", Vector3(5.5, 0.45, -4.0), Vector3(0.3, 0.9, 0.3))
	for s in [-1.8, 1.8]:
		k.box("steel", Vector3(5.5 + s, 0.45, -4.0), Vector3(0.6, 0.12, 0.6))
	if lvl > 1:
		k.box("dark", Vector3(10.5, 3.2, -D + 0.25), Vector3(2.6, 1.5, 0.12))
		k.box("g_screen", Vector3(10.5, 3.2, -D + 0.34), Vector3(2.4, 1.3, 0.05))
		k.box("red", Vector3(10.2, 0.45, -4.2), Vector3(2.8, 0.8, 1.1))


static func _canteen(k: Kit, w: float, h: float, lvl: int) -> void:
	strips(k, w, h, "g_warm", 5.0)
	k.box("steel", Vector3(5.2, 0.6, -9.6), Vector3(9.0, 1.2, 1.0))
	k.box("white", Vector3(5.2, 1.25, -9.6), Vector3(9.2, 0.12, 1.2))
	k.box("steel", Vector3(5.2, 1.1, -12.3), Vector3(9.0, 2.2, 1.0))
	k.box("dark", Vector3(4.0, 4.2, -12.0), Vector3(4.0, 0.9, 1.6))
	for i in 5:
		k.cyl("grey", Vector3(1.8 + i * 1.6, 1.55, -9.6), 0.36, 0.5, "y", 10)
	k.box("g_window", Vector3(12.8, 4.3, -D + 0.3), Vector3(3.6, 1.6, 0.1))
	for i in (3 if lvl == 1 else 4):
		for j in 2:
			var c := Vector3(2.4 + i * (4.6 if lvl == 1 else 3.7), 0, -6.6 + j * 3.4)
			k.box("wood", c + Vector3(0, 0.95, 0), Vector3(2.4, 0.12, 1.0))
			k.box("dark", c + Vector3(0, 0.45, 0), Vector3(1.6, 0.9, 0.12))
			for s in [-0.95, 0.95]:
				k.box("teal", c + Vector3(0, 0.5, s), Vector3(2.4, 0.1, 0.4))
			k.box("white", c + Vector3(-0.6, 1.04, 0.1), Vector3(0.5, 0.05, 0.4))
			k.box("orange", c + Vector3(0.6, 1.04, -0.1), Vector3(0.5, 0.05, 0.4))
	if lvl > 1:
		k.box("plant", Vector3(15.2, 1.4, -11.8), Vector3(0.9, 1.6, 0.9))
		k.box("concrete", Vector3(15.2, 0.35, -11.8), Vector3(1.0, 0.7, 1.0))


static func _medbay(k: Kit, w: float, h: float, lvl: int) -> void:
	strips(k, w, h, "g_cold", 4.0)
	k.box("white", Vector3(w / 2, 0.02, -D / 2), Vector3(w - 0.3, 0.05, D - 0.4))
	for i in (2 if lvl == 1 else 3):
		var x := 2.0 + i * 3.6
		k.box("steel", Vector3(x, 0.7, -10.0), Vector3(1.5, 0.14, 3.4))
		k.box("white", Vector3(x, 0.95, -10.0), Vector3(1.4, 0.36, 3.2))
		k.box("teal", Vector3(x, 1.12, -9.3), Vector3(1.44, 0.12, 1.8))
		k.box("teal", Vector3(x + 1.75, 1.9, -10.3), Vector3(0.07, 2.6, 3.6))
		k.box("g_green", Vector3(x - 0.2, 2.6, -D + 0.32), Vector3(0.9, 0.55, 0.08))
	k.box("red", Vector3(w - 2.2, 5.4, -D + 0.3), Vector3(1.6, 0.5, 0.1))
	k.box("red", Vector3(w - 2.2, 5.4, -D + 0.3), Vector3(0.5, 1.6, 0.1))
	k.box("white", Vector3(9.6, 0.6, -4.0), Vector3(3.0, 1.2, 0.9))
	k.box("g_screen", Vector3(9.8, 1.6, -4.2), Vector3(1.0, 0.7, 0.08))
	if lvl > 1:
		k.cyl("grey", Vector3(4.0, 1.5, -5.0), 1.2, 0.9, "z", 16)
		k.box("white", Vector3(4.0, 0.9, -4.0), Vector3(1.0, 0.25, 3.4))


static func _generator(k: Kit, root: Node3D, w: float, h: float, lvl: int, view: WorldView) -> void:
	strips(k, w, h, "g_amber", 6.0)
	for i in lvl:
		var x := 3.2 + i * 5.2
		k.box("concrete", Vector3(x, 0.4, -6.5), Vector3(3.4, 0.8, 8.0))
		k.cyl("teal", Vector3(x, 2.3, -7.4), 1.5, 5.2, "z", 18)
		k.cyl("steel", Vector3(x, 2.3, -4.2), 1.15, 1.3, "z", 18)
		k.cyl("yellow", Vector3(x, 2.3, -3.5), 1.2, 0.16, "z", 18)
		k.cyl("steel", Vector3(x, 5.4, -9.0), 0.5, 4.2, "y", 12)
		k.box("dark", Vector3(x + 1.0, 1.4, -2.8), Vector3(0.7, 1.4, 0.5))
		k.box("g_green", Vector3(x + 1.0, 1.7, -2.53), Vector3(0.4, 0.2, 0.04))
		var f := Kit.new()
		for b in 6:
			f.box("dark", Vector3.ZERO, Vector3(2.0, 0.22, 0.08), Vector3(0, 0, b * 60.0))
		view.spinners.append({"node": f.put(root, Vector3(x, 2.3, -3.38)), "axis": Vector3.BACK, "speed": 9.0})
	# Коллектор к вентиляционному стволу.
	k.cyl("steel", Vector3(w / 2, h - 1.6, -9.0), 0.75, w - 1.0, "x", 14)
	k.beam("steel", Vector3(10.1, h - 1.6, -9.0), Vector3(10.1, h - 1.0, -1.4), 1.2)
	for i in 3:
		k.box("steel", Vector3(15.9, 1.6, -4.0 - i * 2.2), Vector3(1.2, 3.2, 1.9))
		k.box("g_amber", Vector3(15.27, 2.3, -4.0 - i * 2.2), Vector3(0.05, 0.3, 1.0))
	person(root, view, Vector3(1.5, 0, -1.6), Vector3(14, 0, -1.6), "orange", 0.8)


static func _command(k: Kit, w: float, h: float) -> void:
	strips(k, w, h, "g_blue", 8.0)
	k.box("dark", Vector3(w / 2, 4.9, -D + 0.25), Vector3(13.6, 5.2, 0.2))
	k.box("g_screen", Vector3(w / 2, 5.0, -D + 0.4), Vector3(7.4, 4.2, 0.06))
	for i in 3:
		k.box("dark", Vector3(w / 2, 3.6 + i * 1.4, -D + 0.45), Vector3(7.4, 0.05, 0.04))
	for i in 5:
		k.box("dark", Vector3(w / 2 - 3 + i * 1.5, 5.0, -D + 0.45), Vector3(0.05, 4.2, 0.04))
	k.prism("teal", Vector3(w / 2, 4.4, -D + 0.46), Vector3(4.6, 2.2, 0.04))
	for s in [-1, 1]:
		k.box("g_blue", Vector3(w / 2 + s * 5.2, 6.1, -D + 0.4), Vector3(2.4, 1.7, 0.06))
		k.box("g_amber", Vector3(w / 2 + s * 5.2, 3.9, -D + 0.4), Vector3(2.4, 1.3, 0.06))
	for row in 2:
		for i in 4:
			var x := 2.6 + i * 3.6
			var z := -9.2 + row * 3.6
			k.box("steel", Vector3(x, 0.6, z), Vector3(2.8, 1.2, 1.0))
			k.box("g_screen", Vector3(x - 0.65, 1.65, z + 0.1), Vector3(1.0, 0.65, 0.07))
			k.box("g_screen", Vector3(x + 0.65, 1.65, z + 0.1), Vector3(1.0, 0.65, 0.07))
			k.box("dark", Vector3(x, 0.7, z + 1.4), Vector3(0.7, 1.4, 0.6))
			k.ball("skin", Vector3(x, 1.65, z + 1.4), Vector3(0.36, 0.4, 0.36))
	k.cyl("dark", Vector3(w / 2, 0.6, -2.2), 1.5, 1.2, "y", 20)
	k.cyl("g_blue", Vector3(w / 2, 1.24, -2.2), 1.3, 0.06, "y", 20)


# --- Выработки, которые не являются залами ---

static func shaft(root: Node3D) -> void:
	var r := Layout.SHAFT
	var k := Kit.new()
	k.at(Vector3(r.position.x, r.position.y, 0))
	k.box("concrete_dark", Vector3(3, 15.6, -9.2), Vector3(6.8, 31.2, 0.4))
	k.box("floor", Vector3(3, -0.25, -4.5), Vector3(6.8, 0.5, 9.4))
	k.box("concrete_dark", Vector3(3, 31.35, -4.5), Vector3(6.8, 0.3, 9.4))
	for s in [0, 1]:
		var x: float = -0.2 if s == 0 else 6.2
		# Проёмы на отметках −14 и −32.
		k.box("concrete_dark", Vector3(x, 10.8, -4.5), Vector3(0.4, 14.4, 9.4))
		k.box("concrete_dark", Vector3(x, 26.4, -4.5), Vector3(0.4, 9.6, 9.4))
		k.box("concrete_dark", Vector3(x, 1.8, -7.6), Vector3(0.4, 3.6, 3.0))
		k.box("concrete_dark", Vector3(x, 19.8, -7.6), Vector3(0.4, 3.6, 3.0))
		k.box("yellow", Vector3(0.5 + s * 5.0, 15.6, -7.8), Vector3(0.22, 31.0, 0.22))
	k.box("concrete_dark", Vector3(-0.2, 19.8, -3.0), Vector3(0.4, 3.6, 6.2))
	for i in 7:
		k.box("steel", Vector3(3, 3.0 + i * 4.5, -8.7), Vector3(5.6, 0.25, 0.4))
		k.box("g_warm", Vector3(3, 1.6 + i * 4.5, -8.9), Vector3(0.9, 0.18, 0.12))
	k.put(root)


static func shaft_cage() -> MeshInstance3D:
	var k := Kit.new()
	k.box("yellow", Vector3(0, 0.1, 0), Vector3(4.6, 0.25, 5.4))
	k.box("yellow", Vector3(0, 3.6, 0), Vector3(4.6, 0.2, 5.4))
	for x in [-2.2, 2.2]:
		for z in [-2.6, 2.6]:
			k.box("dark", Vector3(x, 1.8, z), Vector3(0.16, 3.6, 0.16))
	k.box("wood", Vector3(-0.8, 0.8, -0.6), Vector3(1.6, 1.2, 1.6))
	k.box("olive", Vector3(1.0, 0.7, 0.6), Vector3(1.4, 1.0, 1.4))
	k.cyl("dark", Vector3(0, 12.0, 0), 0.05, 17.0, "y", 5)
	var mi := MeshInstance3D.new()
	mi.mesh = k.mesh()
	return mi


## Горизонтальный ход между залами.
static func link(root: Node3D, r: Rect2) -> void:
	var k := Kit.new()
	k.at(Vector3(r.position.x, r.position.y, 0))
	var w := r.size.x
	var h := r.size.y
	k.box("floor", Vector3(w / 2, -0.2, -3), Vector3(w, 0.4, 6))
	k.box("concrete_dark", Vector3(w / 2, h + 0.2, -3), Vector3(w, 0.4, 6))
	k.box("concrete", Vector3(w / 2, h / 2, -6.1), Vector3(w, h, 0.2))
	for i in maxi(1, int(w / 4.0)):
		k.box("g_warm", Vector3(w * (i + 0.5) / maxi(1, int(w / 4.0)), h - 0.25, -5.9), Vector3(0.9, 0.14, 0.1))
	k.put(root)


static func lift_shaft(root: Node3D, corridor := true) -> void:
	var r := Layout.LIFT
	var k := Kit.new()
	k.at(Vector3(r.position.x, r.position.y, 0))
	var w := r.size.x
	k.box("floor", Vector3(w / 2, -0.25, -14.2), Vector3(w + 0.8, 0.5, 28.4))
	k.box("concrete_dark", Vector3(w / 2, 15.9, -28.2), Vector3(w + 0.8, 31.8, 0.4))
	k.box("concrete_dark", Vector3(-0.2, 15.9, -14.2), Vector3(0.4, 31.8, 28.4))
	k.box("concrete_dark", Vector3(w + 0.2, 18.9, -14.2), Vector3(0.4, 25.8, 28.4))
	k.box("concrete_dark", Vector3(w + 0.2, 3.0, -20.8), Vector3(0.4, 6.0, 15.2))
	k.box("concrete", Vector3(w / 2, 31.35, -6.8), Vector3(w, 0.4, 13.8))
	for x in [0.35, w - 0.35]:
		for z in [-15.0, -25.0]:
			k.box("yellow", Vector3(x, 15.6, z), Vector3(0.35, 31.0, 0.35))
	for i in 6:
		var y := 3.5 + i * 5.0
		k.box("steel", Vector3(w / 2, y, -27.9), Vector3(w, 0.35, 0.3))
		k.box("g_amber", Vector3(2.0, y + 0.6, -27.8), Vector3(1.2, 0.2, 0.15))
		k.box("g_amber", Vector3(w - 2.0, y + 0.6, -27.8), Vector3(1.2, 0.2, 0.15))
	k.put(root)
	for y in [4.0, 13.0, 22.0]:
		lamp(root, Vector3(r.position.x + w / 2, r.position.y + y, -9.0), Layout.LIGHTS["garage"], 15.0, 1.7)
	if not corridor:
		return
	var c := Layout.LIFT_CORRIDOR
	var q := Kit.new()
	q.at(Vector3(c.position.x, c.position.y, 0))
	q.box("floor", Vector3(c.size.x / 2, -0.25, -6.5), Vector3(c.size.x, 0.5, 13))
	q.box("concrete_dark", Vector3(c.size.x / 2, 6.25, -6.5), Vector3(c.size.x, 0.5, 13))
	q.box("wall", Vector3(c.size.x / 2, 3, -13.1), Vector3(c.size.x, 6, 0.3))
	q.box("yellow", Vector3(c.size.x / 2, 0.03, -4.2), Vector3(c.size.x, 0.04, 0.16))
	q.box("yellow", Vector3(c.size.x / 2, 0.03, -10.0), Vector3(c.size.x, 0.04, 0.16))
	for i in 4:
		q.box("g_warm", Vector3(2.0 + i * 3.8, 5.9, -7), Vector3(1.6, 0.12, 0.4))
	q.put(root)
	lamp(root, Vector3(c.get_center().x, c.end.y - 1.2, -5), Layout.LIGHTS["garage"], 11.0, 2.0)


static func platform() -> MeshInstance3D:
	var k := Kit.new()
	k.cyl("steel", Vector3(0, -0.25, 0), 5.9, 0.5, "y", 36)
	k.cyl("concrete_dark", Vector3(0, 0.02, 0), 5.5, 0.06, "y", 36)
	for i in 12:
		var a := TAU * i / 12.0
		k.box("yellow" if i % 2 == 0 else "dark", Vector3(cos(a) * 5.65, 0.04, sin(a) * 5.65), Vector3(0.35, 0.05, 1.6), Vector3(0, -rad_to_deg(a), 0))
	k.box("yellow", Vector3(-1.8, 0.07, 0), Vector3(0.12, 0.03, 8.6))
	k.box("yellow", Vector3(1.8, 0.07, 0), Vector3(0.12, 0.03, 8.6))
	k.box("dark", Vector3(0, -0.9, 0), Vector3(7, 0.8, 1.2))
	var mi := MeshInstance3D.new()
	mi.mesh = k.mesh()
	return mi


## Тоннель строится по факту проходки: len — готовая часть 0..1.
static func tunnel(root: Node3D, lvl: int) -> void:
	var k := Kit.new()
	var x := Layout.TUNNEL_X
	var h := Layout.TUNNEL_H
	k.box("concrete", Vector3(0, h + 0.2, -6.3), Vector3(x * 2, 0.4, 12.6))
	k.box("wall", Vector3(0, h / 2, -12.7), Vector3(x * 2, h, 0.3))
	k.box("teal", Vector3(0, 1.6, -12.5), Vector3(x * 2, 0.5, 0.08))
	k.box("concrete_dark", Vector3(0, 0.12, -11.4), Vector3(x * 2, 0.24, 2.2))
	k.box("concrete_dark", Vector3(0, 0.12, -0.8), Vector3(x * 2, 0.24, 1.6))
	k.box("floor", Vector3(0, -0.35, -6.3), Vector3(x * 2, 0.6, 12.6))
	for i in range(-11, 12):
		k.box("concrete", Vector3(i * 4.2, h / 2, -12.45), Vector3(0.5, h, 0.3))
		k.box("concrete", Vector3(i * 4.2, h - 0.15, -6.3), Vector3(0.5, 0.3, 12.4))
		if i % 2 == 0 or lvl > 1:
			k.box("g_warm", Vector3(i * 4.2 + 2.1, h - 0.4, -9.4), Vector3(1.9, 0.14, 0.4))
			k.box("g_warm", Vector3(i * 4.2 + 2.1, h - 0.4, -2.8), Vector3(1.9, 0.14, 0.4))
	for i in 4:
		k.cyl("steel", Vector3(-31.5 + i * 21.0, h - 1.4, -6), 0.75, 3.0, "x", 14)
		k.cyl("dark", Vector3(-31.5 + i * 21.0, h - 1.4, -6), 0.6, 3.1, "x", 14)
	if lvl > 1:
		# Сервисный карман с табло и киосками.
		for i in 3:
			var bx := -16.0 + i * 15.0
			k.box("steel", Vector3(bx, 1.5, -11.7), Vector3(5.0, 2.6, 1.3))
			k.box("g_window", Vector3(bx, 1.8, -11.0), Vector3(4.2, 1.1, 0.06))
			k.box("dark", Vector3(bx, 5.8, -11.6), Vector3(5.0, 1.0, 0.2))
			k.box("g_green", Vector3(bx, 5.8, -11.47), Vector3(4.2, 0.35, 0.05))
	# Порталы.
	for s in [-1, 1]:
		var px: float = s * x
		k.box("concrete", Vector3(px, h + 1.2, -6.3), Vector3(2.0, 2.0, 16.4))
		k.box("concrete", Vector3(px, h / 2, -13.7), Vector3(2.0, h, 1.9))
		k.box("concrete", Vector3(px, h / 2, 1.0), Vector3(2.0, h, 1.8))
		k.box("concrete_dark", Vector3(px + s * 1.03, h + 1.2, -6.3), Vector3(0.1, 0.5, 15.0))
		k.box("g_green", Vector3(px + s * 1.1, h - 0.3, -4), Vector3(0.1, 0.5, 0.5))
		k.box("g_red", Vector3(px + s * 1.1, h - 0.3, -8), Vector3(0.1, 0.5, 0.5))
	k.put(root)
	for i in 6:
		lamp(root, Vector3(-39.0 + i * 15.6, h - 1.6, -5.0), Layout.LIGHTS["tunnel"], 14.0, 4.6 if lvl > 1 else 3.4)


static func vent(root: Node3D, top: float, low := Layout.VENT.position.y) -> void:
	var r := Rect2(Layout.VENT.position.x, low, Layout.VENT.size.x, 1.0)
	var k := Kit.new()
	var x := r.get_center().x
	for seg in [[r.position.y, -0.6], [Layout.TUNNEL_H + 0.4, top - 5.0]]:
		var y0: float = seg[0]
		var y1: float = seg[1]
		if y1 <= y0:
			continue
		k.box("rock_dark", Vector3(x, (y0 + y1) / 2, -2.5), Vector3(2.6, y1 - y0, 0.2))
		for s in [-1.2, 1.2]:
			k.box("rock_dark", Vector3(x + s, (y0 + y1) / 2, -1.25), Vector3(0.2, y1 - y0, 2.5))
	k.cyl("grey", Vector3(x, (r.position.y + top) / 2, -1.3), 0.72, top - r.position.y + 1.0, "y", 16)
	var y := r.position.y + 2.0
	while y < top:
		k.cyl("steel", Vector3(x, y, -1.3), 0.84, 0.3, "y", 16)
		y += 4.0
	k.put(root)


## Проходческий комбайн для строящихся выработок, смотрит в +X.
static func digger() -> MeshInstance3D:
	var k := Kit.new()
	k.box("yellow", Vector3(-1.6, 1.3, 0), Vector3(3.6, 1.3, 2.2))
	k.box("dark", Vector3(-2.2, 2.3, 0), Vector3(1.4, 0.9, 1.6))
	for s in [-1.0, 1.0]:
		k.box("tire", Vector3(-1.6, 0.45, s), Vector3(4.0, 0.9, 0.6))
	k.beam("steel", Vector3(0, 1.6, 0), Vector3(2.0, 2.2, 0), 0.6)
	k.cone("steel", Vector3(2.4, 2.3, 0), 0.9, 0.3, 1.0, Vector3(0, 0, -90), 8)
	k.box("g_head", Vector3(0.3, 2.2, 0.7), Vector3(0.12, 0.25, 0.35))
	k.box("g_amber", Vector3(-2.2, 2.9, 0), Vector3(0.3, 0.25, 0.3))
	var mi := MeshInstance3D.new()
	mi.mesh = k.mesh()
	return mi
