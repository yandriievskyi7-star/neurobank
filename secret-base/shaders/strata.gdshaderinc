// Общая раскраска геологического разреза: почва, глина, щебень, гранит.

float s_hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float s_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(s_hash(i), s_hash(i + vec2(1.0, 0.0)), f.x),
		mix(s_hash(i + vec2(0.0, 1.0)), s_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// p.x — координата вдоль среза, p.y — высота, depth — глубина под поверхностью.
vec3 strata_color(vec2 p, float depth) {
	float warp = (s_noise(p * vec2(0.045, 0.02)) - 0.5) * 9.0 + (s_noise(p * vec2(0.16, 0.1)) - 0.5) * 1.6;
	float y = p.y + warp + p.x * 0.06;
	float band = floor(y / 4.6);
	float in_band = fract(y / 4.6);
	float tone = s_hash(vec2(band, 3.7));
	vec3 rock = mix(vec3(0.030, 0.032, 0.035), vec3(0.066, 0.069, 0.074), tone);
	rock *= 0.86 + 0.28 * s_noise(p * vec2(0.5, 1.9));
	// Тонкие светлые границы пластов.
	float seam = smoothstep(0.035, 0.0, min(in_band, 1.0 - in_band));
	rock = mix(rock, vec3(0.16, 0.166, 0.175), seam * 0.5);
	// Трещины и вкрапления.
	float vein = abs(s_noise(vec2(p.x * 0.09 + p.y * 0.16, p.y * 0.05 - p.x * 0.02) + 17.0) - 0.5);
	rock *= mix(0.80, 1.0, smoothstep(0.0, 0.012, vein));
	float fleck = step(0.955, s_hash(floor(p * 2.4))) * smoothstep(0.42, 0.30, length(fract(p * 2.4) - 0.5));
	rock += fleck * 0.035;
	// Инженерная штриховка под 45°.
	float hatch = abs(fract((p.x + p.y) * 0.42) - 0.5);
	rock *= 1.0 + 0.10 * smoothstep(0.42, 0.5, hatch);

	float jitter = (s_noise(p * 0.7) - 0.5) * 0.7;
	float d = depth + jitter;
	vec3 gravel = mix(vec3(0.13, 0.127, 0.12), vec3(0.25, 0.24, 0.222), smoothstep(0.42, 0.62, s_noise(p * 2.6)));
	vec3 clay = vec3(0.215, 0.165, 0.12) * (0.85 + 0.3 * s_noise(p * vec2(0.4, 3.0)));
	vec3 soil = vec3(0.085, 0.066, 0.05);
	vec3 c = rock;
	c = mix(gravel, c, smoothstep(4.0, 4.25, d));
	c = mix(clay, c, smoothstep(2.3, 2.5, d));
	c = mix(soil, c, smoothstep(0.85, 1.0, d));
	return c;
}
