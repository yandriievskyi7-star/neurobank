class_name DeepInteriors
extends RefCounted
## Обстановка залов «Глубины». Координаты как у Interiors: x 0..w, y 0..8, z 0..−13.

const D := Layout.ROOM_DEPTH
const H := DeepMap.H

## Цвет ламп, стены и полосы света.
const LOOK := {
	"quarters": [Color(1.0, 0.72, 0.42), "wall", "g_warm"], "kitchen": [Color(1.0, 0.78, 0.48), "wall", "g_warm"],
	"workshop": [Color(1.0, 0.70, 0.36), "concrete_dark", "g_warm"], "power": [Color(1.0, 0.52, 0.22), "concrete_dark", "g_amber"],
	"store": [Color(1.0, 0.66, 0.32), "wall", "g_warm"], "lab": [Color(0.62, 0.92, 1.0), "white", "g_cold"],
	"radio": [Color(0.40, 0.70, 1.0), "steel", "g_blue"], "rest": [Color(1.0, 0.62, 0.50), "wood", "g_warm"],
	"pump": [Color(0.40, 0.75, 1.0), "concrete_dark", "g_cold"], "medbay": [Color(0.70, 0.95, 1.0), "white", "g_cold"],
	"command": [Color(0.35, 0.65, 1.0), "steel", "g_blue"], "vent": [Color(0.75, 0.90, 1.0), "concrete_dark", "g_cold"],
	"guard": [Color(1.0, 0.60, 0.38), "wall", "g_amber"], "mine": [Color(1.0, 0.62, 0.26), "rock", "g_amber"],
	"smelter": [Color(1.0, 0.40, 0.14), "concrete_dark", "g_amber"], "farm": [Color(0.80, 0.55, 1.0), "white", "g_cold"],
	"school": [Color(1.0, 0.85, 0.62), "wall", "g_warm"], "plant": [Color(0.85, 0.92, 1.0), "wall", "g_cold"],
	"archive": [Color(1.0, 0.74, 0.44), "wood", "g_warm"], "hangar": [Color(0.80, 0.92, 1.0), "wall", "g_cold"],
	"prism": [Color(0.62, 0.45, 1.0), "steel", "g_blue"], "reactor": [Color(0.25, 0.95, 0.80), "concrete_dark", "g_cold"],
	"echo": [Color(0.75, 0.55, 1.0), "rock_dark", "g_blue"],
}


static func build(kind: String, w: float, lvl: int, open_l: bool, open_r: bool, view: WorldView) -> Node3D:
	var root := Node3D.new()
	var k := Kit.new()
	var look: Array = LOOK[kind]
	_shell(k, w, look[1], open_l, open_r)
	Interiors.strips(k, w, H, look[2], 6.0)
	match kind:
		"quarters": Interiors._barracks(k.at(Vector3(3.0, 0, 0)), 17.5, H, mini(lvl, 2))
		"kitchen": Interiors._canteen(k.at(Vector3(3.5, 0, 0)), 16.5, H, mini(lvl, 2))
		"medbay": Interiors._medbay(k, w, H, mini(lvl, 2))
		"store": Interiors._warehouse(k.at(Vector3(2.0, 0, 0)), root, 20.0, H, mini(lvl, 2), view)
		"command": Interiors._command(k.at(Vector3(4.0, 0, 0)), 16.0, H)
		"power": Interiors._generator(k.at(Vector3(2.0, 0, 0)), root, 20.0, H, mini(lvl, 3), view)
		"workshop": _workshop(k, w, lvl)
		"lab": _lab(k, w, lvl)
		"radio": _radio(k, w, lvl)
		"rest": _rest(k, w, lvl)
		"pump": _pump(k, root, w, lvl, view)
		"vent": _vent(k, root, w, lvl, view)
		"guard": _guard(k, w, lvl)
		"mine": _mine(k, root, w, lvl, view)
		"smelter": _smelter(k, root, w, lvl)
		"farm": _farm(k, w, lvl)
		"school": _school(k, w, lvl)
		"plant": _plant(k, root, w, lvl, view)
		"archive": _archive(k, w, lvl)
		"hangar": _hangar(k, w, lvl)
		"prism": _prism(k, root, w, lvl, view)
		"reactor": _reactor(k, root, w, lvl, view)
		"echo": _echo(k, root, w, lvl, view)
	k.at(Vector3.ZERO)
	k.put(root)
	# Interiors складывают движущиеся части без сдвига зала: подвинем их вслед за обстановкой.
	var off: float = {"store": 2.0, "power": 2.0}.get(kind, 0.0)
	if off > 0.0:
		for n in root.get_children():
			if n is MeshInstance3D and n != root.get_child(root.get_child_count() - 1):
				n.position.x += off
				for list in [view.walkers, view.movers]:
					for m in list:
						if m["node"] == n:
							if m.has("a"):
								m["a"].x += off
								m["b"].x += off
							else:
								m["from"] += off
								m["to"] += off
	var lamps := maxi(1, roundi(w / 18.0))
	for i in lamps:
		Interiors.lamp(root, Vector3(w * (i + 0.5) / lamps, H - 1.6, -4.0), look[0], maxf(14.0, w / lamps * 0.95), 6.5)
	return root


