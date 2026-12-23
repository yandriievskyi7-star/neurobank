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
uniform vec2 dark = vec2(-42.0, -120.0); // где порода начинает темнеть и где темна совсем

// «Глубина»: сетка участков. Числа те же, что в deep_map.gd.
uniform bool deep = false;
uniform sampler2D grid_tex : filter_nearest, repeat_disable; // rgb свет; a: 0 порода, 1 открыто, 0.1..0.45 забой слева, 0.5..0.85 справа
uniform sampler2D mark_tex : filter_nearest, repeat_disable; // rgb находка; a: +1 находка, +2 можно копать, +4 выбрано, +8 в очереди
const int COLS = 9;
const int ROWS = 30;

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

vec4 cell_box(int f, int c) {
	float y = -21.0 - 11.0 * float(f);
	if (c == 4) {
		return vec4(-4.0, y, 4.0, f == 0 ? -0.8 : y + 11.0);
	}
	float x = c < 4 ? -52.0 + 12.0 * float(c) : 4.0 + 12.0 * float(c - 5);
	return vec4(x, y, x + 12.0, y + 8.0);
}

int col_of(float x) {
	if (x < -4.0) {
		return int(floor((x + 52.0) / 12.0));
	}
	return x <= 4.0 ? 4 : 5 + int(floor((x - 4.0) / 12.0));
}

// Свой вид у каждого пласта: вода, руда, старый бетон, жар, тишина.
void layers(vec2 p, inout vec3 col, inout vec3 lit) {
	float y = -11.5 - p.y + (s_noise(p * 0.11) - 0.5) * 4.0 + (s_noise(p * 0.5) - 0.5) * 1.2;
	if (y < 0.0) {
		return;
	}
	float n = clamp(y / 55.0, 0.0, 5.99);
	int l = int(n);
	float seam = smoothstep(0.022, 0.0, fract(n)) * step(0.5, n);
	if (l == 1) {
		float wet = smoothstep(0.60, 0.72, s_noise(vec2(p.x * 0.12, p.y * 0.9)));
		col = col * vec3(0.72, 1.02, 1.30) + vec3(0.004, 0.022, 0.040) * wet;
	} else if (l == 2) {
		float v = smoothstep(0.66, 0.74, s_noise(p * vec2(0.35, 0.8)));
		col = col * vec3(1.45, 0.98, 0.72) + vec3(0.070, 0.030, 0.008) * v;
	} else if (l == 3) {
		vec2 q = fract(p / vec2(6.0, 3.6));
		float joint = 1.0 - smoothstep(0.012, 0.03, min(min(q.x, 1.0 - q.x), min(q.y, 1.0 - q.y) * 0.6));
		float slab = step(0.45, s_noise(floor(p / vec2(6.0, 3.6)) * 0.7 + 9.0));
		col = mix(col * vec3(0.95, 1.05, 0.98), vec3(0.085, 0.092, 0.088) * (0.8 + 0.4 * s_noise(p * 1.7)), slab * 0.75);
		col = mix(col, vec3(0.03), joint * slab);
	} else if (l == 4) {
		float v = abs(s_noise(p * 0.16 + 31.0) - 0.5);
		col *= vec3(1.55, 0.78, 0.62);
		lit += vec3(0.55, 0.09, 0.02) * smoothstep(0.022, 0.0, v) * (0.55 + 0.45 * sin(TIME * 0.9 + p.x * 0.05 + p.y * 0.08));
	} else if (l == 5) {
		col *= vec3(0.72, 0.60, 1.25);
		vec2 q = p * 0.55;
		float star = step(0.93, s_hash(floor(q))) * smoothstep(0.16, 0.02, length(fract(q) - 0.5));
		lit += vec3(0.55, 0.42, 1.0) * star * (0.4 + 0.6 * pow(0.5 + 0.5 * sin(TIME * 2.17), 6.0));
	}
	col = mix(col, vec3(0.20, 0.20, 0.20), seam * 0.6);
}

