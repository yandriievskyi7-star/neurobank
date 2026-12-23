shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Боковины диорамы: те же пласты, та же плоскость разреза.

#include "res://shaders/strata.gdshaderinc"

global uniform float clip_z;
varying vec3 wpos;
varying float depth;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	depth = UV.x;
}

void fragment() {
	if (wpos.z > clip_z + 0.001) {
		discard;
	}
	vec3 p = wpos;
	float d = depth;
	if (!FRONT_FACING) {
		vec3 dir = normalize(wpos - CAMERA_POSITION_WORLD);
		p = CAMERA_POSITION_WORLD + dir * ((clip_z - CAMERA_POSITION_WORLD.z) / dir.z);
		d = 20.0;
	}
	ALBEDO = strata_color(vec2(p.x + p.z * 0.9, p.y), d);
	ROUGHNESS = 1.0;
}
