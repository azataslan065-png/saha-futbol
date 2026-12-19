# Basın toplantısı (Z13): maçtan sonra teknik direktör (kullanıcı) kameraların karşısında, takım armalı sponsor
# panosunun önünde kürsüde; muhabirler sırayla soru sorar (soru maçın sonucuna, skora, kartlara, golcüye göre),
# kullanıcı üç cevaptan birine dokunur: sakin · kendinden emin · sert. Teknik direktör cevabı konuşarak verir (alt yazı),
# muhabirler not alır, flaşlar patlar. Cevaplar takım moralini (sonraki maçta oyuncuların hız/şut/pas değerleri ±%4)
# ve taraftar desteğini etkiler. 3 soru; sonunda özet.
class_name BasinToplantisi
extends Control

signal bitti

const Isik = preload("res://dunya/isik.gd")
var ana: Node3D
var vp: SubViewport
var kamera: Camera3D
var hoca: Futbolcu
var muhabirler: Array = []
var flaslar: Array = []
var sorular: Array = []
var sira := 0
var moral_degisim := 0
var taraftar_degisim := 0
var _alt: VBoxContainer
var _soru_yazi: Label
var _soran: Label
var _cevaplar: HBoxContainer
var _altyazi: Label
var _kam_t := 0.0
var _kam_hedef := 0              # 0 genel · 1 yakın

func ac(a: Node3D):
	ana = a
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var kap := SubViewportContainer.new(); kap.stretch = true; add_child(kap)
	kap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vp = SubViewport.new(); vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_2X; kap.add_child(vp)
	_sahne()
	_arayuz()
	sorular = _sorular()
	_sonraki()

