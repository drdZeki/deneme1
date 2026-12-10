shader_type spatial;
// Okulun içindeki zeminler: parke, dama, karo ve halı desenleri.
// "frost" 1 iken zemini Buz Profesörü'nün buzu kaplar; oda kurtarılınca 0'a inerek erir.

uniform vec3 color_a : source_color = vec3(0.80, 0.60, 0.40);
uniform vec3 color_b : source_color = vec3(0.70, 0.50, 0.32);
uniform int pattern = 0; // 0 parke, 1 dama, 2 karo, 3 halı
uniform float tile = 1.0;
uniform float frost : hint_range(0.0, 1.0) = 0.0;
uniform float shine = 0.35;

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
	vec2 p = wpos.xz / tile;
	vec3 col;
	float rough = 0.6;
	if (pattern == 0) {
		// Parke: kaydırılmış tahta sıraları, derzler ve damar
		float rowf = p.y * 2.0;
		float row = floor(rowf);
		float px = (p.x + hash(vec2(row, 3.0)) * 4.0) / 2.4;
		float id = floor(px);
		float h = hash(vec2(id, row));
		col = mix(color_a, color_b, h);
		float sy = min(fract(rowf), 1.0 - fract(rowf));
		float sx = min(fract(px), 1.0 - fract(px)) * 2.4;
		col *= mix(0.7, 1.0, smoothstep(0.0, 0.05, sy) * smoothstep(0.0, 0.025, sx));
		col *= 0.94 + 0.06 * sin((p.x + h * 9.0) * 14.0 + sin(p.y * 22.0 + h * 5.0) * 1.5);
		rough = 0.45;
	} else if (pattern == 1) {
		// Dama (koridor muşambası)
		vec2 c = floor(p);
		col = mix(color_a, color_b, mod(c.x + c.y, 2.0));
		vec2 f = fract(p);
		float g = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
		col *= mix(0.86, 1.0, smoothstep(0.0, 0.03, g));
		col *= 0.97 + 0.03 * hash(c);
		rough = 0.35;
	} else if (pattern == 2) {
		// Karo: tek renk karolar, beyaz derz, hafif renk oynaması
		vec2 c = floor(p);
		vec2 f = fract(p);
		col = mix(color_a, color_b, step(0.82, hash(c + 5.0)));
		col *= 0.95 + 0.05 * hash(c);
		float g = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
		col = mix(vec3(0.93, 0.93, 0.95), col, smoothstep(0.02, 0.045, g));
		rough = 0.4;
	} else {
		// Halı: yumuşak lifli doku
		float n = vnoise(p * 6.0) * 0.5 + hash(floor(p * 60.0)) * 0.5;
		col = mix(color_a, color_b, n * 0.6);
		rough = 0.95;
	}
	// Buz örtüsü (kenarlardan erir gibi)
	float fn = vnoise(wpos.xz * 0.45) * 0.6 + vnoise(wpos.xz * 1.9) * 0.4;
	float fm = clamp((fn - (1.0 - frost * 1.15)) * 5.0, 0.0, 1.0);
	vec3 ice = mix(vec3(0.78, 0.89, 1.0), vec3(0.96, 0.99, 1.0), vnoise(wpos.xz * 5.0));
	col = mix(col, ice, fm * 0.92);
	ALBEDO = col;
	ROUGHNESS = mix(rough, 0.15, fm);
	SPECULAR = mix(shine, 0.8, fm);
	// Buzun üstünde pırıltılar
	vec2 gp = wpos.xz * 6.0;
	vec2 cell = floor(gp);
	float hh = hash(cell);
	float dotmask = 1.0 - smoothstep(0.03, 0.08, length(fract(gp) - 0.5));
	float tw = 0.5 + 0.5 * sin(TIME * 2.5 + hh * 60.0);
	EMISSION = vec3(0.8, 0.95, 1.0) * step(0.94, hh) * dotmask * tw * fm * 1.2;
}
