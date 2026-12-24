# Stadyum (istem §2): çatılı dört tribün (eğimli basamaklar, koltuk sıraları), GPU'da çoğaltılan hareketli taraftarlar
# (MultiMesh; ayakta durma, zıplama, gol anında kollar havada; ev sahibi renkleri ağırlıklı), LED reklam panoları (kayan),
# yedek kulübeleri ve teknik alan, kamera ve fotoğrafçılar, dört ışık kulesi, saha çevresinde koşu bandı.
# Taraftar: her koltukta bir kişi (Z10; düşük kalitede basit model).
extends Node3D

const X := 52.5
const Z := 34.0
const PAY := 6.0               # çizgiden tribüne pist + kenar payı
const SIRA := 22               # basamak sayısı
const BASAMAK_D := 0.85        # basamak derinliği
const BASAMAK_H := 0.42        # basamak yüksekliği

var taraftar_mat: ShaderMaterial
var _dep_bolum := 0
var led_mat: ShaderMaterial
var isik_kafalari: Array[MeshInstance3D] = []
var kule_yerleri: Array[Vector3] = []

# Kamera ile tribünler (istem: yayın kamerası tribün içinden çeker). Kamera ana tribünün çatı hizasında olduğundan çatı,
# arka duvar ve direkler görüntüyü kesiyordu. Yayın oyunlarındaki gibi: kameranın ARKASINDA kalan tribünün üst yapısı
# gizlenir (kamera o tribünün ön çizgisinin gerisindeyse) ve kamera hiçbir açıda tribün basamaklarının içine giremez.
var _ust := []          # [grup, ön merkez, sahaya bakış (birim), uzunluk]

func kamera_ayarla(kp: Vector3):
	for u in _ust:
		var dd: float = (kp - u[1]).dot(u[2])
		u[0].visible = dd > 3.5

func kamera_sinir(kp: Vector3) -> Vector3:
	for u in _ust:
		var ileri: Vector3 = u[2]
		var dd: float = (kp - u[1]).dot(ileri)
		var yan: float = absf((kp - u[1]).dot(ileri.cross(Vector3.UP)))
		if dd < 2.5 and yan < u[3] * 0.5 + 2.0:
			var derin := 2.5 - dd
			kp.y = maxf(kp.y, derin / BASAMAK_D * BASAMAK_H + 2.0)
	return kp

var seviye := 5                 # Z11: stadyum seviyesi (Tesis.STADYUM)
var doluluk := 1.0              # bilet fiyatına göre dolu koltuk oranı (deplasman bölümü hep dolu)
var cati_var := true            # çim gölgelendiricisinde çatı gölgesi
var cati_h := 14.9
var _tv: Array = []             # [SubViewport, kontrol] canlı TV ekranları

func kur(ev_renk: Color, dep_renk: Color, sv := 5):
	seviye = clampi(sv, 1, 5)
	var d: Dictionary = Tesis.STADYUM[seviye]
	# malzeme: 1 ahşap · 2 eski beton · 3 beton · 4 açık beton · 5 beyaz modern
	var basamak_renk: Color = [Color(), Color(0.45, 0.32, 0.2), Color(0.36, 0.36, 0.37), Color(0.42, 0.43, 0.46), Color(0.55, 0.56, 0.59), Color(0.78, 0.79, 0.8)][seviye]
	var beton := _mat(basamak_renk, 0.92)
	var koyu := _mat([Color(), Color(0.3, 0.22, 0.14), Color(0.26, 0.26, 0.27), Color(0.16, 0.17, 0.19), Color(0.2, 0.22, 0.25), ev_renk.darkened(0.55)][seviye], 0.85)
	_pist()
	# dört tribün: [merkez, uzunluk, dönüş (sahaya bakış), sıra, çatı, sol komşu, sağ komşu]
	# (2026-12-19) Köşeler kapalı: komşu tribün varsa basamaklar köşede 45° birleşir (her sıra köşeye doğru uzar),
	# komşu daha az sıralıysa fazla sıralar onun arka duvarına kadar uzanır ve tribün ucu yan duvarla kapanır.
	var tum := [
		[Vector3(0, 0, -(Z + PAY + 1.5)), 2.0 * X + 14.0, 0.0, int(d.karsi), d.cati[1], 2, 3],
		[Vector3(0, 0, Z + PAY + 1.5), 2.0 * X + 14.0, PI, int(d.ana), d.cati[0], 3, 2],
		[Vector3(-(X + PAY), 0, 0), 2.0 * Z + 8.0, PI / 2, int(d.kale), d.cati[2], 1, 0],
		[Vector3(X + PAY, 0, 0), 2.0 * Z + 8.0, -PI / 2, int(d.kale), d.cati[2], 0, 1],
	]
	cati_var = d.cati[0] and d.cati[1]
	cati_h = int(d.ana) * BASAMAK_H + 5.7
	var koltuk_yer := []; var kisi_yer := []
	for yi in tum.size():
		var y: Array = tum[yi]
		var t := Transform3D(Basis(Vector3.UP, y[2]), y[0])
		var L: float = y[1]
		var sira: int = y[3]
		var ana_tribun: bool = yi == 1
		var yan_tribun: bool = yi <= 1
		var nb_sol: int = tum[y[5]][3]; var nb_sag: int = tum[y[6]][3]
		var h0 := (X + PAY) if yan_tribun else (Z + PAY + 1.5)
		var uc := [L * 0.5 if nb_sol == 0 else h0, L * 0.5 if nb_sag == 0 else h0, nb_sol, nb_sag]   # [sol yarı, sağ yarı, komşu sıraları]
		# reklam panoları: saha kenarında, sahaya dönük (ana tribünde tünel için boşluk)
		var panolar := []
		if ana_tribun:
			var ll := (L - 16.0 - 14.0) * 0.5          # 14 m boşluk: pano tünele bitişik değil
			for sx in [-1.0, 1.0]: panolar.append([t * Transform3D(Basis(), Vector3(sx * (ll * 0.5 + 7.0), 0.5, 3.6)), ll])
		else:
			panolar.append([t * Transform3D(Basis(), Vector3(0, 0.5, 3.6)), L - 16.0])
		for pn in panolar: _led(pn[0], pn[1], not d.led)
		if sira == 0:                                   # tribün yok: tel örgü (köşeleri kapatacak uzunlukta) ve toprak set
			_cit(t, 2.0 * ((X + PAY + 1.6) if yan_tribun else (Z + PAY + 3.1)))
			continue
		_basamaklar(t, L, beton, sira, uc)
		var arka_z := -(sira * BASAMAK_D + 1.5)
		var ust := sira * BASAMAK_H + 1.5
		var hs := _uc_yari(uc, 0, -arka_z); var hg := _uc_yari(uc, 1, -arka_z)
		var genis := hs + hg; var orta_x := (hg - hs) * 0.5
		var grup := Node3D.new(); grup.name = "Ust"; add_child(grup)
		_ust.append([grup, t.origin, t.basis * Vector3.BACK, genis])
		if seviye >= 2:                                 # arka duvar (5: takım renginde cephe)
			_kutu(t * Transform3D(Basis(), Vector3(orta_x, ust * 0.5 + 1.0, arka_z)), Vector3(genis + 1.0, ust + 2.0, 1.0), koyu).reparent(grup)
		else:                                           # ahşap tribünün arkası: korkuluk
			_kutu(t * Transform3D(Basis(), Vector3(orta_x, ust + 0.4, arka_z + 0.9)), Vector3(genis, 0.08, 0.08), koyu).reparent(grup)
			for k in range(-int(hs) + 2, int(hg), 6):
				_kutu(t * Transform3D(Basis(), Vector3(k, ust * 0.5 + 0.2, arka_z + 0.9)), Vector3(0.14, ust + 0.4, 0.14), koyu).reparent(grup)
		_uc_duvarlari(t, sira, uc, beton if seviye < 3 else koyu)
		if int(d.tv) > 0: _tv_ekrani(t, sira, grup, 1.0 if yan_tribun else 0.85)
		if y[4]: _cati(t, genis, sira, arka_z, ust, grup, koyu, ev_renk, orta_x, 0.06 * yi)
		# koltuk ve taraftar yerleri (her sıra köşeye kadar)
		for r in sira:
			var dz := -(r * BASAMAK_D + BASAMAK_D * 0.5)
			var yy := r * BASAMAK_H + BASAMAK_H
			var sol := _uc_yari(uc, 0, r * BASAMAK_D) - (0.5 if nb_sol > 0 else 3.0)
			var sag := _uc_yari(uc, 1, r * BASAMAK_D) - (0.5 if nb_sag > 0 else 3.0)
			var n := int((sol + sag) / 0.55)
			for c in n:
				var lx := -sol + 0.27 + c * 0.55
				var tr := t * Transform3D(Basis(), Vector3(lx, yy, dz))
				koltuk_yer.append(tr)
				kisi_yer.append([tr, r, y[2]])
	if seviye >= 2: _koltuklar(koltuk_yer, ev_renk if seviye >= 3 else Color(0.55, 0.55, 0.58))
	_dep_bolum = 0 if int(d.kale) > 0 else (1 if int(d.karsi) > 0 else 2)
	_taraftarlar(kisi_yer, ev_renk, dep_renk)
	_kulubeler()
	_var_monitoru()
	_tunel()
	_kameralar()
	if d.isik == "kule": _isik_kuleleri(beton)
	else: _isik_direkleri(koyu)
	if seviye <= 3: _kamera_iskelesi(koyu)
	if int(d.tv) > 0: _canli_yayin_kur()
	# çevre zemini (tribün altı, stadyum dışı)
	var dis := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(320, 260); dis.mesh = pm
	dis.position.y = -0.05
	dis.material_override = _mat(Color(0.2, 0.21, 0.23) if seviye >= 3 else Color(0.27, 0.33, 0.2), 1.0)
	dis.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dis)

