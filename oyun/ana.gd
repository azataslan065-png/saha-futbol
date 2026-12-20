# SAHA FUTBOL — ana sahne (test sürümü): saha, kaleler, ışık, 22 futbolcu, yönetilen oyuncu, yayın kamerası.
# Top, yapay zekâ, kurallar ve menüler sonraki adımlarda (bkz. ../DEVAM.md).
extends Node3D
const Saha = preload("res://dunya/saha.gd")
const Isik = preload("res://dunya/isik.gd")
const Dokunmatik = preload("res://arayuz/dokunmatik.gd")
const Stadyum = preload("res://dunya/stadyum.gd")
const Hava = preload("res://dunya/hava.gd")
const Duraklat = preload("res://arayuz/duraklat.gd")

var DIZILIS: Array = Dizilis.LISTE["4-4-2"]      # ev takımının dizilişi (taktik menüsünden değişir)
var DIZILIS_DEP: Array = Dizilis.LISTE["4-3-3"]
var dizilis_adi := "4-4-2"
var kamera_turu := "yayin"       # yayin · genis · yakin · arka
var menu
var ok: MeshInstance3D           # pas alacak oyuncunun üstünde ok

var saha
var isik
var kamera: Camera3D
var odak := Vector3.ZERO
var golge_odak := Vector3.ZERO   # en keskin gölge diliminin odağı (kameranın baktığı yer)
var oyuncular: Array = []
var top: Node3D
var kontrol: Futbolcu
var dokunmatik
var halka: MeshInstance3D
var test_modu := false          # araclar/ betikleri sahneyi kendisi kurar
var ag: AgMac = null            # çevrimiçi arkadaş maçı
var ag_ayna := false            # misafir: kamera sahanın karşı tarafından
func ag_rol() -> String: return str(Ayar.mac.get("ag_rol", ""))
# kullanıcının takımı: tek cihazda ve ev sahibinde EV (1), çevrimiçi misafirde DEP (-1)
func biz() -> int: return -1 if ag_rol() == "dep" else 1
var stadyum
var hava
var saat := "gunduz"            # gunduz · aksam · gece
var hava_turu := "gunesli"      # gunesli · bulutlu · yagmur · kar
var _tribun_patlama := 0.0

func _ready():
	var dz0 := str(Ayar.profil.get("dizilis", "4-4-2"))        # menüdeki Diziliş sayfasında seçilen
	if Dizilis.LISTE.has(dz0): dizilis_adi = dz0; DIZILIS = Dizilis.LISTE[dz0]
	var arg := OS.get_cmdline_user_args()
	test_modu = not arg.has("--oyna") and (arg.size() > 0 or get_tree().current_scene != self)
	# menüden gelen maç parametreleri
	if not test_modu:
		saat = Ayar.mac.get("saat", Ayar.saat) if Ayar.mac.get("saat", "") != "" else Ayar.saat
		var hv: String = Ayar.mac.get("hava", Ayar.hava)
		hava_turu = Hava.tur_coz(hv)
		kamera_turu = Ayar.kamera if Ayar.kamera != "dikey" else "yayin"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--saat="): saat = a.trim_prefix("--saat=")
		if a.begins_with("--hava="): hava_turu = a.trim_prefix("--hava=")
	isik = Isik.new(); isik.name = "Isik"; add_child(isik); isik.kur(saat)
	saha = Saha.new(); saha.name = "Saha"; add_child(saha); saha.kur()
	isik.zemin_mat = saha.zemin_mat
	stadyum = Stadyum.new(); stadyum.name = "Stadyum"; add_child(stadyum)
	var st_renk := [Color(0.82, 0.08, 0.1), Color(0.1, 0.25, 0.8)]
	if not test_modu and Ayar.mac.get("tur", "") in ["lig", "serbest", "kupa", "avrupa"]:
		# takım stadyumları (arkadaş maçı ve turnuva nötr stadyumda): maç ev sahibinin stadında; tribün koltukları ve taraftar çoğunluğu onun renginde
		var ev_tk := Takimlar.bul(ev_sahibi_adi()); var dep_tk := Takimlar.bul(takim_adi(-1) if ev_sahibi_adi() == takim_adi(1) else takim_adi(1))
		if not ev_tk.is_empty(): st_renk[0] = ev_tk.koltuk
		if not dep_tk.is_empty(): st_renk[1] = dep_tk.forma
	var st_sv := 5 if test_modu else Tesis.mac_seviyesi(ev_sahibi_adi() if Ayar.mac.get("tur", "") in ["lig", "serbest", "kupa", "avrupa"] else "")
	for a in OS.get_cmdline_user_args(): if a.begins_with("--stadyum="): st_sv = int(a.trim_prefix("--stadyum="))
	stadyum.doluluk = _doluluk_hesapla()
	stadyum.kur(st_renk[0], st_renk[1], st_sv)
	if not test_modu:                                  # taraftar atkı / bayraklarında ikinci renk
		var t_ev := Takimlar.bul(ev_sahibi_adi()); var t_dep := Takimlar.bul(takim_adi(-1) if ev_sahibi_adi() == takim_adi(1) else takim_adi(1))
		stadyum.taraftar_durum({"ev2": t_ev.get("sort", Color.WHITE), "dep2": t_dep.get("sort", Color.WHITE)})
	_koreo_hazirla(st_sv)
	if stadyum.cati_var: isik.cati_golgesi_hesapla(stadyum.cati_h, 39.5, 58.0)
	if saat == "gece":
		stadyum.gece(true)
		isik.projektor_kur(stadyum.kule_yerleri)
	kamera = Camera3D.new(); kamera.name = "Kamera"; kamera.fov = 34.0; kamera.near = 0.2; kamera.far = 500.0
	add_child(kamera); kamera.current = true
	kamera.position = Vector3(0, 17, 40); kamera.look_at(Vector3.ZERO)
	if test_modu: return
	_takimlar()
	var cl := CanvasLayer.new(); add_child(cl)
	dokunmatik = Dokunmatik.new(); cl.add_child(dokunmatik)
	if ag_rol() == "izle" or izleme(): dokunmatik.gizli_dugmeler = true          # izleyici: oyun düğmeleri yok
	if izleme(): _izleme_hizi_kur(cl)
	dokunmatik.duraklat_istendi.connect(func(): menu.ac(false))
	taktik_panel = TaktikPanel.new(); add_child(taktik_panel); taktik_panel.kur(self)
	dokunmatik.taktik_istendi.connect(func(): if ag == null or ag_rol() == "ev": taktik_panel.ac(not taktik_panel.kok.visible))
	if Ayar.mac.get("tur", "") != "antrenman" and stadyum_adi() != "": dokunmatik.bilgi(stadyum_adi(), 3.5, false)
	_durum_bekci()
	var cl2 := CanvasLayer.new(); cl2.layer = 5; cl2.process_mode = Node.PROCESS_MODE_ALWAYS; add_child(cl2)
	menu = Duraklat.new(); menu.ana = self; cl2.add_child(menu)
	menu.kapandi.connect(func():
		if toren.asama == "devre_bekle": toren.devre_menusu_kapandi()
		elif mac.durum == "devre_arasi" and not toren.calisiyor(): mac.durum_sure = 0.0)
	mac.olay.connect(func(tur, _v):
		if tur == "devre_arasi" and (not mac.yapay_ev or izleme()):
			if Toren.uygun(self): toren.devre_arasi()
			else: menu.ac(true)
		if tur == "mac_sonu" and Toren.uygun(self): toren.mac_sonu())
	if Ayar.mac.get("tur", "") == "antrenman":
		antrenman = Antrenman.new(); antrenman.name = "Antrenman"; add_child(antrenman)
		antrenman.kur(self, Ayar.mac.get("mod", "serbest_antrenman"))
	# sesler (§7.7): düdük, direk, ağ, tribün tepkisi
	mac.olay.connect(func(tur, _v):
		if tur in ["faul", "ofsayt", "sari", "kirmizi", "ikinci_sari"]: Ses.cal("duduk", 0.9)
		if tur == "devre_arasi": Ses.cal("duduk_devre", 0.9)
		if tur == "mac_sonu": Ses.cal("duduk_son", 0.9)
		if tur == "gol": Ses.cal("ag", 1.0); _tribun_patlama = 1.0; _gol_klibi(_v)
		if tur == "gol" and _benim_ev_mac and mac._gol_atan != biz():       # iç sahada gol yiyince huzursuz tribün
			if Memnuniyet.islik(): Ses.cal("yuhalama", 0.85, "efekt", 0.04)
			if _protesto: _protesto_t = 12.0
		if tur == "mac_sonu" and _benim_ev_mac and mac.skor[biz()] < mac.skor[-biz()] and Memnuniyet.islik(): Ses.cal("yuhalama", 1.0)
		if tur == "gol_tekrar": _gol_tekrari()
		var oo = _v.get("oyuncu")
		var soy: String = oo.bilgi.get("soyad", "") if oo and oo.bilgi else ""
		if tur == "kurtaris": _ozet_klibi("kurtaris", soy, int(_v.get("takim", 0)), 1.3)      # kaleci ve takımı
		if tur in ["kirmizi", "ikinci_sari"]: _ozet_klibi("kirmizi", soy, int(_v.get("takim", 0)), 0.4)
		if tur == "tartismali": _ozet_klibi("tartismali", soy, int(_v.get("takim", 0)), 1.0)
		if tur == "sevinc_sec": _sevinc_secenekleri()
		if tur == "var" and dokunmatik and not izleme(): dokunmatik.gizli_dugmeler = true
		if tur == "var_karar" and dokunmatik and not izleme():
			get_tree().create_timer(2.7, false).timeout.connect(func(): if dokunmatik and ag_rol() != "izle": dokunmatik.gizli_dugmeler = false)
		if tur == "var": _var_klip = tekrar.son_kareler(480); _var_rozet("VAR KONTROLÜ", mac.var_konu(), false); Ses.cal("duduk", 0.6)
		if tur == "var_tekrar": _var_tekrari(_v)
		if tur == "var_karar": _var_rozet("VAR KARARI", str(_v.get("yazi", "")), true); Ses.cal("duduk", 0.9)
		if tur == "mac_sonu" and (not mac.yapay_ev or izleme()): _mac_bitti())
	top.direge_carpti.connect(func(g):
		Ses.cal_konum("direk", clampf(g / 15.0, 0.3, 1.0), top.position); _tribun_patlama = maxf(_tribun_patlama, 0.6)
		if mac and mac.durum == "oyun" and g > 10.0 and mac._son_dokunan:      # şut direkten döndü → özete
			_ozet_klibi("direk", mac._son_dokunan.bilgi.get("soyad", "") if mac._son_dokunan.bilgi else "", mac._takim(mac._son_dokunan), 1.2))
	top.yere_vurdu.connect(func(g): if g > 3.0: Ses.cal_konum("sekme", clampf(g / 14.0, 0.15, 0.6), top.position))
	# spiker, yorumcu, stat anonsu, taraftar: Ses Kaydı sayfasındaki kayıtlarla (mac/anlatici.gd, cekirdek/anlatim.gd)
	anlatici = Anlatici.new(); anlatici.name = "Anlatici"; add_child(anlatici); anlatici.kur(self)
	# yarım kalan maça devam (istem §7.5)
	if Ayar.mac.get("devam", false) and YarimMac.var_mi(): YarimMac.uygula(self, YarimMac.oku())
	elif Toren.uygun(self): toren.mac_oncesi()
	Ayar.mac.erase("devam")

