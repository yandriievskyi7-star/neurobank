shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Поверхность диорамы: гранёный рельеф, снег, плоскость разреза и режим разведки.

#include "res://shaders/strata.gdshaderinc"

global uniform float clip_z;
global uniform vec4 tunnel_hole; // x0, x1, высота, включено
global uniform float snow_amount;
global uniform float scan_mix;
global uniform float sweep_x;

const int PADS = 12;
uniform vec4 pads[PADS]; // x0, z0, x1, z1 — площадки построенных объектов
uniform vec4 pad_color[PADS]; // rgb, a — видимость
uniform vec4 lift_hole = vec4(0.0); // x, z, радиус

// Краски биома, см. Layout.paint.
uniform vec3 grass_a = vec3(0.090, 0.135, 0.062);
uniform vec3 grass_b = vec3(0.185, 0.205, 0.105);
uniform vec3 dirt_c = vec3(0.255, 0.215, 0.160);
uniform float rock_up = 0.0; // на сколько выше начинается голая скала
uniform float rock_soft = 0.0; // насколько круче склон ещё зарастает
uniform float snow_down = 0.0; // на сколько ниже лежит вершинный снег

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float grid_line(vec2 p, float cell, float width) {
	vec2 g = abs(fract(p / cell + 0.5) - 0.5) * cell;
	vec2 fw = fwidth(p);
	vec2 l = 1.0 - smoothstep(vec2(width), vec2(width) + fw * 1.5, g);
	return max(l.x, l.y);
}

void fragment() {
	if (wpos.z > clip_z + 0.001) {
		discard;
	}
	// Сквозной тоннель пробивает рельеф у порталов.
	if (tunnel_hole.w > 0.5 && wpos.z > -12.6 && wpos.z < 0.6 && wpos.y > 0.12 && wpos.y < tunnel_hole.z
			&& wpos.x > tunnel_hole.x && wpos.x < tunnel_hole.y) {
		discard;
	}
	// Штольня в западном склоне.
	if (wpos.x > -54.0 && wpos.x < -38.0 && wpos.z > -21.2 && wpos.z < -16.8 && wpos.y > 0.12 && wpos.y < 4.8) {
		discard;
	}

	if (lift_hole.z > 0.0 && distance(wpos.xz, lift_hole.xy) < lift_hole.z && wpos.y < 0.5) {
		discard;
	}

	vec3 view_normal = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	view_normal = faceforward(view_normal, -VIEW, view_normal);
	if (dot(view_normal, VIEW) < 0.0) {
		view_normal = -view_normal;
	}
	ROUGHNESS = 1.0;

	if (!FRONT_FACING) {
		// Видим изнанку сквозь плоскость разреза: красим её как срез породы.
		vec3 cam = CAMERA_POSITION_WORLD;
		vec3 dir = normalize(wpos - cam);
		vec3 cap = cam + dir * ((clip_z - cam.z) / dir.z);
		ALBEDO = strata_color(cap.xy, 20.0);
		NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
	} else {
		NORMAL = view_normal;

		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(view_normal, 0.0)).xyz);
		float slope = 1.0 - clamp(wn.y, 0.0, 1.0);
		float patches = s_noise(wpos.xz * 0.09) * 0.6 + s_noise(wpos.xz * 0.31) * 0.4;
		// Луг: два тона, пятна сухой травы, мелкая рябь вблизи; скала: наклонные пласты и лишайник.
		float fine = s_noise(wpos.xz * 1.7) * 0.6 + s_noise(wpos.xz * 4.1) * 0.4;
		float near_k = 1.0 - smoothstep(0.15, 0.9, fwidth(wpos.x) + fwidth(wpos.z));
		vec3 grass = mix(grass_a, grass_b, patches);
		grass *= mix(1.0, 0.80 + 0.40 * fine, near_k);
		vec3 dirt = dirt_c;
		float bed = wpos.y + wpos.x * 0.10 + s_noise(wpos.xz * 0.05) * 7.0;
		float layer = s_hash(vec2(floor(bed / 2.6), 1.7));
		vec3 rock = mix(vec3(0.150, 0.150, 0.158), vec3(0.330, 0.318, 0.300), layer * 0.65 + s_noise(wpos.xz * 0.2 + wpos.y * 0.13) * 0.35);
		rock = mix(rock, vec3(0.115, 0.135, 0.085), smoothstep(0.62, 0.40, slope) * smoothstep(26.0, 6.0, wpos.y) * smoothstep(0.35, 0.7, patches) * 0.8);
		rock *= mix(1.0, 0.86 + 0.28 * fine, near_k);
		vec3 col = mix(grass, dirt, smoothstep(0.62, 0.78, patches) * 0.6);
		float rockness = clamp(smoothstep(0.10 + rock_soft, 0.26 + rock_soft, slope) + smoothstep(9.0 + rock_up, 19.0 + rock_up, wpos.y + patches * 6.0), 0.0, 1.0);
		col = mix(col, rock, rockness);
		for (int i = 0; i < PADS; i++) {
			if (pad_color[i].a > 0.01) {
				vec2 c = (pads[i].xy + pads[i].zw) * 0.5;
				vec2 q = abs(wpos.xz - c) - (pads[i].zw - pads[i].xy) * 0.5;
				float inside = 1.0 - smoothstep(-0.1, 0.1, max(q.x, q.y));
				vec2 joint = abs(fract(wpos.xz / 4.0) - 0.5);
				float seam = step(0.49, max(joint.x, joint.y));
				col = mix(col, pad_color[i].rgb * (1.0 - seam * 0.18), inside * pad_color[i].a);
			}
		}
		// Вершинный снег держится на пологих гранях, сезонный ложится везде.
		float cap_snow = smoothstep(27.0 - snow_down, 34.0 - snow_down, wpos.y + patches * 9.0) * smoothstep(0.50, 0.28, slope);
		float fall = smoothstep(1.0 - snow_amount, 1.35 - snow_amount, patches * 0.6 + 0.55) * smoothstep(0.62, 0.25, slope) * step(0.01, snow_amount);
		col = mix(col, vec3(0.80, 0.84, 0.88), clamp(max(cap_snow, fall), 0.0, 1.0));

		if (scan_mix > 0.001) {
			float lum = dot(col, vec3(0.3, 0.6, 0.1));
			vec3 sc = mix(vec3(0.008, 0.028, 0.036), vec3(0.055, 0.13, 0.15), lum * 1.7);
			float cont = abs(fract(wpos.y / 4.0 + 0.5) - 0.5) * 4.0;
			float cl = (1.0 - smoothstep(0.0, fwidth(wpos.y) * 1.4 + 0.02, cont)) * step(0.4, wpos.y);
			sc += vec3(0.03, 0.13, 0.13) * cl;
			float minor = grid_line(wpos.xz, 10.0, 0.03);
			float major = grid_line(wpos.xz + vec2(20.0, 0.0), 40.0, 0.12);
			sc += vec3(0.015, 0.06, 0.065) * minor + vec3(0.05, 0.22, 0.22) * major;
			col = mix(col, sc, scan_mix);
			EMISSION += (vec3(0.004, 0.02, 0.02) * minor + vec3(0.02, 0.12, 0.12) * major) * scan_mix;
		}
		// Полоса спутниковой съёмки видна в любом режиме.
		float sweep = exp(-abs(wpos.x - sweep_x) * 0.55) + 0.25 * step(sweep_x - 14.0, wpos.x) * step(wpos.x, sweep_x);
		EMISSION += vec3(0.10, 0.85, 0.80) * sweep * 0.7;
		ALBEDO = col;
	}
}