# Çatı: seviyeye göre mimari — 2 sac çatı + önde ince direkler · 3 koyu sac, kafes kirişli · 4 çelik, arka direkli ·
# 5 beyaz membran, ön kenarı ışık şeritli, takım renginde saçak
func _cati(t: Transform3D, L: float, sira: int, arka_z: float, ust: float, grup: Node3D, koyu: Material, ev_renk: Color, ox := 0.0, dy := 0.0):
	var renk: Color = [Color(), Color(), Color(0.5, 0.52, 0.5), Color(0.26, 0.27, 0.3), Color(0.32, 0.34, 0.38), Color(0.93, 0.94, 0.96)][seviye]
	var aci := -7.0 if seviye >= 4 else -3.0
	var cati := _kutu(t * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(aci)), Vector3(ox, ust + 4.2 + dy, arka_z * 0.55)), Vector3(L + 4.0, 0.5 if seviye != 2 else 0.18, -arka_z * 1.15), _mat(renk, 0.75 if seviye < 5 else 0.4))
	cati.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cati.reparent(grup)
	var on_z := arka_z * 0.55 - arka_z * 1.15 * 0.5       # çatının ön kenarı (yerel)
	if seviye == 2:                                        # eski tip: önde görüşü kesen ince direkler
		for k in range(-int(L / 2.0) + 4, int(L / 2.0) - 2, 14):
			_kutu(t * Transform3D(Basis(), Vector3(k + ox, (ust + 4.2) * 0.5, on_z + 0.3)), Vector3(0.22, ust + 4.2, 0.22), koyu).reparent(grup)
	else:
		for k in range(-int(L / 2.0) + 6, int(L / 2.0) - 4, 18):   # arka sırada direkler (görüşü kapatmaz)
			_kutu(t * Transform3D(Basis(), Vector3(k + ox, (ust + 4.2) * 0.5, arka_z + 0.6)), Vector3(0.5, ust + 4.2, 0.5), koyu).reparent(grup)
	if seviye == 3:                                        # kafes kiriş (çatı altında çapraz çubuklar)
		for k in range(-int(L / 2.0) + 6, int(L / 2.0) - 4, 9):
			var b := Basis(Vector3.RIGHT, deg_to_rad(-35.0))
			_kutu(t * Transform3D(b, Vector3(k + ox, ust + 2.6, arka_z * 0.6)), Vector3(0.16, 0.16, -arka_z * 0.8), koyu).reparent(grup)
	if seviye == 5:                                        # saçak: takım renginde bant + ışık şeridi
		var sac := _kutu(t * Transform3D(Basis(), Vector3(ox, ust + 4.2 + (on_z - arka_z * 0.55) * tan(deg_to_rad(aci)) * -1.0 - 0.1, on_z)), Vector3(L + 4.0, 1.1, 0.3), _mat(ev_renk, 0.5))
		sac.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; sac.reparent(grup)
		var ism := _mat(Color(1, 1, 1), 0.3); ism.emission_enabled = true; ism.emission = Color(1, 0.97, 0.9); ism.emission_energy_multiplier = 2.0
		var ser := _kutu(t * Transform3D(Basis(), sac.transform.origin * 0 + Vector3(0, sac.position.y - t.origin.y - 0.65, on_z + 0.1)), Vector3(L + 4.0, 0.12, 0.12), ism, false)
		ser.position = t * Vector3(ox, ust + 4.2 + (on_z - arka_z * 0.55) * -tan(deg_to_rad(aci)) - 0.75, on_z + 0.1)
		ser.reparent(grup)

# VAR saha kenarı monitörü (Z12): tünelin solunda, saha çizgisi dışında; ayaklı ekran ve güneşlik, önünde inceleme alanı çizgisi
func _var_monitoru():
	var c := Vector3(-4.5, 0, Z + 1.4)
	var siyah := _mat(Color(0.08, 0.08, 0.09), 0.5)
	_kutu(Transform3D(Basis(), c + Vector3(0, 0.6, 0)), Vector3(0.12, 1.2, 0.12), siyah)
	_kutu(Transform3D(Basis(), c + Vector3(0, 0.03, 0)), Vector3(0.7, 0.06, 0.5), siyah)
	var ekran := _kutu(Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-12)), c + Vector3(0, 1.45, 0)), Vector3(0.95, 0.6, 0.08), siyah)
	ekran.name = "VarMonitor"
	var em := _mat(Color(0.25, 0.45, 0.8), 0.3); em.emission_enabled = true; em.emission = Color(0.3, 0.55, 1.0); em.emission_energy_multiplier = 1.2
	_kutu(Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-12)), c + Vector3(0, 1.45, -0.045)), Vector3(0.86, 0.5, 0.01), em, false)
	_kutu(Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-12)), c + Vector3(0, 1.8, -0.15)), Vector3(1.1, 0.04, 0.45), siyah)   # güneşlik
	var l := Label3D.new(); l.text = "VAR"; l.font_size = 64; l.pixel_size = 0.004; l.position = c + Vector3(0, 0.95, -0.07)
	l.rotation.y = PI; l.modulate = Color(1, 1, 1); l.outline_size = 0
	add_child(l)
	# inceleme alanı (Referee Review Area): beyaz çizgili dikdörtgen
	var beyaz := _mat(Color(0.95, 0.95, 0.95), 0.8)
	for p in [[Vector3(0, 0.014, -1.6), Vector3(2.4, 0.01, 0.08)], [Vector3(-1.2, 0.014, -0.8), Vector3(0.08, 0.01, 1.6)], [Vector3(1.2, 0.014, -0.8), Vector3(0.08, 0.01, 1.6)]]:
		_kutu(Transform3D(Basis(), c + p[0]), p[1], beyaz, false)

