shader_type spatial;
render_mode cull_disabled, specular_disabled, fog_disabled;
// Лицевая грань разреза. Залы — вырезы в породе с бетонной обделкой и отсветом изнутри,
// ещё не построенные показаны пунктиром, как на чертеже.

#include "res://shaders/strata.gdshaderinc"

const int N = 20;
uniform vec4 holes[N]; // x0, y0, x1, y1
uniform vec4 hole_light[N]; // rgb отсвета, a: 0 пусто, 1 проходка, 2 готово
uniform vec4 plans[N];
uniform float plan_state[N]; // 0 нет, 1 план, 2 выбран
uniform float cut_line = 0.0; // высота земли для линии уровня

varying vec3 wpos;
varying float depth;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	depth = UV.x;
}

float box_sdf(vec2 p, vec4 r) {
	vec2 c = (r.xy + r.zw) * 0.5;
	vec2 h = (r.zw - r.xy) * 0.5;
	vec2 d = abs(p - c) - h;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

void fragment() {
	vec2 p = wpos.xy;
	vec3 col = strata_color(p, depth);
	// Глубже базы и в стороны от неё порода уходит в темноту: взгляд остаётся на залах.
	float quiet = max(smoothstep(-42.0, -120.0, p.y), smoothstep(110.0, 230.0, abs(p.x)) * smoothstep(-2.0, -30.0, p.y));
	col = mix(col, vec3(0.018, 0.021, 0.026), quiet * 0.8);
	vec3 glow = vec3(0.0);
	float line = 0.0;
	float rough_edge = (s_noise(p * 1.3) - 0.5) * 0.9;
	for (int i = 0; i < N; i++) {
		float kind = hole_light[i].a;
		if (kind > 0.5) {
			float d = box_sdf(p, holes[i]);
			if (kind < 1.5) {
				d += rough_edge * smoothstep(-1.0, 0.0, d);
			}
			if (d < 0.0) {
				discard;
			}
			if (kind > 1.5) {
				line = max(line, 1.0 - smoothstep(0.42, 0.5, d));
			}
			glow += hole_light[i].rgb * (exp(-max(d - 0.5, 0.0) * 0.55) * 0.085 + exp(-d * 0.16) * 0.022);
		}
	}
	col = mix(col, vec3(0.50, 0.51, 0.51), line);

	vec3 sketch = vec3(0.0);
	for (int i = 0; i < N; i++) {
		if (plan_state[i] > 0.5) {
			float d = box_sdf(p, plans[i]);
			float dash = step(0.42, fract((p.x + p.y) * 0.45));
			float w = plan_state[i] > 1.5 ? 0.16 : 0.09;
			float l = (1.0 - smoothstep(w, w + fwidth(d) * 1.2, abs(d))) * (plan_state[i] > 1.5 ? 1.0 : dash);
			vec3 tint = plan_state[i] > 1.5 ? vec3(1.0, 0.62, 0.18) : vec3(0.30, 0.55, 0.66);
			sketch += tint * l * (plan_state[i] > 1.5 ? 1.0 : 0.55);
			if (d < 0.0) {
				float diag = step(0.86, fract((p.x - p.y) * 0.3));
				sketch += tint * diag * (plan_state[i] > 1.5 ? 0.10 : 0.022);
			}
		}
	}
	ALBEDO = col;
	EMISSION = glow * (1.0 - line * 0.6) + sketch + col * (0.10 + line * 0.22);
	ROUGHNESS = 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
}
