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
# Topla hafif koşu (Mixamo "Dribble"): top sürülürken 1,3–4,8 m/s arasında koşu döngüsüne karışır. Klibin yer hızı 2,5 m/s.
const SURME := "top_sur"
const SURME_HIZ := 2.5
var topla := false               # maç her karede yazar: top bu oyuncuda mı
var _topla_agirlik := 0.0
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
	add_child(TemasGolgesi.yeni(0.42, 0.28))
	iskelet = model.find_children("*", "Skeleton3D", true, false)[0]
	for ap in model.find_children("*", "AnimationPlayer", true, false): ap.queue_free()   # modelin kendi "Take 001"i
	if _kutuphane == null:
		_kutuphane = load(ANIM)
		for d in [[BEKLE], [SURME]] + DONGU + YONLU.map(func(x): return [x]):
			var a := _kutuphane.get_animation(d[0])
			Yerinde.yap(a, iskelet, [P + "Hips"])
			if d[0] == SURME: _kalca_ortala(a)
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
# top_sur klibinde kalça 2,4 m ileride başlıyor: yerinde yapılınca model gövdenin önünde koşuyordu → yatay iz
# iskeletin dinlenme konumuna çekilir (dikey iz korunur)
func _kalca_ortala(a: Animation):
	var b := iskelet.find_bone(P + "Hips")
	var i := a.find_track(NodePath("Skeleton3D:" + P + "Hips"), Animation.TYPE_POSITION_3D)
	if b < 0 or i < 0 or a.track_get_key_count(i) == 0: return
	var dinlenme: Vector3 = iskelet.get_bone_rest(b).origin
	var ilk: Vector3 = a.track_get_key_value(i, 0)
	var kay := Vector3(dinlenme.x - ilk.x, 0.0, dinlenme.z - ilk.z)
	for k in a.track_get_key_count(i): a.track_set_key_value(i, k, (a.track_get_key_value(i, k) as Vector3) + kay)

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

# Kol pozu (KolPoz: kulak · tv · isaret); ilk kullanımda kurulur. yon: dünya uzayında (isaret)
var _kol_poz: KolPoz
func kol_poz(m: String, s: float, yon := Vector3.ZERO):
	if _kol_poz == null:
		_kol_poz = KolPoz.new(); _kol_poz.name = "KolPoz"; iskelet.add_child(_kol_poz); _kol_poz.kur(iskelet, P)
	var y := Vector3(0, 0, 1)
	if yon != Vector3.ZERO: y = (iskelet.global_transform.basis.inverse() * yon).normalized()
	_kol_poz.baslat(m, s, y)

