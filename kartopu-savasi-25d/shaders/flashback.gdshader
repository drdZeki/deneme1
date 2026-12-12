shader_type canvas_item;
// Hikâye: "Biraz önce..." sahneleri için eski fotoğraf (sepya) görünümü ve kenar kararması.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	float g = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 sep = vec3(g * 1.08 + 0.05, g * 0.94 + 0.02, g * 0.76);
	vec2 d = (SCREEN_UV - 0.5) * vec2(1.0, 0.8);
	float vig = smoothstep(0.75, 0.3, length(d) * 1.3);
	vec3 col = mix(c, sep, amount * 0.78);
	col *= mix(1.0, 0.5 + 0.5 * vig, amount);
	COLOR = vec4(col, 1.0);
}
