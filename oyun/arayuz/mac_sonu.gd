# Maç sonu ekranı (istem §7.8): skor, goller (dakika + soyadı), kartlar, istatistik çubukları, maçın adamı,
# kazanılan SL; "Golleri izle", "Tekrar oyna", "Ana menü". Lig maçıysa sonuç cihazdaki tabloya işlenir ve
# çevrimiçiyken test/lig/sonuclar'a gönderilir.
class_name MacSonu
extends Control

var ana: Node3D
var _panel: PanelContainer

func goster(a: Node3D):
	ana = a
	var m: Mac = ana.mac
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var arka := ColorRect.new(); arka.color = Color(0.02, 0.03, 0.05, 0.82); add_child(arka)
	arka.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel = Tema.panel(); add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for k in ["left", "right"]: _panel.offset_left = 90; _panel.offset_right = -90
	_panel.offset_top = 30; _panel.offset_bottom = -30
	var kay := ScrollContainer.new(); kay.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; _panel.add_child(kay)
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 10)
	kay.add_child(v)
	var ust := Tema.etiket("MAÇ SONU", 26, Tema.SOLUK); ust.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(ust)
	# skor
	var sk := HBoxContainer.new(); sk.alignment = BoxContainer.ALIGNMENT_CENTER; sk.add_theme_constant_override("separation", 40)
	var ev_ad: String = ana.takim_adi(1); var dep_ad: String = ana.takim_adi(-1)
	sk.add_theme_constant_override("separation", 26)
	sk.add_child(Simge.Arma.yeni({"forma": ana.takim_rengi(1), "sort": Color.WHITE, "kisa": ana.kisa_ad(1)}, 64))
	sk.add_child(Tema.etiket(ev_ad, 34, Tema.YAZI, false, "Bold"))
	sk.add_child(Tema.etiket("%d  –  %d" % [m.skor[1], m.skor[-1]], 64, Tema.VURGU, false, "Bold"))
	if m.penalti.size() == 2: sk.add_child(Tema.etiket("pen. %d – %d" % [m.penalti[0], m.penalti[1]], 26, Tema.YAZI))
	sk.add_child(Tema.etiket(dep_ad, 34, Tema.YAZI, false, "Bold"))
	sk.add_child(Simge.Arma.yeni({"forma": ana.takim_rengi(-1), "sort": Color.WHITE, "kisa": ana.kisa_ad(-1)}, 64))
	v.add_child(sk)
	# goller ve kartlar (iki sütun)
	var gk := HBoxContainer.new(); gk.add_theme_constant_override("separation", 30); v.add_child(gk)
	for t in [1, -1]:
		var s := VBoxContainer.new(); s.size_flags_horizontal = Control.SIZE_EXPAND_FILL; gk.add_child(s)
		for o in m.olaylar:
			if o[2] != t: continue
			if not (o[1] in ["gol", "sari", "kirmizi", "ikinci_sari"]): continue
			# olay satırı: gol için top simgesi, kart için renkli küçük kart (emoji yazı tipine bağımlı değil)
			var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10)
			h.alignment = BoxContainer.ALIGNMENT_END if t == 1 else BoxContainer.ALIGNMENT_BEGIN
			var isaret: Control
			if o[1] == "gol": isaret = Simge.yeni("top", 26, Tema.YAZI)
			else:
				var kr := ColorRect.new(); kr.custom_minimum_size = Vector2(16, 22); kr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				kr.color = Color(1, 0.85, 0.1) if o[1] == "sari" else Tema.KIRMIZI; isaret = kr
			var l := Tema.etiket("%d'  %s" % [o[0], o[3]], 22)
			if t == 1: h.add_child(l); h.add_child(isaret)
			else: h.add_child(isaret); h.add_child(l)
			s.add_child(h)
	# istatistikler
	var top_hak: int = maxi(1, m.ist[1].hakimiyet + m.ist[-1].hakimiyet)
	var satirlar := [
		["Topla oynama", roundi(100.0 * m.ist[1].hakimiyet / top_hak), roundi(100.0 * m.ist[-1].hakimiyet / top_hak), "%"],
		["Şut", m.ist[1].sut, m.ist[-1].sut, ""], ["İsabetli şut", m.ist[1].isabetli, m.ist[-1].isabetli, ""],
		["Pas", m.ist[1].pas, m.ist[-1].pas, ""],
		["Pas isabeti", _yuzde(m.ist[1]), _yuzde(m.ist[-1]), "%"],
		["Kurtarış", m.ist[1].kurtaris, m.ist[-1].kurtaris, ""], ["Korner", m.ist[1].korner, m.ist[-1].korner, ""],
		["Faul", m.ist[1].faul, m.ist[-1].faul, ""], ["Ofsayt", m.ist[1].ofsayt, m.ist[-1].ofsayt, ""],
		["Sarı kart", m.ist[1].sari, m.ist[-1].sari, ""], ["Kırmızı kart", m.ist[1].kirmizi, m.ist[-1].kirmizi, ""]]
	for r in satirlar: v.add_child(_cubuk(r[0], r[1], r[2], r[3]))
	# maçın adamı + ödül
	# oyuncu puanları (iki takım; maçın adamı en yüksek puan)
	var puanlar := []
	for t in [1, -1]:
		for o in m.takim[t]:
			if o.bilgi: puanlar.append([t, o, m.oyuncu_puani(o)])
	puanlar.sort_custom(func(a, b): return a[2] > b[2])
	if not puanlar.is_empty():
		var en = puanlar[0]
		v.add_child(Tema.etiket("Maçın adamı: %s %s  (%s · %.1f)" % [en[1].bilgi.get("ad", ""), en[1].bilgi.get("soyad", ""), ana.kisa_ad(en[0]), en[2]], 26, Tema.VURGU))
	var pk := HBoxContainer.new(); pk.add_theme_constant_override("separation", 24); v.add_child(pk)
	for t in [1, -1]:
		var sut := VBoxContainer.new(); sut.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sut.add_theme_constant_override("separation", 2); pk.add_child(sut)
		sut.add_child(Tema.ust_yazi("Oyuncu puanları · " + ana.kisa_ad(t)))
		for x in puanlar.filter(func(q): return q[0] == t):
			var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); sut.add_child(h)
			h.add_child(Tema.rozet("%.1f" % x[2], Tema.guc_rengi(int(x[2] * 10.0 + 5.0)), 16))
			var l := Tema.etiket("%d  %s" % [int(x[1].bilgi.get("no", 0)), x[1].bilgi.get("soyad", "")], 19); h.add_child(l)
	if ana.izleme():
		v.add_child(Tema.etiket("İzlediğin lig maçının sonucu puan tablosuna işlendi.", 22, Tema.SOLUK))
	else:
		var odul := _odul(m)
		v.add_child(Tema.etiket("Kazanılan: +%d SL  (bakiye %d SL)" % [odul, int(Ayar.profil.sl)], 24, Tema.YESIL))
	for n in _sponsor_notlari: v.add_child(Tema.etiket(n, 20, Tema.VURGU))
	var pf: Array = ana.performans()
	if not pf.is_empty(): v.add_child(Tema.etiket("Performans: ortalama %d FPS · en kötü %%1 dilimde %d FPS" % [roundi(pf[0]), roundi(pf[1])], 18, Tema.SOLUK))
	if Ayar.mac.get("tur", "") == "lig": _lig_isle(m)
	if Ayar.mac.get("tur", "") == "kupa": _kupa_isle(m)
	if Ayar.mac.has("turnuva") and ana.ag_rol() == "ev": _turnuva_isle(v, m)
	if Ayar.mac.has("arkadas_ligi") and ana.ag_rol() == "ev": _arkadas_ligi_isle(v, m)
	# kart ve sakatlık cezaları sonraki maçlara (yalnız kullanıcının kayıtlı kadrosu)
	if m.kullanici_kadrosu and not m.yapay_ev and Ayar.mac.get("tur", "") != "antrenman":
		for n in Kadro.mac_sonu_isle(m.kadro_olaylari()):
			v.add_child(Tema.etiket(n, 20, Tema.KIRMIZI))
	# düğmeler
	var d := HBoxContainer.new(); d.add_theme_constant_override("separation", 12); v.add_child(d)
	var ikinci: Array = ["Tekrar oyna", func(): get_tree().paused = false; get_tree().reload_current_scene(), false] if ana.ag == null else ["Arkadaş menüsü", func(): ana.ust_menu(), false]
	var diger := (Lig.diger_maclar(str(Ayar.profil.get("takim", ""))) + Kupa.diger_maclar(str(Ayar.profil.get("takim", "")))) if Ayar.mac.get("tur", "") in ["lig", "kupa"] else []
	if ana.izleme() or not diger.is_empty():           # lig: haftanın diğer maçları (izle / simüle et) Lig sekmesinde
		ikinci = ["Diğer maçlar (%d)" % diger.size() if not diger.is_empty() else "Lige dön", func(): Ayar.mac["donus_sekmesi"] = "lig"; ana.ust_menu(), not diger.is_empty()]
	for b in [["Golleri izle", _golleri_izle, false], ikinci,
			["Ana menü", func(): ana.ust_menu(), true]]:
		var x := Tema.dugme(b[0], b[1], b[2]); x.size_flags_horizontal = Control.SIZE_EXPAND_FILL; d.add_child(x)
	if ana.tekrar.klipler.is_empty(): d.get_child(0).disabled = true
	var d2 := HBoxContainer.new(); d2.add_theme_constant_override("separation", 12); v.add_child(d2)
	var bk := Tema.dugme("Sonucu görsel olarak kaydet", func(): _gorsel_kaydet(), false, 22); bk.size_flags_horizontal = Control.SIZE_EXPAND_FILL; d2.add_child(bk)
	var bp := Tema.dugme("Paylaş", func(): _paylas(m), false, 22); bp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; d2.add_child(bp)
	# Z17: gol videoları (her gol için)
	if not ana.tekrar.klipler.is_empty():
		var d3 := HFlowContainer.new(); d3.add_theme_constant_override("h_separation", 10); d3.add_theme_constant_override("v_separation", 8); v.add_child(d3)
		for kl in ana.tekrar.klipler:
			var gv := Tema.dugme("Gol videosu · %d' %s" % [int(kl.dakika), str(kl.yazi)], func(): _gol_videosu(kl), false, 20)
			gv.custom_minimum_size = Vector2(300, 52); d3.add_child(gv)
	if ana.ag == null and not ana.izleme() and Ayar.mac.get("tur", "") in ["lig", "kupa", "serbest"]:
		var bb := Tema.dugme("Basın toplantısı", func(): _basin(), true, 22); bb.size_flags_horizontal = Control.SIZE_EXPAND_FILL; d2.add_child(bb)
		_basin_dugme = bb
	if ana.ag != null:
		var br := Tema.dugme("Rövanş", func(): _rovans(), true, 22); br.size_flags_horizontal = Control.SIZE_EXPAND_FILL; d2.add_child(br)
	_bilgi = Tema.etiket("", 19, Tema.SOLUK, true); v.add_child(_bilgi)

