shader_type spatial;
render_mode cull_disabled;
// Taraftar (Z10, MultiMesh; model: TaraftarMesh). Parça kimliği UV.x'te; eklemler burada döner.
// INSTANCE_CUSTOM: r faz · g hareketlilik (0,82 üstü ultras: hep ayakta) · b takım (1 ev, 0 deplasman, 0,5 tarafsız)
//                  a aksesuar (0 yok, 0,5 atkı, 1 bayrak). COLOR: forma rengi (örnek başına).
// Durum (ana her kare): cosku (pozisyon heyecanı) · gol_ev / gol_dep (gol sevinci, söner) · uzgun_ev / uzgun_dep (gol
// yiyen taraf) · bitti (maç sonu) · sonuc_ev (1 ev kazandı, 0 berabere, -1 kaybetti).
// Davranış: çoğu oturur; heyecan artınca hareketli olanlar kalkar; gol atan taraf ayağa fırlar, zıplar, kollar /
// atkılar / bayraklar havada; gol yiyen taraf oturur, elleri başında; maç sonu kazanan ayakta coşar, kaybeden oturur
// ve elleri başına gider, beraberlikte ayakta alkış.
uniform float cosku = 0.3;
uniform float gol_ev = 0.0;
uniform float gol_dep = 0.0;
uniform float uzgun_ev = 0.0;
uniform float uzgun_dep = 0.0;
uniform float bitti = 0.0;
uniform float sonuc_ev = 0.0;
uniform vec3 ev2 : source_color = vec3(1.0);
uniform vec3 dep2 : source_color = vec3(1.0);

varying vec3 renk;

mat3 rx(float a) { float c = cos(a), s = sin(a); return mat3(vec3(1, 0, 0), vec3(0, c, s), vec3(0, -s, c)); }
mat3 rz(float a) { float c = cos(a), s = sin(a); return mat3(vec3(c, s, 0), vec3(-s, c, 0), vec3(0, 0, 1)); }

// kolun (taraf s) bir noktasını poza göre taşı: omuzda eğim (pitch, X) + açılma (Z), dirsekte bükülme
vec3 kol(vec3 p, float s, bool on_kol, float pitch, float acil, float buk) {
	vec3 omuz = vec3(s * 0.23, 1.0, 0.0);
	vec3 dirsek = vec3(s * 0.25, 0.72, -0.06);
	vec3 yerel = on_kol ? (dirsek - omuz) + rx(buk) * (p - dirsek) : p - omuz;
	return omuz + rz(acil) * (rx(pitch) * yerel);
}

float h1(float x) { return fract(sin(x * 91.7) * 43758.5453); }

