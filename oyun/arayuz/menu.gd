# Ana menü (istem §6): alt sekmeler Lig · Arkadaş maçı · Takım · Antrenman · Ayarlar; Lig sekmesinde açılır.
# Arkada canlı 3D stadyum (hafif dönen kamera). Üst çubukta kullanıcı adı, SL bakiyesi, bildirim zili.
extends Node3D

const Isik = preload("res://dunya/isik.gd")
const Saha = preload("res://dunya/saha.gd")
const Stadyum = preload("res://dunya/stadyum.gd")

var kamera: Camera3D
var isik
var ui: Control
var icerik: VBoxContainer
var sekme_dugmeleri := {}
var secili := "lig"
var _t := 0.0
var _katman: Control

const SEKMELER := [["lig", "Lig"], ["arkadas", "Arkadaş maçı"], ["takim", "Takım"], ["antrenman", "Antrenman"], ["ayarlar", "Ayarlar"]]

func _ready():
	isik = Isik.new(); add_child(isik); isik.kur("aksam")
	var saha = Saha.new(); add_child(saha); saha.kur(); isik.zemin_mat = saha.zemin_mat
	var st = Stadyum.new(); add_child(st); st.kur(Color(0.95, 0.45, 0.08), Color(0.1, 0.25, 0.8))
	kamera = Camera3D.new(); kamera.fov = 50; add_child(kamera); kamera.current = true
	_ui_kur()
	sec(Ayar.mac.get("donus_sekmesi", "lig"))
	Ses.muzik(true)

func _process(dt: float):
	_t += dt
	var a := _t * 0.04
	kamera.position = Vector3(cos(a) * 48.0, 16.0, sin(a) * 34.0)
	kamera.look_at(Vector3(0, 0, 0))
	isik.odakla(kamera, Vector3.ZERO)

func _ui_kur():
	var cl := CanvasLayer.new(); add_child(cl)
	ui = Control.new(); cl.add_child(ui); ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var kok := VBoxContainer.new(); ui.add_child(kok); kok.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	kok.add_theme_constant_override("separation", 0)
	# üst çubuk
	var ust := PanelContainer.new(); ust.add_theme_stylebox_override("panel", Tema.kutu_stil(Color(0.03, 0.05, 0.08, 0.92), 0))
	kok.add_child(ust)
	var uh := HBoxContainer.new(); uh.add_theme_constant_override("separation", 20); ust.add_child(uh)
	var bas := Tema.etiket("SAHA FUTBOL", 34, Tema.VURGU); uh.add_child(bas)
	var bos := Control.new(); bos.size_flags_horizontal = Control.SIZE_EXPAND_FILL; uh.add_child(bos)
	uh.add_child(Tema.etiket(Ayar.profil.ad if Ayar.profil.ad != "" else "Misafir", 26))
	uh.add_child(Tema.etiket("%d SL" % maxi(0, int(Ayar.profil.sl)), 26, Tema.VURGU))
	var zil := Tema.dugme("🔔", _bildirimler); zil.custom_minimum_size = Vector2(64, 52); uh.add_child(zil)
	# içerik (kaydırılabilir, yarı saydam panel; 3D stadyum arkada görünür)
	var orta := MarginContainer.new(); orta.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for k in ["left", "right"]: orta.add_theme_constant_override("margin_" + k, 60)
	orta.add_theme_constant_override("margin_top", 18); orta.add_theme_constant_override("margin_bottom", 18)
	kok.add_child(orta)
	var p := Tema.panel(); orta.add_child(p)
	var kay := ScrollContainer.new(); kay.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; p.add_child(kay)
	icerik = VBoxContainer.new(); icerik.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	icerik.add_theme_constant_override("separation", 12); kay.add_child(icerik)
	# alt sekmeler
	var alt := PanelContainer.new(); alt.add_theme_stylebox_override("panel", Tema.kutu_stil(Color(0.03, 0.05, 0.08, 0.95), 0))
	kok.add_child(alt)
	var ah := HBoxContainer.new(); ah.add_theme_constant_override("separation", 8); alt.add_child(ah)
	for s in SEKMELER:
		var b := Tema.dugme(s[1], func(): sec(s[0]), false, 24)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.custom_minimum_size = Vector2(0, 72)
		ah.add_child(b); sekme_dugmeleri[s[0]] = b