# Basın toplantısı (Z13): maç sonu ekranı gizlenir, toplantı bitince geri gelir (bir kez)
var _basin_dugme: Button
func _basin():
	var b := BasinToplantisi.new()
	get_parent().add_child(b)
	visible = false
	b.ac(ana)
	b.bitti.connect(func():
		visible = true
		if _basin_dugme: _basin_dugme.disabled = true; _basin_dugme.text = "Basın toplantısı yapıldı")

func _yuzde(s: Dictionary) -> int: return roundi(100.0 * s.pas_isabet / maxi(1, s.pas))

func _cubuk(ad: String, a: int, b: int, ek: String) -> Control:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14)
	var la := Tema.etiket("%d%s" % [a, ek], 22); la.custom_minimum_size.x = 80; la.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(la)
	var orta := VBoxContainer.new(); orta.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(orta)
	var e := Tema.etiket(ad, 18, Tema.SOLUK); e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; orta.add_child(e)
	var bar := HBoxContainer.new(); bar.add_theme_constant_override("separation", 4); bar.custom_minimum_size.y = 10; orta.add_child(bar)
	var top_d := maxf(1.0, a + b)
	for x in [[a, Color(0.82, 0.08, 0.1)], [b, Color(0.1, 0.35, 0.9)]]:
		var r := ColorRect.new(); r.color = x[1]; r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.size_flags_stretch_ratio = maxf(0.02, x[0] / top_d); r.custom_minimum_size.y = 10; bar.add_child(r)
	var lb := Tema.etiket("%d%s" % [b, ek], 22); lb.custom_minimum_size.x = 80; h.add_child(lb)
	return h