var mac: Mac
var hakemler: Hakemler
var toren: Toren
var tekrar: Tekrar
var anlatici: Anlatici
var antrenman: Antrenman

func antrenman_sonu(ad: String, sonuc: String, en_iyi: String, rekor: bool):
	var cl := CanvasLayer.new(); cl.layer = 6; add_child(cl)
	var k := ColorRect.new(); k.color = Color(0, 0, 0, 0.75); cl.add_child(k); k.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := Tema.panel(); p.custom_minimum_size = Vector2(700, 0); k.add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH; p.grow_vertical = Control.GROW_DIRECTION_BOTH
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 14); p.add_child(v)
	for e in [Tema.etiket(ad + " BİTTİ", 36, Tema.VURGU), Tema.etiket("Sonuç: " + sonuc, 30), Tema.etiket(("YENİ REKOR!  " if rekor else "") + "En iyi: " + en_iyi, 26, Tema.YESIL if rekor else Tema.SOLUK)]:
		e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(e)
	v.add_child(Tema.dugme("Tekrar dene", func(): get_tree().reload_current_scene(), true))
	v.add_child(Tema.dugme("Ana menü", ust_menu))
var _mac_sonu: MacSonu

# Duran top uzmanı (Takım → Duran top uzmanları)
# Duran top uzmanı (istem §6.3): penaltı; serbest vuruş ve korner için sağ/sol ayrı (hücum yönüne bakan oyuncunun sağı).
# Birinci uzman sahada değilse yedek uzman; ikisi de yoksa sahadaki en yüksek şut (korner için pas) değerli oyuncu.
func duran_top_uzmani(t: int, tur: String, nokta: Vector3):
	if t != 1 or mac.yapay_ev or not (tur in ["serbest", "korner", "penalti"]): return null
	var uz: Dictionary = Ayar.profil.get("uzman", {})
	var anahtar := tur
	if tur != "penalti": anahtar = tur + ("_sag" if signf(nokta.z) == float(mac.hy(1)) else "_sol")
	var sahada := mac._aktif(1).filter(func(o): return not mac._kaleci(o))
	for k in [anahtar, anahtar + "_2", tur]:                  # eski tek seçim (tur) de geçerli
		var no: int = int(uz.get(k, -1))
		if no < 0: continue
		for o in sahada: if int(o.bilgi.get("no", -2)) == no: return o
	var en = null; var ed := -1
	for o in sahada:
		var d: int = int(o.bilgi.get("pas" if tur == "korner" else "sut", 0))
		if d > ed: ed = d; en = o
	return en

