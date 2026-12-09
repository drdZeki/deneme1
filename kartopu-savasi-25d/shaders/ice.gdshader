shader_type spatial;
// Donmuş gölet: parlak, çizikli buz yüzeyi.

uniform vec3 deep_color : source_color = vec3(0.45, 0.72, 0.92);
uniform vec3 light_color : source_color = vec3(0.80, 0.94, 1.0);

varying vec3 wpos;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	float n = vnoise(p * 0.35) * 0.7 + vnoise(p * 1.3) * 0.3;
	// Kenara doğru açılan renk (UV merkezden uzaklık)
	float edge = clamp(length(UV - vec2(0.5)) * 2.0, 0.0, 1.0);
	vec3 col = mix(deep_color, light_color, clamp(n * 0.6 + edge * 0.6, 0.0, 1.0));
	// Paten çizikleri
	float s1 = abs(sin(p.x * 1.7 + p.y * 0.6 + sin(p.y * 0.8) * 1.5));
	float s2 = abs(sin(p.x * 0.5 - p.y * 2.1 + sin(p.x * 0.9) * 1.2));
	float scratch = (1.0 - smoothstep(0.0, 0.05, s1)) * step(0.55, vnoise(p * 0.7));
	scratch += (1.0 - smoothstep(0.0, 0.04, s2)) * step(0.6, vnoise(p * 0.6 + 11.0));
	col = mix(col, vec3(0.95, 0.99, 1.0), clamp(scratch, 0.0, 1.0) * 0.7);
	ALBEDO = col;
	ROUGHNESS = 0.08;
	METALLIC = 0.0;
	SPECULAR = 0.9;
	RIM = 0.4;
	RIM_TINT = 0.6;
}
