shader_type spatial;
render_mode specular_disabled;
// Деревья и валуны: цвет вершины, снег сверху, та же плоскость разреза.

global uniform float clip_z;
global uniform float snow_amount;
global uniform float scan_mix;
varying vec3 origin;
varying vec3 wn;

void vertex() {
	origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (origin.z > clip_z - 1.0) {
		discard;
	}
	vec3 c = COLOR.rgb;
	c = mix(c, vec3(0.80, 0.84, 0.88), smoothstep(0.15, 0.6, wn.y) * snow_amount * 0.9);
	c = mix(c, vec3(0.05, 0.16, 0.18), scan_mix * 0.85);
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