# Tribünü olmayan kenar: tel örgü + toprak set (1–2. seviye)
func _cit(t: Transform3D, L: float):
	var direk := _mat(Color(0.5, 0.52, 0.54), 0.6)
	var tel := StandardMaterial3D.new(); tel.albedo_color = Color(0.7, 0.72, 0.74, 0.16); tel.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tel.cull_mode = BaseMaterial3D.CULL_DISABLED
	_kutu(t * Transform3D(Basis(), Vector3(0, 1.5, 1.6)), Vector3(L, 3.0, 0.03), tel, false)
	for k in range(-int(L / 2.0), int(L / 2.0) + 1, 4):
		_kutu(t * Transform3D(Basis(), Vector3(k, 1.5, 1.6)), Vector3(0.08, 3.0, 0.08), direk)
	var set_ := _kutu(t * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(18)), Vector3(0, 0.6, -6.0)), Vector3(L + 20.0, 2.0, 12.0), _mat(Color(0.3, 0.38, 0.2), 1.0), false)
	set_.name = "Set"
	# setin üstünde birkaç ağaç
	var govde := _mat(Color(0.3, 0.2, 0.12), 0.9); var yaprak := _mat(Color(0.16, 0.32, 0.14), 0.9)
	for k in range(-int(L / 2.0) + 5, int(L / 2.0) - 3, 11):
		var p := t * Vector3(k + randf_range(-2, 2), 0, -10.0 - randf_range(0, 3))
		_kutu(Transform3D(Basis(), p + Vector3(0, 2.5, 0)), Vector3(0.4, 5.0, 0.4), govde)
		var tc := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 2.4; sm.height = 4.4; sm.radial_segments = 10; sm.rings = 6
		tc.mesh = sm; tc.material_override = yaprak; tc.position = p + Vector3(0, 6.0, 0); add_child(tc)

