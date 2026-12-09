shader_type spatial;
// Rüzgârda dalgalanan bayrak.
render_mode cull_disabled;

uniform sampler2D flag_tex : source_color, filter_linear_mipmap;
uniform float wave_speed = 4.0;
uniform float wave_amount = 0.18;

void vertex() {
	float k = UV.x;
	VERTEX.z += sin(UV.x * 7.0 - TIME * wave_speed) * wave_amount * k;
	VERTEX.y += sin(UV.x * 5.0 - TIME * wave_speed * 0.7) * wave_amount * 0.3 * k;
}

void fragment() {
	vec4 c = texture(flag_tex, UV);
	float shade = 0.85 + 0.15 * sin(UV.x * 7.0 - TIME * wave_speed + 1.2);
	ALBEDO = c.rgb * shade;
	ROUGHNESS = 0.8;
}
