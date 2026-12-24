# Aydınlatma ve gölge. Gölge kaynağı TEK DirectionalLight3D: kale, ağ, oyuncu ve top aynı yöne gölge verir.
extends Node3D

# Kalite profilleri: gölge haritası çözünürlüğü, dilim modu, süzgeç
const PROFIL := {
	"yuksek": {"harita": 4096, "dilim": DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, "suzgec": RenderingServer.SHADOW_QUALITY_SOFT_LOW},
	"orta":   {"harita": 2048, "dilim": DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, "suzgec": RenderingServer.SHADOW_QUALITY_SOFT_LOW},
	"dusuk":  {"harita": 1024, "dilim": DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, "suzgec": RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW},
}
const MESAFE := 115.0       # yayın kamerasından uzak kaleye en kötü durum ~102 m

var gunes: DirectionalLight3D
var ortam: Environment
var zemin_mat: ShaderMaterial

# Saat ön ayarları (hava sistemi): gök üst / ufuk renkleri, güneş açısı (yükseklik, azimut), enerji, renk, ortam ışığı
const SAATLER := {
	"gunduz": {"ust": Color(0.28, 0.48, 0.8), "ufuk": Color(0.68, 0.77, 0.87), "aci": Vector2(-50, 155), "enerji": 1.7, "renk": Color(1.0, 0.96, 0.9), "ortam": 0.9, "yildiz": 0.0},
	"ikindi": {"ust": Color(0.3, 0.47, 0.75), "ufuk": Color(0.82, 0.78, 0.7), "aci": Vector2(-30, 130), "enerji": 1.45, "renk": Color(1.0, 0.88, 0.72), "ortam": 0.8, "yildiz": 0.0},
	"aksam": {"ust": Color(0.22, 0.3, 0.55), "ufuk": Color(0.95, 0.6, 0.35), "aci": Vector2(-14, 112), "enerji": 1.1, "renk": Color(1.0, 0.7, 0.48), "ortam": 0.65, "yildiz": 0.05},
	"gece": {"ust": Color(0.01, 0.015, 0.04), "ufuk": Color(0.05, 0.06, 0.1), "aci": Vector2(-60, 40), "enerji": 0.06, "renk": Color(0.6, 0.7, 1.0), "ortam": 0.25, "yildiz": 1.0},
}
var gok_mat: ShaderMaterial
var saat_ayar := {}

func kur(saat: String):
	ortam = Environment.new()
	var gok := Sky.new(); gok_mat = ShaderMaterial.new(); gok_mat.shader = load("res://dunya/gok.gdshader")
	saat_ayar = SAATLER.get(saat, SAATLER.gunduz)
	gok_mat.set_shader_parameter("ust", saat_ayar.ust); gok_mat.set_shader_parameter("ufuk", saat_ayar.ufuk)
	gok_mat.set_shader_parameter("alt", Color(0.16, 0.18, 0.2) if saat != "gece" else Color(0.0, 0.0, 0.0))
	gok_mat.set_shader_parameter("gunes_renk", saat_ayar.renk)
	gok_mat.set_shader_parameter("yildiz", saat_ayar.yildiz)
	gok_mat.set_shader_parameter("bulut_renk", Color(0.95, 0.96, 0.98) if saat in ["gunduz", "ikindi"] else (Color(0.95, 0.72, 0.6) if saat == "aksam" else Color(0.12, 0.13, 0.17)))
	gok.sky_material = gok_mat; ortam.sky = gok; ortam.background_mode = Environment.BG_SKY
	ortam.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; ortam.ambient_light_energy = 0.9
	ortam.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	ortam.tonemap_mode = Environment.TONE_MAPPER_AGX
	ortam.glow_enabled = true; ortam.glow_bloom = 0.0; ortam.glow_hdr_threshold = 1.5; ortam.glow_intensity = 0.35
	ortam.fog_enabled = false; ortam.ssao_enabled = false
	var we := WorldEnvironment.new(); we.environment = ortam; add_child(we)

	gunes = DirectionalLight3D.new(); gunes.name = "Gunes"
	ortam.ambient_light_energy = saat_ayar.ortam
	var aci: Vector2 = saat_ayar.aci
	gunes.rotation_degrees = Vector3(aci.x, aci.y, 0)
	gunes.light_energy = saat_ayar.enerji
	gunes.light_color = saat_ayar.renk
	add_child(gunes)
	_golge(Ayar.kalite)
	Ayar.yuk_degisti.connect(_yuk_golge)
	if saat == "gece": gunes.shadow_enabled = false     # gece gölgeleri projektörlerden

# Telefon zorlanıyorsa (Ayar.yuk 2) gölge haritası küçülür, projektör gölgeleri kapanır; rahatlayınca geri gelir
func _yuk_golge():
	_golge("dusuk" if Ayar.yuk >= 2 else Ayar.kalite)
	for s in projektorler:
		if not s.has_meta("golge"): s.set_meta("golge", s.shadow_enabled)
		s.shadow_enabled = bool(s.get_meta("golge")) and Ayar.yuk < 2

# Gece: dört köşedeki ışık kulesinden projektör. Gölge: yüksek kalitede dördü, ortada ikisi (çapraz), düşükte yok;
# oyuncuların altında dört yöne açılan soluk gölgeler oluşur, kale gölgeleri de buna uyar.
var projektorler: Array[SpotLight3D] = []
func projektor_kur(yerler: Array[Vector3]):
	var golgeli: int = {"yuksek": 4, "orta": 2, "dusuk": 0}.get(Ayar.kalite, 2)
	for i in yerler.size():
		var s := SpotLight3D.new()
		s.position = yerler[i]
		add_child(s)
		s.look_at(Vector3(-yerler[i].x * 0.15, 0, -yerler[i].z * 0.15))
		s.spot_range = 190.0; s.spot_angle = 38.0; s.spot_attenuation = 0.3; s.spot_angle_attenuation = 0.6
		s.light_energy = 5.5; s.light_color = Color(1.0, 0.97, 0.9)
		s.shadow_enabled = i < golgeli and (i % 2 == 0 or golgeli >= 4)
		s.shadow_bias = 0.03; s.shadow_normal_bias = 0.8; s.shadow_blur = 1.5     # çoklu yumuşak gölge
		projektorler.append(s)