# Alçak ışık direkleri (1–2. seviye): yan çizgiler boyunca 6 direk
func _isik_direkleri(mat: Material):
	for sx in [-1.0, 0.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var p := Vector3(sx * 40.0, 0, sz * (Z + 9.0 + (4.0 if sz > 0 and seviye >= 1 else 0.0)))
			_kutu(Transform3D(Basis(), p + Vector3(0, 9, 0)), Vector3(0.4, 18, 0.4), mat)
			var bas := _kutu(Transform3D(Basis(Vector3.UP, atan2(-p.x * 0.0, -p.z)), p + Vector3(0, 18.5, 0)), Vector3(3, 1.2, 0.4), _mat(Color(1, 0.98, 0.9), 0.3))
			isik_kafalari.append(bas)
			kule_yerleri.append(p + Vector3(0, 18.5, 0))

# Yayın kamerası iskelesi (küçük stadyumlarda kamera tribün çatısında değil, iskelenin üstünde)
func _kamera_iskelesi(mat: Material):
	var c := Vector3(0, 0, Z + PAY + 1.5 + Tesis.STADYUM[seviye].ana * BASAMAK_D + 2.5)
	for dx in [-1.5, 1.5]:
		for dz in [-1.5, 1.5]:
			_kutu(Transform3D(Basis(), c + Vector3(dx, 7.5, dz)), Vector3(0.18, 15.0, 0.18), mat)
	_kutu(Transform3D(Basis(), c + Vector3(0, 15.1, 0)), Vector3(3.6, 0.2, 3.6), mat)
	for h in [4.0, 8.0, 12.0]:
		_kutu(Transform3D(Basis(Vector3.UP, 0.0), c + Vector3(0, h, 1.5)), Vector3(3.0, 0.1, 0.1), mat)
		_kutu(Transform3D(Basis(Vector3.UP, 0.0), c + Vector3(0, h, -1.5)), Vector3(3.0, 0.1, 0.1), mat)

# ───────── canlı TV ekranları (2026-12-19) ─────────
# Dört tribünün her birinin üstünde, sahanın dışında, sahaya dönük birer dev ekran. Ekranın solunda maçın canlı yayını
# 0,3 sn geriden (yayın kamerasının görüntüsü ayrı, düşük çözünürlüklü bir görüntü alanında çizilir, kareler bir tamponda
# bekletilir), sağında skor, dakika, takım adları ve armaları. Düşük ve orta kalitede yayın görüntüsünde taraftarlar çizilmez.
var tv_gecikme := 0.3
# (2026-12-24) Kareler artık işlemciye kopyalanmıyor: get_image() ekran kartını her karede bekletip telefonu takıyordu.
# Bunun yerine küçük görüntü alanlarından bir halka var; her biri sırayla bir kare çizer, ekran 0,3 sn öncekini gösterir.
# Dört ekran tek yüzeyi paylaşır; hiçbiri kamerada değilken yayın çizilmez; oyun yavaşlarsa yayın hızı düşer (Ayar.yuk).
var _halka: Array = []            # [{vp, kam, t}]
var _halka_i := 0
var _tv_yuzey: SubViewport
var _tv_yer: Array = []           # ekran merkezleri (kamerada mı denetimi)
var _canli_doku: Texture2D
var _canli_t := 0.0

func _tv_gorunur(kam: Camera3D) -> bool:
	for m in _tv_yer:
		if not is_instance_valid(m) or not m.is_visible_in_tree(): continue
		var g: Transform3D = m.global_transform
		for dx in [-9.0, 0.0, 9.0]:
			for dy in [-3.5, 3.5]:
				if kam.is_position_in_frustum(g * Vector3(dx, dy, 0)): return true
	return false

func _tv_ekrani(t: Transform3D, sira: int, grup: Node3D, olcek: float):
	if _tv_yuzey == null:
		_tv_yuzey = SubViewport.new(); _tv_yuzey.size = Vector2i(768, 288); _tv_yuzey.transparent_bg = false
		_tv_yuzey.disable_3d = true; _tv_yuzey.render_target_update_mode = SubViewport.UPDATE_ONCE
		add_child(_tv_yuzey)
		var k := TvEkran.new(); k.size = Vector2(768, 288); k.stadyum = self; _tv_yuzey.add_child(k)
		_tv.append(k)
	var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(19.2, 7.2) * olcek; m.mesh = q
	var mt := StandardMaterial3D.new(); mt.albedo_texture = _tv_yuzey.get_texture(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material_override = mt; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var derin := sira * BASAMAK_D + 1.5
	var yuk := sira * BASAMAK_H + 1.5 + 4.2 + 9.4 * olcek      # çatı kenarı sahadan bakınca ekranın altını kapatıyordu
	var yer := t * Transform3D(Basis(), Vector3(0, yuk, -derin * 0.75))
	m.transform = yer
	add_child(m); m.reparent(grup); _tv_yer.append(m)
	var cer := _kutu(yer * Transform3D(Basis(), Vector3(0, 0, -0.3)), Vector3(20.2, 8.2, 0.5) * Vector3(olcek, olcek, 1.0), _mat(Color(0.08, 0.08, 0.09), 0.5))
	cer.name = "TvCerceve"; cer.reparent(grup)
	var ust := sira * BASAMAK_H + 1.5 + 3.6                 # çatı hizası: ayaklar çatının üstünde başlar
	var alt := yuk - 3.6 * olcek
	for dx in [-7.0, 7.0]:
		var ay := _kutu(t * Transform3D(Basis(), Vector3(dx * olcek, (ust + alt) * 0.5, -derin * 0.75 - 0.6)), Vector3(0.6, alt - ust, 0.6), _mat(Color(0.2, 0.2, 0.22), 0.6))
		ay.reparent(grup)

func _canli_yayin_kur():
	if DisplayServer.get_name() == "headless": return            # çizim yok (simülasyon araçları)
	for i in 8:
		var vp := SubViewport.new(); vp.size = Vector2i(320, 180)
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		vp.positional_shadow_atlas_size = 0
		add_child(vp)
		var kam := Camera3D.new(); vp.add_child(kam)
		if Ayar.kalite != "yuksek": kam.cull_mask = 0xFFFFF & ~2       # taraftar katmanı (2) yayında çizilmez
		kam.current = true
		_halka.append({"vp": vp, "kam": kam, "t": -1.0})

func _process(dt: float):
	if _halka.is_empty(): return
	var ana_kam := get_viewport().get_camera_3d()
	if ana_kam == null: return
	_canli_t -= dt
	if _canli_t > 0.0: return
	if not _tv_gorunur(ana_kam): _canli_t = 0.1; return
	_canli_t = [0.05, 0.1, 0.2][Ayar.yuk] if Ayar.kalite != "dusuk" else maxf(0.1, [0.1, 0.1, 0.2][Ayar.yuk])
	var simdi := Time.get_ticks_msec() / 1000.0
	var h: Dictionary = _halka[_halka_i]; _halka_i = (_halka_i + 1) % _halka.size()
	var kam: Camera3D = h.kam
	kam.global_transform = ana_kam.global_transform
	kam.fov = ana_kam.fov; kam.near = ana_kam.near; kam.far = ana_kam.far
	h.vp.render_target_update_mode = SubViewport.UPDATE_ONCE; h.t = simdi
	# en az 0,3 sn önce çizilmiş karelerin en yenisi (yoksa eldeki en eskisi)
	var sec: Dictionary = {}; var eski: Dictionary = {}
	for x in _halka:
		if x.t < 0.0 or x.t == simdi: continue
		if x.t <= simdi - tv_gecikme and (sec.is_empty() or x.t > sec.t): sec = x
		if eski.is_empty() or x.t < eski.t: eski = x
	if sec.is_empty(): sec = eski
	if not sec.is_empty(): _canli_doku = sec.vp.get_texture()
	for k in _tv: k.queue_redraw()
	_tv_yuzey.render_target_update_mode = SubViewport.UPDATE_ONCE

func canli_doku() -> Texture2D:
	return _canli_doku

func tv_guncelle(ev_ad: String, dep_ad: String, ev_tk: Dictionary, dep_tk: Dictionary, skor_ev: int, skor_dep: int, dk: String):
	for k in _tv: k.guncelle(ev_ad, dep_ad, ev_tk, dep_tk, skor_ev, skor_dep, dk)

class TvEkran extends Control:
	var ev_ad := ""; var dep_ad := ""; var se := 0; var sd := 0; var dk := ""
	var ev_k := ""; var dep_k := ""
	var a_ev: Control; var a_dep: Control
	var stadyum: Node
	var _font: Font
	func _ready():
		_font = Tema.yazi("Bold")
	func guncelle(e: String, d: String, et: Dictionary, dt: Dictionary, s1: int, s2: int, m: String):
		if a_ev == null:
			a_ev = Simge.Arma.yeni(et, 92); a_ev.position = Vector2(530, 22); add_child(a_ev)
			a_dep = Simge.Arma.yeni(dt, 92); a_dep.position = Vector2(768 - 18 - 92, 22); add_child(a_dep)
		ev_ad = e; dep_ad = d; se = s1; sd = s2; dk = m
		ev_k = str(et.get("kisa", e.substr(0, 3))).to_upper(); dep_k = str(dt.get("kisa", d.substr(0, 3))).to_upper()
	func _draw():
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.06))
		var tx: Texture2D = stadyum.canli_doku() if stadyum else null
		if tx != null and tx.get_width() > 1: draw_texture_rect(tx, Rect2(0, 0, 512, 288), false)
		else: draw_rect(Rect2(0, 0, 512, 288), Color(0.08, 0.3, 0.12))
		# CANLI etiketi
		draw_rect(Rect2(14, 14, 92, 34), Color(0.85, 0.08, 0.1))
		draw_circle(Vector2(30, 31), 6, Color.WHITE)
		draw_string(_font, Vector2(42, 41), "CANLI", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color.WHITE)
		# sağ panel: armalar, kısa adlar, skor, dakika
		draw_rect(Rect2(512, 0, 256, 288), Color(0.03, 0.04, 0.08))
		draw_rect(Rect2(512, 0, 256, 6), Color(0.95, 0.75, 0.1))
		var f := _font
		for i in 2:
			var ad := ev_k if i == 0 else dep_k
			var aw := f.get_string_size(ad, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
			var cx := 576.0 if i == 0 else 704.0
			draw_string(f, Vector2(cx - aw * 0.5, 146), ad, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color.WHITE)
		var sk := "%d - %d" % [se, sd]
		var w := f.get_string_size(sk, HORIZONTAL_ALIGNMENT_LEFT, -1, 70).x
		draw_string(f, Vector2(640 - w * 0.5, 216), sk, HORIZONTAL_ALIGNMENT_LEFT, -1, 70, Color.WHITE)
		var fs := 34
		while fs > 18 and f.get_string_size(dk, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > 220: fs -= 2
		var dw := f.get_string_size(dk, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_rect(Rect2(640 - dw * 0.5 - 14, 232, dw + 28, 44), Color(0.95, 0.75, 0.1))
		draw_string(f, Vector2(640 - dw * 0.5, 266), dk, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.05, 0.05, 0.08))

# ───────── pist ve kenar ─────────
func _pist():
	var m := MeshInstance3D.new(); m.name = "KosuBandi"
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ic := Vector2(X + 3.0, Z + 3.0); var dis := Vector2(X + PAY - 0.2, Z + PAY - 0.2)
	# çerçeve: dış dikdörtgen - iç dikdörtgen (4 şerit)
	for q in [[Vector2(-dis.x, -dis.y), Vector2(dis.x, -ic.y)], [Vector2(-dis.x, ic.y), Vector2(dis.x, dis.y)],
			[Vector2(-dis.x, -ic.y), Vector2(-ic.x, ic.y)], [Vector2(ic.x, -ic.y), Vector2(dis.x, ic.y)]]:
		var a: Vector2 = q[0]; var b: Vector2 = q[1]
		for p in [Vector2(a.x, a.y), Vector2(b.x, a.y), Vector2(a.x, b.y), Vector2(b.x, a.y), Vector2(b.x, b.y), Vector2(a.x, b.y)]:
			st.set_normal(Vector3.UP); st.set_uv(p); st.add_vertex(Vector3(p.x, 0.012, p.y))
	m.mesh = st.commit()
	var sh := Shader.new()
	sh.code = """shader_type spatial;
varying vec2 p;
void vertex(){ p = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz; }
void fragment(){
	vec2 a = abs(p);
	float d = max(a.x - 55.5, a.y - 37.0);           // iç kenardan uzaklık
	float serit = 1.0 - smoothstep(0.03, 0.05 + fwidth(d), abs(fract(d / 1.22) - 0.5) * 1.22 - 0.55);
	vec3 c = vec3(0.55, 0.16, 0.12) * (0.92 + 0.08 * fract(sin(dot(floor(p * 9.0), vec2(12.9, 78.2))) * 43758.5));
	ALBEDO = mix(c, vec3(0.9), serit * step(0.0, d) * 0.85);
	ROUGHNESS = 0.9;
}"""
	var mt := ShaderMaterial.new(); mt.shader = sh
	m.material_override = mt; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)

# Bir tribün ucunun yerel yarı uzunluğu, ön çizgiden "derin" metre geride (köşe birleşimi)
static func _uc_yari(uc: Array, i: int, derin: float) -> float:
	var nb: int = uc[2 + i]
	if nb == 0: return uc[i]
	var son := nb * BASAMAK_D
	return uc[i] + (derin if derin <= son else son + 1.5)

func _basamaklar(t: Transform3D, L: float, mat: Material, sira := SIRA, uc := []):
	if uc.is_empty(): uc = [L * 0.5, L * 0.5, 0, 0]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in sira:
		var z0 := -r * BASAMAK_D; var z1 := z0 - BASAMAK_D
		var y0 := r * BASAMAK_H; var y1 := y0 + BASAMAK_H
		var a0 := -_uc_yari(uc, 0, -z0); var b0 := _uc_yari(uc, 1, -z0)
		var a1 := -_uc_yari(uc, 0, -z1); var b1 := _uc_yari(uc, 1, -z1)
		_dortgen(st, Vector3(a0, y0, z0), Vector3(b0, y0, z0), Vector3(b0, y1, z0), Vector3(a0, y1, z0), Vector3.BACK)   # dik yüz
		_dortgen(st, Vector3(a0, y1, z0), Vector3(b0, y1, z0), Vector3(b1, y1, z1), Vector3(a1, y1, z1), Vector3.UP)    # basamak
	# ön duvar (saha kenarı); köşede komşunun ön duvarıyla 45° birleşir
	var fa := -float(uc[0]) + (2.5 if int(uc[2]) > 0 else 0.0); var fb := float(uc[1]) - (2.5 if int(uc[3]) > 0 else 0.0)
	_dortgen(st, Vector3(fa, 0, 2.5), Vector3(fb, 0, 2.5), Vector3(fb, 1.2, 2.5), Vector3(fa, 1.2, 2.5), Vector3.BACK)
	_dortgen(st, Vector3(fa, 1.2, 2.5), Vector3(fb, 1.2, 2.5), Vector3(uc[1], 1.2, 0), Vector3(-float(uc[0]), 1.2, 0), Vector3.UP)
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = mat; m.transform = t
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)