func _macin_adami(m: Mac) -> String:
	# gol 3 puan, kurtarış (kaleci) 1 puan; kazanan takıma +1
	var puan := {}
	for o in m.olaylar:
		if o[1] == "gol" and o[3] != "": puan[o[3]] = puan.get(o[3], 0.0) + 3.0
	var kazanan := 1 if m.skor[1] > m.skor[-1] else (-1 if m.skor[-1] > m.skor[1] else 0)
	for t in [1, -1]:
		var k: Futbolcu = m.takim[t][0]
		var soy: String = k.bilgi.get("soyad", "")
		puan[soy] = puan.get(soy, 0.0) + m.ist[t].kurtaris * 0.8 + (1.0 if t == kazanan else 0.0)
	var en := ""; var ep := -1.0
	for k in puan: if puan[k] > ep: ep = puan[k]; en = k
	return en if en != "" else "—"

func _odul(m: Mac) -> int:
	var b: int = ana.biz()
	var s := int(Ortak.ayar("beraberlik_sl", 150))
	if m.skor[b] > m.skor[-b]: s = int(Ortak.ayar("galibiyet_sl", 300))
	elif m.skor[b] < m.skor[-b]: s = int(Ortak.ayar("maglubiyet_sl", 50))
	s += m.skor[b] * int(Ortak.ayar("gol_sl", 20))
	s = int(s * Ortak.carpan("sl") * Ortak.carpan("puan"))
	if ana.ag == null:                     # sponsor ödemeleri, hedef ilerlemesi ve primler
		var sr := Sponsorluk.mac_sonu(m.skor[b], m.skor[-b])
		s += int(sr[0]); _sponsor_notlari = sr[1]
		var tur: String = Ayar.mac.get("tur", "")
		if tur in ["lig", "kupa"] and m.kullanici_kadrosu:      # Z14: oyuncu maaşları
			var mt := Sozlesme.toplam_maas()
			s -= mt; _sponsor_notlari.append("Oyuncu maaşları: -%d SL" % mt)
		if tur in ["lig", "serbest", "kupa"] and ana.ev_sahibi_adi() == str(Ayar.profil.get("takim", "")) and not ana.izleme():
			var ig := Tesis.ic_saha_geliri()                # Z11: iç saha bilet + mağaza geliri
			s += int(ig[0]); _sponsor_notlari.append_array(ig[1])
	Ayar.profil.sl = int(Ayar.profil.sl) + s; Ayar.kaydet()
	return s