func sec(ad: String):
	secili = ad
	Ortak.ekran("menü: " + ad)
	for k in sekme_dugmeleri:
		var b: Button = sekme_dugmeleri[k]
		var st := Tema.kutu_stil(Tema.VURGU if k == ad else Tema.KUTU, 12)
		for d in ["normal", "hover", "focus"]: b.add_theme_stylebox_override(d, st)
		b.add_theme_color_override("font_color", Color(0.05, 0.05, 0.06) if k == ad else Tema.YAZI)
	for c in icerik.get_children(): c.queue_free()
	match ad:
		"lig": _lig()
		"arkadas": _arkadas()
		"takim": _takim()
		"antrenman": _antrenman()
		"ayarlar": _ayarlar()

func _baslik(s: String): icerik.add_child(Tema.etiket(s, 34, Tema.VURGU))
func _not(s: String): icerik.add_child(Tema.etiket(s, 22, Tema.SOLUK, true))

func mac_baslat(tur: String, ek := {}):
	Ayar.mac = {"tur": tur, "hava": Ayar.hava, "saat": Ayar.saat, "rakip": ek.get("rakip", "DEP"), "donus_sekmesi": secili}
	for k in ek: Ayar.mac[k] = ek[k]
	Ses.muzik(false)
	get_tree().change_scene_to_file("res://ana.tscn")

# ───────── LİG ─────────
func _lig():
	_baslik("Lig")
	var takim: String = Ayar.profil.takim
	var tablo := Lig.tablo()
	var g := GridContainer.new(); g.columns = 6; g.add_theme_constant_override("h_separation", 26)
	for h in ["#", "Takım", "O", "AG", "Av", "P"]: g.add_child(Tema.etiket(h, 22, Tema.SOLUK))
	for i in tablo.size():
		var r: Array = tablo[i]
		var renk := Tema.VURGU if r[0] == takim else Tema.YAZI
		g.add_child(Tema.etiket(str(i + 1), 24, renk))
		for x in r: g.add_child(Tema.etiket(str(x), 24, renk))
	icerik.add_child(g)
	if takim == "":
		_not("Lig maçı oynamak için önce takımını seç.")
		for t in tablo:
			icerik.add_child(Tema.dugme(t[0], func(): Ayar.profil.takim = t[0]; Ayar.kaydet(); sec("lig")))
		return
	var m := Lig.siradaki(takim)
	if m.is_empty():
		_not("%s · Fikstürde oynanacak maçın kalmadı (yeni fikstürü yönetim yayınlar). Serbest lig maçı oynayabilirsin; sonuç tabloya işlenmez." % takim)
		icerik.add_child(Tema.dugme("▶  Hazırlık maçı", func(): mac_baslat("serbest"), true))
	else:
		var rakip: String = m.dep if m.ev == takim else m.ev
		_not("Sıradaki maç · %d. hafta · %s – %s (%s)" % [int(m.get("hafta", 1)), m.ev, m.dep, "iç saha" if m.ev == takim else "deplasman"])
		icerik.add_child(Tema.dugme("▶  %s maçını oyna" % rakip, func():
			mac_baslat("lig", {"rakip_adi": rakip, "fikstur_id": str(m.id), "ev_sahibi": m.ev == takim}), true))
	_not("Çevrimdışıyken maç sonucu cihazda bekler, bağlantı gelince gönderilir.")

