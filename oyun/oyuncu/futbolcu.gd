# Futbolcu: model + hareket animasyonu (hıza tam senkron) + ayak kilidi.
# Model: Mixamo "Ch38" (kullanıcının seçimi; forma, şort, tozluk, krampon ve saç ayrı mesh'ler).
# Animasyonlar: araclar/kutuphane.gd → varliklar/anim/futbolcu_anim.res (Mixamo + UAL'dan aktarılan ileri hareket).
# Hız eşlemesi: döngülerin doğal hızı ve adım boyu araclar/anim_olc.gd ile ölçülür (varliklar/anim/olcum.json).
# AnimationTree: döngüler ortak 1 birimlik zaman çizgisine gerilir (use_custom_timeline) ve sol ayağın yere
# bastığı an başlangıç yapılır (start_offset) → karışan komşu animasyonlarda adım fazı aynı kalır.
# Tempo (döngü/sn) = gerçek yatay hız / o hızdaki karışık adım boyu.
class_name Futbolcu
extends Node3D

const MODEL := "res://varliklar/mixamo/ch38_nonpbr.fbx"
const ANIM := "res://varliklar/anim/futbolcu_anim.res"
const OLCUM := "res://varliklar/anim/olcum.json"
const P := "mixamorig5_"
# hız ekseni (bekleme hariç): yürüme · hafif koşu · koşu · depar
const DONGU := [["yuru", "yuru"], ["jog", "jog"], ["kos", "kos"], ["depar", "depar"]]
const BEKLE := "bekle"
# Yönlü hareket (yüz bir yöne bakarken başka yöne gitmek: geri geri koşma, yana kayma). Yerel hız düzleminde
# (x: sol +, z: ileri +) her klip ölçülen doğal hızında bir nokta olur.
const YONLU := ["yuru", "jog", "geri_yuru", "geri_jog", "yan_sol_yuru", "yan_sag_yuru", "yan_sol_jog", "yan_sag_jog"]
const YONLU_AZAMI := 3.2         # bundan hızlıyken oyuncu hep gittiği yöne döner (yönlü hareket kapanır)
const AZAMI_HIZ := 8.2
const IVME := 7.5
const FREN := 12.0
# Bekleme ↔ yürüme karışımı yalnız bu hızın altında: daha geniş karışımda bekleme pozundaki sabit ayaklar
# gövdeyle birlikte kayıyordu (yürümeye başlarken 17–28 cm kayma). Üstünde tam yürüme, adım temposu hıza göre.
const KALKIS_HIZ := 0.3
# Zemin (istem §7.6 hava etkisi): [azami hız, ivme, fren] çarpanları. Islakta fren mesafesi uzar, karda hepsi düşer.
const ZEMIN := {"kuru": [1.0, 1.0, 1.0], "islak": [0.97, 0.92, 0.72], "kar": [0.88, 0.75, 0.6]}
static var zemin := "kuru"
const KALKIS_FAZ := 0.25         # yürüme döngüsünde ayakların yan yana olduğu an (1 = bir döngü)

static var _olcum := {}
static var _kutuphane: AnimationLibrary

var model: Node3D
var iskelet: Skeleton3D
var oynatici: AnimationPlayer
var agac: AnimationTree
var kilit: AyakKilidi
var hiz := Vector3.ZERO          # gerçek yatay hız (m/s)
var _noktalar := []              # [hız, adım boyu]
var _kumas := {}                 # mesh adı → ShaderMaterial (forma renkleri)
var _eylem_anim: AnimationNodeAnimation
var eylem_suresi := 0.0          # >0: tek seferlik hareket sürüyor
var bakis := Vector3.ZERO        # ≠0: oyuncu bu yöne bakar, hareket yönlü animasyonla (geri, yana) yapılır
var _yonlu_noktalar := []        # [yerel hız Vector2, adım boyu]
var _yonlu_agirlik := 0.0
var _egim := Vector2.ZERO        # gövde eğimi (ileri/yan), radyan
var _govde: GovdeEgimi
signal adim_atti(sol: bool)      # ayak yere bastı (top sürme dokunuşları buna bağlı)