static func _shell(k: Kit, w: float, wall: String, open_l: bool, open_r: bool) -> void:
	k.box("floor", Vector3(w / 2, -0.25, -D / 2), Vector3(w, 0.5, D))
	k.box("concrete_dark", Vector3(w / 2, H + 0.25, -D / 2), Vector3(w, 0.5, D))
	k.box(wall, Vector3(w / 2, H / 2, -D - 0.2), Vector3(w, H, 0.4))
	k.box("concrete_dark", Vector3(w / 2, 0.45, -D + 0.06), Vector3(w, 0.9, 0.12))
	for s in 2:
		var x: float = 0.15 if s == 0 else w - 0.15
		var opened: bool = open_l if s == 0 else open_r
		k.box("concrete_dark", Vector3(x, H / 2, -9.5), Vector3(0.3, H, 7.0))
		k.box("concrete_dark", Vector3(x, (H + 3.6) / 2, -3.0), Vector3(0.3, H - 3.6, 6.0))
		if not opened:
			k.box("steel", Vector3(x, 1.8, -3.0), Vector3(0.24, 3.6, 6.0))
	var ribs := maxi(2, int(w / 4.0))
	for i in ribs + 1:
		var x := clampf(w * i / ribs, 0.3, w - 0.3)
		k.box("concrete", Vector3(x, H / 2, -D + 0.12), Vector3(0.4, H, 0.24))
		k.box("concrete", Vector3(x, H - 0.15, -D / 2), Vector3(0.4, 0.3, D))
	k.cyl("steel", Vector3(w / 2, H - 0.7, -D + 0.6), 0.2, w, "x", 8)


## Пустая выработка: голая порода, крепь и лампа на проводе.
static func cave(w: float, rough: int, open_l: bool, open_r: bool) -> Node3D:
	var root := Node3D.new()
	var k := Kit.new()
	k.box("rock", Vector3(w / 2, -0.25, -D / 2), Vector3(w, 0.5, D))
	k.box("rock_dark", Vector3(w / 2, H + 0.25, -D / 2), Vector3(w, 0.5, D))
	k.box("rock", Vector3(w / 2, H / 2, -D - 0.2), Vector3(w, H, 0.4))
	for s in 2:
		if not (open_l if s == 0 else open_r):
			k.box("rock_dark", Vector3(0.1 if s == 0 else w - 0.1, H / 2, -D / 2), Vector3(0.2, H, D))
	var rng := RandomNumberGenerator.new()
	rng.seed = rough + 7
	for i in 9:
		var s := rng.randf_range(0.8, 2.4)
		k.box("rock" if i % 2 else "rock_dark", Vector3(rng.randf_range(0.5, w - 0.5), rng.randf_range(0.0, H), -D + 0.4), Vector3(s, s * 0.7, s * 0.6), Vector3(rng.randf() * 60, rng.randf() * 90, rng.randf() * 60))
	for i in 5:
		var s := rng.randf_range(0.3, 0.9)
		k.box("gravel", Vector3(rng.randf_range(0.6, w - 0.6), s * 0.3, rng.randf_range(-11.0, -6.5)), Vector3(s, s * 0.7, s), Vector3(rng.randf() * 30, rng.randf() * 90, 0))
	for x in [1.0, w - 1.0]:
		for z in [-0.8, -9.0]:
			k.cyl("wood", Vector3(x, H / 2, z), 0.2, H, "y", 7)
		k.box("wood", Vector3(x, H - 0.25, -5.0), Vector3(0.4, 0.4, 9.0))
	k.cyl("dark", Vector3(w / 2, H - 0.7, -4.5), 0.03, 1.4, "y", 4)
	k.ball("g_warm", Vector3(w / 2, H - 1.5, -4.5), Vector3(0.45, 0.5, 0.45))
	k.put(root)
	return root


