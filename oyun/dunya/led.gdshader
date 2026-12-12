shader_type spatial;
// LED reklam panosu: ön yüzde kayan yazı (piksel ızgarası), arka/yan yüzler koyu gövde. Işık saçar (bloom yalnız buradan).
uniform sampler2D yazi : source_color, filter_nearest, repeat_enable;
uniform float hiz = 0.05;
instance uniform float uzunluk = 100.0;
varying vec3 yerel_n;
void vertex(){ yerel_n = NORMAL; }
void fragment(){
	if (yerel_n.z > 0.5) {
		vec2 uv = vec2(UV.x * 3.0 * uzunluk / 28.8 + TIME * hiz * 4.0, UV.y * 2.0);
		vec3 c = texture(yazi, uv).rgb;
		vec2 hucre = fract(vec2(UV.x * 3.0 * uzunluk * 28.0, UV.y * 2.0 * 36.0));
		float led = smoothstep(0.0, 0.25, hucre.x) * smoothstep(1.0, 0.75, hucre.x) * smoothstep(0.0, 0.25, hucre.y) * smoothstep(1.0, 0.75, hucre.y);
		ALBEDO = vec3(0.02);
		EMISSION = c * (0.6 + 0.6 * led) * 2.2;
		ROUGHNESS = 0.3;
	} else {
		ALBEDO = vec3(0.06, 0.06, 0.07);
		ROUGHNESS = 0.6;
	}
}