# Tribün uçlarındaki yan duvarlar: komşu yoksa tüm derinlik, komşu daha az sıralıysa onun arkasından itibaren
func _uc_duvarlari(t: Transform3D, sira: int, uc: Array, mat: Material):
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var var_ := false
	for i in 2:
		var nb: int = uc[2 + i]
		if nb > 0 and nb >= sira: continue
		var d0 := 0.0 if nb == 0 else nb * BASAMAK_D + 1.0
		var d1 := sira * BASAMAK_D + 1.5
		var x := (_uc_yari(uc, i, d1) + 0.25) * (-1.0 if i == 0 else 1.0)
		var h0 := d0 / BASAMAK_D * BASAMAK_H + 1.6; var h1 := sira * BASAMAK_H + 3.5
		var n := Vector3(-1 if i == 0 else 1, 0, 0)
		for yz in [x - 0.25, x + 0.25]:
			_dortgen(st, Vector3(yz, 0, -d0), Vector3(yz, 0, -d1), Vector3(yz, h1, -d1), Vector3(yz, h0, -d0), n)
			_dortgen(st, Vector3(yz, h0, -d0), Vector3(yz, h1, -d1), Vector3(yz, 0, -d1), Vector3(yz, 0, -d0), -n)
		var_ = true
	if not var_: return
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = mat; m.transform = t
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)

func _koltuklar(yerler: Array, renk: Color):
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true
	var b := BoxMesh.new(); b.size = Vector3(0.46, 0.38, 0.4); mm.mesh = b
	mm.instance_count = yerler.size()
	for i in yerler.size():
		mm.set_instance_transform(i, yerler[i] * Transform3D(Basis(), Vector3(0, 0.19, -0.12)))
		mm.set_instance_color(i, renk.darkened(0.25) if (i / 40) % 7 != 0 else Color(0.92, 0.92, 0.92))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm
	var mt := StandardMaterial3D.new(); mt.vertex_color_use_as_albedo = true; mt.roughness = 0.7
	mi.material_override = mt; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

# Taraftar (Z10): her koltukta bir taraftar (TaraftarMesh: eklemli insan, atkı, bayrak; gölgelendiricide oturup kalkar,
# gol / maç sonu tepkileri). Deplasman taraftarı bir kale arkası tribününün bir bölümünde toplanır; diğer yerlerin
# çoğu ev sahibi, bir kısmı tarafsız. Kale arkalarındaki ultrasların çoğu hep ayakta ve bayraklı / atkılı.
# Kalite: yüksek ve orta tam model, düşük basit model (aksesuarsız) — hepsinde her koltuk dolu.
func _taraftarlar(yerler: Array, ev: Color, dep: Color):
	if doluluk < 0.999:                               # boş koltuklar: ön sıralar ve orta bölüm önce dolar
		var X0 := Ayar.SAHA_X
		var kalan := []
		for y in yerler:
			var p: Vector3 = (y[0] as Transform3D).origin
			var dep_b := false
			match _dep_bolum:
				0: dep_b = p.x > X0 + 2.0 and p.z < 6.0
				1: dep_b = p.z < -Z and p.x > 22.0
				_: dep_b = p.z > Z and p.x > 34.0
			var oncelik := 1.0 - float(y[1]) / 30.0 - absf(p.x) / 300.0
			if dep_b or randf() < doluluk * (0.55 + oncelik * 0.7): kalan.append(y)
		yerler = kalan
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true; mm.use_custom_data = true
	mm.mesh = TaraftarMesh.olustur(Ayar.kalite == "dusuk")
	mm.instance_count = yerler.size()
	var X := Ayar.SAHA_X
	for i in yerler.size():
		var tr: Transform3D = yerler[i][0]
		var sira: int = yerler[i][1]
		var yon: float = yerler[i][2]
		tr = tr.rotated_local(Vector3.UP, PI + randf_range(-0.12, 0.12))
		tr.basis = tr.basis.scaled(Vector3.ONE * randf_range(0.93, 1.06))
		mm.set_instance_transform(i, tr)
		var p := tr.origin
		var kale_arkasi := absf(p.x) > X + 2.0
		var deplasman_bolumu := false                                   # deplasman tribünü: kale arkası yarısı / karşı tribün ucu / ana tribün ucu
		match _dep_bolum:
			0: deplasman_bolumu = p.x > X + 2.0 and p.z < 6.0
			1: deplasman_bolumu = p.z < -Z and p.x > 22.0
			_: deplasman_bolumu = p.z > Z and p.x > 34.0
		var r := randf()
		var takim := 1.0; var c := ev
		if deplasman_bolumu: takim = 0.0 if r < 0.9 else 1.0
		elif r > 0.86: takim = 0.5
		if takim == 0.0: c = dep
		elif takim == 0.5: c = Color.from_hsv(randf(), 0.25, randf_range(0.3, 0.9))
		var akt := randf() * (0.88 if not kale_arkasi else 1.0)
		if kale_arkasi and randf() < 0.55: akt = randf_range(0.83, 1.0)  # ultras
		var aks := 0.0
		var ra := randf()
		if takim != 0.5:
			if ra < (0.5 if kale_arkasi else 0.32): aks = 0.5           # atkı
			elif ra < (0.62 if kale_arkasi else 0.37): aks = 1.0        # bayrak
		mm.set_instance_color(i, c.darkened(randf_range(0.0, 0.22)))
		mm.set_instance_custom_data(i, Color(randf(), akt, takim, aks))
	var mi := MultiMeshInstance3D.new(); mi.name = "Taraftar"; mi.multimesh = mm
	mi.layers = 2                                     # canlı TV yayınında (düşük/orta kalite) gizlenebilsin
	taraftar_mat = ShaderMaterial.new(); taraftar_mat.shader = load("res://dunya/taraftar.gdshader")
	taraftar_mat.set_shader_parameter("basit", Ayar.kalite == "dusuk")
	mi.material_override = taraftar_mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