static func shaft(f: int, last: bool, open_l: bool, open_r: bool) -> Node3D:
	var root := Node3D.new()
	var k := Kit.new()
	var w := DeepMap.HALF * 2.0
	var top := DeepMap.STEP if f > 0 else 20.2
	k.box("concrete_dark", Vector3(w / 2, top / 2, -9.2), Vector3(w, top, 0.4))
	for s in 2:
		var x := 0.12 if s == 0 else w - 0.12
		var opened := open_l if s == 0 else open_r
		k.box("concrete_dark", Vector3(x, (top + (3.8 if opened else 0.0)) / 2, -4.6), Vector3(0.24, top - (3.8 if opened else 0.0), 9.2))
		k.box("yellow", Vector3(1.0 + s * (w - 2.0), top / 2, -8.6), Vector3(0.24, top, 0.24))
	k.box("steel", Vector3(w / 2, H + 1.2, -8.8), Vector3(w - 0.6, 0.3, 0.4))
	k.box("g_warm", Vector3(w / 2, 4.6, -8.95), Vector3(1.4, 0.22, 0.12))
	if last:
		k.box("rock", Vector3(w / 2, -0.25, -4.6), Vector3(w, 0.5, 9.4))
	k.put(root)
	if f % 2 == 0:
		Interiors.lamp(root, Vector3(w / 2, 5.0, -4.0), Color(1.0, 0.78, 0.5), 13.0, 2.6)
	return root


static func _desk(k: Kit, x: float, z: float, glow := "g_screen") -> void:
	k.box("steel", Vector3(x, 0.6, z), Vector3(2.4, 1.2, 1.0))
	k.box("dark", Vector3(x, 1.6, z), Vector3(1.5, 0.9, 0.1))
	k.box(glow, Vector3(x, 1.6, z + 0.07), Vector3(1.35, 0.75, 0.04))


static func _workshop(k: Kit, w: float, lvl: int) -> void:
	for i in 2 + mini(lvl, 3):
		var x := 3.0 + i * (w - 6.0) / maxf(1.0, 1.0 + mini(lvl, 3))
		k.box("wood", Vector3(x, 1.0, -10.6), Vector3(2.8, 0.2, 1.4))
		k.box("steel", Vector3(x, 0.5, -10.6), Vector3(2.2, 1.0, 1.0))
		k.box("red" if i % 2 else "blue", Vector3(x - 0.6, 1.4, -10.6), Vector3(0.7, 0.6, 0.6))
		k.box("dark", Vector3(x, 3.4, -D + 0.3), Vector3(2.4, 1.6, 0.1))
	# Бетономешалка и мешки.
	k.cone("orange", Vector3(5.0, 1.9, -5.0), 1.2, 0.6, 2.2, Vector3(0, 0, 55), 12)
	k.box("dark", Vector3(5.0, 0.6, -5.0), Vector3(2.2, 0.3, 1.6))
	for i in 8:
		k.box("sand", Vector3(w - 5.5 + (i % 4) * 1.15, 0.3 + (i / 4) * 0.5, -4.6), Vector3(1.05, 0.45, 1.6))
	for i in 3 + lvl:
		k.box("concrete", Vector3(w * 0.42 + (i % 4) * 1.5, 0.4 + (i / 4) * 0.8, -4.0), Vector3(1.35, 0.7, 1.35))