var _renkler := {1: Color(0.82, 0.08, 0.1), -1: Color(0.1, 0.25, 0.8)}
func takim_rengi(t: int) -> Color: return _renkler.get(t, Color.WHITE)

func kisa_ad(t: int) -> String:
	var tk := Takimlar.bul(takim_adi(t))
	return tk.kisa if not tk.is_empty() else takim_adi(t).substr(0, 3).to_upper().replace("i", "İ")

# çevrimiçi durum: maçtayken arkadaş listesinde "maçta" görünür (30 sn'de bir)
func _durum_bekci() -> void:
	var d := "antrenmanda" if Ayar.mac.get("tur", "") == "antrenman" else "maçta"
	while is_inside_tree():
		if Sunucu.kimlik_belirteci != "" and str(Ayar.profil.get("ad", "")) != "":
			Sunucu.yaz("cevrimici/" + Ortak.profil_of(Ayar.profil.ad), {"ad": Ayar.profil.ad, "d": d, "t": {".sv": "timestamp"}})
		await get_tree().create_timer(30.0, true, false, true).timeout

func ev_sahibi_adi() -> String: return takim_adi(1) if Ayar.mac.get("ev_sahibi", true) else takim_adi(-1)
func stadyum_adi() -> String:
	if not (Ayar.mac.get("tur", "") in ["lig", "serbest", "kupa", "avrupa"]): return "Nötr saha"
	var tk := Takimlar.bul(ev_sahibi_adi())
	return tk.stadyum if not tk.is_empty() else ""

func izleme() -> bool: return bool(Ayar.mac.get("izle", false))

func takim_adi(t: int) -> String:
	if ag_rol() != "": return str(Ayar.mac.get("ev_ad" if t == 1 else "dep_ad", "EV" if t == 1 else "DEP"))
	if t == 1 and Ayar.mac.has("ev_adi"): return str(Ayar.mac.ev_adi)
	if t == 1: return Ayar.profil.takim if Ayar.profil.get("takim", "") != "" else "EV"
	return Ayar.mac.get("rakip_adi", "Fehimspor FK" if Ayar.profil.get("takim", "") != "Fehimspor FK" else "Naimspor FK")

# ── VAR (Z12): yayın grafiği (üst orta), VAR tekrarı (ofsayt çizgili / saha kenarı monitörü) ──
var _var_klip: Array = []
var _var_kutu: CanvasLayer
func _var_rozet(baslik: String, konu: String, karar: bool):
	if mac.yapay_ev and not izleme(): return
	if _var_kutu: _var_kutu.queue_free()
	var cl := CanvasLayer.new(); cl.layer = 5; add_child(cl)
	var k := PanelContainer.new(); _var_kutu = cl
	k.add_theme_stylebox_override("panel", Tema.kutu_stil(Color(0.03, 0.05, 0.1, 0.92), 10, Color(1, 1, 1, 0.15)))
	cl.add_child(k)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); k.add_child(h)
	var v_ := PanelContainer.new(); v_.add_theme_stylebox_override("panel", Tema.kutu_stil(Color(0.2, 0.5, 1.0) if not karar else Tema.VURGU, 8))
	var vl := Tema.etiket(" VAR ", 34, Color(1, 1, 1) if not karar else Color(0.05, 0.05, 0.08), false, "Bold"); v_.add_child(vl); h.add_child(v_)
	var c := VBoxContainer.new(); c.add_theme_constant_override("separation", 0); h.add_child(c)
	c.add_child(Tema.etiket(baslik, 18, Tema.SOLUK, false, "Bold"))
	c.add_child(Tema.etiket(konu, 30, Tema.YAZI, false, "Bold"))
	var bos := Control.new(); bos.custom_minimum_size = Vector2(8, 0); h.add_child(bos)
	k.reset_size()
	await get_tree().process_frame
	if not is_instance_valid(k): return
	k.position = Vector2((get_viewport().get_visible_rect().size.x - k.size.x) * 0.5, 18 + Tema.guvenli_kenar().y)
	k.modulate.a = 0.0
	create_tween().tween_property(k, "modulate:a", 1.0, 0.25)
	if karar:
		await get_tree().create_timer(3.2, false).timeout
		if is_instance_valid(cl) and _var_kutu == cl:
			var tw := create_tween(); tw.tween_property(k, "modulate:a", 0.0, 0.3); await tw.finished
			if is_instance_valid(cl): cl.queue_free()

func _var_tekrari(v: Dictionary):
	var cizgi: float = float(v.get("cizgi", 999.0))
	if (mac.yapay_ev and not izleme()) or _var_klip.size() < 20:
		mac.var_tekrar_bitti(); return
	var simdi := tekrar.anlik()
	mac.bekle = true
	var c: MeshInstance3D = null
	if cizgi < 900.0:                       # ofsayt çizgisi: sondan ikinci savunmacının hizası
		c = MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.12, 0.02, Ayar.SAHA_Z * 2.0); c.mesh = bm
		var m := StandardMaterial3D.new(); m.albedo_color = Color(1.0, 0.2, 0.25); m.emission_enabled = true; m.emission = Color(1, 0.15, 0.2); m.emission_energy_multiplier = 1.5
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		c.material_override = m; c.position = Vector3(cizgi, 0.03, 0); add_child(c)
	var vk := _var_klip
	if bool(v.get("monitor", false)): vk = vk.slice(maxi(0, vk.size() - 420))
	if _var_kutu: _var_kutu.visible = false
	await tekrar.oynat(vk, [["yayin", 0.6]], "VAR", "VAR · " + ("SAHA KENARI İNCELEMESİ" if bool(v.get("monitor", false)) else "OFSAYT KONTROLÜ"), simdi)
	if c: c.queue_free()
	if _var_kutu and is_instance_valid(_var_kutu): _var_kutu.visible = true
	mac.bekle = false
	mac.var_tekrar_bitti()

# gol: 1,4 sn sonra klip saklanır (gol öncesi hamle kayıtta); tekrar sevinçten sonra oynar (mac "gol_tekrar" olayı)
func _gol_klibi(veri: Dictionary):
	await get_tree().create_timer(1.4, false).timeout
	var o = veri.get("oyuncu")
	var yazi: String = (o.bilgi.get("soyad", "") if o else "") + (" (k.k.)" if veri.get("kendi_kalesine", false) else "")
	tekrar.gol_klibi_sakla(yazi, veri.get("dakika", 0), mac._gol_atan, [mac.skor[1], mac.skor[-1]])

# Maç özeti için öteki önemli anlar (2026-12-20): kısa gecikmeyle (pozisyonun sonu da girsin) tekrar tamponundan saklanır
func _ozet_klibi(tur: String, yazi: String, takim: int, gecikme: float):
	if test_modu or not tekrar: return
	await get_tree().create_timer(gecikme, false).timeout
	if mac and is_instance_valid(tekrar): tekrar.ozet_sakla(tur, yazi, mac.dakika(), takim, [mac.skor[1], mac.skor[-1]])

