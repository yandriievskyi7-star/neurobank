class_name DeepMap
extends RefCounted
## Где в сцене лежит участок «Глубины». Те же числа записаны в shaders/cutface.gdshader.

const TOP := -21.0 # пол нулевого горизонта
const STEP := 11.0
const H := 8.0
const W := 12.0
const HALF := 4.0 # половина ствола
const X0 := -52.0


static func floor_y(f: int) -> float:
	return TOP - STEP * f


static func left(c: int) -> float:
	if c < DeepRules.SHAFT:
		return X0 + W * c
	return -HALF if c == DeepRules.SHAFT else HALF + W * (c - DeepRules.SHAFT - 1)


static func width(c: int) -> float:
	return HALF * 2.0 if c == DeepRules.SHAFT else W


static func rect(f: int, c: int, n := 1) -> Rect2:
	var x := left(c)
	return Rect2(x, floor_y(f), left(c + n - 1) + width(c + n - 1) - x, H)


## Участок под точкой плоскости разреза; (-1, -1) — мимо.
static func cell(p: Vector2) -> Vector2i:
	var f := floori((TOP + H + 1.5 - p.y) / STEP)
	if f < 0 or f >= DeepData.FLOORS or absf(p.x) > -X0:
		return Vector2i(-1, -1)
	var c := DeepRules.SHAFT
	if p.x < -HALF:
		c = int((p.x - X0) / W)
	elif p.x > HALF:
		c = DeepRules.SHAFT + 1 + int((p.x - HALF) / W)
	return Vector2i(f, mini(c, DeepData.COLS - 1))