func eylem(ad: String, hiz_carpani := 1.0):
	if not _kutuphane.has_animation(ad): return
	son_eylem = [ad, hiz_carpani]
	set_meta("ag_eylem", [ad, hiz_carpani])         # çevrimiçi maç yayını için (tekrar kaydından bağımsız)
	_eylem_anim.animation = ad
	agac.set("parameters/eylem/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	eylem_suresi = _kutuphane.get_animation(ad).length / hiz_carpani
	eylem_toplam = eylem_suresi; _aktif_eylem = ad

# Süren duruş (tören dizilişi, maç sonu üzüntüsü): döngülü klip OneShot katmanında poz_bitir() gelene kadar sürer
func poz(ad: String, hiz_carpani := 1.0):
	if not _kutuphane.has_animation(ad): return
	eylem(ad, hiz_carpani)
	if _kutuphane.get_animation(ad).loop_mode != Animation.LOOP_NONE: eylem_suresi = 9999.0; eylem_toplam = 9999.0
func poz_bitir():
	if eylem_suresi > 0.0: agac.set("parameters/eylem/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
	eylem_suresi = 0.0; _aktif_eylem = ""

var eylem_toplam := 0.0
var _aktif_eylem := ""
func eylem_gecen() -> float: return eylem_toplam - eylem_suresi
# Koşarken pas/şut: vuruştan sonra (0,45 sn) duruş animasyonu sürmez, koşuya yumuşak döner (önceden ~1,5 sn yerinde vuruş
# pozunda kayıyordu: "koşarken takılma / donma")
const KOSARAK_KESILIR := ["pas", "sut", "tac"]
func _eylem_kes_gerekirse(v: float):
	if eylem_suresi <= 0.0 or not (_aktif_eylem in KOSARAK_KESILIR): return
	if eylem_gecen() > 0.45 and v > 3.0:
		agac.set("parameters/eylem/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
		eylem_suresi = 0.0

# Baraj zıplaması: model kısa süre yukarı kalkar (ayak kilidi kapalı), kafa hareketiyle. Fizik konumu yerde kalır.
func zipla(yuk := 0.42, sure := 0.62):
	if model == null or not is_inside_tree(): return
	eylem("kafa", 1.5)
	if kilit: kilit.acik = false
	var tw := create_tween()
	tw.tween_property(model, "position:y", yuk, sure * 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(model, "position:y", 0.0, sure * 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		if kilit: kilit.acik = true; kilit.birak())

var bilgi := {}                  # kadro kaydı: no, ad, soyad, mevki, güç…
var _sirt: Decal
var _bant: MeshInstance3D

# Sırtta numara ve soyadı (Decal, sırt kemiğine bağlı); kaptan bandı (sol kol).
# Görünüm (istem: oyuncular birbirinin aynısı olmasın): ten tonu ve saç rengi/kel. Admin Paneli → SAHA FUTBOL → Oyuncu
# görünümü listesinde adı geçen oyuncu oradaki değeri alır; diğerleri adından türetilen kalıcı bir seçim (her maçta aynı).
const TENLER := [Color(1.0, 1.0, 1.0), Color(0.93, 0.82, 0.72), Color(0.78, 0.62, 0.5), Color(0.56, 0.41, 0.31), Color(0.38, 0.27, 0.2)]
const SACLAR := [Color(0.07, 0.06, 0.055), Color(0.2, 0.12, 0.07), Color(0.36, 0.25, 0.15), Color(0.78, 0.62, 0.36), Color(0.5, 0.2, 0.08)]
const TEN_AGIRLIK := [0.34, 0.34, 0.18, 0.08, 0.06]
const SAC_AGIRLIK := [0.44, 0.28, 0.12, 0.06, 0.03, 0.07]        # son: kel
var _ten_mat: StandardMaterial3D
var _sac_mat: ShaderMaterial
func gorunum_uygula():
	var ad := (str(bilgi.get("ad", "")) + " " + str(bilgi.get("soyad", ""))).strip_edges()
	var h := absi(ad.hash())
	var ten := _agirlikli(TEN_AGIRLIK, float(h % 1000) / 1000.0)
	var sac := _agirlikli(SAC_AGIRLIK, float((h / 1000) % 1000) / 1000.0)
	var l = Ortak.ayar("oyuncu_gorunum", null)
	if l is Dictionary: l = l.values()
	if l is Array:
		var adk := ad.to_lower(); var soy := str(bilgi.get("soyad", "")).to_lower()
		for x in l:
			if not (x is Dictionary): continue
			var hedef := str(x.get("ad", "")).strip_edges().to_lower()
			if hedef == "" or (hedef != adk and hedef != soy): continue
			if str(x.get("ten", "")) != "": ten = clampi(int(x.ten), 0, TENLER.size() - 1)
			if str(x.get("sac", "")) != "": sac = clampi(int(x.sac), 0, SACLAR.size())
			break
	for m in model.find_children("*", "MeshInstance3D", true, false):
		var mad := String(m.name)
		if mad.ends_with("Body"):
			if _ten_mat == null:
				_ten_mat = (m.mesh.surface_get_material(0) as StandardMaterial3D).duplicate(); m.material_override = _ten_mat
			_ten_mat.albedo_color = TENLER[ten]
		elif mad.ends_with("Hair"):
			m.visible = sac < SACLAR.size()
			if sac < SACLAR.size():
				if _sac_mat == null:
					_sac_mat = ShaderMaterial.new(); _sac_mat.shader = load("res://oyuncu/sac.gdshader")
					_sac_mat.set_shader_parameter("doku", (m.mesh.surface_get_material(0) as StandardMaterial3D).albedo_texture)
					m.material_override = _sac_mat
				_sac_mat.set_shader_parameter("renk", SACLAR[sac])

static func _agirlikli(w: Array, r: float) -> int:
	var t := 0.0
	for i in w.size():
		t += float(w[i])
		if r < t: return i
	return w.size() - 1

func kimlik(kayit: Dictionary, yazi_rengi: Color):
	bilgi = kayit
	gorunum_uygula()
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

# Forma sponsoru (istem §6.3): göğüste logo ya da sponsor adı. Sırt çıkartmasının aynası: göğsün önünde, arkaya yansır.
var _gogus: Decal
func gogus(doku: Texture2D):
	if _gogus == null:
		var bag := BoneAttachment3D.new(); bag.bone_name = P + "Spine2"
		iskelet.add_child(bag)
		_gogus = Decal.new(); _gogus.size = Vector3(0.22, 0.3, 0.16)
		bag.add_child(_gogus)
		var d := iskelet.get_bone_global_rest(iskelet.find_bone(P + "Spine2"))
		var hedef := Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, d.origin.y + 0.02, d.origin.z + 0.17))
		_gogus.transform = d.affine_inverse() * hedef
		_gogus.upper_fade = 0.0; _gogus.lower_fade = 0.0; _gogus.cull_mask = 1
	_gogus.texture_albedo = doku
	_gogus.visible = doku != null

static func yazi_dokusu(yazi: String, renk: Color) -> ImageTexture:
	var img := Image.create(256, 128, false, Image.FORMAT_RGBA8); img.fill(Color(0, 0, 0, 0))
	var y := yazi.to_upper().substr(0, 12)
	var px := clampi(int(236.0 / maxf(y.length() * 6.0, 1.0)), 3, 8)
	BlokYazi.yaz(img, y, (256 - BlokYazi.genislik(y, px)) * 0.5, 64 - px * 3.5, renk, px, 0)
	return ImageTexture.create_from_image(img)

# Kaleci eldiveni (Y4 "gerçek kaleci"): iki ele, el kemiğine bağlı dolgun eldiven + bilek bandı
func eldiven_tak(renk: Color, bant: Color):
	if has_meta("eldiven"): return
	set_meta("eldiven", true)
	var mt := StandardMaterial3D.new(); mt.albedo_color = renk; mt.roughness = 0.7
	var bm := StandardMaterial3D.new(); bm.albedo_color = bant; bm.roughness = 0.6
	for taraf in ["Left", "Right"]:
		var bag := BoneAttachment3D.new(); bag.bone_name = P + taraf + "Hand"; iskelet.add_child(bag)
		var el := MeshInstance3D.new(); var kutu := BoxMesh.new(); kutu.size = Vector3(0.1, 0.17, 0.055); el.mesh = kutu
		el.position = Vector3(0, 0.085, 0.005); el.material_override = mt; bag.add_child(el)
		var bilek := MeshInstance3D.new(); var sil := CylinderMesh.new(); sil.top_radius = 0.048; sil.bottom_radius = 0.045; sil.height = 0.06
		sil.radial_segments = 12; bilek.mesh = sil; bilek.position = Vector3(0, -0.005, 0); bilek.material_override = bm; bag.add_child(bilek)
		var bas := MeshInstance3D.new(); var bk := BoxMesh.new(); bk.size = Vector3(0.035, 0.09, 0.045); bas.mesh = bk   # başparmak
		bas.position = Vector3(0.055 if taraf == "Left" else -0.055, 0.06, 0.012); bas.rotation.z = -0.5 if taraf == "Left" else 0.5
		bas.material_override = mt; bag.add_child(bas)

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
	_bs2 = bs2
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
	# topla koşu katmanı: tempo (normal koşu) ↔ top_sur döngüsü
	var surme_anim := AnimationNodeAnimation.new(); surme_anim.animation = SURME
	var tempo3 := AnimationNodeTimeScale.new()
	var surme := AnimationNodeBlend2.new(); surme.sync = true
	kok.add_node("surme_anim", surme_anim, Vector2(0, 600))
	kok.add_node("tempo3", tempo3, Vector2(200, 600))
	kok.add_node("surme", surme, Vector2(250, 250))
	kok.connect_node("tempo3", 0, "surme_anim")
	kok.connect_node("surme", 0, "tempo")
	kok.connect_node("surme", 1, "tempo3")
	kok.connect_node("yonlu", 0, "surme")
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
	_eylem_kes_gerekirse(hiz.length())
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
	if kilit:
		# erken bırakma yalnız yana/çapraz harekette (düz geri yürümede ayak yeterince kalkmadığı için 35 cm kalır)
		var yl := global_transform.basis.inverse() * hiz
		var yanlik := absf(yl.x) / maxf(Vector2(yl.x, yl.z).length(), 0.01)
		kilit.birak_mesafe = lerpf(AyakKilidi.BIRAK_MESAFE, 0.12, _yonlu_agirlik * smoothstep(0.25, 0.6, yanlik))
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
	var surme_ist := 1.0 if topla and eylem_suresi <= 0.0 else 0.0
	surme_ist *= smoothstep(1.3, 2.0, v) * (1.0 - smoothstep(4.2, 4.8, v))
	_topla_agirlik = move_toward(_topla_agirlik, surme_ist, dt * 3.0)
	agac.set("parameters/surme/blend_amount", _topla_agirlik)
	agac.set("parameters/tempo3/scale", clampf(v / SURME_HIZ, 0.5, 1.9))
	if onceki_v < KALKIS_HIZ and v >= KALKIS_HIZ and kilit: kilit.birak()

var _onceki_hiz := Vector3.ZERO

# Yönlü hareketin adım boyu (1x oynatmada ayağın yerdeki ilerleme hızı, m/s). Her klip saniyede bir döngüye esnetildiği
# için klibin yer hızı adim_boyu × yönüdür; senkron karışımda ayak bu vektörlerin AĞIRLIKLI VEKTÖR TOPLAMIYLA ilerler.
# Ağırlıklar BlendSpace2D'nin kendi üçgenlerinden (içerdeyse ağırlık merkezi koordinatları, dışarıdaysa en yakın kenar)
# hesaplanır. Önceden büyüklüklerin benzerlik ağırlıklı ortalaması alınıyordu: çapraz/yan karışımda ilerleme olduğundan
# ~%30 büyük sanılıyor, animasyon yavaş oynuyor, ayak her basışta 20–55 cm kayıp kilit kopuyordu (ayak testi, 13 Ara).
var _bs2: AnimationNodeBlendSpace2D
func _yonlu_adim(lv: Vector2) -> float:
	if lv.length() < 0.05 or _bs2 == null: return 1.0
	var w := _bs2_agirlik(lv)
	var V := Vector2.ZERO
	for i in w.size():
		V += (_yonlu_noktalar[i][0] as Vector2).normalized() * float(_yonlu_noktalar[i][1]) * w[i]
	return maxf(V.dot(lv.normalized()), 0.3)

func _bs2_agirlik(p: Vector2) -> PackedFloat32Array:
	var n := _yonlu_noktalar.size()
	var w := PackedFloat32Array(); w.resize(n)
	var nokta := func(i: int) -> Vector2: return _yonlu_noktalar[i][0]
	var en_d := INF; var en_kenar := Vector3i(-1, -1, 0); var en_t := 0.0
	for t in _bs2.get_triangle_count():
		var i0 := _bs2.get_triangle_point(t, 0); var i1 := _bs2.get_triangle_point(t, 1); var i2 := _bs2.get_triangle_point(t, 2)
		var a: Vector2 = nokta.call(i0); var b: Vector2 = nokta.call(i1); var c: Vector2 = nokta.call(i2)
		var den := (b.y - c.y) * (a.x - c.x) + (c.x - b.x) * (a.y - c.y)
		if absf(den) < 1e-9: continue
		var l0 := ((b.y - c.y) * (p.x - c.x) + (c.x - b.x) * (p.y - c.y)) / den
		var l1 := ((c.y - a.y) * (p.x - c.x) + (a.x - c.x) * (p.y - c.y)) / den
		var l2 := 1.0 - l0 - l1
		if l0 >= -1e-5 and l1 >= -1e-5 and l2 >= -1e-5:
			w[i0] = l0; w[i1] = l1; w[i2] = l2
			return w
		for k in [[i0, i1], [i1, i2], [i2, i0]]:
			var A: Vector2 = nokta.call(k[0]); var B: Vector2 = nokta.call(k[1])
			var tt := clampf((p - A).dot(B - A) / maxf((B - A).length_squared(), 1e-9), 0.0, 1.0)
			var d := p.distance_to(A.lerp(B, tt))
			if d < en_d: en_d = d; en_kenar = Vector3i(k[0], k[1], 0); en_t = tt
	if en_kenar.x >= 0:
		w[en_kenar.x] = 1.0 - en_t; w[en_kenar.y] = en_t
	return w

# Tekrar oynatımı: konum/yön/hız kayıttan gelir, animasyon aynı hız eşlemesiyle sürer.
func tekrar_kare(p: Vector3, ry: float, h: Vector3):
	position = p; rotation.y = ry; hiz = h
	var v := h.length()
	var e := _hiz_esle(v)
	agac.set("parameters/hareket/blend_position", e.x)
	agac.set("parameters/tempo/scale", e.y)
	agac.set("parameters/karis/blend_amount", smoothstep(0.0, KALKIS_HIZ, v))