static func _lab(k: Kit, w: float, lvl: int) -> void:
	k.box("white", Vector3(w / 2, 0.02, -D / 2), Vector3(w - 0.6, 0.05, D - 0.4))
	for i in 3 + mini(lvl, 3):
		var x := 2.6 + i * (w - 5.2) / (2.0 + mini(lvl, 3))
		k.box("white", Vector3(x, 0.95, -9.8), Vector3(2.4, 0.14, 1.4))
		k.box("grey", Vector3(x, 0.45, -9.8), Vector3(2.2, 0.9, 1.1))
		for j in 3:
			k.cyl(["g_green", "g_blue", "g_amber"][(i + j) % 3], Vector3(x - 0.7 + j * 0.7, 1.3, -9.8), 0.14, 0.55, "y", 8)
		k.box("g_screen", Vector3(x, 3.6, -D + 0.3), Vector3(1.7, 1.1, 0.06))
	k.cyl("steel", Vector3(w / 2, 1.2, -4.6), 1.3, 2.4, "y", 18)
	k.ball("g_cold", Vector3(w / 2, 3.1, -4.6), Vector3(1.4, 1.4, 1.4))


static func _radio(k: Kit, w: float, lvl: int) -> void:
	for i in 3:
		k.box("dark", Vector3(2.4 + i * 3.2, 2.4, -D + 0.9), Vector3(2.6, 4.4, 1.0))
		for y in 3 + mini(lvl, 3):
			k.box(["g_green", "g_amber", "g_screen"][(i + y) % 3], Vector3(2.4 + i * 3.2, 0.9 + y * 0.6, -D + 1.42), Vector3(1.9, 0.16, 0.05))
	_desk(k, 3.4, -6.0, "g_green")
	_desk(k, 8.2, -6.0, "g_green")
	k.cyl("steel", Vector3(w - 1.6, 3.4, -4.0), 0.08, 6.6, "y", 6)
	k.cone("grey", Vector3(w - 1.6, 5.4, -4.0), 1.1, 0.15, 0.6, Vector3(0, 0, 60), 14)


static func _rest(k: Kit, w: float, lvl: int) -> void:
	k.box("red", Vector3(w / 2, 0.03, -7.0), Vector3(w - 2.0, 0.05, 8.0))
	k.box("green", Vector3(3.6, 1.0, -5.0), Vector3(3.6, 0.25, 2.0))
	k.box("wood", Vector3(3.6, 0.5, -5.0), Vector3(3.2, 0.8, 1.6))
	k.box("teal", Vector3(8.6, 0.6, -9.6), Vector3(3.4, 0.7, 1.2))
	k.box("teal", Vector3(8.6, 1.3, -10.2), Vector3(3.4, 1.0, 0.4))
	# Окно с нарисованным морем.
	k.box("wood", Vector3(6.0, 4.6, -D + 0.3), Vector3(6.2, 3.0, 0.12))
	k.box("g_screen", Vector3(6.0, 4.0, -D + 0.4), Vector3(5.8, 1.3, 0.05))
	k.box("g_window", Vector3(6.0, 5.3, -D + 0.4), Vector3(5.8, 1.3, 0.05))
	k.ball("g_warm", Vector3(7.4, 5.0, -D + 0.42), Vector3(0.9, 0.9, 0.1))
	for i in mini(lvl, 3):
		k.box("plant", Vector3(1.4 + i * 4.2, 1.3, -11.6), Vector3(0.8, 1.4, 0.8))
		k.box("concrete", Vector3(1.4 + i * 4.2, 0.35, -11.6), Vector3(0.9, 0.7, 0.9))