func _gol_tekrari():
	_sevinc_kapat()
	if not Ayar.tekrarlar or (mac.yapay_ev and not izleme()) or ag or tekrar.klipler.is_empty(): return   # çevrimiçi maçta oyun durmaz
	mac.bekle = true
	await tekrar.oynat(tekrar.klipler[-1].kareler, [["yayin", 1.0], ["kale", 0.5]])
	mac.bekle = false

# Gol sevinci seçimi (kullanıcının golü): ekranın en sağında, dikeyde ortalı, eşit boyutlu 3 düğme; seçilmezse sevinç yok
var _sevinc_kutu: VBoxContainer
const SEVINCLER := [["Yumruk", "sevinc_1"], ["Taraftarı coştur", "sevinc_2"], ["Zıpla", "zipla"]]
func _sevinc_secenekleri():
	_sevinc_kapat()
	var cl := CanvasLayer.new(); cl.layer = 6; add_child(cl)
	if dokunmatik: dokunmatik.gizli_dugmeler = true           # sağdaki oyun düğmeleri seçeneklerle çakışmasın
	_sevinc_kutu = VBoxContainer.new(); _sevinc_kutu.add_theme_constant_override("separation", 14); cl.add_child(_sevinc_kutu)
	for s in SEVINCLER:
		var b := Tema.dugme(s[0], func(): mac.sevinc_yap(s[1]); Ses.tus(); _sevinc_kapat(), false, 22)
		b.custom_minimum_size = Vector2(230, 66)
		_sevinc_kutu.add_child(b)
	await get_tree().process_frame
	var g: Vector2 = get_viewport().get_visible_rect().size
	var k: Vector4 = Tema.guvenli_kenar()
	_sevinc_kutu.position = Vector2(g.x - 230 - 26 - k.z, (g.y - _sevinc_kutu.size.y) * 0.5)
	await get_tree().create_timer(4.5, false).timeout
	_sevinc_kapat()

func _sevinc_kapat():
	if _sevinc_kutu and is_instance_valid(_sevinc_kutu):
		_sevinc_kutu.get_parent().queue_free()
		if dokunmatik and ag_rol() != "izle" and not izleme(): dokunmatik.gizli_dugmeler = false
	_sevinc_kutu = null

func ag_bitti():
	if ag and ag.rol == "izle":                # izleyici: ödül/kadro işlemi yok, sonuç yazısı ve menüye dönüş
		dokunmatik.bilgi("MAÇ SONU  %s %d - %d %s" % [kisa_ad(1), mac.skor[1], mac.skor[-1], kisa_ad(-1)], 6.0, false)
		await get_tree().create_timer(6.0).timeout
		ust_menu(); return
	_mac_bitti()

func _mac_bitti():
	YarimMac.sil()
	if toren and toren.asama == "son" and toren.final_toreni:       # kupa finali: ödül töreni bitene (ya da ATLA) kadar
		var n := 0.0
		while toren._son_asama != "bitti" and n < 70.0:
			await get_tree().process_frame; n += get_process_delta_time()
	else:
		await get_tree().create_timer(9.5 if toren and toren.asama == "son" else 2.5).timeout
	var cl := CanvasLayer.new(); cl.layer = 6; add_child(cl)
	_mac_sonu = MacSonu.new(); cl.add_child(_mac_sonu); _mac_sonu.goster(self)
var pas_hedefi: Futbolcu = null   # pas alacak oyuncu (ok göstergesi)
var _tar := {}                    # taraftar durumu (gölgelendiriciye)
var _koreo := ""                  # bu maçta yapılacak tribün koreografisi (boş: yok)
var _benim_ev_mac := false        # kullanıcının iç saha maçı (memnuniyet etkileri)
var _derbi := false               # ezeli rakiple resmî maç

# Protesto (2026-12-20): taraftar memnuniyeti 25'in altındaysa iç saha maçlarında protesto pankartı ve beyaz mendiller
# (maç öncesi, ilk dakikalar ve iç sahada gol yiyince); gol yiyince ıslık ve yuhalama (memnuniyet 40'ın altında).
var _protesto := false
var _protesto_t := 0.0
const PROTESTO_YAZI := ["YÖNETİM İSTİFA", "BU FORMA TER İSTER", "SABRIMIZ TÜKENDİ", "ARMAYA SAYGI"]
func _protesto_kur():
	_protesto = true
	stadyum.taraftar_durum({"koreo_tur": 5, "koreo_pay": 0.75, "koreo": 0.0})
	stadyum.pankart_kur(PROTESTO_YAZI[absi(hash(str(Lig.sezon()) + str(Ayar.profil.get("sl", 0)))) % PROTESTO_YAZI.size()], Color(0.05, 0.05, 0.06), Color(0.95, 0.95, 0.95))

# Tribün doluluğu (2026-12-19): kullanıcının iç saha maçında bilet fiyatına göre; seyirci sayısı gelir için saklanır
func _doluluk_hesapla() -> float:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--doluluk="): return float(a.trim_prefix("--doluluk="))
	if test_modu or not Ayar.mac.get("tur", "") in ["lig", "serbest", "kupa", "avrupa"]: return 1.0
	if ev_sahibi_adi() != str(Ayar.profil.get("takim", "")) or izleme(): return randf_range(0.82, 1.0)
	var buyuk := Tesis.buyuk_mac(takim_adi(-1))
	Ayar.mac["seyirci"] = Tesis.seyirci(buyuk)
	return Tesis.doluluk(buyuk)

# Koreografi: kullanıcının iç saha derbisi (rakip ligde ilk 4'te), finaller ve Avrupa eleme maçları
func _koreo_hazirla(sv: int):
	if not test_modu and not izleme() and ag_rol() == "":
		var tur0 := str(Ayar.mac.get("tur", ""))
		_benim_ev_mac = ev_sahibi_adi() == str(Ayar.profil.get("takim", "")) and tur0 in ["lig", "kupa", "avrupa", "serbest", "hazirlik"]
		_derbi = tur0 in ["lig", "kupa", "avrupa"] and Rakiplik.derbi_mi(takim_adi(-biz()))
	for a in OS.get_cmdline_user_args(): if a.begins_with("--koreo="): _koreo = a.trim_prefix("--koreo=")
	if _koreo == "":
		if test_modu or izleme() or ag_rol() != "": return
		var tur := str(Ayar.mac.get("tur", ""))
		if not tur in ["lig", "kupa", "avrupa"] or not Ayar.mac.get("ev_sahibi", true): return
		var benim_ev := ev_sahibi_adi() == str(Ayar.profil.get("takim", ""))
		if Memnuniyet.protesto() and benim_ev:                     # huzursuz taraftar: koreografi yok, protesto var
			_protesto_kur(); return
		if not Tesis.buyuk_mac(takim_adi(-1)) and not (Memnuniyet.her_mac_koreo() and benim_ev): return
		_koreo = Tesis.koreo_secimi()
	if _koreo == "" or not Tesis.KOREO.has(_koreo): _koreo = ""; return
	var tk := Takimlar.bul(ev_sahibi_adi())
	stadyum.taraftar_durum({"koreo_tur": int(Tesis.KOREO[_koreo].tur), "koreo_pay": Tesis.koreo_payi(sv), "koreo": 0.0})
	if _koreo == "pankart": stadyum.pankart_kur(ev_sahibi_adi(), tk.get("forma", takim_rengi(1)), tk.get("sort", Color.WHITE))