# Turnuva maçı: sonucu maçı yöneten telefon yazar (beraberlikte penaltı atışları)
func _turnuva_isle(v: VBoxContainer, m: Mac):
	var l := Tema.etiket("Turnuva sonucu kaydediliyor…", 22, Tema.VURGU); v.add_child(l)
	var n: String = await Turnuva.sonuc_yaz(str(Ayar.mac.turnuva), str(Ayar.mac.get("eslesme", "")), str(Ayar.mac.get("ev_ad", "")), str(Ayar.mac.get("dep_ad", "")), m.skor[1], m.skor[-1])
	if is_instance_valid(l): l.text = n if n != "" else "Turnuva sonucu zaten kayıtlı."

# Arkadaş ligi maçı (Z16): sonucu ev sahibi yazar
func _arkadas_ligi_isle(v: VBoxContainer, m: Mac):
	var l := Tema.etiket("Arkadaş ligi sonucu kaydediliyor…", 22, Tema.VURGU); v.add_child(l)
	var n: String = await ArkadasLigi.sonuc_yaz(str(Ayar.mac.arkadas_ligi), str(Ayar.mac.get("eslesme", "")), str(Ayar.mac.get("ev_ad", "")), str(Ayar.mac.get("dep_ad", "")), m.skor[1], m.skor[-1])
	if is_instance_valid(l): l.text = n if n != "" else "Arkadaş ligi sonucu zaten kayıtlı."

# Saha Kupası sonucu (uzatma dahil skor + penaltılar)
func _kupa_isle(m: Mac):
	var id: String = Ayar.mac.get("kupa_id", "")
	if id == "": return
	var ev_biz: bool = Ayar.mac.get("ev_sahibi", true) or ana.izleme()
	var skor := [m.skor[1], m.skor[-1]] if ev_biz else [m.skor[-1], m.skor[1]]
	var pen := m.penalti.duplicate()
	if pen.size() == 2 and not ev_biz: pen = [pen[1], pen[0]]
	Kupa.sonuc_yaz(id, skor, pen)

