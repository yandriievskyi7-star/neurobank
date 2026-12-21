class_name Pal
extends RefCounted
## Единая палитра матовых материалов диорамы.

const COLORS := {
	"concrete": Color(0.56, 0.57, 0.57), "concrete_dark": Color(0.33, 0.345, 0.36), "floor": Color(0.40, 0.41, 0.42),
	"wall": Color(0.47, 0.485, 0.50), "rock": Color(0.30, 0.31, 0.325), "rock_dark": Color(0.14, 0.145, 0.155),
	"asphalt": Color(0.115, 0.12, 0.13), "asphalt_old": Color(0.20, 0.20, 0.20), "line": Color(0.86, 0.86, 0.82),
	"yellow": Color(0.93, 0.66, 0.13), "orange": Color(0.90, 0.40, 0.10), "red": Color(0.72, 0.16, 0.12),
	"blue": Color(0.16, 0.33, 0.52), "teal": Color(0.16, 0.45, 0.45), "green": Color(0.27, 0.34, 0.22),
	"olive": Color(0.30, 0.32, 0.20), "olive_dark": Color(0.19, 0.21, 0.14), "white": Color(0.84, 0.85, 0.85),
	"grey": Color(0.52, 0.54, 0.56), "steel": Color(0.38, 0.41, 0.44), "dark": Color(0.09, 0.095, 0.105),
	"black": Color(0.03, 0.03, 0.035), "wood": Color(0.42, 0.29, 0.17), "sand": Color(0.62, 0.55, 0.42),
	"gravel": Color(0.43, 0.43, 0.42), "skin": Color(0.78, 0.58, 0.45), "tire": Color(0.045, 0.045, 0.05),
	"tarp": Color(0.26, 0.32, 0.20), "plant": Color(0.22, 0.45, 0.16), "dirt": Color(0.31, 0.27, 0.22),
}
const GLOW := {
	"g_warm": [Color(1.0, 0.76, 0.42), 2.6], "g_cold": [Color(0.72, 0.90, 1.0), 2.6], "g_red": [Color(1.0, 0.14, 0.08), 3.2],
	"g_green": [Color(0.25, 1.0, 0.45), 2.2], "g_blue": [Color(0.18, 0.55, 1.0), 2.4], "g_amber": [Color(1.0, 0.50, 0.10), 3.0],
	"g_screen": [Color(0.22, 0.72, 0.95), 1.5], "g_window": [Color(1.0, 0.78, 0.48), 0.9], "g_head": [Color(1.0, 0.95, 0.82), 3.5],
}

static var _cache := {}


static func mat(id: String) -> StandardMaterial3D:
	if _cache.has(id):
		return _cache[id]
	var m := StandardMaterial3D.new()
	m.roughness = 0.92
	m.metallic_specular = 0.22
	if GLOW.has(id):
		m.albedo_color = GLOW[id][0]
		m.emission_enabled = true
		m.emission = GLOW[id][0]
		m.emission_energy_multiplier = GLOW[id][1]
	elif id == "glass":
		m.albedo_color = Color(0.10, 0.16, 0.20)
		m.roughness = 0.25
		m.metallic_specular = 0.6
	elif id == "greenhouse":
		m.albedo_color = Color(0.75, 0.92, 0.88, 0.32)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.3
	elif id == "cone":
		m.albedo_color = Color(1.0, 0.35, 0.25, 0.10)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	else:
		m.albedo_color = COLORS[id]
	_cache[id] = m
	return m


## Вызывается при выходе: статический кеш иначе держит ресурсы дольше рендера.
static func clear() -> void:
	_cache.clear()