var _tv_t := 0.0                  # canlı TV ekranı güncelleme sayacı
var _muzik_acik := false
var taktik_panel: TaktikPanel

func _takimlar():
	var renk := {1: [Color(0.82, 0.08, 0.1), Color(0.95, 0.95, 0.95), Color(0.96, 0.96, 0.96), Color(0.82, 0.08, 0.1)],
		-1: [Color(0.1, 0.25, 0.8), Color(0.95, 0.85, 0.1), Color(0.1, 0.25, 0.8), Color(0.95, 0.95, 0.95)]}
	var kaleci := {1: [Color(0.1, 0.75, 0.3), Color(0.1, 0.1, 0.1), Color(0.1, 0.1, 0.1), Color(0.1, 0.75, 0.3)],
		-1: [Color(0.95, 0.8, 0.1), Color(0.1, 0.1, 0.1), Color(0.1, 0.1, 0.1), Color(0.95, 0.8, 0.1)]}
	# Admin Paneli → Takımlar: takımın forma/şort rengi (kullanıcı kendi formasını düzenlediyse o geçer)
	for t in [1, -1]:
		var tk := Takimlar.bul(takim_adi(t))
		if not tk.is_empty():
			var f: Color = tk.forma; var s: Color = tk.sort
			renk[t] = [f, s, f, s.lerp(Color.WHITE, 0.3)]
	var pf = (Ayar.profil.get("forma_dep") if not Ayar.mac.get("ev_sahibi", true) and Ayar.profil.has("forma_dep") else Ayar.profil.get("forma")) if ag_rol() == "" else null
	if pf is Array and pf.size() >= 4: renk[1] = [Color(pf[0]), Color(pf[1]), Color(pf[2]), Color(pf[3])]
	# iki forma birbirine çok benziyorsa deplasman ikinci rengini (şort rengini) giyer
	var a: Color = renk[1][0]; var b: Color = renk[-1][0]
	if Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length() < 0.35:
		var d: Array = renk[-1]; renk[-1] = [d[1], d[0], d[1], d[0]]
	_renkler = {1: renk[1][0], -1: renk[-1][0]}
	# kaleci forması: iki takımın formasından, hakemin siyahından ve birbirinden belirgin ayrılan renk (önceden sabit yeşil/sarı;
	# yeşil formalı takımın kalecisi oyuncularla karışıyordu)
	var kl_renkler := [Color(0.55, 0.9, 0.15), Color(1.0, 0.55, 0.1), Color(0.55, 0.25, 0.85), Color(0.1, 0.8, 0.85), Color(0.95, 0.3, 0.65), Color(0.95, 0.85, 0.15)]
	var fark := func(x: Color, y: Color) -> float: return Vector3(x.r - y.r, x.g - y.g, x.b - y.b).length()
	var secilen := []
	for t in [1, -1]:
		var en: Color = kl_renkler[0]; var en_puan := -1.0
		for c in kl_renkler:
			var puan: float = minf(minf(fark.call(c, renk[1][0]), fark.call(c, renk[-1][0])), minf(fark.call(c, renk[1][1]), fark.call(c, renk[-1][1])))
			for x in secilen: puan = minf(puan, fark.call(c, x) * 1.2)
			if puan > en_puan: en_puan = puan; en = c
		secilen.append(en)
		kaleci[t] = [en, Color(0.1, 0.1, 0.1), Color(0.1, 0.1, 0.1), en]
	var ev := []; var dep := []
	for t in [1, -1]:
		for i in DIZILIS.size():
			var o := Futbolcu.new(); o.name = "Oyuncu_%s_%d" % ["Ev" if t == 1 else "Dep", i + 1]
			add_child(o); o.kur()
			var r: Array = kaleci[t] if i == 0 else renk[t]
			o.forma(r[0], r[1], r[2], r[3])
			if i == 0: o.eldiven_tak(Color(0.96, 0.96, 0.94), (kaleci[t][0] as Color).darkened(0.25))
			oyuncular.append(o)
			(ev if t == 1 else dep).append(o)
	top = Top.new(); top.name = "Top"; add_child(top); top.kaleler = saha.kaleler
	halka = MeshInstance3D.new()
	var tm := TorusMesh.new(); tm.inner_radius = 0.55; tm.outer_radius = 0.68; tm.rings = 32; tm.ring_segments = 6
	halka.mesh = tm; halka.scale = Vector3(1, 0.04, 1)
	var hm := StandardMaterial3D.new(); hm.albedo_color = Color(1, 0.85, 0.15); hm.emission_enabled = true
	hm.emission = Color(1, 0.8, 0.1); hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halka.material_override = hm; halka.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(halka)
	ok = MeshInstance3D.new()
	var kon := CylinderMesh.new(); kon.top_radius = 0.0; kon.bottom_radius = 0.22; kon.height = 0.4; ok.mesh = kon
	ok.rotation_degrees.x = 180.0
	var om := StandardMaterial3D.new(); om.albedo_color = Color(0.3, 0.9, 1.0); om.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ok.material_override = om; ok.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ok.visible = false
	add_child(ok)
	mac = Mac.new(); mac.name = "Mac"
	if _derbi: mac.sertlik_carpani = 1.45                       # derbi: daha sert müdahaleler
	mac.yapay_ev = has_meta("yapay_ev") or izleme()          # izleme: lig fikstüründeki başka maçı yapay zekâlar oynar
	add_child(mac)
	if not has_meta("yapay_ev"): mac.SURE_DAKIKA_SN = float(Ortak.ayar("mac_suresi", "6")) * 60.0 / 90.0   # Admin Paneli → Oyun ayarları
	if float(Ayar.mac.get("sure_dk", 0)) > 0.0: mac.SURE_DAKIKA_SN = float(Ayar.mac.sure_dk) * 60.0 / 90.0   # oda sahibinin seçtiği süre
	mac.kur(self, ev, dep, top)
	if ag_rol() != "":
		ag = AgMac.new(); ag.name = "AgMac"; add_child(ag)
		ag.kur(self, ag_rol(), str(Ayar.mac.get("ag_mac", "")))
	Ortak.ekran("maç" if Ayar.mac.get("tur", "") != "antrenman" else "antrenman")
	hakemler = Hakemler.new(); hakemler.name = "Hakemler"; add_child(hakemler); hakemler.kur(self)
	toren = Toren.new(); toren.name = "Toren"; add_child(toren); toren.kur(self)
	tekrar = Tekrar.new(); tekrar.name = "Tekrar"; add_child(tekrar); tekrar.kur(self, oyuncular + hakemler.hepsi, top)
	hava = Hava.new(); hava.name = "Hava"; add_child(hava)
	var hd := str(Ayar.mac.get("hava_degisim", Ayar.hava_degisim))
	for ha in OS.get_cmdline_user_args(): if ha.begins_with("--hava_degisim="): hd = ha.trim_prefix("--hava_degisim=")
	if ag_rol() != "" or test_modu: hd = "sabit"          # çok oyunculuda cihazlar ayrışmasın
	hava.kur(hava_turu, saha.zemin_mat, isik, top, kamera, str(Ayar.mac.get("ruzgar", Ayar.ruzgar)), hd)
	hava_turu = hava.tur
	Ayar.mac["hava_gercek"] = hava.tur