void fragment() {
	vec2 p = wpos.xy;
	vec3 col = strata_color(p, depth);
	vec3 lit = vec3(0.0);
	if (deep) {
		layers(p, col, lit);
	}
	// Глубже базы и в стороны от неё порода уходит в темноту: взгляд остаётся на залах.
	float quiet = max(smoothstep(dark.x, dark.y, p.y), smoothstep(110.0, 230.0, abs(p.x)) * smoothstep(-2.0, -30.0, p.y));
	col = mix(col, vec3(0.018, 0.021, 0.026), quiet * (deep ? 0.94 : 0.8));
	lit *= 1.0 - quiet;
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
	vec3 sketch = vec3(0.0);
	if (deep && p.y < 0.0) {
		int f0 = int(floor((-11.5 - p.y) / 11.0));
		int c0 = col_of(p.x);
		for (int df = -1; df <= 1; df++) {
			for (int dc = -1; dc <= 1; dc++) {
				ivec2 at = ivec2(c0 + dc, f0 + df);
				if (at.x < 0 || at.y < 0 || at.x >= COLS || at.y >= ROWS) {
					continue;
				}
				vec4 g = texelFetch(grid_tex, at, 0);
				vec4 r = cell_box(at.y, at.x);
				if (g.a > 0.02) {
					float raw = 0.0;
					if (g.a < 0.95) {
						float t = g.a < 0.48 ? (g.a - 0.1) / 0.35 : (g.a - 0.5) / 0.35;
						raw = 1.0;
						if (at.x == 4) {
							r.y = mix(r.w, r.y, t);
						} else if (g.a < 0.48) {
							r.z = mix(r.x, r.z, t);
						} else {
							r.x = mix(r.z, r.x, t);
						}
					}
					float d = box_sdf(p, r);
					d += raw * rough_edge * smoothstep(-1.0, 0.0, d);
					if (d < 0.001) {
						discard;
					}
					line = max(line, (1.0 - raw) * (1.0 - smoothstep(0.30, 0.38, d)));
					glow += g.rgb * (exp(-max(d - 0.4, 0.0) * 0.55) * 0.085 + exp(-d * 0.16) * 0.016);
				}
				vec4 m = texelFetch(mark_tex, at, 0);
				if (m.a > 0.5 && g.a < 0.95) {
					int bits = int(m.a + 0.5);
					vec4 b = at.x == 4 ? vec4(r.x, r.y, r.z, r.y + 11.0) : cell_box(at.y, at.x);
					float d = box_sdf(p, b);
					if ((bits & 1) == 1 && d < 0.0) {
						// Находка проступает жилами сквозь породу.
						float v = smoothstep(0.57, 0.70, s_noise(p * 0.85 + float(at.x * 7 + at.y))) * smoothstep(0.0, -2.2, d);
						col = mix(col, m.rgb * 0.30, v * 0.75);
						lit += m.rgb * v * (0.16 + 0.05 * sin(TIME * 1.6 + p.x));
					}
					if (bits >= 2) {
						bool sel = (bits & 4) == 4;
						bool next = (bits & 8) == 8;
						float w = sel ? 0.18 : next ? 0.15 : 0.10;
						float dash = sel ? 1.0 : step(0.42, fract((p.x + p.y) * 0.45));
						float l = 1.0 - smoothstep(w, w + fwidth(d) * 1.2, abs(d + 0.5));
						sketch += (sel ? vec3(1.0, 0.62, 0.18) : next ? vec3(0.45, 0.95, 1.0) : vec3(0.21, 0.38, 0.46)) * l * dash;
					}
				} else if (m.a > 3.5) {
					float d = box_sdf(p, r);
					sketch += vec3(1.0, 0.62, 0.18) * (1.0 - smoothstep(0.16, 0.3, abs(d - 0.2)));
				}
			}
		}
	}
	col = mix(col, vec3(0.50, 0.51, 0.51), line);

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
	EMISSION = lit + glow * (1.0 - line * 0.6) + sketch + col * (0.10 + line * 0.22);
	ROUGHNESS = 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
}
