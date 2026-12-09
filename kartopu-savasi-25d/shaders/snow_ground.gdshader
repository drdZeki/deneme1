shader_type spatial;
// Karlı zemin: yumuşak gölgeli kar dokusu + ışıkta parlayan kar kristalleri.

uniform vec3 base_color : source_color = vec3(0.93, 0.95, 0.99);
uniform vec3 shade_color : source_color = vec3(0.74, 0.82, 0.95);
uniform vec3 sparkle_color : source_color = vec3(1.0, 1.0, 1.0);
uniform float sparkle_amount = 1.0;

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
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	float n = vnoise(p * 0.12) * 0.55 + vnoise(p * 0.45) * 0.3 + vnoise(p * 1.7) * 0.15;
	vec3 col = mix(shade_color, base_color, smoothstep(0.3, 0.72, n));
	ALBEDO = col;
	ROUGHNESS = 0.9;
	SPECULAR = 0.3;

	// Kar kristali pırıltıları (kameraya göre yanıp söner)
	vec2 gp = p * 7.0;
	vec2 cell = floor(gp);
	float h = hash(cell);
	vec2 inner = fract(gp) - vec2(hash(cell + 3.1), hash(cell + 7.7)) * 0.6 - 0.2;
	float dotmask = 1.0 - smoothstep(0.03, 0.08, length(inner));
	float tw = 0.5 + 0.5 * sin(TIME * 2.5 + h * 60.0 + (VIEW.x + VIEW.y) * 25.0);
	float sp = step(0.93, h) * dotmask * tw * sparkle_amount;
	EMISSION = sparkle_color * sp * 1.4;
}