# Hava sistemi: bulut kaplaması / koyuluk, sis. Kapalı havada güneş kısılır, gölgeler yumuşar, gök griye döner.
var gunes_taban := 1.0
var _hava_sisi := false
func hava_uygula(bulut: float, koyu: float, sis: float, akis: Vector2):
	gok_mat.set_shader_parameter("bulut", bulut); gok_mat.set_shader_parameter("koyu", koyu)
	gok_mat.set_shader_parameter("akis", akis)
	var kapali := clampf((bulut - 0.5) * 2.0, 0.0, 1.0)
	var gri := Color(0.5, 0.53, 0.57).lerp(Color(0.2, 0.22, 0.25), koyu)
	if saat_ayar.yildiz < 0.5:
		gok_mat.set_shader_parameter("ust", (saat_ayar.ust as Color).lerp(gri, kapali * 0.85))
		gok_mat.set_shader_parameter("ufuk", (saat_ayar.ufuk as Color).lerp(gri.lightened(0.15), kapali * 0.8))
	gunes.light_energy = saat_ayar.enerji * lerpf(1.0, 0.32, kapali) * (1.0 - koyu * 0.25)
	gunes_taban = gunes.light_energy
	gunes.shadow_blur = lerpf(1.0, 3.0, kapali)
	ortam.ambient_light_energy = saat_ayar.ortam * lerpf(1.0, 0.85, kapali)
	if sis > 0.0 or _hava_sisi:
		_hava_sisi = sis > 0.0
		ortam.fog_enabled = sis > 0.0; ortam.fog_density = sis
		ortam.fog_light_color = Color(0.74, 0.77, 0.82).lerp(Color(0.33, 0.35, 0.39), koyu) if saat_ayar.yildiz < 0.5 else Color(0.1, 0.11, 0.14)
		ortam.fog_sky_affect = lerpf(0.8, 0.35, koyu); ortam.fog_aerial_perspective = 0.2

# geriye uyum: eski çağrı
func bulut(gunes_carpan: float): hava_uygula(0.9 if gunes_carpan < 0.5 else 0.6, 0.3, 0.0, Vector2(0.6, 0.2))

func simsek(g: float):                                # fırtınada anlık parlama (0..1)
	gok_mat.set_shader_parameter("simsek", g)
	gunes.light_energy = gunes_taban + g * 3.0

func _golge(k: String):
	var p: Dictionary = PROFIL.get(k, PROFIL["orta"])
	gunes.shadow_enabled = true
	gunes.directional_shadow_mode = p["dilim"]
	gunes.directional_shadow_max_distance = MESAFE
	gunes.directional_shadow_split_3 = 0.985          # 4 dilimli modda son dilim ~yok → pratikte 3 dilim
	gunes.directional_shadow_blend_splits = true       # geçişte zıplama yok
	gunes.directional_shadow_fade_start = 0.95
	gunes.directional_shadow_pancake_size = 25.0
	# direk 12 cm: bias küçük (gölge dibinden kopmasın), normal bias orta (tırtık olmasın), bulanıklık az
	gunes.shadow_bias = 0.015
	gunes.shadow_normal_bias = 0.6
	gunes.shadow_blur = 0.3
	RenderingServer.directional_shadow_atlas_set_size(p["harita"], true)
	RenderingServer.directional_soft_shadow_filter_set_quality(p["suzgec"])

# En yakın dilim kameranın baktığı bölgeye: yayın kamerası odağa ~40 m uzak; sabit bölme keskin dilimi boşa harcar.
func odakla(kam: Camera3D, odak: Vector3):
	var d := kam.global_position.distance_to(odak)
	var s1 := clampf((d + 12.0) / MESAFE, 0.1, 0.6)
	gunes.directional_shadow_split_1 = s1
	gunes.directional_shadow_split_2 = minf(s1 + 0.25, 0.9)

func temas_guncelle(oyuncular: Array, top: Node3D):
	if zemin_mat == null: return
	var d := PackedVector4Array()
	for o in oyuncular: d.append(Vector4(o.global_position.x, o.global_position.z, 0.42, 0.0))
	if top: d.append(Vector4(top.global_position.x, top.global_position.z, 0.2, maxf(top.global_position.y - 0.11, 0.0)))
	while d.size() < 24: d.append(Vector4(0, 0, 0, 99))
	zemin_mat.set_shader_parameter("temas", d)

# Çatı gölgesi sınırları (çim gölgelendiricisine): çatının ön kenarı (yükseklik h, sahadan uzaklığı kenar)
# güneş yönünde zemine izdüşürülür. Gece ve bulutlu havada yok.
func cati_golgesi_hesapla(h: float, kenar_z: float, kenar_x: float):
	if zemin_mat == null or not gunes.shadow_enabled or gunes.light_energy < 0.5:
		return
	var d := -gunes.global_transform.basis.z            # ışığın gittiği yön
	if d.y > -0.05: return
	var k := h / -d.y
	var s := Vector4(-kenar_z + maxf(d.z * k, 0.0), kenar_z + minf(d.z * k, 0.0), -kenar_x + maxf(d.x * k, 0.0), kenar_x + minf(d.x * k, 0.0))
	zemin_mat.set_shader_parameter("cati_golge", s)