func _lig_isle(m: Mac):
	var id: String = Ayar.mac.get("fikstur_id", "")
	if id == "": return
	var biz: String = ana.takim_adi(1); var rakip: String = ana.takim_adi(-1)
	var ev_biz: bool = Ayar.mac.get("ev_sahibi", true) or ana.izleme()
	var kayit := {"ev": biz if ev_biz else rakip, "dep": rakip if ev_biz else biz,
		"skor": [m.skor[1], m.skor[-1]] if ev_biz else [m.skor[-1], m.skor[1]],
		"oyuncu": Ayar.profil.kimlik, "zaman": Time.get_unix_time_from_system(), "izlendi": ana.izleme(),
		"olaylar": m.olaylar.filter(func(o): return o[1] in ["gol", "asist", "sari", "kirmizi", "ikinci_sari"]).map(func(o): return [o[0], o[1], biz if o[2] == 1 else rakip, o[3]])}
	var b = Lig._oku("bekleyen", {})
	if not (b is Dictionary): b = {}
	b["s%d/%s" % [Lig.sezon(), id]] = kayit
	Lig.yaz("bekleyen", b)
	if not ana.izleme(): Ortak.skor_ekle(int((3 if kayit.skor[0 if ev_biz else 1] > kayit.skor[1 if ev_biz else 0] else (1 if kayit.skor[0] == kayit.skor[1] else 0)) * Ortak.carpan()))
	Sunucu.lig_bekleyenleri_gonder()

func _golleri_izle():
	visible = false
	for k in ana.tekrar.klipler:
		await ana.tekrar.oynat(k.kareler, [["yayin", 1.0], ["kale", 0.5]], "%d'  %s" % [k.dakika, k.yazi])
	visible = true

var _bilgi: Label
var _sponsor_notlari: Array = []

# Ekran görüntüsü telefonun Resimler/SAHA FUTBOL klasörüne (Android 11+ izin gerekmez; galeride görünür)
func _gorsel_kaydet():
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var ad := "SAHA_FUTBOL_%s.png" % Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	var klasor := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	var yol := ""
	if klasor != "":
		DirAccess.make_dir_recursive_absolute(klasor.path_join("SAHA FUTBOL"))
		yol = klasor.path_join("SAHA FUTBOL").path_join(ad)
	var hata := img.save_png(yol) if yol != "" else ERR_CANT_CREATE
	if hata != OK:
		yol = "user://" + ad; hata = img.save_png(yol)
	_bilgi.text = ("Kaydedildi: Resimler › SAHA FUTBOL › " + ad) if hata == OK and not yol.begins_with("user://") else ("Kaydedildi (uygulama klasörü): " + ad if hata == OK else "Kaydedilemedi.")