func _physics_process(dt: float):
	if test_modu or mac == null: return
	if tekrar.oynuyor: return
	if hakemler: hakemler.adim(dt)
	if toren and toren.calisiyor() and toren.asama != "son":
		toren.adim(dt); return
	if ag and ag.rol in ["dep", "izle"]:
		ag.misafir_adim(dt)
		kontrol = mac.kontrol
		halka.visible = kontrol != null
		if kontrol: halka.position = Vector3(kontrol.position.x, 0.02, kontrol.position.z)
		_radar_guncelle()
		return
	mac.adim(dt, dokunmatik)
	if toren and toren.asama == "son":
		toren.adim(dt)
		halka.visible = false; ok.visible = false
		return
	_yarim_t += dt
	if _yarim_t > 5.0: _yarim_t = 0.0; YarimMac.kaydet(self)
	if ag: ag.ev_adim(dt)
	if not mac.bekle: tekrar.kaydet()
	if antrenman: antrenman.adim(dt)
	for o in oyuncular:
		var p: Vector3 = o.position
		o.position = Vector3(clampf(p.x, -57.0, 57.0), 0.0, clampf(p.z, -39.0, 39.0))
	kontrol = mac.kontrol
	halka.visible = kontrol != null
	_radar_guncelle()
	var p := kontrol.position if kontrol else top.position
	halka.position = Vector3(p.x, 0.02, p.z)
	# pas alacak oyuncuda ok
	var alici: Futbolcu = mac._alici
	ok.visible = alici != null and mac._takim(alici) == 1
	if ok.visible: ok.position = alici.position + Vector3(0, 2.35 + sin(Time.get_ticks_msec() * 0.008) * 0.08, 0)

# Radar verisi (Ayarlar → Radar açıksa; antrenmanda gizli)
func _radar_guncelle():
	if dokunmatik == null: return
	if not Ayar.radar or antrenman != null:
		dokunmatik.radar = []; return
	var l := []
	for o in oyuncular:
		if not o.visible or not o.get_meta("oyunda", true): continue
		l.append([o.position.x, o.position.z, int(o.get_meta("takim", 1)), o == kontrol])
	dokunmatik.radar = l
	dokunmatik.radar_top = Vector2(top.position.x, top.position.z)
	dokunmatik.radar_ayna = ag_ayna

# Kamera (istem §7.1): yayın kamerası sahanın yanından 16–18 m yükseklikten, topu yumuşak takip eder, hücum yönünde
# önden boşluk bırakır; top kameraya yakın taç çizgisine gelince geri çekilip yükselir (top ve oyuncular görünür kalır).
# Duran toplarda (serbest vuruş, korner, penaltı) topun arkasından kaleye bakan ayrı açı. Sarsıntı yok.
# ═════════════ YAYIN KAMERASI (yeniden) ═════════════
# Önceki kamera her fizik karesinde topun ham konumuna lerp ile gidip look_at sonucunu slerp ediyordu; top sürmedeki
# küçük dokunuşlar, odakla birlikte değişen yükseklik/FOV ve fizik/çizim karesi uyumsuzluğu titreme yapıyordu.
# Yeni düzen (TV yayını gibi): kamera ana tribünde saha kenarına paralel bir rayda gider, yüksekliği ve uzaklığı sabit,
# FOV sabit. Odak = topun (ve kontrol edilen oyuncunun) yumuşatılmış konumu: kritik sönümlü yay (yarı ömür), küçük
# hareketlerde ölü bölge, hıza göre az miktar ileri bakış. Her ÇİZİM karesinde ara değerlenmiş konumlarla güncellenir.
const KAMERA := {"yayin": [16.5, 41.0, 31.0], "genis": [24.0, 52.0, 36.0], "yakin": [11.0, 31.0, 30.0]}   # yükseklik, uzaklık, FOV
var _k_poz := Vector3(0, 16.5, 41.0); var _k_poz_h := Vector3.ZERO
var _k_bak := Vector3.ZERO; var _k_bak_h := Vector3.ZERO
var _odak_f := Vector3.ZERO; var _odak_h := Vector3.ZERO
var _top_hiz_f := Vector3.ZERO
var _k_ilk := true

# kritik sönümlü yay (Unity SmoothDamp eşdeğeri); [konum, hız] döner
static func _yay(simdi: Vector3, hedef: Vector3, hiz: Vector3, sure: float, dt: float) -> Array:
	var w := 2.0 / maxf(sure, 0.0001); var x := w * dt
	var us := 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
	var fark := simdi - hedef
	var tmp := (hiz + w * fark) * dt
	var yeni_hiz := (hiz - w * tmp) * us
	return [hedef + (fark + tmp) * us, yeni_hiz]