func kur():
	if _olcum.is_empty():
		_olcum = JSON.parse_string(FileAccess.get_file_as_string(OLCUM))
	model = load(MODEL).instantiate()
	add_child(model)
	iskelet = model.find_children("*", "Skeleton3D", true, false)[0]
	for ap in model.find_children("*", "AnimationPlayer", true, false): ap.queue_free()   # modelin kendi "Take 001"i
	if _kutuphane == null:
		_kutuphane = load(ANIM)
		for d in [[BEKLE]] + DONGU + YONLU.map(func(x): return [x]):
			var a := _kutuphane.get_animation(d[0])
			Yerinde.yap(a, iskelet, [P + "Hips"])
			a.loop_mode = Animation.LOOP_LINEAR
	oynatici = AnimationPlayer.new(); oynatici.name = "Oynatici"
	model.add_child(oynatici)
	oynatici.root_node = oynatici.get_path_to(model)
	oynatici.add_animation_library("", _kutuphane)
	_kumas_kur()
	_agac_kur()
	_govde = GovdeEgimi.new(); _govde.name = "GovdeEgimi"
	iskelet.add_child(_govde)
	_govde.kur(iskelet, [P + "Spine", P + "Spine1", P + "Spine2"])
	kilit = AyakKilidi.new(); kilit.name = "AyakKilidi"
	iskelet.add_child(kilit)
	kilit.adim.connect(func(sol): adim_atti.emit(sol))
	kilit.kur(iskelet, [P + "LeftUpLeg", P + "LeftLeg", P + "LeftFoot", P + "LeftToeBase"],
		[P + "RightUpLeg", P + "RightLeg", P + "RightFoot", P + "RightToeBase"],
		float(_olcum[BEKLE]["bilek_min"]), float(_olcum[BEKLE]["parmak_min"]))

# Forma, şort ve tozluk beyaz dokulu → renk, dokunun parlaklığıyla çarpılır (kıvrım ve dikiş gölgeleri korunur).
func _kumas_kur():
	for m in model.find_children("*", "MeshInstance3D", true, false):
		var ad := String(m.name)
		if not (ad.ends_with("Shirt") or ad.ends_with("Shorts") or ad.ends_with("Socks")): continue
		var eski: StandardMaterial3D = m.mesh.surface_get_material(0)
		var mt := ShaderMaterial.new(); mt.shader = load("res://oyuncu/kumas.gdshader")
		mt.set_shader_parameter("doku", eski.albedo_texture)
		if eski.normal_texture: mt.set_shader_parameter("normal_doku", eski.normal_texture)
		m.material_override = mt
		_kumas[ad.get_slice("_", 1)] = mt

# Tek seferlik hareket (ör. "pas", "sut", "kay_1"). hiz_carpani: oynatma hızı.
var son_eylem := []              # tekrar kaydı için: [ad, hız çarpanı] (kaydedici okuyup temizler)