# ───────── ARKADAŞ MAÇI ─────────
func _arkadas():
	_baslik("Arkadaş maçı")
	_not("Arkadaşına davet gönder; kabul edince iki cihaz aynı maçı oynar. Bekleme süresinde rakibin yapay zekâyla devam eder.")
	var kod := LineEdit.new(); kod.placeholder_text = "Arkadaşının adı"; kod.add_theme_font_size_override("font_size", 26)
	kod.custom_minimum_size = Vector2(0, 56); icerik.add_child(kod)
	icerik.add_child(Tema.dugme("Davet gönder", func():
		if kod.text.strip_edges() == "": return
		var ok: bool = await Sunucu.yaz("davetler/%s/%s" % [kod.text.strip_edges(), Ayar.profil.ad], {"zaman": Time.get_unix_time_from_system()})
		_mesaj("Davet", "Davet gönderildi." if ok else "Çevrimdışısın; davet bağlantı gelince gönderilebilir.")))
	icerik.add_child(Tema.dugme("▶  Hızlı maç (yapay zekâya karşı)", func(): mac_baslat("serbest"), true))
	icerik.add_child(Tema.dugme("▶  Aynı cihazda iki kişi (sıra ile)", func(): mac_baslat("serbest", {"iki_kisi": true})))

# ───────── TAKIM ─────────
func _takim():
	_baslik("Takım")
	var kadro := Kadro.kullanici()
	var g := GridContainer.new(); g.columns = 7; g.add_theme_constant_override("h_separation", 24)
	for h in ["No", "Oyuncu", "Mevki", "Güç", "Hız", "Şut", "Pas"]: g.add_child(Tema.etiket(h, 20, Tema.SOLUK))
	for i in kadro.size():
		var o: Dictionary = kadro[i]
		var renk := Tema.YAZI if i < 11 else Tema.SOLUK
		g.add_child(Tema.etiket(str(o.no), 22, renk))
		g.add_child(Tema.etiket("%s %s%s" % [o.ad, o.soyad, "  (K)" if o.get("kaptan", false) else ""], 22, renk))
		g.add_child(Tema.etiket(o.mevki, 22, Tema.SOLUK))
		g.add_child(Tema.etiket(str(o.guc), 22, Tema.VURGU))
		for k in ["hiz", "sut", "pas"]: g.add_child(Tema.etiket(str(o[k]), 22, renk))
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10)
	for d in [["Transfer piyasası", _transfer], ["Forma düzenle", _forma_duzenle], ["Duran top uzmanları", _uzmanlar], ["Sponsorlar", _sponsorlar]]:
		var b := Tema.dugme(d[0], d[1], false, 22); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(b)
	icerik.add_child(h)
	_not("Gri satırlar yedekler. Hız, şut ve pas değerleri maçta oyuncunun en yüksek hızını, şut ve pas isabetini belirler.")
	icerik.add_child(g)

func _temizle():
	for c in icerik.get_children(): c.queue_free()

func _transfer():
	_temizle()
	_baslik("Transfer piyasası")
	_not("Bakiyen: %d SL · Satın aldığın oyuncu, kadronda aynı mevkideki en zayıf oyuncunun yerine geçer; giden oyuncunun değerinin yarısı hesabına döner. Piyasa her gün yenilenir." % int(Ayar.profil.sl))
	var g := GridContainer.new(); g.columns = 7; g.add_theme_constant_override("h_separation", 22)
	for x in ["Oyuncu", "Mevki", "Güç", "Hız", "Şut", "Pas", ""]: g.add_child(Tema.etiket(x, 20, Tema.SOLUK))
	var alinan: Array = Ayar.profil.get("alinan", [])
	for o in Kadro.piyasa():
		var anahtar := "%s-%s-%s" % [Time.get_date_string_from_system(), o.ad, o.soyad]
		g.add_child(Tema.etiket("%s %s" % [o.ad, o.soyad], 22))
		g.add_child(Tema.etiket(o.mevki, 22, Tema.SOLUK))
		g.add_child(Tema.etiket(str(o.guc), 22, Tema.VURGU))
		for k in ["hiz", "sut", "pas"]: g.add_child(Tema.etiket(str(o[k]), 22))
		var fiyat := Kadro.fiyat(o)
		var b := Tema.dugme("Al · %d SL" % fiyat, func(): _satin_al(o, anahtar), false, 20)
		b.custom_minimum_size = Vector2(220, 48)
		b.disabled = alinan.has(anahtar) or int(Ayar.profil.sl) < fiyat
		if alinan.has(anahtar): b.text = "Alındı"
		g.add_child(b)
	icerik.add_child(g)
	icerik.add_child(Tema.dugme("← Takım", func(): sec("takim")))

