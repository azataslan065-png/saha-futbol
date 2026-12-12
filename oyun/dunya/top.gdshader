shader_type spatial;
// Top: beyaz panel + 12 koyu beşgen (ikosahedron köşeleri) + panel dikişleri (kesik ikosahedron yaklaşımı).
varying vec3 yerel;
void vertex(){ yerel = normalize(VERTEX); }
void fragment(){
	const float P = 1.618034;
	vec3 k[12] = vec3[](vec3(0,1,P),vec3(0,-1,P),vec3(0,1,-P),vec3(0,-1,-P),vec3(1,P,0),vec3(-1,P,0),
		vec3(1,-P,0),vec3(-1,-P,0),vec3(P,0,1),vec3(-P,0,1),vec3(P,0,-1),vec3(-P,0,-1));
	float en1 = -1.0, en2 = -1.0;
	for (int i = 0; i < 12; i++) {
		float d = dot(yerel, normalize(k[i]));
		if (d > en1) { en2 = en1; en1 = d; } else if (d > en2) { en2 = d; }
	}
	float besgen = smoothstep(0.93, 0.935, en1);
	// dikiş: en yakın iki köşeye uzaklık farkı küçükse (Voronoi kenarı) ince koyu çizgi
	float dikis = 1.0 - smoothstep(0.004, 0.012, en1 - en2);
	vec3 c = mix(vec3(0.95), vec3(0.08, 0.09, 0.12), besgen);
	c *= 1.0 - dikis * 0.35;
	ALBEDO = c;
	ROUGHNESS = 0.45;
	SPECULAR = 0.5;
}