func eylem(ad: String, hiz_carpani := 1.0):
	if not _kutuphane.has_animation(ad): return
	son_eylem = [ad, hiz_carpani]
	set_meta("ag_eylem", [ad, hiz_carpani])         # çevrimiçi maç yayını için (tekrar kaydından bağımsız)
	_eylem_anim.animation = ad
	agac.set("parameters/eylem/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	eylem_suresi = _kutuphane.get_animation(ad).length / hiz_carpani

var bilgi := {}                  # kadro kaydı: no, ad, soyad, mevki, güç…
var _sirt: Decal
var _bant: MeshInstance3D

# Sırtta numara ve soyadı (Decal, sırt kemiğine bağlı); kaptan bandı (sol kol).
func kimlik(kayit: Dictionary, yazi_rengi: Color):
	bilgi = kayit
	if _sirt == null:
		var bag := BoneAttachment3D.new(); bag.bone_name = P + "Spine2"
		iskelet.add_child(bag)
		_sirt = Decal.new(); _sirt.size = Vector3(0.38, 0.3, 0.46)   # x genişlik · y yansıtma derinliği · z yükseklik
		bag.add_child(_sirt)
		# kemik uzayında sırt -Z yönünde: çıkartma arkadan öne doğru yansıtılır (Decal -Y'ye yansıtır)
		var sirt_d := iskelet.get_bone_global_rest(iskelet.find_bone(P + "Spine2"))
		# dinlenme pozunda sırt yüzeyinin hemen arkasında; yerel -Y dünya +Z'ye (öne) bakar → yalnız sırta yansır
		var hedef := Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, sirt_d.origin.y - 0.06, sirt_d.origin.z - 0.17))
		_sirt.transform = sirt_d.affine_inverse() * hedef
		_sirt.upper_fade = 0.0; _sirt.lower_fade = 0.0
		_sirt.cull_mask = 1
	var img := Image.create(256, 256, false, Image.FORMAT_RGBA8); img.fill(Color(0, 0, 0, 0))
	var soyad: String = String(kayit.get("soyad", "")).to_upper()
	var px := clampi(int(230.0 / maxf(soyad.length() * 6.0, 1.0)), 3, 6)
	BlokYazi.yaz(img, soyad, (256 - BlokYazi.genislik(soyad, px)) * 0.5, 34, yazi_rengi, px, 0)
	var no := str(kayit.get("no", 0))
	BlokYazi.yaz(img, no, (256 - BlokYazi.genislik(no, 19)) * 0.5, 84, yazi_rengi, 19, 0)
	img.flip_x(); img.flip_y()   # çıkartma dokusu iki eksende ters yansır
	_sirt.texture_albedo = ImageTexture.create_from_image(img)
	if kayit.get("kaptan", false) and _bant == null:
		var bag2 := BoneAttachment3D.new(); bag2.bone_name = P + "LeftArm"
		iskelet.add_child(bag2)
		_bant = MeshInstance3D.new()
		var c := CylinderMesh.new(); c.top_radius = 0.058; c.bottom_radius = 0.058; c.height = 0.06
		_bant.mesh = c
		var m := StandardMaterial3D.new(); m.albedo_color = Color(1.0, 0.8, 0.05); _bant.material_override = m
		bag2.add_child(_bant)
		var kol := iskelet.get_bone_global_rest(iskelet.find_bone(P + "LeftArm"))
		var kol_ucu := iskelet.get_bone_global_rest(iskelet.find_bone(P + "LeftForeArm"))
		var orta := kol.origin.lerp(kol_ucu.origin, 0.45)
		var y := (kol_ucu.origin - kol.origin).normalized()
		var x := y.cross(Vector3.FORWARD).normalized()
		_bant.transform = kol.affine_inverse() * Transform3D(Basis(x, y, x.cross(y)), orta)

func forma(renk: Color, ikinci: Color, sort: Color, tozluk: Color):
	# formanın kendi dokusundaki numara gizlenir (ikinci renk = forma rengi); numara ve isim kimlik() ile çizilir
	for k in [["Shirt", renk, renk], ["Shorts", sort, renk], ["Socks", tozluk, ikinci]]:
		if _kumas.has(k[0]):
			_kumas[k[0]].set_shader_parameter("renk", k[1])
			_kumas[k[0]].set_shader_parameter("ikinci", k[2])

