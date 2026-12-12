shader_type spatial;
// Taraftar (MultiMesh): renk = forma rengi (örnek başına, COLOR'a çarpılı gelir); bayraklar UV'de (x: kol, y: ten); INSTANCE_CUSTOM: r faz, g hareketlilik, b ev sahibi (1).
// cosku: genel tempo (0 sakin – 1 coşkulu, tribün uğultusu pozisyona göre yükselir).
// gol_ev / gol_dep: gol anında o takımın taraftarı zıplar, kollar havaya kalkar.
uniform float cosku = 0.3;
uniform float gol_ev = 0.0;
uniform float gol_dep = 0.0;
varying vec3 renk;
varying float ten;
void vertex(){
	float faz = INSTANCE_CUSTOM.r * 6.2831;
	float hareket = INSTANCE_CUSTOM.g;
	float gol = mix(gol_dep, gol_ev, INSTANCE_CUSTOM.b);
	float t = TIME * (2.0 + hareket * 2.5);
	// ayakta durma / sallanma / zıplama
	float zipla = max(sin(t * 2.0 + faz), 0.0) * (0.05 + cosku * 0.12 * hareket + gol * 0.3);
	VERTEX.y += zipla;
	VERTEX.x += sin(t * 0.7 + faz) * 0.03 * cosku;
	// kollar: UV.x = 1 olan köşeler; gol anında omuz çevresinde yukarı döner
	if (UV.x > 0.5) {
		float kalk = clamp(gol + step(0.85, hareket) * cosku * 0.6 * max(sin(t + faz), 0.0), 0.0, 1.0);
		vec3 omuz = vec3(sign(VERTEX.x) * 0.2, 0.86, 0.0);
		vec3 d = VERTEX - omuz;
		float a = kalk * 2.6 * sign(VERTEX.x);
		VERTEX = omuz + vec3(d.x * cos(a) + d.y * sin(a), -d.x * sin(a) + d.y * cos(a), d.z);
		VERTEX.y += zipla;
	}
	renk = UV.y > 0.5 ? vec3(0.78, 0.6, 0.48) : COLOR.rgb;
}
void fragment(){
	ALBEDO = renk;
	ROUGHNESS = 0.85;
}