func _kamera(dt: float):
	if dt <= 0.0: return
	var top_p: Vector3 = top.get_global_transform_interpolated().origin if top.is_inside_tree() else top.position
	var kon: Futbolcu = kontrol
	var kon_p: Vector3 = kon.get_global_transform_interpolated().origin if kon else top_p
	_top_hiz_f = _top_hiz_f.lerp(Vector3(top.hiz.x, 0, top.hiz.z), clampf(dt * 1.5, 0.0, 1.0))
	var ay := -1.0 if ag_ayna else 1.0
	var yer: Vector3; var bak: Vector3; var fov := 31.0; var yumusak := 0.45
	var d: Dictionary = mac.duran if mac and mac.durum == "duran" else {}
	if mac and (not mac._ps.is_empty() or mac.durum == "penalti_ara"):
		# penaltı atışları: sabit yayın açısı — atıcının arkasından, hafif yandan kaleye
		yer = Vector3(Ayar.SAHA_X - 25.0, 4.2, 5.5); bak = Vector3(Ayar.SAHA_X - 2.0, 1.1, 0.0); fov = 38.0; yumusak = 0.5
	elif mac and mac.durum == "var" and hakemler and is_instance_valid(hakemler.orta):
		# VAR: hakeme yakın açı; monitörde hakemin arkasından ekrana
		var hp := hakemler.orta.get_global_transform_interpolated().origin
		if str(mac._var.get("asama", "")) == "izle":
			yer = hp + Vector3(2.2, 2.3, -3.2); bak = mac.VAR_MONITOR + Vector3(0, 1.3, 0)
		else:                                   # kenar çizgisine yakınken saha içinden (tünel / tribün kadrajı kapatmasın)
			yer = hp + (Vector3(3.5, 3.4, 9.5) if hp.z < 18.0 else Vector3(4.0, 3.6, -10.0)); bak = hp + Vector3(0, 1.3, 0)
		fov = 40.0; yumusak = 0.7
	elif d.has("tur") and d.tur in ["serbest", "korner", "penalti"]:
		# duran top: topun arkasından, kaleye doğru (yumuşak geçiş)
		var kale: Vector3 = mac._kale(d.takim)
		var yon := kale - top_p; yon.y = 0; yon = yon.normalized()
		yer = top_p - yon * (11.0 if d.tur != "korner" else 8.0) + Vector3(0, 4.5, 0) + yon.cross(Vector3.UP) * 2.0
		bak = top_p + yon * 12.0
		fov = 48.0; yumusak = 0.6
	elif kamera_turu == "arka" and kon:
		var ileri := kon.global_transform.basis.z
		yer = kon_p - ileri * 7.5 + Vector3(0, 3.6, 0); bak = kon_p + ileri * 6.0 + Vector3(0, 1.0, 0)
		fov = 55.0; yumusak = 0.35
	else:
		var k: Array = KAMERA.get(kamera_turu, KAMERA.yayin)
		# odak: top ağırlıklı, kontrol edilen oyuncu biraz; ileri bakış topun süzülmüş hızıyla (en çok 6 m)
		var ham := top_p.lerp(kon_p, 0.2) + _top_hiz_f.limit_length(12.0) * 0.4
		# gol akışı: sevinçte golcü, dönüşte topu getiren kaleci / orta saha
		if mac.durum == "gol" and not mac._gol.is_empty():
			var go = mac._gol.get("atan")
			if mac._gol.asama == "sevinc" and go and is_instance_valid(go): ham = go.position
			elif mac._gol.asama == "don": ham = top_p.lerp(Vector3.ZERO, 0.5)
		elif mac.durum == "duran" and mac.duran.has("hz") and is_instance_valid(mac.duran.vurucu):
			ham = mac.duran.vurucu.position.lerp(top_p, 0.3)   # hazırlıkta topu getiren vurucu
		ham.y = 0.0
		# ölü bölge: 1,5 m içindeki kıpırtılar kamerayı oynatmaz
		var fark := ham - _odak_f; fark.y = 0
		if fark.length() > 1.5: ham = _odak_f + fark.normalized() * (fark.length() - 1.5)
		else: ham = _odak_f
		var r := _yay(_odak_f, ham, _odak_h, 0.55, dt); _odak_f = r[0]; _odak_h = r[1]
		var ox := clampf(_odak_f.x * ay, -50.0, 50.0)
		var oz := clampf(_odak_f.z * ay, -32.0, 32.0)
		var yuk: float = k[0] * (1.0 + 0.3 * Ayar.kamera_yukseklik) * (1.0 - 0.25 * Ayar.kamera_yakinlik)
		var uz: float = k[1] * (1.0 - 0.25 * Ayar.kamera_yakinlik)
		# ray: saha kenarına paralel (köşelerde ±44 m'de durur); top yakın kenara gelince kamera biraz geri çekilir,
		# bakış noktası topun derinliğini izler → top kadrajın alt kenarına (düğmelerin altına) düşmez
		yer = Vector3(clampf(ox * 0.9, -44.0, 44.0), yuk, uz + maxf(oz, 0.0) * 0.3)
		bak = Vector3(ox, 0.0, oz * 0.94 - 1.0)
		fov = k[2]
		if ag_ayna: yer = Vector3(-yer.x, yer.y, -yer.z); bak = Vector3(-bak.x, bak.y, -bak.z)
	if stadyum: yer = stadyum.kamera_sinir(yer)
	if _k_ilk:
		_k_poz = yer; _k_bak = bak; _odak_f = top_p; _k_ilk = false
	var r1 := _yay(_k_poz, yer, _k_poz_h, yumusak, dt); _k_poz = r1[0]; _k_poz_h = r1[1]
	var r2 := _yay(_k_bak, bak, _k_bak_h, yumusak * 0.8, dt); _k_bak = r2[0]; _k_bak_h = r2[1]
	kamera.global_position = _k_poz
	if not _k_poz.is_equal_approx(_k_bak): kamera.look_at(_k_bak, Vector3.UP)
	kamera.fov = lerpf(kamera.fov, fov, 1.0 - exp(-dt * 2.5))
	golge_odak = Vector3(_k_bak.x, 0, _k_bak.z)

# Performans özeti (maç sonu ekranı): oyun sürerken çizim karelerinin süreleri
var kare_sureleri := PackedFloat32Array()
func performans() -> Array:                    # [ortalama FPS, %1 en düşük FPS] (veri azsa [])
	var n := kare_sureleri.size()
	if n < 120: return []
	var top_s := 0.0
	for x in kare_sureleri: top_s += x
	var s := kare_sureleri.duplicate(); s.sort()
	var en_kotu := s.slice(int(n * 0.99))
	var k := 0.0
	for x in en_kotu: k += x
	return [n / top_s, en_kotu.size() / maxf(k, 1e-6)]