func _agac_kur():
	var kok := AnimationNodeBlendTree.new()
	var bekle := AnimationNodeAnimation.new(); bekle.animation = BEKLE
	var bs := AnimationNodeBlendSpace1D.new()
	bs.sync = true
	bs.blend_mode = AnimationNodeBlendSpace1D.BLEND_MODE_INTERPOLATED
	var vmin := 99.0; var vmax := 0.0
	for d in DONGU:
		var o: Dictionary = _olcum[d[0]]
		var n := AnimationNodeAnimation.new(); n.animation = d[0]
		n.use_custom_timeline = true
		n.timeline_length = float(o.get("dongu_sayisi", 1))   # 1 birim = 1 döngü (iki adım); klipte 2 döngü varsa 2 birim
		n.stretch_time_scale = true
		n.start_offset = float(o["sol_temas"]) * float(o["sure"])   # faz 0 = sol ayak yere basar
		n.loop_mode = Animation.LOOP_LINEAR
		var v := float(o["dogal_hiz"])
		bs.add_blend_point(n, v)
		_noktalar.append([v, float(o["adim_boyu"])])
		vmin = minf(vmin, v); vmax = maxf(vmax, v)
	bs.min_space = vmin; bs.max_space = vmax
	var tempo := AnimationNodeTimeScale.new()
	var karis := AnimationNodeBlend2.new()
	var bs2 := AnimationNodeBlendSpace2D.new()
	bs2.sync = true
	bs2.min_space = Vector2(-3, -3); bs2.max_space = Vector2(3, 3)
	for ad in YONLU:
		var o2: Dictionary = _olcum[ad]
		var n2 := AnimationNodeAnimation.new(); n2.animation = ad
		n2.use_custom_timeline = true
		n2.timeline_length = float(o2.get("dongu_sayisi", 1))
		n2.stretch_time_scale = true
		n2.start_offset = float(o2.get("sol_temas", 0.0)) * float(o2["sure"])
		n2.loop_mode = Animation.LOOP_LINEAR
		var yon: Array = o2.get("yon", [0.0, 1.0])
		var p2 := Vector2(yon[0], yon[1]).normalized() * float(o2["dogal_hiz"])
		bs2.add_blend_point(n2, p2)
		_yonlu_noktalar.append([p2, float(o2["adim_boyu"])])
	var tempo2 := AnimationNodeTimeScale.new()
	var yonlu := AnimationNodeBlend2.new()
	kok.add_node("bekle", bekle, Vector2(0, 0))
	kok.add_node("hareket", bs, Vector2(0, 200))
	kok.add_node("tempo", tempo, Vector2(200, 200))
	kok.add_node("karis", karis, Vector2(400, 100))
	var ara := AnimationNodeTimeSeek.new()
	kok.add_node("ara", ara, Vector2(100, 200))
	kok.connect_node("ara", 0, "hareket")
	kok.connect_node("tempo", 0, "ara")
	kok.add_node("yon2d", bs2, Vector2(0, 400))
	kok.add_node("tempo2", tempo2, Vector2(200, 400))
	kok.add_node("yonlu", yonlu, Vector2(300, 300))
	kok.connect_node("tempo2", 0, "yon2d")
	kok.connect_node("yonlu", 0, "tempo")
	kok.connect_node("yonlu", 1, "tempo2")
	kok.connect_node("karis", 0, "bekle")
	kok.connect_node("karis", 1, "yonlu")
	# tek seferlik eylemler (pas, şut, kayma, kafa…): OneShot üst katman, 0,12 sn karışımla girer/çıkar
	var eylem_anim := AnimationNodeAnimation.new(); eylem_anim.animation = "pas"
	var eylem := AnimationNodeOneShot.new()
	eylem.fadein_time = 0.12; eylem.fadeout_time = 0.2
	kok.add_node("eylem_anim", eylem_anim, Vector2(400, 300))
	kok.add_node("eylem", eylem, Vector2(600, 150))
	kok.connect_node("eylem", 0, "karis")
	kok.connect_node("eylem", 1, "eylem_anim")
	kok.connect_node("output", 0, "eylem")
	_eylem_anim = eylem_anim
	agac = AnimationTree.new(); agac.name = "Agac"
	agac.tree_root = kok
	model.add_child(agac)
	agac.anim_player = agac.get_path_to(oynatici)
	agac.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	agac.active = true

# Hız → (blend konumu, tempo). Komşu iki nokta arasında adım boyu doğrusal karışır.
func _hiz_esle(v: float) -> Vector2:
	var a = _noktalar[0]; var b = _noktalar[0]
	for i in _noktalar.size() - 1:
		if v >= _noktalar[i][0]: a = _noktalar[i]; b = _noktalar[i + 1]
	if v >= _noktalar[-1][0]: a = _noktalar[-1]; b = _noktalar[-1]
	var w := 0.0 if b[0] == a[0] else clampf((v - a[0]) / (b[0] - a[0]), 0.0, 1.0)
	var adim: float = lerpf(a[1], b[1], w)
	var konum := clampf(v, _noktalar[0][0], _noktalar[-1][0])
	return Vector2(konum, v / adim)        # tempo: döngü/sn

# hedef: istenen yatay hız vektörü (m/s). Kod konumu sürer, animasyon hıza uyar.
# sur() dinamiğinin ileri simülasyonu: hedef hızla t sn sonra [konum, hız] (top sürme dokunuşunu oyuncunun gerçekte
# varacağı yere göndermek için; dönüşte oyuncu momentumla kavis çizer)
func tahmin(hedef: Vector3, t: float) -> Array:
	hedef.y = 0.0
	hedef = hedef.limit_length(AZAMI_HIZ * (0.86 + 0.2 * bilgi.get("hiz", 60) / 99.0) * ZEMIN[zemin][0])
	var p := position; var v := Vector3(hiz.x, 0, hiz.z)
	var adim := 1.0 / 30.0; var n := int(ceil(t / adim))
	for i in n:
		var h := minf(adim, t - i * adim)
		v = v.move_toward(hedef, (IVME * ZEMIN[zemin][1] if hedef.length() > v.length() else FREN * ZEMIN[zemin][2]) * h)
		p += v * h
	return [p, v]