# taraftar durumu (ana her kare): coşku, gol sevinci / üzüntüsü, maç sonu
# Koreografi pankartı: ev sahibi kale arkası (yoksa karşı tribün) alt sıralarına basamak eğimiyle yatırılmış dev bez
var _pankart: Node3D
func pankart_kur(metin: String, renk: Color, renk2: Color):
	var d: Dictionary = Tesis.STADYUM[seviye]
	var kale := int(d.kale) > 0
	var sira: int = int(d.kale) if kale else maxi(int(d.karsi), int(d.ana))
	var t := Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-(X + PAY), 0, 0)) if kale else (Transform3D(Basis(), Vector3(0, 0, -(Z + PAY + 1.5))) if int(d.karsi) > 0 else Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, Z + PAY + 1.5)))
	var n := mini(sira, 9)
	var egim := atan2(BASAMAK_H, BASAMAK_D)
	var boy := Vector2(34.0 if kale else 46.0, n * Vector2(BASAMAK_D, BASAMAK_H).length())
	_pankart = Node3D.new(); _pankart.name = "Pankart"; add_child(_pankart)
	_pankart.transform = t * Transform3D(Basis(Vector3.RIGHT, egim), Vector3(0, n * BASAMAK_H * 0.5 + 2.35, -n * BASAMAK_D * 0.5 - 0.2))
	var bez := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = boy; bez.mesh = q
	var mt := _mat(renk, 0.9); mt.cull_mode = BaseMaterial3D.CULL_DISABLED; bez.material_override = mt
	bez.rotation.x = -PI / 2; _pankart.add_child(bez)
	for sy in [-1.0, 1.0]:
		var kn := MeshInstance3D.new(); var q2 := QuadMesh.new(); q2.size = Vector2(boy.x, boy.y * 0.12); kn.mesh = q2
		var m2 := _mat(renk2, 0.9); m2.cull_mode = BaseMaterial3D.CULL_DISABLED; kn.material_override = m2
		kn.rotation.x = -PI / 2; kn.position = Vector3(0, 0.02, sy * boy.y * 0.44); _pankart.add_child(kn)
	var l := Label3D.new(); l.text = metin.to_upper(); l.font = Tema.yazi("Bold"); l.font_size = 256; l.outline_size = 0
	l.modulate = renk2; l.pixel_size = minf(boy.y * 0.6 / 256.0, boy.x * 0.9 / maxf(1.0, metin.length() * 140.0))
	l.rotation.x = -PI / 2; l.position.y = 0.04; l.double_sided = true
	_pankart.add_child(l)
	_pankart.visible = false

func koreo_goster(deger: float):
	if _pankart: _pankart.visible = deger > 0.35

func taraftar_durum(d: Dictionary):
	if taraftar_mat == null: return
	for k in d: taraftar_mat.set_shader_parameter(k, d[k])

func cosku(deger: float, gol_ev: float, gol_dep: float):
	taraftar_durum({"cosku": deger, "gol_ev": gol_ev, "gol_dep": gol_dep})

func _insan_mesh() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# UV.x: 1 = kol (gol anında kalkar), UV.y: 1 = ten (baş)
	_kutu_st(st, Vector3(0, 0.55, 0), Vector3(0.36, 0.62, 0.24), Color(0, 0, 0))      # gövde
	_kutu_st(st, Vector3(0, 0.15, 0.05), Vector3(0.3, 0.3, 0.3), Color(0, 0, 0))      # bacak (oturma / ayakta)
	_kutu_st(st, Vector3(0, 1.0, 0), Vector3(0.2, 0.24, 0.22), Color(0, 1, 0))        # baş
	for s in [-1.0, 1.0]:
		_kutu_st(st, Vector3(s * 0.24, 0.62, 0), Vector3(0.1, 0.5, 0.12), Color(1, 0, 0))   # kol
	st.generate_normals()
	return st.commit()

func _kutu_st(st: SurfaceTool, c: Vector3, s: Vector3, renk: Color):
	var h := s * 0.5
	var yuzler := [[Vector3.UP, Vector3.RIGHT, Vector3.BACK], [Vector3.DOWN, Vector3.RIGHT, Vector3.FORWARD],
		[Vector3.RIGHT, Vector3.FORWARD, Vector3.UP], [Vector3.LEFT, Vector3.BACK, Vector3.UP],
		[Vector3.BACK, Vector3.RIGHT, Vector3.UP], [Vector3.FORWARD, Vector3.LEFT, Vector3.UP]]
	for y in yuzler:
		var n: Vector3 = y[0]; var u: Vector3 = y[1]; var v: Vector3 = y[2]
		var o := c + n * h
		var uu := u * h; var vv := v * h
		for p in [o - uu - vv, o + uu - vv, o + uu + vv, o - uu - vv, o + uu + vv, o - uu + vv]:
			st.set_color(Color.WHITE); st.set_uv(Vector2(renk.r, renk.g)); st.add_vertex(p)

# ───────── LED panolar (kayan reklam; içerik ileride admin panelinden) ─────────
var _boya_mat: StandardMaterial3D
func _led(t: Transform3D, L: float, boyali := false):
	if led_mat == null:
		led_mat = ShaderMaterial.new(); led_mat.shader = load("res://dunya/led.gdshader")
		_led_seridi_kur()
		if not boyali and not (str(Ortak.ayar("led_mod", "karisik")) == "sponsor" and not Sponsorluk.hepsi().is_empty()): _led_medya_bekci()
	if boyali:                       # 1–2. seviye: ışıksız, boyalı sac reklam panosu (yazılar sabit)
		if _boya_mat == null:
			_boya_mat = StandardMaterial3D.new(); _boya_mat.albedo_texture = led_mat.get_shader_parameter("yazi")
			_boya_mat.roughness = 0.8; _boya_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_kutu(t, Vector3(L, 0.9, 0.12), _mat(Color(0.12, 0.13, 0.15), 0.8))
		var on := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(L, 0.86); on.mesh = q
		var mt: StandardMaterial3D = _boya_mat.duplicate()
		mt.uv1_scale = Vector3(L / 30.0 * float(led_mat.get_shader_parameter("oran")), 1, 1)
		on.material_override = mt; on.transform = t * Transform3D(Basis(), Vector3(0, 0, 0.065))
		on.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(on); return
	var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(L, 0.9, 0.2); m.mesh = b
	m.transform = t; m.material_override = led_mat
	m.set_instance_shader_parameter("uzunluk", L)
	add_child(m)