func _satin_al(o: Dictionary, anahtar: String):
	var kadro := Kadro.kullanici()
	var en := -1
	for i in kadro.size():
		if kadro[i].mevki == o.mevki and (en < 0 or kadro[i].guc < kadro[en].guc): en = i
	if en < 0:
		for i in range(1, kadro.size()):
			if kadro[i].mevki != "K" and (en < 0 or kadro[i].guc < kadro[en].guc): en = i
	var giden: Dictionary = kadro[en]
	var yeni := o.duplicate(); yeni.no = giden.no; yeni.kaptan = giden.get("kaptan", false)
	kadro[en] = yeni
	Ayar.profil.sl = int(Ayar.profil.sl) - Kadro.fiyat(o) + Kadro.fiyat(giden) / 2
	var alinan: Array = Ayar.profil.get("alinan", []); alinan.append(anahtar); Ayar.profil["alinan"] = alinan
	Ayar.profil.kadro = kadro; Ayar.kaydet()
	Sunucu.yaz("transferler/%d" % Time.get_unix_time_from_system(), {"kullanici": Ayar.profil.kimlik, "alinan": yeni, "giden": giden})
	_mesaj("Transfer tamam", "%s %s takımına katıldı (yerine %s %s ayrıldı)." % [yeni.ad, yeni.soyad, giden.ad, giden.soyad])
	_transfer()

const RENKLER := ["c8141a", "f07f0f", "f5c518", "1f9e4a", "0e5c2f", "1a3fcc", "0b1f4d", "6fb4ff", "7a1fa0", "ffffff", "1a1a1e", "8a8f98"]

func _forma_duzenle():
	_temizle()
	_baslik("Forma düzenle")
	var f: Array = Ayar.profil.get("forma", ["c8141a", "ffffff", "ffffff", "c8141a", "ffffff"])
	var onizleme := HBoxContainer.new(); onizleme.add_theme_constant_override("separation", 10)
	var kutular := []
	for i in 5:
		var r := ColorRect.new(); r.custom_minimum_size = Vector2(90, 90); r.color = Color(f[i]); onizleme.add_child(r); kutular.append(r)
	_not("Önizleme: forma · ikinci renk · şort · tozluk · sırt yazısı")
	icerik.add_child(onizleme)
	for i in 5:
		var ad: String = ["Forma", "İkinci renk (kol, yaka)", "Şort", "Tozluk", "Numara ve isim"][i]
		icerik.add_child(Tema.etiket(ad, 22))
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8)
		for c in RENKLER:
			var b := Button.new(); b.custom_minimum_size = Vector2(56, 48)
			var st := Tema.kutu_stil(Color(c), 8, Tema.VURGU if f[i] == c else Color(0, 0, 0, 0))
			for d in ["normal", "hover", "pressed", "focus"]: b.add_theme_stylebox_override(d, st)
			b.pressed.connect(func(): f[i] = c; kutular[i].color = Color(c); Ayar.profil["forma"] = f; Ayar.kaydet(); _forma_duzenle())
			h.add_child(b)
		icerik.add_child(h)
	icerik.add_child(Tema.dugme("← Takım", func(): sec("takim")))

