class_name CameraRig
extends Node3D
## Камера с узким углом обзора: почти ортогональная картинка, но с глубиной и туманом.

signal mode_changed(mode: String)

const PRESETS := {
	"cut": {"target": Vector3(-14, -1, -6), "yaw": 9.0, "pitch": 15.0, "dist": 385.0},
	"surface": {"target": Vector3(0, 2, -12), "yaw": 28.0, "pitch": 36.0, "dist": 430.0},
	"scan": {"target": Vector3(0, 0, -6), "yaw": 0.0, "pitch": 86.0, "dist": 440.0},
}
const LIMITS := {
	"cut": {"yaw": [-42.0, 42.0], "pitch": [4.0, 48.0]},
	"surface": {"yaw": [-9999.0, 9999.0], "pitch": [14.0, 70.0]},
	"scan": {"yaw": [-9999.0, 9999.0], "pitch": [60.0, 89.0]},
}

var camera := Camera3D.new()
var env: Environment
var mode := "cut"
var target := Vector3.ZERO
var yaw := 0.0
var pitch := 20.0
var dist := 300.0
var clip := 80.0
var scan := 0.0
var _t := Vector3.ZERO
var _y := 0.0
var _p := 20.0
var _d := 300.0


func _ready() -> void:
	camera.fov = 18.0
	add_child(camera)
	set_mode("cut", true)


func set_mode(m: String, instant := false) -> void:
	mode = m
	var p: Dictionary = PRESETS[m]
	target = p["target"]
	# Кратчайший поворот, если игрок накрутил несколько оборотов.
	yaw = p["yaw"] + roundf((_y - p["yaw"]) / 360.0) * 360.0
	pitch = p["pitch"]
	dist = p["dist"]
	if instant:
		_t = target
		_y = yaw
		_p = pitch
		_d = dist
		clip = 0.0 if m == "cut" else 80.0
		scan = 1.0 if m == "scan" else 0.0
	mode_changed.emit(m)


func focus(pos: Vector3) -> void:
	target = pos
	dist = minf(dist, 210.0)


func orbit(d: Vector2) -> void:
	yaw -= d.x * 0.22
	pitch += d.y * 0.18
	_limit()


func pan(d: Vector2) -> void:
	var k := _d * 0.00036
	var b := camera.global_basis
	if mode == "cut":
		target += (-b.x * d.x + Vector3.UP * d.y) * k
	else:
		var fwd := Vector3(-sin(deg_to_rad(_y)), 0, -cos(deg_to_rad(_y)))
		target += (-b.x * d.x + fwd * d.y / maxf(0.35, sin(deg_to_rad(_p)))) * k
	_limit()


func zoom(steps: float) -> void:
	dist = clampf(dist * pow(0.88, steps), 70.0, 620.0)


func _limit() -> void:
	var l: Dictionary = LIMITS[mode]
	yaw = clampf(yaw, l["yaw"][0], l["yaw"][1])
	pitch = clampf(pitch, l["pitch"][0], l["pitch"][1])
	target = target.clamp(Vector3(-105, -34, -55), Vector3(105, 40, 55))


func _process(dt: float) -> void:
	var w := 1.0 - exp(-dt * 6.0)
	_t = _t.lerp(target, w)
	_y = lerpf(_y, yaw, w)
	_p = lerpf(_p, pitch, w)
	_d = lerpf(_d, dist, w)
	clip = move_toward(clip, 0.0 if mode == "cut" else 80.0, dt * 70.0)
	scan = move_toward(scan, 1.0 if mode == "scan" else 0.0, dt * 1.8)
	RenderingServer.global_shader_parameter_set("clip_z", clip)
	RenderingServer.global_shader_parameter_set("scan_mix", scan)

	var ry := deg_to_rad(_y)
	var rp := deg_to_rad(_p)
	var dir := Vector3(sin(ry) * cos(rp), sin(rp), cos(ry) * cos(rp))
	camera.position = _t + dir * _d
	camera.look_at(_t, Vector3.UP if _p < 85.0 else Vector3(-sin(ry), 0, -cos(ry)))
	# Ближняя плоскость прижата к диораме: вся карта теней достаётся макету.
	camera.near = maxf(1.0, _d - 190.0)
	camera.far = _d + 2600.0
	if env:
		env.fog_depth_begin = _d * 0.96
		env.fog_depth_end = _d + 520.0


func ray(screen: Vector2) -> Array[Vector3]:
	var from := camera.project_ray_origin(screen)
	return [from, from + camera.project_ray_normal(screen) * 1500.0]