# Şerit: yazılar (panel LED yazıları ya da sponsorlar) + stadyum sponsorlarının logoları + panelden gelen fotoğraflar
func _led_seridi_kur():
	var spl: Array = Sponsorluk.hepsi()
	var mod := str(Ortak.ayar("led_mod", "karisik"))           # Yönetim Paneli: karisik · panel (sponsorlar gizli) · sponsor (yalnız sponsorlar)
	if mod == "panel": spl = []
	var yazilar := []
	for y in str(Ortak.ayar("led_yazilari", "")).split(","):           # Admin Paneli → Stadyum LED reklamları
		if y.strip_edges() != "": yazilar.append(y.strip_edges().to_upper())
	if yazilar.is_empty(): yazilar = ["SAHA FUTBOL", "SPONSOR ALANI", "REKLAM", "İYİ MAÇLAR"]
	var renk := Color(1, 0.82, 0.1)
	var resimler := []
	if not spl.is_empty():                       # stadyum sponsorları önde, forma sponsoru da panolarda; yöneticinin LED yazıları da
		var st := spl.filter(func(x): return x.get("tur", "forma") == "stadyum")
		var sira: Array = st + spl.filter(func(x): return x.get("tur", "forma") != "stadyum")
		var panel_yazi: Array = yazilar if str(Ortak.ayar("led_yazilari", "")).strip_edges() != "" and mod != "sponsor" else []
		yazilar = ["SAHA FUTBOL"]
		for x in sira: yazilar.append(str(x.get("led", x.ad)))
		yazilar.append_array(panel_yazi)
		while yazilar.size() < 4: yazilar.append(str(sira[0].get("led", sira[0].ad)))
		if Color.html_is_valid(str(sira[0].get("renk", ""))): renk = Color.html(str(sira[0].renk))
		for x in st:
			var lg := Sponsorluk.logo_doku(x)
			if lg: resimler.append(lg.get_image())
	for p in (LedMedya.liste() if not (mod == "sponsor" and not spl.is_empty()) else []):
		if p.video: continue
		var im := LedMedya.resim(p.url)
		if im: resimler.append(im)
	var tx := _yazi_dokusu(yazilar, renk, resimler)
	led_mat.set_shader_parameter("yazi", tx)
	led_mat.set_shader_parameter("oran", 2048.0 / float(tx.get_width()))

# Medya: eksikler indirilir (inince şerit yenilenir); videolar 25 sn'de bir sırayla bütün panolarda oynar
func _led_medya_bekci() -> void:
	if LedMedya.liste().is_empty(): return
	if await LedMedya.indir(self) and is_inside_tree(): _led_seridi_kur()
	var sira := 0
	while is_inside_tree():
		await get_tree().create_timer(25.0, false).timeout
		if not is_inside_tree(): return
		var vl := LedMedya.liste().filter(func(p): return p.video and FileAccess.file_exists(LedMedya.yol(p.url)))
		if vl.is_empty(): continue
		var p: Dictionary = vl[sira % vl.size()]; sira += 1
		var tx := LedMedya.doku(p.url)
		if tx == null: continue
		var sut := float(p.get("sutun", 1)); var kare := float(p.get("kare", 1))
		led_mat.set_shader_parameter("video", tx)
		led_mat.set_shader_parameter("video_kare", kare); led_mat.set_shader_parameter("video_sutun", sut)
		led_mat.set_shader_parameter("video_satir", ceilf(kare / sut)); led_mat.set_shader_parameter("video_fps", float(p.get("fps", 8)))
		led_mat.set_shader_parameter("video_en_boy", float(p.get("en", 16)) / maxf(float(p.get("boy", 9)), 1.0))
		led_mat.set_shader_parameter("video_bas", Time.get_ticks_msec() / 1000.0)
		var tw := create_tween(); tw.tween_method(func(x): led_mat.set_shader_parameter("video_karisim", x), 0.0, 1.0, 0.6)
		await get_tree().create_timer(float(p.sure), false).timeout
		if not is_inside_tree(): return
		var tw2 := create_tween(); tw2.tween_method(func(x): led_mat.set_shader_parameter("video_karisim", x), 1.0, 0.0, 0.6)

func _yazi_dokusu(yazilar: Array, ana_renk := Color(1, 0.85, 0.1), resimler := []) -> ImageTexture:
	# SubViewport olmadan: yazılar küçük bir görüntüye blok harfle çizilir (bir kez); fotoğraflar 64 px yüksekliğe
	# indirilip yazıların arasına eklenir (şerit en çok 4096 px)
	var h := 64
	var genis := 2048
	var ek := 0
	for im in resimler: ek += mini(320, int(64.0 * im.get_width() / maxf(im.get_height(), 1.0))) + 80
	if ek > 0: genis = clampi(2048 + ek, 2048, 4096)
	var img := Image.create(genis, h, false, Image.FORMAT_RGBA8); img.fill(Color(0.02, 0.05, 0.12))
	var x := 20.0
	var renkler := [ana_renk, Color(1, 1, 1), ana_renk, Color(0.3, 0.8, 1.0)]
	var i := 0; var r := 0
	for y in yazilar:
		var c: Color = renkler[i % renkler.size()]
		x = BlokYazi.yaz(img, y, x, 6, c, 7) + 80.0
		i += 1
		if r < resimler.size():                 # her yazıdan sonra bir fotoğraf
			x = _resim_ekle(img, resimler[r], x); r += 1
	while r < resimler.size() and x < genis - 40:
		x = _resim_ekle(img, resimler[r], x); r += 1
	return ImageTexture.create_from_image(img)

func _resim_ekle(img: Image, im: Image, x: float) -> float:
	var k: Image = im.duplicate()
	if k.is_compressed(): k.decompress()
	k.convert(Image.FORMAT_RGBA8)
	var w := mini(320, int(64.0 * k.get_width() / maxf(k.get_height(), 1.0)))
	if x + w > img.get_width() - 4: return x
	k.resize(maxi(w, 1), 64, Image.INTERPOLATE_BILINEAR)
	img.blend_rect(k, Rect2i(0, 0, k.get_width(), 64), Vector2i(int(x), 0))
	return x + w + 80.0

# ───────── kulübeler, teknik alan, kameralar ─────────
func _kulubeler():
	var cam := StandardMaterial3D.new(); cam.albedo_color = Color(0.7, 0.85, 0.95, 0.35)
	cam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; cam.roughness = 0.1
	var govde := _mat(Color(0.12, 0.13, 0.15), 0.6)
	for sx in [-1.0, 1.0]:
		var c := Vector3(sx * 12.0, 0, Z + 4.2)
		_kutu(Transform3D(Basis(), c + Vector3(0, 0.25, 0.6)), Vector3(9.0, 0.5, 1.6), govde)                 # oturma
		var tavan := _kutu(Transform3D(Basis(), c + Vector3(0, 2.1, 0.3)), Vector3(9.4, 0.08, 2.4), cam)
		tavan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_kutu(Transform3D(Basis(), c + Vector3(0, 1.05, 1.5)), Vector3(9.4, 2.1, 0.1), cam).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# teknik alan çizgisi (beyaz kesik çerçeve)
		_kutu(Transform3D(Basis(), c + Vector3(0, 0.015, -1.3)), Vector3(10.0, 0.01, 0.08), _mat(Color(0.95, 0.95, 0.95), 0.8), false)

# Oyuncu tüneli (Y1 tören): ana tribünün önünde, orta çizgi hizasında açılır-kapanır körüklü tünel; içi karanlık.
# Ağzı z = 36,8 (oyuncular buradan çıkar), tribüne (z = 41,5) kadar uzanır; LED panoyu üstünden örter.
func _tunel():
	var sh := Shader.new()
	sh.code = """shader_type spatial; render_mode cull_disabled;
uniform vec3 renk = vec3(0.86, 0.87, 0.9);
varying vec3 yerel;
void vertex(){ yerel = VERTEX; }
void fragment(){
	float kaburga = smoothstep(0.80, 0.95, abs(fract(yerel.y * 1.6) - 0.5) * 2.0);   // körük kaburgaları
	vec3 dis = mix(renk, renk * 0.55, kaburga);
	ALBEDO = FRONT_FACING ? dis : vec3(0.03, 0.03, 0.035);
	ROUGHNESS = FRONT_FACING ? 0.55 : 1.0;
}"""
	var mt := ShaderMaterial.new(); mt.shader = sh
	var ag := MeshInstance3D.new(); ag.name = "Tunel"
	var cm := CylinderMesh.new(); cm.top_radius = 1.95; cm.bottom_radius = 1.95; cm.height = 4.9
	cm.cap_top = false; cm.cap_bottom = false; cm.radial_segments = 28; cm.rings = 8
	ag.mesh = cm; ag.material_override = mt
	ag.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.35, 39.25))
	add_child(ag)
	# ağız çerçevesi ve tünelin dibindeki kapı (karanlık)
	_kutu(Transform3D(Basis(), Vector3(0, 1.2, 41.65)), Vector3(3.9, 2.6, 0.1), _mat(Color(0.02, 0.02, 0.025), 1.0), false)
	var cerceve := _mat(Color(0.75, 0.08, 0.1), 0.5)
	var hl := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = 1.9; tm.outer_radius = 2.08; tm.rings = 28; tm.ring_segments = 6
	hl.mesh = tm; hl.material_override = cerceve
	hl.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.35, 36.8))
	add_child(hl)