static func _pump(k: Kit, root: Node3D, w: float, lvl: int, view: WorldView) -> void:
	k.box("dark", Vector3(w / 2, 0.05, -4.0), Vector3(w - 2.0, 0.1, 4.6))
	k.box("g_blue", Vector3(w / 2, 0.08, -4.0), Vector3(w - 2.6, 0.1, 4.0))
	for i in 1 + mini(lvl, 2):
		var x := 2.8 + i * 3.2
		k.cyl("blue", Vector3(x, 1.4, -9.6), 1.1, 2.8, "y", 16)
		k.cyl("steel", Vector3(x, 5.2, -9.6), 0.35, 5.0, "y", 10)
		var f := Kit.new()
		for b in 4:
			f.box("yellow", Vector3.ZERO, Vector3(1.7, 0.16, 0.16), Vector3(0, b * 45.0, 0))
		view.spinners.append({"node": f.put(root, Vector3(x, 3.0, -9.6)), "axis": Vector3.UP, "speed": 5.0})
	k.cyl("teal", Vector3(w / 2, 6.4, -9.6), 0.45, w, "x", 12)


static func _vent(k: Kit, root: Node3D, w: float, lvl: int, view: WorldView) -> void:
	for i in 1 + mini(lvl, 2) / 2:
		var x := w / 2 if lvl < 2 else 3.4 + i * 5.2
		var r := 2.2 if lvl < 2 else 2.0
		k.cyl("steel", Vector3(x, 3.6, -11.4), r + 0.35, 1.6, "z", 24)
		k.cyl("dark", Vector3(x, 3.6, -10.55), r, 0.1, "z", 24)
		var f := Kit.new()
		for b in 5:
			f.box("grey", Vector3.ZERO, Vector3(r * 1.8, 0.5, 0.08), Vector3(20, 0, b * 36.0))
		view.spinners.append({"node": f.put(root, Vector3(x, 3.6, -10.35)), "axis": Vector3.BACK, "speed": 6.0})
	for i in 3:
		k.box("steel", Vector3(2.0 + i * 4.0, 7.0, -5.0), Vector3(1.5, 1.0, 9.0))


static func _guard(k: Kit, w: float, lvl: int) -> void:
	for i in 4:
		k.box("steel", Vector3(1.6 + i * 1.25, 1.6, -11.8), Vector3(1.1, 3.2, 1.0))
		k.box("g_green" if i < lvl else "dark", Vector3(1.6 + i * 1.25, 2.6, -11.25), Vector3(0.4, 0.12, 0.05))
	_desk(k, 8.6, -8.6)
	for i in 6:
		k.box("g_screen", Vector3(7.0 + (i % 3) * 1.5, 4.0 + (i / 3) * 1.2, -D + 0.3), Vector3(1.3, 1.0, 0.06))
	for i in 3:
		k.box("olive", Vector3(2.4 + i * 1.3, 0.5, -3.4), Vector3(1.2, 1.0, 0.9))
	k.box("red", Vector3(w / 2, 6.2, -D + 0.3), Vector3(3.0, 0.35, 0.05))


static func _mine(k: Kit, root: Node3D, w: float, lvl: int, view: WorldView) -> void:
	for i in 14:
		var a := float(i) * 2.4
		k.box("g_amber" if i % 5 == 0 else "dirt", Vector3(1.0 + fmod(i * 3.7, w - 2.0), 1.0 + fmod(i * 1.9, 5.5), -D + 0.5), Vector3(0.9, 0.7, 0.5), Vector3(a * 20, a * 40, 0))
	for x in [1.4, w / 2, w - 1.4]:
		k.cyl("wood", Vector3(x, H / 2, -7.0), 0.24, H, "y", 7)
	for s in [-2.9, -4.1]:
		k.box("steel", Vector3(w / 2, 0.08, s), Vector3(w, 0.12, 0.14))
	var c := Kit.new()
	c.box("steel", Vector3(0, 0.95, 0), Vector3(2.0, 1.0, 1.4))
	c.box("orange", Vector3(0, 1.5, 0), Vector3(1.7, 0.4, 1.1))
	for s in [-0.6, 0.6]:
		c.cyl("tire", Vector3(s, 0.3, 0.6), 0.3, 0.2, "z", 8)
		c.cyl("tire", Vector3(s, 0.3, -0.6), 0.3, 0.2, "z", 8)
	view.movers.append({"node": c.put(root, Vector3(0, 0, -3.5)), "from": 1.8, "to": w - 1.8, "speed": 0.18, "t": 0.0})
	if lvl > 1:
		k.at(Vector3(w * 0.6, 0, -8.6))
		k.box("yellow", Vector3(0, 1.0, 0), Vector3(2.6, 1.0, 1.6))
		k.beam("steel", Vector3(-1.0, 1.4, 0), Vector3(-2.4, 3.2, -1.6), 0.35)


