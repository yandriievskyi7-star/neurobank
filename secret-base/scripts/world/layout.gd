class_name Layout
extends RefCounted
## Размеры диорамы и места объектов. Всё, что связано с координатами сцены, живёт здесь.
## X — вдоль шоссе, Y — вверх, Z — к камере. Плоскость разреза — z = 0.

const HALF_X := 112.0
const HALF_Z := 64.0 # кратно 8: кольца дальнего рельефа стыкуются без щелей
const BOTTOM := -44.0
const DEEP := -900.0 # низ грани разреза, всегда ниже кадра
const ROAD_END := 238.0 # дальние порталы, машины уходят в них
const CELL := 2.0

const ROAD_Z := -6.0
const LANE_EAST := -4.0 # правостороннее движение
const LANE_WEST := -8.0
const TUNNEL_X := 48.0
const TUNNEL_H := 8.2
const ROOM_DEPTH := 13.0

const ADIT := Vector3(-47.5, 0, -19)
const GARAGE := Vector3(-66, 0, -21)
const VENT_X := 34.0

## Прямоугольники выработок в плоскости разреза: x0, y0, x1, y1.
const ROOMS := {
	"barracks": Rect2(-35, -14, 17, 8),
	"canteen": Rect2(-16, -14, 16, 8),
	"medbay": Rect2(2, -14, 12, 8),
	"command": Rect2(16, -15, 16, 9),
	"warehouse": Rect2(-36, -32, 20, 10),
	"hangar": Rect2(-14, -32, 36, 13),
	"generator": Rect2(24, -32, 17, 10),
}
const SHAFT := Rect2(-44, -32, 6, 31.2) # ствол №1, есть с начала
const LIFT := Rect2(-72.5, -32, 13, 31.2) # шахта гаража
const LIFT_CORRIDOR := Rect2(-59.5, -32, 15.5, 6)
const VENT := Rect2(33, -22, 2.2, 70)

## Цвет света в залах.
const LIGHTS := {
	"barracks": Color(1.0, 0.72, 0.42),
	"canteen": Color(1.0, 0.78, 0.48),
	"medbay": Color(0.62, 0.92, 1.0),
	"command": Color(0.35, 0.65, 1.0),
	"warehouse": Color(1.0, 0.66, 0.32),
	"hangar": Color(0.80, 0.92, 1.0),
	"generator": Color(1.0, 0.52, 0.22),
	"tunnel": Color(1.0, 0.76, 0.46),
	"shaft": Color(0.95, 0.75, 0.5),
	"garage": Color(1.0, 0.80, 0.45),
}

## Наземные площадки: центр и размер выделения.
const SITES := {
	"camo": [Vector3(-48, 3, -19), Vector3(9, 8, 10)],
	"garage": [Vector3(-66, 4.5, -21), Vector3(16, 9, 14)],
	"exchanger": [Vector3(45, 3, -23), Vector3(16, 8, 12)],
	"snowplow": [Vector3(-88, 3, -40), Vector3(15, 7, 11)],
	"logistics": [Vector3(94, 3, -25), Vector3(28, 8, 20)],
	"runway": [Vector3(80, 1, -6), Vector3(58, 3, 11)],
	"sto": [Vector3(-94, 3.5, -21), Vector3(27, 8, 15)],
	"crusher": [Vector3(68, 4.5, -38), Vector3(24, 10, 18)],
	"tunnel": [Vector3(0, 4.1, -6), Vector3(96, 8.2, 12)],
}
const PILE := Vector3(62, 0, -22)

## Объезд горы: по нему идёт весь поток, пока нет тоннеля.
const BYPASS: Array[Vector3] = [
	Vector3(-62, 0, -6), Vector3(-55.5, 0, -10), Vector3(-54, 0, -20), Vector3(-53, 0, -34),
	Vector3(-44, 0, -49), Vector3(-24, 0, -54), Vector3(0, 0, -55), Vector3(24, 0, -54), Vector3(42, 0, -49),
	Vector3(52, 0, -36), Vector3(54.5, 0, -20), Vector3(56, 0, -10), Vector3(63, 0, -6),
]

static var _noise: FastNoiseLite
static var _bypass: PackedVector3Array


static func clear() -> void:
	_noise = null
	_bypass.clear()


static func noise() -> FastNoiseLite:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.seed = 30
		_noise.frequency = 0.035
		_noise.fractal_octaves = 3
	return _noise


static func bypass_points() -> PackedVector3Array:
	if _bypass.is_empty():
		var c := Curve3D.new()
		for i in BYPASS.size():
			var prev: Vector3 = BYPASS[maxi(i - 1, 0)]
			var next: Vector3 = BYPASS[mini(i + 1, BYPASS.size() - 1)]
			var t := (next - prev) / 6.0
			c.add_point(BYPASS[i], -t, t)
		c.bake_interval = 1.5
		_bypass = c.get_baked_points()
	return _bypass


