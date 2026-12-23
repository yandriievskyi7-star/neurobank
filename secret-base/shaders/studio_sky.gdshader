shader_type sky;
// Студийный фон: у горизонта совпадает с туманом, вверху темнее.
uniform vec3 horizon : source_color = vec3(0.40, 0.455, 0.51);
uniform vec3 zenith : source_color = vec3(0.17, 0.235, 0.32);

void sky() {
	COLOR = mix(horizon, zenith, smoothstep(0.0, 0.35, EYEDIR.y));
}
