// Gökyüzü (hava sistemi): saat renk geçişi, güneş diski ve haresi, akan bulutlar (kaplama + koyuluk), gece yıldızları,
// şimşek parlaması. Bulutlar ufka doğru seyrekleşir; kapalı havada güneş bulutun arkasında kalır.
shader_type sky;

uniform vec3 ust : source_color = vec3(0.28, 0.48, 0.8);
uniform vec3 ufuk : source_color = vec3(0.68, 0.77, 0.87);
uniform vec3 alt : source_color = vec3(0.16, 0.18, 0.2);
uniform vec3 gunes_renk : source_color = vec3(1.0, 0.95, 0.85);
uniform vec3 bulut_renk : source_color = vec3(0.95, 0.96, 0.98);
uniform float bulut : hint_range(0.0, 1.0) = 0.3;      // kaplama
uniform float koyu : hint_range(0.0, 1.0) = 0.0;       // yağmur bulutu koyuluğu
uniform float yildiz : hint_range(0.0, 1.0) = 0.0;
uniform float simsek : hint_range(0.0, 1.0) = 0.0;
uniform vec2 akis = vec2(0.6, 0.2);                     // rüzgâr yönünde bulut akışı

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) {
	float v = 0.0, a = 0.5;
	for (int i = 0; i < 5; i++) { v += a * noise(p); p = p * 2.03 + vec2(1.7, 9.2); a *= 0.5; }
	return v;
}

void sky() {
	vec3 d = EYEDIR;
	float h = d.y;
	vec3 c = mix(ufuk, ust, smoothstep(0.0, 0.55, h));
	if (h < 0.0) c = mix(ufuk, alt, smoothstep(0.0, -0.25, h));
	float gunes_gorunur = 1.0;
	// bulutlar: göğü bir düzleme izdüşürüp akan fbm
	if (h > 0.0) {
		vec2 uv = d.xz / (h + 0.12) * 0.9 + akis * TIME * 0.006;
		float n = fbm(uv * 1.3);
		float cov = smoothstep(1.0 - bulut - 0.05, 1.0 - bulut + 0.3, n);
		cov *= smoothstep(0.0, 0.1, h);
		float ic = fbm(uv * 2.6 + 3.0);
		vec3 bc = mix(bulut_renk, bulut_renk * 0.38, clamp(koyu + ic * 0.35, 0.0, 1.0));
		// güneşe bakan kenarlar aydınlık
		if (LIGHT0_ENABLED) bc += gunes_renk * 0.18 * pow(max(dot(d, LIGHT0_DIRECTION), 0.0), 6.0) * (1.0 - koyu);
		c = mix(c, bc, cov);
		gunes_gorunur = 1.0 - cov;
		c += yildiz * step(0.9975, hash(floor(d.xz / (h + 0.25) * 220.0))) * smoothstep(0.05, 0.3, h) * (1.0 - cov) * 0.9;
	}
	if (LIGHT0_ENABLED) {
		float s = max(dot(d, LIGHT0_DIRECTION), 0.0);
		c += gunes_renk * (smoothstep(0.9993, 0.9997, s) * 6.0 * gunes_gorunur + pow(s, 64.0) * 0.35 * (0.4 + 0.6 * gunes_gorunur));
	}
	c = mix(c, vec3(0.85, 0.88, 1.0), simsek);
	COLOR = c;
}