# ───────── 3D oda ─────────
func _sahne():
	var kok := Node3D.new(); vp.add_child(kok)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.03, 0.03, 0.04)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.55, 0.58, 0.65); env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.glow_enabled = true; env.glow_hdr_threshold = 1.2
	var we := WorldEnvironment.new(); we.environment = env; kok.add_child(we)
	var g := DirectionalLight3D.new(); g.rotation_degrees = Vector3(-35, 20, 0); g.light_energy = 0.6; g.shadow_enabled = true; kok.add_child(g)
	for x in [-2.5, 2.5]:                                    # stüdyo ışıkları (öne)
		var s := SpotLight3D.new(); s.position = Vector3(x, 3.2, 4.0); kok.add_child(s); s.look_at(Vector3(0, 1.4, 0))
		s.spot_range = 12; s.spot_angle = 32; s.light_energy = 3.0; s.light_color = Color(1, 0.96, 0.9)
	var tk := _takim()
	# zemin ve yan duvarlar
	_kutu(kok, Vector3(0, -0.05, 2), Vector3(14, 0.1, 12), Color(0.12, 0.13, 0.16))
	_kutu(kok, Vector3(0, 2.2, -1.2), Vector3(14, 4.4, 0.1), Color(0.07, 0.08, 0.1))
	# sponsor panosu (takım armaları ve yazılar dokusu)
	var pvp := SubViewport.new(); pvp.size = Vector2i(1536, 768); pvp.render_target_update_mode = SubViewport.UPDATE_ONCE
	pvp.transparent_bg = false; kok.add_child(pvp)
	var arka := ColorRect.new(); arka.color = Color(0.95, 0.96, 0.98); arka.size = Vector2(1536, 768); pvp.add_child(arka)
	var tkr: Color = tk.get("forma", Color(0.8, 0.1, 0.1))
	for r in 4:
		for c in 6:
			var x0 := c * 256 + (128 if r % 2 == 1 else 0) - 64; var y0 := r * 192
			if (r + c) % 2 == 0:
				var ar := Simge.Arma.yeni(tk, 120); ar.position = Vector2(x0 + 68, y0 + 30); pvp.add_child(ar)
			else:
				var l := Label.new(); l.text = "SAHA\nFUTBOL"; l.position = Vector2(x0 + 40, y0 + 46)
				l.add_theme_font_override("font", Tema.yazi("Bold")); l.add_theme_font_size_override("font_size", 46)
				l.add_theme_color_override("font_color", tkr.darkened(0.2)); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				l.add_theme_constant_override("line_spacing", -10)
				pvp.add_child(l)
	var pano := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(6.4, 3.2); pano.mesh = q
	var pm := StandardMaterial3D.new(); pm.albedo_texture = pvp.get_texture(); pm.roughness = 0.6
	pano.material_override = pm; pano.position = Vector3(0, 1.75, -1.1); kok.add_child(pano)
	# kürsü (takım renginde ön yüz), mikrofonlar
	_kutu(kok, Vector3(0, 0.55, 0.55), Vector3(1.6, 1.1, 0.6), Color(0.1, 0.1, 0.12))
	_kutu(kok, Vector3(0, 0.6, 0.86), Vector3(1.5, 0.8, 0.02), tkr)
	var al := Label3D.new(); al.text = str(tk.get("ad", "")).to_upper(); al.font = Tema.yazi("Bold"); al.font_size = 48; al.pixel_size = 0.004
	al.position = Vector3(0, 0.62, 0.875); al.modulate = Color.WHITE; al.outline_size = 0; kok.add_child(al)
	var kanal_renk := [Color(0.9, 0.15, 0.15), Color(0.15, 0.4, 0.9), Color(0.95, 0.75, 0.1), Color(0.15, 0.7, 0.35), Color(0.9, 0.9, 0.92)]
	for i in 5:
		var x := -0.42 + i * 0.21
		var m := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.008; cm.bottom_radius = 0.008; cm.height = 0.34
		m.mesh = cm; m.material_override = _mat(Color(0.1, 0.1, 0.1)); m.position = Vector3(x * 0.6, 1.25, 0.45)
		m.rotation.x = deg_to_rad(-28); m.rotation.z = (x) * 0.5; kok.add_child(m)
		var bas := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.028; sm.height = 0.07; bas.mesh = sm
		bas.material_override = _mat(Color(0.08, 0.08, 0.08)); bas.position = m.position + Vector3(x * 0.07, 0.15, -0.08); kok.add_child(bas)
		_kutu(kok, m.position + Vector3(0, 0.03, 0.06), Vector3(0.07, 0.07, 0.07), kanal_renk[i])
	# su şişesi
	var su := MeshInstance3D.new(); var sc := CylinderMesh.new(); sc.top_radius = 0.03; sc.bottom_radius = 0.035; sc.height = 0.22; su.mesh = sc
	var sm2 := StandardMaterial3D.new(); sm2.albedo_color = Color(0.7, 0.85, 1.0, 0.5); sm2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	su.material_override = sm2; su.position = Vector3(0.6, 1.21, 0.5); kok.add_child(su)
	# teknik direktör (kullanıcı): takım elbiseli
	hoca = Futbolcu.new(); kok.add_child(hoca); hoca.kur()
	hoca.forma(Color(0.1, 0.12, 0.18), Color(0.1, 0.12, 0.18), Color(0.1, 0.12, 0.18), Color(0.06, 0.06, 0.07))
	hoca.bilgi = {"ad": str(Ayar.profil.get("ad", "Hoca")), "soyad": ""}; hoca.gorunum_uygula()
	hoca.position = Vector3(0, 0, 0.0); hoca.rotation.y = 0.0
	# muhabirler (önde, arkadan görünür) ve kameramanlar
	var renkler := [Color(0.22, 0.24, 0.3), Color(0.12, 0.2, 0.38), Color(0.32, 0.34, 0.3), Color(0.8, 0.82, 0.86), Color(0.1, 0.1, 0.11), Color(0.42, 0.12, 0.16)]
	var adlar := ["Kerem", "Selin", "Murat", "Deniz", "Elif", "Cenk"]
	for i in 6:
		var mh := Futbolcu.new(); kok.add_child(mh); mh.kur()
		var r: Color = renkler[i]
		mh.forma(r, r, Color(0.14, 0.15, 0.2), Color(0.08, 0.08, 0.08))
		mh.bilgi = {"ad": adlar[i], "soyad": "Muhabir"}; mh.gorunum_uygula()
		var sr := i / 3; var kol := i % 3
		mh.position = Vector3(-1.6 + kol * 1.6 + (0.5 if sr == 1 else 0.0), 0, 3.4 + sr * 1.3)
		mh.rotation.y = PI + randf_range(-0.15, 0.15)
		mh.poz("kollar_bagli" if i % 2 == 0 else "bekle")
		muhabirler.append(mh)
	for x in [-3.4, 3.4]:                                    # tripodlu kameralar
		_kutu(kok, Vector3(x, 0.75, 4.2), Vector3(0.06, 1.5, 0.06), Color(0.1, 0.1, 0.1))
		_kutu(kok, Vector3(x, 1.6, 4.2), Vector3(0.3, 0.28, 0.6), Color(0.12, 0.12, 0.13))
	for i in 3:                                              # flaşlar
		var o := OmniLight3D.new(); o.position = Vector3(-2.0 + i * 2.0, 2.0, 4.0); o.omni_range = 8.0; o.light_energy = 0.0
		o.light_color = Color(0.95, 0.97, 1.0); kok.add_child(o); flaslar.append(o)
	kamera = Camera3D.new(); kamera.fov = 38; kok.add_child(kamera); kamera.current = true
	_kamera_kur(0.0)