static func _smelter(k: Kit, root: Node3D, w: float, lvl: int) -> void:
	for i in 1 + mini(lvl, 3) / 2:
		var x := 6.0 + i * 11.0
		k.cone("dark", Vector3(x, 2.6, -8.6), 2.4, 1.7, 5.2, Vector3.ZERO, 16)
		k.box("g_amber", Vector3(x, 1.4, -6.35), Vector3(1.3, 1.0, 0.2))
		k.cyl("g_red", Vector3(x, 5.3, -8.6), 1.45, 0.12, "y", 16)
		k.cyl("steel", Vector3(x, 6.8, -8.6), 0.7, 2.6, "y", 12)
		k.box("concrete_dark", Vector3(x + 3.0, 0.2, -4.0), Vector3(4.0, 0.4, 0.9))
		k.box("g_amber", Vector3(x + 3.0, 0.42, -4.0), Vector3(3.6, 0.06, 0.45))
	for i in 5 + lvl:
		k.box("grey", Vector3(w - 4.0 + (i % 3) * 1.2, 0.25 + (i / 3) * 0.42, -10.4), Vector3(1.05, 0.38, 2.2))
	Interiors.lamp(root, Vector3(6.0, 1.6, -4.6), Color(1.0, 0.35, 0.10), 9.0, 5.0)


static func _farm(k: Kit, w: float, lvl: int) -> void:
	var rows := 2 + mini(lvl, 2)
	for y in rows:
		var h := 0.6 + y * 1.75
		for z in [-11.2, -6.6]:
			if z > -8.0 and y > 1:
				continue
			k.box("white", Vector3(w / 2, h, z), Vector3(w - 3.4, 0.24, 1.9))
			k.box("g_blue" if y % 2 else "g_red", Vector3(w / 2, h + 1.35, z), Vector3(w - 4.0, 0.06, 0.24))
			var n := int((w - 4.0) / 1.15)
			for i in n:
				k.ball("plant" if (i + y) % 4 else "green", Vector3(2.4 + i * 1.15, h + 0.42, z), Vector3(0.85, 0.7 + 0.25 * ((i * 7 + y) % 3), 0.95))
				if (i * 5 + y) % 7 == 0:
					k.ball("red", Vector3(2.4 + i * 1.15, h + 0.6, z + 0.5), Vector3(0.26, 0.26, 0.26))
	for x in [1.9, w - 1.9]:
		k.box("steel", Vector3(x, 3.0, -11.2), Vector3(0.12, 6.0, 1.8))


static func _school(k: Kit, w: float, _lvl: int) -> void:
	k.box("wood", Vector3(w / 2, 4.2, -D + 0.3), Vector3(6.4, 3.0, 0.12))
	k.box("green", Vector3(w / 2, 4.2, -D + 0.4), Vector3(6.0, 2.6, 0.06))
	for i in 4:
		k.box("line", Vector3(w / 2 - 1.6 + i * 0.5, 4.9 - i * 0.45, -D + 0.46), Vector3(1.8, 0.06, 0.02))
	for i in 6:
		var x := 2.4 + (i % 3) * 3.4
		var z := -9.0 + (i / 3) * 3.4
		k.box("wood", Vector3(x, 1.0, z), Vector3(2.0, 0.12, 0.9))
		k.box("dark", Vector3(x, 0.5, z), Vector3(1.6, 0.9, 0.1))
		k.box("blue", Vector3(x, 0.55, z + 0.95), Vector3(0.7, 0.1, 0.6))


