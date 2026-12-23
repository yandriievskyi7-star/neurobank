class_name Daylight
extends Node
## Время суток: солнце, туман, небо, окна и фонари следуют часам партии.

## Час: солнце (сила, цвет), рассеянный свет (сила, цвет), горизонт, зенит, ночь 0..1.
const KEYS := [
	[0.0, 0.42, Color(0.55, 0.68, 1.0), 0.36, Color(0.36, 0.48, 0.80), Color(0.085, 0.115, 0.185), Color(0.030, 0.045, 0.090), 1.0],
	[4.8, 0.42, Color(0.55, 0.68, 1.0), 0.36, Color(0.36, 0.48, 0.80), Color(0.085, 0.115, 0.185), Color(0.030, 0.045, 0.090), 1.0],
	[6.6, 1.35, Color(1.0, 0.68, 0.46), 0.40, Color(0.62, 0.62, 0.80), Color(0.52, 0.40, 0.38), Color(0.16, 0.20, 0.31), 0.45],
	[9.0, 2.05, Color(1.0, 0.90, 0.74), 0.44, Color(0.62, 0.74, 0.92), Color(0.40, 0.455, 0.51), Color(0.17, 0.235, 0.32), 0.0],
	[16.5, 2.05, Color(1.0, 0.90, 0.74), 0.44, Color(0.62, 0.74, 0.92), Color(0.40, 0.455, 0.51), Color(0.17, 0.235, 0.32), 0.0],
	[19.0, 1.35, Color(1.0, 0.68, 0.48), 0.42, Color(0.62, 0.62, 0.78), Color(0.48, 0.36, 0.33), Color(0.18, 0.17, 0.29), 0.5],
	[21.0, 0.42, Color(0.55, 0.68, 1.0), 0.36, Color(0.36, 0.48, 0.80), Color(0.085, 0.115, 0.185), Color(0.030, 0.045, 0.090), 1.0],
	[24.0, 0.42, Color(0.55, 0.68, 1.0), 0.36, Color(0.36, 0.48, 0.80), Color(0.085, 0.115, 0.185), Color(0.030, 0.045, 0.090), 1.0],
]
const NOON := 13.0

var sun: DirectionalLight3D
var env: Environment
var lamps: Array[OmniLight3D] = []
var moving := true # выключается в настройках: всегда полдень
var night := 0.0
var haze := Color.WHITE # оттенок воздуха, свой у каждого биома
var haze_k := 0.0
var _hour := NOON


func add_lamp(parent: Node, pos: Vector3) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = Color(1.0, 0.76, 0.44)
	l.omni_range = 15.0
	l.omni_attenuation = 1.1
	l.light_specular = 0.1
	parent.add_child(l)
	lamps.append(l)


## При смене партии свет ставится сразу, дальше догоняет часы плавно, чтобы на 4x не мигало.
func snap(hour: float) -> void:
	_hour = hour if moving else NOON
	_apply()


func step(hour: float, dt: float) -> void:
	var want := hour if moving else NOON
	var d := fposmod(want - _hour + 12.0, 24.0) - 12.0
	if absf(d) < 0.001:
		return
	_hour = fposmod(_hour + d * (1.0 - exp(-dt * 1.6)), 24.0)
	_apply()


func _apply() -> void:
	var i := 1
	while i < KEYS.size() - 1 and KEYS[i][0] < _hour:
		i += 1
	var a: Array = KEYS[i - 1]
	var b: Array = KEYS[i]
	var w := smoothstep(0.0, 1.0, clampf((_hour - a[0]) / (b[0] - a[0]), 0.0, 1.0))
	night = lerpf(a[7], b[7], w)
	sun.light_energy = lerpf(a[1], b[1], w)
	sun.light_color = (a[2] as Color).lerp(b[2], w)
	# Солнце всегда сзади-слева от разреза, по часам только поворачивается: грань базы остаётся в тени.
	var turn := clampf((_hour - NOON) / 7.0, -1.0, 1.0) * (1.0 - night)
	sun.look_at_from_position(Vector3(-60.0 - turn * 34.0, 90.0 - absf(turn) * 34.0, -42.0 + turn * 14.0), Vector3.ZERO)
	env.ambient_light_energy = lerpf(a[3], b[3], w)
	env.ambient_light_color = (a[4] as Color).lerp(b[4], w)
	var horizon := (a[5] as Color).lerp(b[5], w)
	horizon = horizon.lerp(haze * (0.25 + 0.75 * (1.0 - night)), haze_k)
	env.fog_light_color = horizon
	var sky := env.sky.sky_material as ShaderMaterial
	sky.set_shader_parameter("horizon", horizon)
	sky.set_shader_parameter("zenith", (a[6] as Color).lerp(b[6], w))
	for l in lamps:
		l.visible = night > 0.05
		l.light_energy = night * 2.6
	Pal.mat("g_window").emission_energy_multiplier = lerpf(0.55, 1.9, night)
	Pal.mat("g_head").emission_energy_multiplier = lerpf(0.9, 5.0, night)
