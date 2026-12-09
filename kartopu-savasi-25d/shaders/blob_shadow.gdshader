shader_type spatial;
// Karakterlerin ve kartoplarının altındaki yumuşak yuvarlak gölge.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 tint : source_color = vec3(0.22, 0.30, 0.50);
uniform float strength = 0.45;

void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	ALBEDO = tint;
	ALPHA = (1.0 - smoothstep(0.35, 1.0, d)) * strength * COLOR.a;
}