static func _plant(k: Kit, root: Node3D, w: float, lvl: int, view: WorldView) -> void:
	k.box("dark", Vector3(w / 2, 1.0, -8.0), Vector3(w - 5.0, 0.3, 2.0))
	for i in int(w / 4.0):
		k.box("steel", Vector3(3.4 + i * 4.0, 0.5, -8.0), Vector3(0.4, 1.0, 1.8))
	for i in 2 + mini(lvl, 3):
		var x := 5.0 + i * (w - 9.0) / (1.0 + mini(lvl, 3))
		k.box("yellow", Vector3(x, 1.2, -10.8), Vector3(1.4, 2.4, 1.4))
		k.beam("yellow", Vector3(x, 2.4, -10.8), Vector3(x + 1.0, 4.2, -9.8), 0.45)
		k.beam("yellow", Vector3(x + 1.0, 4.2, -9.8), Vector3(x + 0.4, 2.2, -8.2), 0.35)
		k.box("g_amber", Vector3(x, 2.5, -10.0), Vector3(0.5, 0.2, 0.1))
	for i in 3:
		var c := Kit.new()
		c.box(["teal", "grey", "olive"][i], Vector3(0, 1.75, 0), Vector3(1.6, 1.2, 1.4))
		c.box("g_screen", Vector3(0, 1.9, 0.72), Vector3(0.7, 0.3, 0.04))
		view.movers.append({"node": c.put(root, Vector3(0, 0, -8.0)), "from": 3.0 + i * 1.5, "to": w - 4.5 + i * 1.5, "speed": 0.05, "t": i * 0.33})
	k.box("yellow", Vector3(w / 2, 0.02, -5.6), Vector3(w - 2.0, 0.04, 0.16))


static func _archive(k: Kit, w: float, lvl: int) -> void:
	for i in 4 + mini(lvl, 2):
		var x := 1.7 + i * (w - 3.4) / (3.0 + mini(lvl, 2))
		k.box("wood", Vector3(x, 3.0, -11.4), Vector3(1.7, 6.0, 1.3))
		for y in 5:
			k.box(["red", "olive", "blue", "sand", "teal"][(i + y) % 5], Vector3(x, 0.8 + y * 1.1, -10.75), Vector3(1.4, 0.75, 0.2))
	k.box("wood", Vector3(5.6, 1.0, -5.2), Vector3(4.0, 0.16, 1.8))
	k.box("dark", Vector3(5.6, 0.5, -5.2), Vector3(3.4, 0.9, 0.2))
	k.box("steel", Vector3(5.0, 1.4, -5.2), Vector3(1.4, 0.6, 1.0))
	for s in [-0.35, 0.35]:
		k.cyl("dark", Vector3(5.0 + s, 1.85, -4.9), 0.3, 0.12, "z", 12)
	k.ball("g_warm", Vector3(6.9, 1.7, -5.2), Vector3(0.5, 0.4, 0.5))


static func _hangar(k: Kit, w: float, lvl: int) -> void:
	k.box("yellow", Vector3(w / 2, 0.02, -1.4), Vector3(w - 2.0, 0.04, 0.18))
	Interiors.jet(k, Vector3(10.5, 0, -6.8), 0.0)
	if lvl > 2:
		Interiors.jet(k, Vector3(26.0, 0, -6.6), 0.0)
	else:
		k.at(Vector3.ZERO)
		k.box("olive_dark", Vector3(28, 1.1, -7), Vector3(5.5, 1.5, 2.6))
		k.box("olive", Vector3(27, 2.3, -7), Vector3(2.6, 1.1, 2.3))
		for i in 4:
			k.cyl("tire", Vector3(26 + i * 1.35, 0.5, -5.6), 0.5, 0.4, "z", 10)
	k.at(Vector3.ZERO)
	k.box("yellow", Vector3(w / 2, 7.0, -4.0), Vector3(w - 1.0, 0.3, 0.3))


static func _crystals(k: Kit, at: Vector3, s: float) -> void:
	for i in 6:
		var a := i * 1.05
		k.cone("g_blue" if i % 2 else "g_cold", at + Vector3(cos(a) * s * 0.55, s * (0.7 + 0.3 * (i % 3)), sin(a) * s * 0.55), s * 0.3, 0.0, s * (1.5 + 0.7 * (i % 3)), Vector3(sin(a) * 22.0, 0, -cos(a) * 22.0), 6)