func _uzmanlar():
	_temizle()
	_baslik("Duran top uzmanları")
	_not("Seçilen oyuncu sahadaysa bu duran topları o kullanır; seçilmezse topa en yakın oyuncu gelir.")
	var kadro := Kadro.kullanici().slice(0, 11)
	var uz: Dictionary = Ayar.profil.get("uzman", {})
	var adlar := ["Otomatik"]; var nolar := [-1]
	for o in kadro: adlar.append("%d  %s %s  (şut %d)" % [o.no, o.ad, o.soyad, o.sut]); nolar.append(o.no)
	for tur in [["serbest", "Serbest vuruş"], ["korner", "Korner"], ["penalti", "Penaltı"]]:
		icerik.add_child(Tema.secenek(tur[1], adlar, nolar.find(uz.get(tur[0], -1)), func(i):
			uz[tur[0]] = nolar[i]; Ayar.profil["uzman"] = uz; Ayar.kaydet()))
	icerik.add_child(Tema.dugme("← Takım", func(): sec("takim")))

func _sponsorlar():
	_temizle()
	_baslik("Sponsorlar")
	var aktif: Dictionary = Ayar.profil.get("sponsor", {})
	if not aktif.is_empty():
		_not("Şu anki sponsorun: %s · maç başına %d SL · kalan %d maç · LED: %s" % [aktif.ad, aktif.ucret, aktif.kalan, aktif.led])
	var ad := str(Ortak.ayar("sponsor_ad", ""))
	if Ortak.ayar("sponsor_acik", false) != true or ad == "":
		_not("Şu an teklif yok. Teklifler Admin Paneli'nden gelir.")
	elif aktif.get("ad", "") != ad:
		var led := str(Ortak.ayar("sponsor_led", ad)).to_upper()
		var ucret := int(Ortak.ayar("sponsor_ucret", 100)); var sure := int(Ortak.ayar("sponsor_sure", 10))
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12)
		h.add_child(Tema.etiket("%s · %d SL/maç · %d maç\nLED: %s" % [ad, ucret, sure, led], 22, Tema.YAZI, true))
		var b := Tema.dugme("Kabul et", func():
			Ayar.profil["sponsor"] = {"ad": ad, "led": led, "ucret": ucret, "kalan": sure}
			Ayar.kaydet(); _sponsorlar(), true, 22)
		b.custom_minimum_size = Vector2(200, 52); h.add_child(b)
		icerik.add_child(h)
	icerik.add_child(Tema.dugme("← Takım", func(): sec("takim")))

# ───────── ANTRENMAN ─────────
func _antrenman():
	_baslik("Antrenman")
	_not("Boş stadyumda tek başına çalış. Her modda puan ve en iyi derece tutulur.")
	for m in [["Serbest antrenman", "serbest_antrenman"], ["Şut çalışması", "sut"], ["Serbest vuruş", "serbest_vurus"],
			["Penaltı", "penalti"], ["Pas çalışması", "pas"], ["Top sürme (koni)", "surme"]]:
		icerik.add_child(Tema.dugme(m[0], func(): mac_baslat("antrenman", {"mod": m[1]})))

