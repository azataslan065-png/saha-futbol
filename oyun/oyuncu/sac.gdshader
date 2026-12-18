// Saç rengi: modelin saç dokusunun parlaklık deseni korunur, renk seçilen tonla verilir (koyu doku açık renge boyanabilsin).
shader_type spatial;
render_mode depth_prepass_alpha, cull_disabled;
uniform sampler2D doku : source_color, filter_linear_mipmap;
uniform vec3 renk : source_color = vec3(0.12, 0.1, 0.09);
void fragment() {
	vec4 t = texture(doku, UV);
	float l = dot(t.rgb, vec3(0.3, 0.59, 0.11));
	ALBEDO = renk * clamp(0.45 + 5.5 * l, 0.3, 1.5);
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 0.55;
	SPECULAR = 0.35;
}