func _process(_dt: float):
	if mac and not test_modu and mac.durum == "oyun" and not mac.bekle and not get_tree().paused and kare_sureleri.size() < 40000:
		kare_sureleri.append(_dt)
	if mac and not test_modu and not (tekrar and tekrar.oynuyor) and not (toren and toren.kamera_kontrol): _kamera(_dt)
	if tekrar and tekrar.oynuyor: golge_odak = Vector3(tekrar.kamera_bak.x, 0, tekrar.kamera_bak.z); _k_ilk = true
	if stadyum: stadyum.kamera_ayarla(kamera.global_position)
	isik.odakla(kamera, golge_odak if mac else odak)
	if mac and not test_modu:
		_tribun_patlama = maxf(0.0, _tribun_patlama - _dt * 0.25)
		Ses.ugultu(maxf(smoothstep(25.0, 50.0, absf(top.position.x)) * 0.6, _tribun_patlama))
	if dokunmatik:
		dokunmatik.fps_gizli = true
		# rüzgâr: dünya yönünü kameraya göre ekrana çevir
		var r: Vector3 = top.ruzgar if top else Vector3.ZERO
		var sag := kamera.global_transform.basis.x; sag.y = 0; var ileri := -kamera.global_transform.basis.z; ileri.y = 0
		dokunmatik.ruzgar = Vector2(r.dot(sag.normalized()), -r.dot(ileri.normalized()))
	isik.temas_guncelle(oyuncular, top)
	if mac and stadyum:
		# tribün uğultusu / coşku pozisyona göre: top kalelere yaklaştıkça artar; gol anında gol atanın taraftarı
		var c := 0.25 + 0.75 * smoothstep(30.0, 50.0, absf(top.position.x))
		if _benim_ev_mac: c = clampf(c * Memnuniyet.cosku_carpani() + (0.15 if _derbi else 0.0), 0.05, 1.0)      # memnuniyet / derbi
		var gol: bool = mac.durum == "gol" and not mac._gol.is_empty() and mac._gol.get("asama", "") == "sevinc"
		# taraf: stadyumdaki "ev" taraftarı ev sahibi takımın (kullanıcı deplasmandaysa rakip)
		var ev_t := 1 if ev_sahibi_adi() == takim_adi(1) else -1
		var hedef_gol_ev := 1.0 if gol and mac._gol_atan == ev_t else 0.0
		var hedef_gol_dep := 1.0 if gol and mac._gol_atan == -ev_t else 0.0
		_tar["gol_ev"] = move_toward(float(_tar.get("gol_ev", 0.0)), hedef_gol_ev, _dt * (2.0 if hedef_gol_ev > 0.0 else 0.25))
		_tar["gol_dep"] = move_toward(float(_tar.get("gol_dep", 0.0)), hedef_gol_dep, _dt * (2.0 if hedef_gol_dep > 0.0 else 0.25))
		_tar["uzgun_ev"] = move_toward(float(_tar.get("uzgun_ev", 0.0)), hedef_gol_dep, _dt * (1.5 if hedef_gol_dep > 0.0 else 0.2))
		_tar["uzgun_dep"] = move_toward(float(_tar.get("uzgun_dep", 0.0)), hedef_gol_ev, _dt * (1.5 if hedef_gol_ev > 0.0 else 0.2))
		_tar["cosku"] = lerpf(float(_tar.get("cosku", 0.3)), c, clampf(_dt * 1.5, 0.0, 1.0))
		if mac.durum == "bitti":
			var f: int = mac.skor[1] - mac.skor[-1]
			if f == 0 and mac.penalti.size() == 2: f = signi(mac.penalti[0] - mac.penalti[1])
			_tar["bitti"] = 1.0; _tar["sonuc_ev"] = float(signi(f) * ev_t)
		if _protesto:                        # protesto: maç öncesi, ilk dakikalar ve iç sahada gol yiyince bir süre
			_protesto_t = maxf(0.0, _protesto_t - _dt)
			var ph := 1.0 if (mac.devre == 1 and mac.sure < 20.0) or _protesto_t > 0.0 else 0.0
			_tar["koreo"] = move_toward(float(_tar.get("koreo", 0.0)), ph, _dt * 0.6)
			stadyum.koreo_goster(_tar["koreo"])
		if _koreo != "":                    # maç öncesi ve ilk dakikalar (yaklaşık 20 sn oyun)
			var kh := 1.0 if mac.devre == 1 and mac.sure < 20.0 and mac.durum != "bitti" else 0.0
			_tar["koreo"] = move_toward(float(_tar.get("koreo", 0.0)), kh, _dt * 0.5)
			stadyum.koreo_goster(_tar["koreo"])
		stadyum.taraftar_durum(_tar)
		# Z18: maç öncesi töreni ve devre arasında arka plan müziği (Yönetim Paneli, yer: maç)
		var muz: bool = ((toren != null and toren.calisiyor() and mac.durum != "oyun") or mac.durum == "devre_arasi") and str(Ayar.mac.get("tur", "")) != "avrupa"
		if muz != _muzik_acik:
			_muzik_acik = muz; Ses.muzik(muz, "mac")
		_tv_t -= _dt
		if _tv_t <= 0.0 and not stadyum._tv.is_empty():
			_tv_t = 0.5
			var e := ev_t; var dk := "%d'" % mini(mac.dakika(), mac.devre_limiti(mac.devre))
			if mac.durum == "bitti": dk = "MAÇ SONU"
			elif mac.durum == "devre_arasi": dk = "DEVRE ARASI"
			elif mac.devre >= 5 or not mac._ps.is_empty(): dk = "PENALTILAR"
			var ea := takim_adi(e); var da := takim_adi(-e)
			var ek := Takimlar.bul(ea); var dkt := Takimlar.bul(da)
			if ek.is_empty(): ek = {"forma": takim_rengi(e), "sort": Color.WHITE, "kisa": kisa_ad(e)}
			if dkt.is_empty(): dkt = {"forma": takim_rengi(-e), "sort": Color.WHITE, "kisa": kisa_ad(-e)}
			stadyum.tv_guncelle(ea, da, ek, dkt, mac.skor[e], mac.skor[-e], dk)

# Üç adlandırılabilir taktik ön ayarı (istem §6.3): varsa yükler, yoksa şimdiki taktiği kaydeder.
func taktik_on_ayar(i: int):
	var yol := "user://taktik_%d.json" % i
	if FileAccess.file_exists(yol):
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(yol))
		dizilis_adi = d.dizilis; DIZILIS = Dizilis.LISTE[dizilis_adi]
		mac.agirlik[1] = d.agirlik; mac.baski[1] = d.baski
		dokunmatik.bilgi("TAKTİK %d YÜKLENDİ" % (i + 1), 1.5)
	else:
		var f := FileAccess.open(yol, FileAccess.WRITE)
		f.store_string(JSON.stringify({"ad": "Taktik %d" % (i + 1), "dizilis": dizilis_adi, "agirlik": mac.agirlik[1], "baski": mac.baski[1]}))
		dokunmatik.bilgi("TAKTİK %d KAYDEDİLDİ" % (i + 1), 1.5)

var _yarim_t := 0.0
func _notification(n: int):
	if n in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_FOCUS_OUT] and mac:
		YarimMac.kaydet(self)

# Maç içinden menüye dönüş: lig maçı hükmen yenilgi sayılır (onaylanırsa); hazırlık maçı kaydedilmez
func mactan_cik():
	if mac and mac.durum != "bitti" and YarimMac.uygun(self):
		var lig := str(Ayar.mac.get("tur", "")) == "lig"
		Tema.onay(self, "Maçı bırak", ("Maçı şimdi bırakırsan 0-3 hükmen yenik sayılırsın ve sonuç lig tablosuna işlenir." if lig else "Maç kaydedilmeden menüye dönülecek."),
			"Maçı bırak", "Maça dön", func():
				if lig: YarimMac.hukmen({"mac": Ayar.mac}, mac.skor[1], mac.skor[-1])
				else: YarimMac.sil()
				ust_menu())
		return
	ust_menu()

# Lig maçı izlerken hız düğmesi: 1× → 2× → 4× (oyun zamanı hızlanır; çıkışta 1×)
func _izleme_hizi_kur(cl: CanvasLayer):
	var b := Tema.dugme("HIZ 1×", func(): pass, false, 22)
	b.custom_minimum_size = Vector2(130, 56)
	b.pressed.connect(func():
		var h := 1.0 if Engine.time_scale >= 4.0 else Engine.time_scale * 2.0
		Engine.time_scale = h; b.text = "HIZ %d×" % int(h); Ses.tus())
	cl.add_child(b)
	b.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
	b.offset_left -= Tema.guvenli_kenar().z; b.offset_right -= Tema.guvenli_kenar().z
	tree_exiting.connect(func(): Engine.time_scale = 1.0)

func ust_menu():
	Engine.time_scale = 1.0
	get_tree().paused = false
	Ses.ugultu_kapat()
	get_tree().change_scene_to_file("res://menu.tscn")
