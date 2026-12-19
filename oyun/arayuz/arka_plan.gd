# Arka plan teması (menü ve giriş ekranı): stadyum yerine oyunun kendi görsel dili — koyu lacivert zemin, çok hafif
# biçilmiş çim şeritleri, ince saha çizgileri, yavaş süzülen projektör ışıkları, geçiş animasyonundaki gibi yuvarlak
# uçlu lacivert / sarı çubuklar ve ince tane. Tek ColorRect + gölgelendirici (3B sahne yok, telefonu yormaz).
#  tur 0 (menü): saha çizgileri sağda, sakin; tur 1 (giriş): ortada büyük "A" amblemi silüeti, sarı ışıma, file deseni
class_name ArkaPlan
extends ColorRect

const KOD := """
shader_type canvas_item;
uniform int tur = 0;
uniform vec2 boyut = vec2(1280.0, 592.0);
const vec3 LACI = vec3(0.022, 0.035, 0.075);
const vec3 LACI2 = vec3(0.05, 0.09, 0.18);
const vec3 SARI = vec3(1.0, 0.78, 0.16);

float halka(vec2 p, vec2 m, float r, float k) { return 1.0 - smoothstep(k * 0.5, k * 0.5 + 1.5, abs(length(p - m) - r)); }
float cizgi(vec2 p, vec2 a, vec2 b, float k) {
	vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return 1.0 - smoothstep(k * 0.5, k * 0.5 + 1.5, length(pa - ba * h));
}
float kapsul(vec2 p, vec2 a, vec2 b, float r) {
	vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return 1.0 - smoothstep(r - 1.0, r + 1.0, length(pa - ba * h));
}
float kutu_cerceve(vec2 p, vec2 m, vec2 y, float k) {
	vec2 d = abs(p - m) - y; float s = length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
	return 1.0 - smoothstep(k * 0.5, k * 0.5 + 1.5, abs(s));
}
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
// "A" amblemi silüeti (iki kol + taşan çubuk + top) — giriş ekranı
float a_amblem(vec2 p, vec2 m, float r) {
	vec2 q = (p - m) / r;
	float kol1 = kapsul(q * r, vec2(0.0, -0.9) * r, vec2(-0.62, 0.78) * r, 0.13 * r);
	float kol2 = kapsul(q * r, vec2(0.0, -0.9) * r, vec2(0.62, 0.78) * r, 0.13 * r);
	float cubuk = kapsul(q * r, vec2(-1.2, 0.2) * r, vec2(1.2, 0.2) * r, 0.14 * r);
	// iki bacak arasında top (halka yok — çerçeveli A başka bir simgeye benzemesin)
	float top_ = 1.0 - smoothstep(0.2 * r - 1.0, 0.2 * r + 1.0, length(p - (m + vec2(0.0, 0.55) * r)));
	return max(max(kol1, kol2), max(cubuk, top_));
}
void fragment() {
	vec2 p = UV * boyut;
	float t = TIME;
	// zemin: sol üstten sağ alta koyulaşan lacivert
	vec3 r = mix(LACI2, LACI, clamp(UV.x * 0.6 + UV.y * 0.7, 0.0, 1.0));
	// biçilmiş çim şeritleri (çapraz, çok hafif yeşilimsi)
	float serit = step(0.5, fract((p.x * 0.8 + p.y * 0.45) / 130.0));
	r = mix(r, r + vec3(0.0, 0.025, 0.012), serit * 0.8);
	// saha çizgileri
	vec2 m = tur == 0 ? vec2(boyut.x * 0.78, boyut.y * 0.55) : vec2(boyut.x * 0.5, boyut.y * 0.52);
	float sc = halka(p, m, boyut.y * 0.28, 2.0);
	sc = max(sc, cizgi(p, vec2(m.x, -10.0), vec2(m.x, boyut.y + 10.0), 2.0));
	sc = max(sc, 1.0 - smoothstep(4.0, 6.0, length(p - m)));
	if (tur == 0) sc = max(sc, kutu_cerceve(p, vec2(boyut.x * 1.02, m.y), vec2(boyut.y * 0.33, boyut.y * 0.42), 2.0));
	r += vec3(0.75, 0.85, 1.0) * sc * 0.07;
	// file deseni (giriş): altıgen benzeri ızgara, sağa doğru söner
	if (tur == 1) {
		vec2 g = p / 26.0; g.x += 0.5 * mod(floor(g.y), 2.0);
		vec2 f = abs(fract(g) - 0.5);
		float file = 1.0 - smoothstep(0.44, 0.49, max(f.x, f.y));
		r += vec3(0.6, 0.75, 1.0) * file * 0.035 * (1.0 - UV.y * 0.6);
		// "A" amblemi silüeti + arkasında sarı ışıma
		float isima = exp(-length(p - m) / (boyut.y * 0.35));
		r += SARI * isima * 0.1 * (0.85 + 0.15 * sin(t * 1.3));
		vec2 am = m + vec2(0.0, -boyut.y * 0.02);
		float golge = a_amblem(p - vec2(10.0, 14.0), am, boyut.y * 0.3);
		r = mix(r, LACI * 0.6, golge * 0.6);
		float a = a_amblem(p, am, boyut.y * 0.3);
		float parla = 0.5 + 0.5 * sin(t * 0.9 + (p.x - p.y) * 0.004);           // amblemin üstünden geçen ışık
		r = mix(r, mix(SARI * 0.72, SARI, parla * 0.4), a * 0.62);
	}
	// süzülen projektör ışıkları (iki geniş, yumuşak çapraz huzme)
	for (int i = 0; i < 2; i++) {
		float fi = float(i);
		float x = fract(t * 0.025 + fi * 0.5) * (boyut.x + 900.0) - 450.0;
		float d = abs((p.x - x) + (p.y - boyut.y * 0.5) * 0.55);
		r += vec3(0.55, 0.65, 0.95) * exp(-d / 120.0) * 0.045;
	}
	// geçişteki gibi yuvarlak uçlu çubuklar (yavaş süzülür)
	float kay = sin(t * 0.25) * 30.0;
	float c1 = kapsul(p, vec2(-80.0 + kay, boyut.y * 0.86), vec2(boyut.x * 0.34 + kay, boyut.y * 0.86), 14.0);
	float c2 = kapsul(p, vec2(boyut.x * 0.7 - kay, boyut.y * 0.1), vec2(boyut.x + 80.0, boyut.y * 0.1), 9.0);
	float c3 = kapsul(p, vec2(boyut.x * 0.08 + kay * 0.5, boyut.y * 0.93), vec2(boyut.x * 0.2 + kay * 0.5, boyut.y * 0.93), 4.0);
	r = mix(r, LACI2 * 1.35, max(c1, c2) * 0.8);
	r = mix(r, SARI, c3 * 0.9);
	float c4 = kapsul(p, vec2(boyut.x * 0.86 - kay * 0.6, boyut.y * 0.16), vec2(boyut.x * 0.95 - kay * 0.6, boyut.y * 0.16), 3.5);
	r = mix(r, SARI, c4 * 0.8);
	// kenar karartma ve ince tane
	float vin = smoothstep(1.25, 0.35, length((UV - 0.5) * vec2(1.3, 1.0)));
	r *= 0.72 + 0.28 * vin;
	r += (hash(p + fract(t) * 13.0) - 0.5) * 0.018;
	COLOR = vec4(r, 1.0);
}
"""

static func yeni(t := 0) -> ArkaPlan:
	var a := ArkaPlan.new()
	var sh := Shader.new(); sh.code = KOD
	var m := ShaderMaterial.new(); m.shader = sh; m.set_shader_parameter("tur", t)
	a.material = m; a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	a.resized.connect(func(): m.set_shader_parameter("boyut", a.size))
	return a