void vertex() {
	int parca = int(floor(UV.x * 16.0));
	float faz = INSTANCE_CUSTOM.r; float akt = INSTANCE_CUSTOM.g; float tk = INSTANCE_CUSTOM.b; float aks = INSTANCE_CUSTOM.a;
	float ev = step(0.75, tk); float dep = step(tk, 0.25);
	float gol = gol_ev * ev + gol_dep * dep;
	float uz = uzgun_ev * ev + uzgun_dep * dep;
	float sonuc = sonuc_ev * ev - sonuc_ev * dep;
	float kazandi = bitti * step(0.5, sonuc);
	float kaybetti = bitti * step(0.5, -sonuc);
	float berabere = bitti * (1.0 - abs(sign(sonuc_ev)));
	float t = TIME + faz * 7.0;
	// ayakta mı (kişiye göre yumuşak eşik: hepsi aynı anda kalkmasın)
	float esik = 1.0 - cosku * 0.55;
	float ayak = clamp(smoothstep(0.8, 0.84, akt) + smoothstep(esik, esik + 0.05, akt) + gol * smoothstep(0.0, 0.3, gol + faz * 0.3) + kazandi + berabere * step(0.4, akt), 0.0, 1.0);
	ayak *= 1.0 - clamp(uz + kaybetti, 0.0, 1.0) * step(akt, 0.95);
	float zip = ayak * max(sin(t * (5.5 + akt * 2.0)), 0.0) * (0.02 + gol * 0.2 + kazandi * 0.14 + cosku * 0.04 * step(0.82, akt));
	// kol pozları
	float bayrakli = step(0.75, aks);
	float kaldir = clamp(gol + kazandi + step(0.25, aks) * step(0.55, akt) * cosku * 1.2, 0.0, 1.0);
	float bas = clamp(uz + kaybetti, 0.0, 1.0) * (1.0 - kaldir);
	float alkis = clamp(step(0.55, akt) * cosku * 0.9 + berabere, 0.0, 1.0) * (1.0 - kaldir) * (1.0 - bas);
	vec3 v = VERTEX;
	float s = v.x < 0.0 ? -1.0 : 1.0;                 // bacaklar için taraf
	// sağ kol (bayraklı ise hep bayrağı tutar, sallar)
	float pitch = kaldir * 2.8 + alkis * 1.25 + bas * 2.45 + sin(t * 3.0) * 0.12 * kaldir;
	float acilma = (-0.28 * alkis + 0.55 * bas) + sin(t * 13.0) * 0.12 * alkis;   // + dışa açılma (sağ kol için)
	float buk = alkis * 0.55 + bas * 1.95 - kaldir * 0.55;
	float aL = -acilma;
	float pitch_r = mix(pitch, 2.3 + sin(t * 2.6) * 0.45 + kaldir * 0.4, bayrakli);
	float aR = mix(acilma, 0.15, bayrakli);
	float buk_r = mix(buk, -0.3, bayrakli);
	vec3 elL = kol(vec3(-0.15, 0.56, -0.3), -1.0, true, pitch, aL, buk);
	vec3 elR = kol(vec3(0.15, 0.56, -0.3), 1.0, true, pitch_r, aR, buk_r);
	if (parca == 3) v = kol(v, -1.0, false, pitch, aL, buk);
	else if (parca == 4) v = kol(v, -1.0, true, pitch, aL, buk);
	else if (parca == 5) v = kol(v, 1.0, false, pitch_r, aR, buk_r);
	else if (parca == 6) v = kol(v, 1.0, true, pitch_r, aR, buk_r);
	else if (parca == 9) {                          // atkı: iki elin arasında, ortası hafif sarkar
		float atkili = step(0.25, aks) * (1.0 - bayrakli);
		vec3 p = mix(elL, elR, UV2.x) + vec3(0.0, -0.03 - UV2.y * 0.17 - sin(UV2.x * 3.1416) * 0.05 * (1.0 - kaldir), -0.03);
		v = mix(elR, p, atkili);
	} else if (parca == 10 || parca == 11) {        // bayrak: sağ elde, bez dalgalanır
		vec3 p = v;
		if (parca == 11) p.z += sin(t * 7.0 + UV2.x * 5.0) * 0.08 * UV2.x;
		v = mix(elR, elR + p, bayrakli);
	}
	// bacaklar: oturma ↔ ayakta
	if (parca == 7) {
		vec3 kalca = vec3(s * 0.1, 0.45, -0.02);
		v = kalca + rx(-1.5708 * ayak) * (v - kalca) + vec3(0.0, 0.47 * ayak, 0.0);
	} else if (parca == 8) {
		v += vec3(0.0, 0.05, 0.4) * ayak;
	} else {
		v += vec3(0.0, 0.47 * ayak + zip, 0.0);       // gövde, baş, kollar, aksesuarlar
	}
	VERTEX = v;
	// renkler
	vec3 forma = COLOR.rgb;
	vec3 ikinci = ev > 0.5 ? ev2 : (dep > 0.5 ? dep2 : vec3(0.92));
	vec3 ten = mix(vec3(0.85, 0.66, 0.52), vec3(0.45, 0.3, 0.2), h1(faz * 3.1) * h1(faz * 3.1));
	vec3 sac = mix(vec3(0.06, 0.05, 0.04), vec3(0.42, 0.3, 0.16), h1(faz * 5.3));
	vec3 pantolon = mix(vec3(0.07, 0.08, 0.12), vec3(0.2, 0.24, 0.32), h1(faz * 7.7));
	if (parca == 0 || parca == 3 || parca == 5) renk = forma;
	else if (parca == 1 || parca == 4 || parca == 6) renk = ten;
	else if (parca == 2) renk = sac;
	else if (parca == 7 || parca == 8) renk = pantolon;
	else if (parca == 9) renk = mod(floor(UV2.x * 6.0), 2.0) < 0.5 ? forma : ikinci;
	else if (parca == 10) renk = vec3(0.55, 0.55, 0.58);
	else renk = (UV2.y > 0.33 && UV2.y < 0.66) ? ikinci : forma;
}

void fragment() {
	ALBEDO = renk;
	ROUGHNESS = 0.85;
}