static func _prism(k: Kit, root: Node3D, w: float, lvl: int, view: WorldView) -> void:
	k.cyl("dark", Vector3(w / 2, 0.3, -6.6), 3.6, 0.6, "y", 28)
	k.cyl("g_blue", Vector3(w / 2, 0.62, -6.6), 3.2, 0.06, "y", 28)
	var c := Kit.new()
	_crystals(c, Vector3.ZERO, 1.3 + 0.12 * lvl)
	view.spinners.append({"node": c.put(root, Vector3(w / 2, 1.0, -6.6)), "axis": Vector3.UP, "speed": 0.35})
	for i in 4:
		_desk(k, 2.6 + (i % 2) * (w - 5.2), -9.8 + (i / 2) * 4.2, "g_blue")
	for i in 6:
		k.beam("steel", Vector3(w / 2 + cos(i * 1.05) * 3.4, 0.6, -6.6 + sin(i * 1.05) * 3.4), Vector3(w / 2, 7.6, -6.6), 0.16)
	Interiors.lamp(root, Vector3(w / 2, 3.2, -4.0), Color(0.45, 0.55, 1.0), 12.0, 5.0)


static func _reactor(k: Kit, root: Node3D, w: float, lvl: int, view: WorldView) -> void:
	k.cyl("concrete", Vector3(w / 2, 1.2, -7.2), 4.6, 2.4, "y", 28)
	k.cyl("steel", Vector3(w / 2, 3.4, -7.2), 3.2, 2.0, "y", 28)
	k.cyl("g_green", Vector3(w / 2, 4.45, -7.2), 2.6, 0.12, "y", 28)
	for i in 8:
		k.cyl("dark", Vector3(w / 2 + cos(i * 0.785) * 1.7, 5.4, -7.2 + sin(i * 0.785) * 1.7), 0.14, 2.6, "y", 6)
	for s in [-1, 1]:
		k.cyl("teal", Vector3(w / 2 + s * 9.5, 2.4, -9.4), 1.7, 4.8, "y", 18)
		k.cyl("steel", Vector3(w / 2 + s * 5.6, 4.4, -9.4), 0.5, 7.4, "x", 12)
		for i in 2:
			_desk(k, w / 2 + s * (12.6 + i * 0.4) - s * i * 3.0, -4.6, "g_green")
	var f := Kit.new()
	for b in 3:
		f.box("yellow", Vector3.ZERO, Vector3(5.2, 0.18, 0.3), Vector3(0, b * 60.0, 0))
	view.spinners.append({"node": f.put(root, Vector3(w / 2, 6.9, -7.2)), "axis": Vector3.UP, "speed": 0.8 + 0.2 * lvl})
	Interiors.lamp(root, Vector3(w / 2, 5.4, -3.4), Color(0.2, 1.0, 0.7), 14.0, 6.0)


static func _echo(k: Kit, root: Node3D, w: float, lvl: int, view: WorldView) -> void:
	for i in 3 + lvl:
		var r := 4.6 - i * 0.7
		var ring := Kit.new()
		for j in 24:
			var a := TAU * j / 24.0
			ring.box("g_blue" if i % 2 else "steel", Vector3(cos(a) * r, sin(a) * r * 0.78, 0), Vector3(0.2, r * 0.27, 0.35), Vector3(0, 0, rad_to_deg(a)))
		view.spinners.append({"node": ring.put(root, Vector3(w / 2, 4.0, -9.0 + i * 1.1)), "axis": Vector3.BACK, "speed": 0.15 * (1 if i % 2 else -1)})
	_crystals(k, Vector3(2.4, 0, -6.0), 0.8)
	_crystals(k, Vector3(w - 2.4, 0, -6.0), 0.8)
	Interiors.lamp(root, Vector3(w / 2, 4.0, -3.0), Color(0.75, 0.45, 1.0), 13.0, 6.0)
