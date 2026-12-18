shader_type spatial;
// LED reklam panosu: ön yüzde SAĞA kayan şerit (yazı + fotoğraflar, piksel ızgarası); video sırasında bütün pano
// videonun karelerini gösterir (kare şeridi ızgarası). Arka/yan yüzler koyu gövde. Işık saçar (bloom yalnız buradan).
uniform sampler2D yazi : source_color, filter_nearest, repeat_enable;
uniform float hiz = 0.05;
uniform float oran = 1.0;                 // 2048 / şerit genişliği (geniş şeritte yoğunluk aynı kalsın)
uniform sampler2D video : source_color, filter_linear;
uniform float video_karisim = 0.0;        // 0 şerit · 1 video
uniform float video_kare = 1.0;
uniform float video_sutun = 1.0;
uniform float video_satir = 1.0;
uniform float video_fps = 8.0;
uniform float video_en_boy = 1.777;
uniform float video_bas = 0.0;            // videonun başladığı TIME
instance uniform float uzunluk = 100.0;
varying vec3 yerel_n;
void vertex(){ yerel_n = NORMAL; }
void fragment(){
	if (yerel_n.z > 0.5) {
		vec2 uv = vec2((UV.x * 3.0 * uzunluk / 28.8) * oran - TIME * hiz * 4.0 * oran, UV.y * 2.0);
		vec3 c = texture(yazi, uv).rgb;
		if (video_karisim > 0.001) {
			float lu = fract(UV.x * 3.0); float lv = fract(UV.y * 2.0);
			float fu = fract(lu * uzunluk / (0.9 * video_en_boy));
			float k = mod(floor(max(TIME - video_bas, 0.0) * video_fps), video_kare);
			float sut = mod(k, video_sutun); float sat = floor(k / video_sutun);
			vec3 v = texture(video, vec2((sut + fu) / video_sutun, (sat + lv) / video_satir)).rgb;
			c = mix(c, v, video_karisim);
		}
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
