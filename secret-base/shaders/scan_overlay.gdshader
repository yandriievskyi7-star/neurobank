shader_type canvas_item;
// Экран разведки: холодная тонировка, строчная развёртка, виньетка.
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform float mix_amount = 0.0;
uniform float alert = 0.0;

void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	float lum = dot(c, vec3(0.3, 0.59, 0.11));
	vec3 cold = mix(c, vec3(lum) * vec3(0.62, 1.05, 1.04), 0.30);
	cold *= 0.96 + 0.04 * sin(FRAGCOORD.y * 1.6);
	vec2 q = SCREEN_UV - 0.5;
	float vig = smoothstep(0.85, 0.25, length(q));
	cold *= mix(0.55, 1.0, vig);
	vec3 col = mix(c, cold, mix_amount);
	col = mix(col, vec3(0.75, 0.12, 0.08), alert * (1.0 - vig) * 0.22);
	COLOR = vec4(col, 1.0);
}