static func height(x: float, z: float) -> float:
	var n := noise()
	var a := atan2((z + 6.0) / 38.0, x / 50.0)
	var d := Vector2(x / 50.0, (z + 6.0) / 38.0).length()
	d += n.get_noise_2d(cos(a) * 40.0 + 200.0, sin(a) * 40.0) * 0.07
	var h := 0.0
	if d < 1.0:
		# Южный склон к камере полого осыпается, у порталов, штольни и объезда остаётся крутым.
		var talus := smoothstep(4.0, 24.0, z)
		var foot := smoothstep(1.0, lerpf(0.86, 0.60, talus), d) * 10.5
		var body := pow(clampf((0.92 - d) / 0.92, 0.0, 1.0), 1.25) * 38.0
		var ridge := absf(n.get_noise_2d(x * 1.5, z * 1.5 + 90.0))
		var crag := n.get_noise_2d(x * 2.6 + 50.0, z * 2.6) * 4.0
		h = foot + body * (1.10 - ridge * 0.65) + crag * smoothstep(1.0, 0.7, d)
		# Вторая вершина восточнее, чтобы силуэт не был конусом.
		h += exp(-Vector2((x - 23.0) / 13.0, (z + 14.0) / 14.0).length_squared()) * 11.0
		h -= exp(-Vector2((x - 10.0) / 7.0, (z + 4.0) / 24.0).length_squared()) * 5.0
		h = maxf(h, 0.0)
	else:
		# Низкие холмы по углам диорамы.
		var edge := smoothstep(0.62, 1.0, absf(z) / HALF_Z) * smoothstep(0.35, 0.8, absf(x) / HALF_X)
		h = maxf(0.0, n.get_noise_2d(x * 0.8 + 400.0, z * 0.8) + 0.25) * 9.0 * edge
		h += maxf(0.0, n.get_noise_2d(x * 2.0, z * 2.0 + 300.0)) * 0.5
		h *= flat_mask(x, z)
		h += far_height(x, z)
	return h


## Рельеф за игровым полем: холмы, гряда с порталами дороги, горы на горизонте.
static func far_height(x: float, z: float) -> float:
	var out := Vector2(maxf(absf(x) - HALF_X, 0.0), maxf(absf(z) - HALF_Z, 0.0)).length()
	if out <= 0.0:
		return 0.0
	var n := noise()
	var road := absf(z - ROAD_Z)
	var valley := smoothstep(9.0, 60.0, road)
	# Холмы сразу за краем, не ниже нуля.
	var h := maxf(0.0, n.get_noise_2d(x * 0.32 + 90.0, z * 0.32 - 40.0) + 0.18) * 24.0 * smoothstep(0.0, 70.0, out) * valley
	# Гряда поперёк дороги: в ней стоят порталы.
	var ridge := exp(-pow((absf(x) - ROAD_END - 22.0) / 20.0, 2.0))
	h += ridge * (23.0 + n.get_noise_2d(x * 1.2, z * 1.2) * 14.0) * smoothstep(ROAD_END - 4.0, ROAD_END + 3.0, absf(x))
	# Дальние горы. Потолок держим ниже линии взгляда при наклоне 14 градусов.
	var far := smoothstep(90.0, 330.0, out)
	var crest := 1.0 - absf(n.get_noise_2d(x * 0.22 + 700.0, z * 0.22)) * 2.2
	h += far * clampf(crest, 0.0, 1.0) * minf(18.0 + out * 0.17, 120.0) * lerpf(smoothstep(14.0, 130.0, road), 1.0, smoothstep(260.0, 420.0, absf(x)))
	h += absf(n.get_noise_2d(x * 1.7, z * 1.7)) * 6.0 * far * maxf(smoothstep(6.0, 24.0, road), smoothstep(ROAD_END, ROAD_END + 10.0, absf(x)))
	return h


## 0 на дорогах и площадках, 1 в чистом поле.
static func flat_mask(x: float, z: float) -> float:
	var m := smoothstep(5.5, 9.0, absf(z - ROAD_Z))
	for id in SITES:
		if id == "tunnel":
			continue
		var c: Vector3 = SITES[id][0]
		var s: Vector3 = SITES[id][1]
		var q := Vector2(maxf(absf(x - c.x) - s.x * 0.5, 0.0), maxf(absf(z - c.z) - s.z * 0.5, 0.0)).length()
		m = minf(m, smoothstep(2.0, 6.0, q))
	m = minf(m, smoothstep(9.0, 14.0, Vector2(x - PILE.x, z - PILE.z).length()))
	if absf(x) < 80.0 and z < 9.0 and z > -72.0:
		# Точки пути идут через 1,5: каждой второй хватает, чтобы полотно не протыкал рельеф.
		var pts := bypass_points()
		var near := INF
		for i in range(0, pts.size(), 2):
			near = minf(near, Vector2(x - pts[i].x, z - pts[i].z).length_squared())
		m = minf(m, smoothstep(9.0, 15.0, sqrt(near)))
	return m
