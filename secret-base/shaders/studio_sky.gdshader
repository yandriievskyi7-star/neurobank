shader_type sky;
// Студийный фон: у горизонта совпадает с туманом, вверху темнее.
uniform vec3 horizon : source_color = vec3(0.30, 0.33, 0.36);
uniform vec3 zenith : source_color = vec3(0.12, 0.14, 0.165);

void sky() {
	COLOR = mix(horizon, zenith, smoothstep(0.0, 0.35, EYEDIR.y));
}
