shader_type spatial;
render_mode specular_disabled;
// Деревья и валуны: цвет вершины, снег сверху, та же плоскость разреза.

global uniform float clip_z;
global uniform float snow_amount;
global uniform float scan_mix;
uniform vec4 leaf = vec4(0.0); // осенний цвет листвы и его доля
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
	// Соседние кроны чуть разные.
	float h = fract(sin(dot(origin.xz, vec2(12.9898, 78.233))) * 43758.5453);
	if (c.g > c.r) {
		c = mix(c, leaf.rgb * (0.65 + 0.7 * h), leaf.a);
	}
	c *= 0.86 + 0.28 * h;
	c = mix(c, vec3(0.80, 0.84, 0.88), smoothstep(0.15, 0.6, wn.y) * snow_amount * 0.9);
	c = mix(c, vec3(0.05, 0.16, 0.18), scan_mix * 0.85);
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