func _takim() -> Dictionary:
	var ad := str(Ayar.profil.get("takim", ""))
	var tk := Takimlar.bul(ad)
	if tk.is_empty() and ana: tk = {"ad": ana.takim_adi(1), "forma": ana.takim_rengi(1), "sort": Color.WHITE, "kisa": ana.kisa_ad(1)}
	if not tk.has("ad"): tk["ad"] = ad
	return tk

func _kutu(k: Node3D, p: Vector3, s: Vector3, r: Color):
	var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = s; m.mesh = b; m.material_override = _mat(r); m.position = p; k.add_child(m)

func _mat(r: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = r; m.roughness = 0.7; return m

func _kamera_kur(dt: float):
	if kamera == null: return
	_kam_t += dt
	var yer: Vector3; var bak: Vector3
	if _kam_hedef == 0:            # genel: muhabirlerin arkasından, hafif kayan
		yer = Vector3(sin(_kam_t * 0.15) * 1.2, 2.1, 7.8); bak = Vector3(0, 1.4, 0)
		kamera.fov = 36
	else:                          # yakın plan: kürsü
		yer = Vector3(0.9 + sin(_kam_t * 0.2) * 0.3, 1.75, 3.6); bak = Vector3(0, 1.55, 0)
		kamera.fov = 28
	kamera.position = kamera.position.lerp(yer, clampf(dt * 2.0, 0.0, 1.0)) if dt > 0.0 else yer
	kamera.look_at(bak)

func _process(dt: float):
	_kamera_kur(dt)
	for f in flaslar:
		f.light_energy = maxf(f.light_energy - dt * 40.0, 0.0)
		if randf() < dt * 0.6: f.light_energy = 6.0

# ───────── sorular ─────────
func _sorular() -> Array:
	var m = ana.mac if ana else null
	var b: int = ana.biz() if ana else 1
	var a := int(m.skor[b]) if m else 1; var y := int(m.skor[-b]) if m else 0
	var rakip: String = ana.takim_adi(-b) if ana else "Rakip"
	var sonuc := "g" if a > y else ("b" if a == y else "m")
	var golcu := ""
	var kirmizi := false
	if m:
		var say := {}
		for o in m.olaylar:
			if o[1] == "gol" and o[2] == b and o[3] != "": say[o[3]] = int(say.get(o[3], 0)) + 1
			if o[1] in ["kirmizi", "ikinci_sari"] and o[2] == b: kirmizi = true
		var en := 0
		for k in say: if say[k] > en: en = say[k]; golcu = k
	var liste := []
	var gazeteler := ["Spor Gazetesi", "Saha TV", "Futbol Ajansı", "Gol Radyo", "Tribün Dergisi", "Haber Spor"]
	gazeteler.shuffle()
	match sonuc:
		"g": liste.append(["%s karşısında %d-%d kazandınız. Galibiyetin anahtarı neydi?" % [rakip, a, y],
				[["Takım olarak oynadık, herkes görevini yaptı.", 2, 1], ["Planımız işledi, daha iyisini de yapacağız.", 3, 2], ["Rakip bizi durduramazdı, fark ortada.", 1, 3]]])
		"b": liste.append(["%s ile %d-%d berabere kaldınız. Bir puan sizi tatmin ediyor mu?" % [rakip, a, y],
				[["Zor bir maçtı, bu puana saygı duyuyoruz.", 1, 0], ["Kazanmak için geldik, bir dahaki sefere üç puan.", 2, 1], ["Hakem kararları maçın önüne geçti.", -1, 1]]])
		_: liste.append(["%s karşısında %d-%d kaybettiniz. Ne yanlış gitti?" % [rakip, a, y],
				[["Hatalar bizdeydi, sorumluluk bende.", 2, 1], ["Kötü bir gündü, hemen toparlanacağız.", 1, 0], ["Oyuncularım bugün yeterince mücadele etmedi.", -3, -1]]])
	if golcu != "":
		liste.append(["Bugün %s öne çıktı. Onun için neler söylersiniz?" % golcu,
			[["Çok çalışıyor, bu golleri hak ediyor.", 2, 1], ["İyi ama daha fazlasını bekliyorum.", 0, 0], ["Takımın başarısı bireylerden önemli.", 1, 0]]])
	if kirmizi:
		liste.append(["Takımınız bugün kırmızı kart gördü. Disiplin konusunda ne düşünüyorsunuz?",
			[["Kendi içimizde konuşacağız, ders çıkaracağız.", 1, 0], ["Hakemin kararı çok sertti.", 0, 1], ["Kabul edilemez, gereken ceza verilecek.", -2, 0]]])
	liste.append(["Taraftarlarınıza ne mesaj vermek istersiniz?",
		[["Desteğiniz için teşekkürler, sizin için oynuyoruz.", 1, 3], ["Sabırlı olsunlar, en iyisi gelecek.", 1, 1], ["Tribünden daha fazla ses bekliyorum.", 0, -2]]])
	liste.append(["Önümüzdeki maç için hedefiniz ne?",
		[["Maç maç bakıyoruz, hazırlanacağız.", 1, 0], ["Sahadan galibiyetle ayrılmak.", 2, 1], ["Rakip kim olursa olsun ezeceğiz.", 2, -1]]])
	# 3 soru: ilk soru sonuç sorusu, diğer ikisi karışık
	var kalan := liste.slice(1); kalan.shuffle()
	var s := [liste[0]] + kalan.slice(0, 2)
	for i in s.size(): s[i] = [gazeteler[i]] + s[i]
	return s

# ───────── arayüz ─────────
func _arayuz():
	var alt := PanelContainer.new(); add_child(alt)
	alt.add_theme_stylebox_override("panel", Tema.kutu_stil(Color(0.03, 0.05, 0.09, 0.9), 16, Color(1, 1, 1, 0.1)))
	alt.anchor_left = 0; alt.anchor_right = 1; alt.anchor_top = 1; alt.anchor_bottom = 1
	alt.offset_left = 60; alt.offset_right = -60; alt.offset_bottom = -16; alt.offset_top = -214
	_alt = VBoxContainer.new(); _alt.add_theme_constant_override("separation", 8); alt.add_child(_alt)
	var ust := HBoxContainer.new(); ust.add_theme_constant_override("separation", 10); _alt.add_child(ust)
	var rz := PanelContainer.new(); rz.add_theme_stylebox_override("panel", Tema.kutu_stil(Tema.KIRMIZI, 6))
	rz.add_child(Tema.etiket(" CANLI · BASIN TOPLANTISI ", 16, Color.WHITE, false, "Bold")); ust.add_child(rz)
	_soran = Tema.etiket("", 18, Tema.SOLUK, false, "Bold"); ust.add_child(_soran)
	_soru_yazi = Tema.etiket("", 25, Tema.YAZI, true, "Bold"); _alt.add_child(_soru_yazi)
	_cevaplar = HBoxContainer.new(); _cevaplar.add_theme_constant_override("separation", 10); _alt.add_child(_cevaplar)
	_altyazi = Tema.etiket("", 24, Tema.VURGU, true, "SemiBold"); _alt.add_child(_altyazi)
	var gec := Tema.dugme("Toplantıdan çık ›", func(): _bitir(), false, 18)
	gec.anchor_left = 1; gec.anchor_right = 1; gec.offset_left = -230; gec.offset_right = -20 - Tema.guvenli_kenar().z; gec.offset_top = 16; gec.offset_bottom = 66
	add_child(gec)

func _sonraki():
	if sira >= sorular.size(): _ozet(); return
	var s: Array = sorular[sira]
	_kam_hedef = 0
	_soran.text = s[0] + " soruyor"
	_soru_yazi.text = "“" + s[1] + "”"
	_altyazi.text = ""
	for c in _cevaplar.get_children(): c.queue_free()
	var etiketler := ["Sakin", "Kendinden emin", "Sert"]
	var muh: Futbolcu = muhabirler[sira % muhabirler.size()]
	muh.eylem("konus", 1.0)
	for i in 3:
		var c: Array = s[2][i]
		var b := Tema.dugme("%s\n%s" % [etiketler[i], c[0]], func(): _cevapla(c), i == 1, 18)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.custom_minimum_size = Vector2(0, 74)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_cevaplar.add_child(b)

var _verilen: Array = []          # haberler için: [gazete, soru, cevap, ton, moral, taraftar]
func _cevapla(c: Array):
	for b in _cevaplar.get_children(): b.queue_free()
	var s_: Array = sorular[sira]
	_verilen.append([s_[0], s_[1], c[0], (s_[2] as Array).find(c), int(c[1]), int(c[2])])
	moral_degisim += int(c[1]); taraftar_degisim += int(c[2])
	_kam_hedef = 1
	_altyazi.text = ""
	hoca.poz("konus")
	for f in flaslar: if randf() < 0.7: f.light_energy = 6.0
	var metin: String = c[0]
	for i in metin.length() + 1:                             # alt yazı konuşma hızında yazılır
		if not is_inside_tree(): return
		_altyazi.text = "— " + metin.substr(0, i)
		await get_tree().create_timer(0.035, true).timeout
	if not is_inside_tree(): return
	await get_tree().create_timer(1.4, true).timeout
	if not is_inside_tree(): return
	hoca.poz_bitir()
	if int(c[1]) >= 2: hoca.eylem("evet", 1.0)
	for m in muhabirler: if randf() < 0.5: m.eylem("evet", randf_range(0.8, 1.2))
	sira += 1
	await get_tree().create_timer(0.6, true).timeout
	if is_inside_tree(): _sonraki()

func _ozet():
	_kam_hedef = 0
	for c in _cevaplar.get_children(): c.queue_free()
	var mo := Tesis_moral(moral_degisim)
	_soran.text = "Toplantı bitti"
	_soru_yazi.text = "Takım morali %s (%+d) · Taraftar desteği %+d" % [mo, moral_degisim, taraftar_degisim]
	_altyazi.text = "Moral, sonraki maçta oyuncularının hız, şut ve pas değerlerini etkiler."
	var b := Tema.dugme("Tamam", func(): _bitir(), true, 22); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cevaplar.add_child(b)

func Tesis_moral(d: int) -> String:
	var m := clampi(int(Ayar.profil.get("moral", 50)) + d * 4, 0, 100)
	Ayar.profil["moral"] = m
	Ayar.profil["taraftar_destek"] = clampi(int(Ayar.profil.get("taraftar_destek", 50)) + taraftar_degisim * 3, 0, 100)
	Ayar.kaydet()
	return "%d/100" % m

var _bitti := false
func _bitir():
	if _bitti: return
	_bitti = true
	if sira < sorular.size() and sira > 0: Tesis_moral(moral_degisim)
	Haberler.basin(_verilen, str(Ayar.profil.get("ad", "")))
	bitti.emit()
	queue_free()