# ───────── AYARLAR ─────────
func _ayarlar():
	_baslik("Görüntü")
	var kal := ["otomatik", "dusuk", "orta", "yuksek"]
	icerik.add_child(Tema.secenek("Grafik kalitesi", ["Otomatik", "Düşük performans", "Orta", "Yüksek"], kal.find(Ayar.kalite),
		func(i): Ayar.kalite = kal[i]; Ayar.kaydet()))
	icerik.add_child(Tema.kaydirici("Çözünürlük ölçeği", Ayar.cozunurluk, 0.6, 1.0, func(v): Ayar.cozunurluk = v; Ayar.kaydet()))
	icerik.add_child(Tema.anahtar("FPS göstergesi", Ayar.fps_goster, func(v): Ayar.fps_goster = v; Ayar.kaydet()))
	icerik.add_child(Tema.anahtar("Radar (mini saha)", Ayar.radar, func(v): Ayar.radar = v; Ayar.kaydet()))
	icerik.add_child(Tema.anahtar("Gol tekrarları", Ayar.tekrarlar, func(v): Ayar.tekrarlar = v; Ayar.kaydet()))
	_baslik("Oyun")
	var zr := ["kolay", "orta", "zor", "efsane"]
	icerik.add_child(Tema.secenek("Zorluk", ["Kolay", "Orta", "Zor", "Efsane"], zr.find(Ayar.zorluk), func(i): Ayar.zorluk = zr[i]; Ayar.kaydet()))
	icerik.add_child(Tema.anahtar("Dinamik zorluk", Ayar.dinamik_zorluk, func(v): Ayar.dinamik_zorluk = v; Ayar.kaydet()))
	var ky := ["otomatik", "yari", "manuel"]
	icerik.add_child(Tema.secenek("Kontrol yardımı", ["Otomatik", "Yarı otomatik", "Manuel"], ky.find(Ayar.kontrol_yardimi), func(i): Ayar.kontrol_yardimi = ky[i]; Ayar.kaydet()))
	var km := ["yayin", "genis", "yakin", "dikey"]
	icerik.add_child(Tema.secenek("Kamera", ["Yayın", "Geniş", "Yakın", "Dikey"], km.find(Ayar.kamera), func(i): Ayar.kamera = km[i]; Ayar.kaydet()))
	icerik.add_child(Tema.kaydirici("Kamera yüksekliği", Ayar.kamera_yukseklik, -1.0, 1.0, func(v): Ayar.kamera_yukseklik = v; Ayar.kaydet()))
	icerik.add_child(Tema.kaydirici("Kamera yakınlığı", Ayar.kamera_yakinlik, -1.0, 1.0, func(v): Ayar.kamera_yakinlik = v; Ayar.kaydet()))
	var hv := ["rastgele", "gunesli", "bulutlu", "yagmur", "kar"]
	icerik.add_child(Tema.secenek("Hava (hızlı maç)", ["Rastgele", "Güneşli", "Bulutlu", "Yağmur", "Kar"], hv.find(Ayar.hava), func(i): Ayar.hava = hv[i]; Ayar.kaydet()))
	var sa := ["gunduz", "aksam", "gece"]
	icerik.add_child(Tema.secenek("Saat", ["Gündüz", "Akşam", "Gece"], sa.find(Ayar.saat), func(i): Ayar.saat = sa[i]; Ayar.kaydet()))
	icerik.add_child(Tema.anahtar("Çubuğu sonuna itince koş", Ayar.kos_cubukla, func(v): Ayar.kos_cubukla = v; Ayar.kaydet()))
	icerik.add_child(Tema.anahtar("Kupa maçında berabere biterse penaltı", Ayar.beraberlikte_penalti, func(v): Ayar.beraberlikte_penalti = v; Ayar.kaydet()))
	_baslik("Ses")
	for s in [["tum", "Bütün sesler"], ["efekt", "Efektler ve tribün"], ["spiker", "Spiker"], ["yorumcu", "Yorumcu"], ["tus", "Tuş sesi"], ["muzik", "Menü müziği"]]:
		icerik.add_child(Tema.anahtar(s[1], Ayar.ses.get(s[0], true), func(v): Ayar.ses[s[0]] = v; Ayar.kaydet()))
	icerik.add_child(Tema.kaydirici("Müzik düzeyi", Ayar.muzik_duzey, 0.0, 1.0, func(v): Ayar.muzik_duzey = v; Ayar.kaydet()))
	icerik.add_child(Tema.kaydirici("Spiker konuşma sıklığı", Ayar.spiker_siklik, 0.0, 1.0, func(v): Ayar.spiker_siklik = v; Ayar.kaydet()))
	_baslik("Bildirimler")
	for s in [["lig", "Lig maçları"], ["transfer", "Transfer teklifleri"], ["arkadas", "Arkadaş davetleri"], ["sponsor", "Sponsorlar"], ["duyuru", "Duyurular"]]:
		icerik.add_child(Tema.anahtar(s[1], Ayar.bildirim.get(s[0], true), func(v): Ayar.bildirim[s[0]] = v; Ayar.kaydet()))
	icerik.add_child(Tema.anahtar("Sessiz saatler (23:00–08:00)", Ayar.sessiz_saat, func(v): Ayar.sessiz_saat = v; Ayar.kaydet()))
	_baslik("Topluluk")
	icerik.add_child(Tema.dugme("Sıralama", _siralama))
	icerik.add_child(Tema.dugme("Geri bildirim gönder", _geri_bildirim))
	_baslik("Hakkında")
	_not("Yüklü sürüm: %s · TEST · Cihaz: %s" % [Ayar.SURUM, OS.get_model_name()])