func sur(hedef: Vector3, dt: float):
	eylem_suresi = maxf(eylem_suresi - dt, 0.0)
	hedef.y = 0.0
	hedef = hedef.limit_length(AZAMI_HIZ * (0.86 + 0.2 * bilgi.get("hiz", 60) / 99.0) * ZEMIN[zemin][0])
	var hizlaniyor := hedef.length() > hiz.length()
	var onceki_v := hiz.length()
	# Kalkış: yürüme döngüsü ayakların yan yana olduğu fazdan başlar (bekleme duruşuna en yakın an)
	if onceki_v < 0.05 and hedef.length() >= 0.05:
		agac.set("parameters/ara/seek_request", KALKIS_FAZ)
	hiz = hiz.move_toward(hedef, (IVME * ZEMIN[zemin][1] if hizlaniyor else FREN * ZEMIN[zemin][2]) * dt)
	position += hiz * dt
	var v := hiz.length()
	var yonlu_ister := bakis.length_squared() > 0.01 and v < YONLU_AZAMI and eylem_suresi <= 0.0
	if yonlu_ister:
		rotation.y = lerp_angle(rotation.y, atan2(bakis.x, bakis.z), clampf(8.0 * dt, 0.0, 1.0))
	elif v > 0.3:
		var aci := atan2(hiz.x, hiz.z)
		var donus := clampf((12.0 - v) * dt, 0.0, 1.0)            # hız arttıkça dönüş yarıçapı büyür
		rotation.y = lerp_angle(rotation.y, aci, donus)
	_yonlu_agirlik = move_toward(_yonlu_agirlik, 1.0 if yonlu_ister else 0.0, dt * 4.0)
	agac.set("parameters/yonlu/blend_amount", _yonlu_agirlik)
	if _yonlu_agirlik > 0.0:
		var yerel := global_transform.basis.inverse() * hiz
		var lv := Vector2(yerel.x, yerel.z)
		agac.set("parameters/yon2d/blend_position", lv)
		agac.set("parameters/tempo2/scale", lv.length() / _yonlu_adim(lv))
	# Gövde eğimi: ivmelenirken öne, frende geriye, dönüşte içe (en çok ~9°)
	var ivme_yerel := global_transform.basis.inverse() * ((hiz - _onceki_hiz) / maxf(dt, 1e-4))
	_onceki_hiz = hiz
	var hedef_egim := Vector2(clampf(ivme_yerel.z * 0.018, -0.1, 0.16), clampf(-ivme_yerel.x * 0.012, -0.12, 0.12))
	_egim = _egim.lerp(hedef_egim, clampf(dt * 6.0, 0.0, 1.0))
	_govde.egim = _egim
	var e := _hiz_esle(v)
	agac.set("parameters/hareket/blend_position", e.x)
	agac.set("parameters/tempo/scale", e.y)
	agac.set("parameters/karis/blend_amount", smoothstep(0.0, KALKIS_HIZ, v))
	if onceki_v < KALKIS_HIZ and v >= KALKIS_HIZ and kilit: kilit.birak()

var _onceki_hiz := Vector3.ZERO

# Yönlü hareketin adım boyu: yerel hız yönüne en yakın iki klibin adım boyları, hıza göre yürüme/koşu arası
func _yonlu_adim(lv: Vector2) -> float:
	if lv.length() < 0.05: return 1.0
	var en := []
	for p in _yonlu_noktalar:
		var benzer := lv.normalized().dot((p[0] as Vector2).normalized())
		if benzer > 0.3: en.append([benzer, p])
	if en.is_empty(): return 1.2
	var top := 0.0; var ag := 0.0
	for e in en:
		var p: Array = e[1]
		var hiz_benzer := 1.0 / (0.3 + absf(lv.length() - (p[0] as Vector2).length()))
		var w: float = e[0] * e[0] * hiz_benzer
		top += w * float(p[1]); ag += w
	return maxf(top / ag, 0.3)

# Tekrar oynatımı: konum/yön/hız kayıttan gelir, animasyon aynı hız eşlemesiyle sürer.
func tekrar_kare(p: Vector3, ry: float, h: Vector3):
	position = p; rotation.y = ry; hiz = h
	var v := h.length()
	var e := _hiz_esle(v)
	agac.set("parameters/hareket/blend_position", e.x)
	agac.set("parameters/tempo/scale", e.y)
	agac.set("parameters/karis/blend_amount", smoothstep(0.0, KALKIS_HIZ, v))