# Gol videosu (Z17): klip yayın açısından oynatılır, 15 kare/sn yakalanır (480 piksel genişlik, köşede SAHA FUTBOL ve
# dakika-golcü yazısı), arka planda hareketli GIF'e kodlanır ve Resimler/SAHA FUTBOL klasörüne kaydedilir; galeride
# oynar, WhatsApp/Telegram'da video gibi gönderilebilir.
var _video_ilerleme := 0.0
func _gol_videosu(kl: Dictionary):
	visible = false
	var cl := CanvasLayer.new(); cl.layer = 30; get_parent().add_child(cl)
	var etk := PanelContainer.new(); etk.add_theme_stylebox_override("panel", Tema.kutu_stil(Color(0.02, 0.03, 0.06, 0.75), 8))
	var el := Tema.etiket("SAHA FUTBOL  ·  %d' %s  ·  %s %d-%d %s" % [int(kl.dakika), str(kl.yazi), ana.kisa_ad(1), ana.mac.skor[1], ana.mac.skor[-1], ana.kisa_ad(-1)], 22, Tema.VURGU, false, "Bold")
	etk.add_child(el); cl.add_child(etk)
	etk.anchor_top = 1; etk.anchor_bottom = 1; etk.offset_left = 24; etk.offset_top = -64; etk.offset_bottom = -20
	var kareler := []
	var yakala := [true]
	ana.tekrar.oynat(kl.kareler, [["yayin", 1.0]], "VİDEO", "%d' GOL" % int(kl.dakika))
	await get_tree().process_frame
	var n := 0
	var bas_ms := Time.get_ticks_msec()
	while ana.tekrar.oynuyor and yakala[0]:
		ana.tekrar.gecis.gec_goster(false)
		await RenderingServer.frame_post_draw
		if n % 4 == 0 and kareler.size() < 160:
			var im := get_viewport().get_texture().get_image()
			im.resize(480, int(480.0 * im.get_height() / im.get_width()), Image.INTERPOLATE_BILINEAR)
			im.convert(Image.FORMAT_RGB8)
			kareler.append(im)
		n += 1
	cl.queue_free()
	# kare süresi gerçek oynatma hızından (telefon yavaş çizse de video gerçek hızda oynar)
	var gecikme := clampi(roundi(float(Time.get_ticks_msec() - bas_ms) / maxf(kareler.size(), 1.0) / 10.0), 4, 20)
	# kodlama: arka planda
	var pcl := CanvasLayer.new(); pcl.layer = 30; get_parent().add_child(pcl)
	var pk := PanelContainer.new(); pk.add_theme_stylebox_override("panel", Tema.kutu_stil(Tema.PANEL, 16)); pcl.add_child(pk)
	pk.set_anchors_and_offsets_preset(Control.PRESET_CENTER); pk.custom_minimum_size = Vector2(520, 130)
	var pv := VBoxContainer.new(); pk.add_child(pv)
	var pl := Tema.etiket("Gol videosu hazırlanıyor… %0", 26, Tema.YAZI, false, "Bold"); pv.add_child(pl)
	var pb := ProgressBar.new(); pb.max_value = 1.0; pb.custom_minimum_size = Vector2(480, 24); pb.show_percentage = false; pv.add_child(pb)
	pk.position = (get_viewport().get_visible_rect().size - Vector2(520, 130)) * 0.5
	_video_ilerleme = 0.0
	var sonuc := [PackedByteArray()]
	var gorev := WorkerThreadPool.add_task(func(): sonuc[0] = GifYazici.yaz(kareler, gecikme, func(x): _video_ilerleme = x))
	while not WorkerThreadPool.is_task_completed(gorev):
		pb.value = _video_ilerleme; pl.text = "Gol videosu hazırlanıyor… %%%d" % int(_video_ilerleme * 100.0)
		await get_tree().create_timer(0.1, true).timeout
	WorkerThreadPool.wait_for_task_completion(gorev)
	pcl.queue_free()
	var ad := "SAHA_FUTBOL_gol_%s.gif" % Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	var klasor := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	var yol := klasor.path_join("SAHA FUTBOL").path_join(ad) if klasor != "" else "user://" + ad
	if klasor != "": DirAccess.make_dir_recursive_absolute(klasor.path_join("SAHA FUTBOL"))
	var f := FileAccess.open(yol, FileAccess.WRITE)
	if f == null: yol = "user://" + ad; f = FileAccess.open(yol, FileAccess.WRITE)
	if f: f.store_buffer(sonuc[0]); f.close()
	visible = true
	_bilgi.text = ("Gol videosu kaydedildi: Resimler › SAHA FUTBOL › %s (%d KB). Galeriden WhatsApp'a ya da başka uygulamaya gönderebilirsin." % [ad, sonuc[0].size() / 1024]) if f and not yol.begins_with("user://") else ("Gol videosu kaydedildi (uygulama klasörü): " + ad if f else "Gol videosu kaydedilemedi.")
	son_video = yol

var son_video := ""

# Sonuç metni WhatsApp paylaşımıyla (yüklü değilse tarayıcıda) açılır
func _paylas(m: Mac):
	var gol := []
	for o in m.olaylar:
		if o[1] == "gol": gol.append("%d' %s (%s)" % [o[0], o[3], ana.kisa_ad(o[2])])
	var metin := "SAHA FUTBOL · %s %d - %d %s%s" % [ana.takim_adi(1), m.skor[1], m.skor[-1], ana.takim_adi(-1), ("\nGoller: " + ", ".join(gol)) if not gol.is_empty() else ""]
	OS.shell_open("https://wa.me/?text=" + metin.uri_encode())

# Arkadaş maçı rövanşı: menüye dönülür ve aynı arkadaşa yeni davet gider
func _rovans():
	var rakip: String = str(Ayar.mac.get("dep_ad" if ana.ag_rol() == "ev" else "ev_ad", ""))
	Ayar.mac["donus_sekmesi"] = "arkadas"; Ayar.mac["rovans"] = rakip
	ana.ust_menu()