func _siralama():
	_temizle(); _baslik("Sıralama (lig puanı)")
	_not("Lig maçlarında galibiyet 3, beraberlik 1 puan. Yükleniyor…")
	var l: Array = await Ortak.skor_tablosu("tum", int(Ortak.ayar("siralamaSayi", 50)))
	icerik.get_child(icerik.get_child_count() - 1).queue_free()
	if l.is_empty(): _not("Henüz kimse yok. İlk sen ol!")
	for i in l.size():
		var x: Dictionary = l[i]
		icerik.add_child(Tema.etiket("%d.  %s%s  —  %d" % [i + 1, x.ad, " (sen)" if x.ben else "", x.puan], 24, Tema.VURGU if x.ben else Tema.YAZI))
	icerik.add_child(Tema.dugme("← Ayarlar", func(): sec("ayarlar")))

func _geri_bildirim():
	_temizle(); _baslik("Geri bildirim")
	var turler := ["oneri", "hata", "diger"]; var secili := [0]
	icerik.add_child(Tema.secenek("Konu", ["Öneri", "Hata bildirimi", "Diğer"], 0, func(i): secili[0] = i))
	var m := TextEdit.new(); m.custom_minimum_size = Vector2(0, 200); m.add_theme_font_size_override("font_size", 24)
	m.placeholder_text = "Düşüncelerinizi yazın…"; icerik.add_child(m)
	var not_ := Tema.etiket("", 22, Tema.SOLUK, true)
	icerik.add_child(Tema.dugme("Gönder", func():
		if m.text.strip_edges().length() < 3: not_.text = "Lütfen biraz daha ayrıntı yazın."; return
		not_.text = "Gönderiliyor, lütfen bekleyin…"
		var ok: bool = await Ortak.geri_bildirim(turler[secili[0]], m.text.strip_edges())
		not_.text = "Teşekkürler, mesajınız iletildi." if ok else "Gönderilemedi (internet ya da giriş gerekli).", true))
	icerik.add_child(not_)
	icerik.add_child(Tema.dugme("← Ayarlar", func(): sec("ayarlar")))

func _bildirimler():
	var l := Ortak.son_bildirimler()
	if l.is_empty(): _mesaj("Bildirimler", "Yeni bildirim yok."); return
	var metin := ""
	for d in l.slice(0, 5): metin += "• %s\n%s\n\n" % [d.get("baslik", ""), d.get("metin", "")]
	_mesaj("Bildirimler", metin.strip_edges())

func _mesaj(baslik: String, metin: String):
	if is_instance_valid(_katman): _katman.queue_free()
	_katman = ColorRect.new(); (_katman as ColorRect).color = Color(0, 0, 0, 0.7)
	ui.add_child(_katman); _katman.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := Tema.panel(); p.custom_minimum_size = Vector2(720, 0)
	_katman.add_child(p); p.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH; p.grow_vertical = Control.GROW_DIRECTION_BOTH
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 14); p.add_child(v)
	v.add_child(Tema.etiket(baslik, 32, Tema.VURGU)); v.add_child(Tema.etiket(metin, 24, Tema.YAZI, true))
	v.add_child(Tema.dugme("Tamam", func(): _katman.queue_free(), true))