func _kameralar():
	var siyah := _mat(Color(0.08, 0.08, 0.09), 0.4)
	for p in [Vector3(-X - 3.5, 0, 9.0), Vector3(-X - 3.5, 0, -9.0), Vector3(X + 3.5, 0, 9.0), Vector3(X + 3.5, 0, -9.0),
			Vector3(-25, 0, Z + 3.2), Vector3(25, 0, Z + 3.2)]:
		_kutu(Transform3D(Basis(), p + Vector3(0, 0.6, 0)), Vector3(0.08, 1.2, 0.08), siyah)                  # sehpa
		_kutu(Transform3D(Basis(), p + Vector3(0, 1.3, 0)), Vector3(0.35, 0.3, 0.55), siyah)                  # kamera
	_fotografcilar()

# Fotoğrafçılar: iki kale arkasında, reklam panolarının önünde taburede çömelmiş, turuncu/sarı yelekli, uzun objektifi
# sahaya dönük (tek ağ, MultiMesh). Kale ağzının arkası boş bırakılır (kale vuruşu / kamera görüşü).
func _fotografcilar():
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ten := Color(0.78, 0.6, 0.47); var koyu := Color(0.1, 0.11, 0.13); var pant := Color(0.18, 0.2, 0.26)
	var yelek := Color(1.0, 0.5, 0.08)
	_kutu_renk(st, Vector3(0, 0.2, -0.05), Vector3(0.34, 0.4, 0.34), Color(0.25, 0.25, 0.27))     # tabure
	_kutu_renk(st, Vector3(0, 0.72, -0.08), Vector3(0.44, 0.56, 0.28), yelek)                    # gövde + yelek
	_kutu_renk(st, Vector3(0, 0.72, -0.08), Vector3(0.46, 0.2, 0.3), koyu)                       # yelek bandı
	_kutu_renk(st, Vector3(0, 1.13, -0.04), Vector3(0.2, 0.24, 0.22), ten)                       # baş
	_kutu_renk(st, Vector3(0, 1.27, -0.06), Vector3(0.22, 0.07, 0.24), koyu)                     # şapka
	for sx in [-1.0, 1.0]:
		_kutu_renk(st, Vector3(sx * 0.12, 0.42, 0.14), Vector3(0.16, 0.14, 0.44), pant)            # uyluk (ileri)
		_kutu_renk(st, Vector3(sx * 0.12, 0.2, 0.33), Vector3(0.14, 0.4, 0.14), pant)              # baldır
		_kutu_renk(st, Vector3(sx * 0.12, 0.03, 0.38), Vector3(0.14, 0.07, 0.24), koyu)            # ayakkabı
		_kutu_renk(st, Vector3(sx * 0.16, 0.92, 0.12), Vector3(0.1, 0.1, 0.36), yelek)             # kol (kameraya)
	_kutu_renk(st, Vector3(0, 1.1, 0.2), Vector3(0.18, 0.15, 0.14), koyu)                        # gövde (kamera)
	_kutu_renk(st, Vector3(0, 1.09, 0.48), Vector3(0.11, 0.11, 0.44), Color(0.85, 0.85, 0.82))   # beyaz tele objektif
	_kutu_renk(st, Vector3(0, 0.62, 0.62), Vector3(0.03, 0.9, 0.03), koyu)                       # monopod
	st.generate_normals()
	var yerler := []
	for sx in [-1.0, 1.0]:
		for z in [-26.0, -21.0, -16.5, -12.0, -8.0, 8.0, 12.5, 17.0, 21.5, 26.0]:
			var p := Vector3(sx * (X + 1.6), 0, z + randf_range(-0.8, 0.8))
			var bak := Vector3(-sx, 0, -z * 0.02)
			yerler.append(Transform3D(Basis.looking_at(bak, Vector3.UP, true), p))
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit(); mm.instance_count = yerler.size()
	for i in yerler.size(): mm.set_instance_transform(i, yerler[i])
	var mi := MultiMeshInstance3D.new(); mi.name = "Fotografcilar"; mi.multimesh = mm
	var mt := StandardMaterial3D.new(); mt.vertex_color_use_as_albedo = true; mt.vertex_color_is_srgb = true; mt.roughness = 0.85
	mi.material_override = mt
	add_child(mi)

func _kutu_renk(st: SurfaceTool, c: Vector3, s: Vector3, renk: Color):
	var h := s * 0.5
	for y in [[Vector3.UP, Vector3.RIGHT, Vector3.BACK], [Vector3.DOWN, Vector3.RIGHT, Vector3.FORWARD],
			[Vector3.RIGHT, Vector3.FORWARD, Vector3.UP], [Vector3.LEFT, Vector3.BACK, Vector3.UP],
			[Vector3.BACK, Vector3.RIGHT, Vector3.UP], [Vector3.FORWARD, Vector3.LEFT, Vector3.UP]]:
		var n: Vector3 = y[0]; var uu: Vector3 = y[1] * h; var vv: Vector3 = y[2] * h
		var o := c + n * h
		for q in [o - uu - vv, o + uu - vv, o + uu + vv, o - uu - vv, o + uu + vv, o - uu + vv]:
			st.set_color(renk); st.add_vertex(q)

# ───────── ışık kuleleri ─────────
func _isik_kuleleri(mat: Material):
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var p := Vector3(sx * (X + 31.0), 0, sz * (Z + 32.0))          # köşe tribünlerinin arkasında
			_kutu(Transform3D(Basis(), p + Vector3(0, 21, 0)), Vector3(1.0, 42, 1.0), mat)
			var bas := _kutu(Transform3D(Basis(Vector3.UP, atan2(-p.x, -p.z)), p + Vector3(0, 43, 0)), Vector3(7, 4, 0.6), _mat(Color(1, 0.98, 0.9), 0.3))
			isik_kafalari.append(bas)
			kule_yerleri.append(p + Vector3(0, 43, 0))

func gece(acik: bool):
	for k in isik_kafalari:
		var m: StandardMaterial3D = k.material_override
		m.emission_enabled = acik; m.emission = Color(1, 0.97, 0.88); m.emission_energy_multiplier = 6.0

# ───────── yardımcılar ─────────
func _mat(c: Color, p: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = p; return m

func _kutu(t: Transform3D, s: Vector3, m: Material, golge := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = s; mi.mesh = b
	mi.transform = t; mi.material_override = m
	if not golge: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi); return mi

func _dortgen(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3):
	for p in [a, b, c, a, c, d]:
		st.set_normal(n); st.add_vertex(p)

# Antrenman: boş stadyum (taraftarlar gizli)
func bos():
	for c in find_children("Taraftar*", "MultiMeshInstance3D", true, false): c.visible = false
	for c in find_children("Fotografcilar", "MultiMeshInstance3D", true, false): c.visible = false
