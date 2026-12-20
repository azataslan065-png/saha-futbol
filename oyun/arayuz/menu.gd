# Ana menü (istem §6): alt sekmeler Lig · Arkadaş maçı · Takım · Antrenman · Ayarlar; Lig sekmesinde açılır.
# Arkada oyunun arka plan teması (ArkaPlan, tur 0). Üst çubukta kullanıcı adı, SL bakiyesi, bildirim zili.
extends Node3D
const Dokunmatik = preload("res://arayuz/dokunmatik.gd")

const Isik = preload("res://dunya/isik.gd")
const Saha = preload("res://dunya/saha.gd")
const Stadyum = preload("res://dunya/stadyum.gd")

var ui: Control
var icerik: VBoxContainer
var sekme_dugmeleri := {}
var secili := "ana"
var _t := 0.0
var _katman: Control
var _kaydirici: ScrollContainer
var _sl_yazi: Label
var _zil_rozet: PanelContainer

# Yeniden tasarım (13 Ara): solda simgeli dikey gezinme rayı, üstte oyuncu kartı (avatar, ad, SL) ve zil, ortada
# kaydırılabilir sayfa. Arkada canlı 3D stadyum; okunurluk için soldan sağa koyulaşan geçiş. Yeni "Ana sayfa":
# sıradaki maç (armalar, VS, OYNA), hızlı maç / arkadaş / antrenman kutucukları, sponsor ve bakiye bilgisi.
const SEKMELER := [["ana", "Ana sayfa", "ev"], ["lig", "Lig", "kupa"], ["arkadas", "Arkadaş", "arkadas"],
	["takim", "Takım", "forma"], ["antrenman", "Antrenman", "koni"], ["ayarlar", "Ayarlar", "ayar"]]

func _ready():
	var ak := CanvasLayer.new(); ak.layer = -1; add_child(ak)          # arka plan teması (stadyum yerine)
	var ap := ArkaPlan.yeni(0); ak.add_child(ap); ap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui_kur()
	sec(Ayar.mac.get("donus_sekmesi", "ana"))
	if str(Ayar.profil.get("takim", "")) == "": _takim_kur.call_deferred()      # (Y8) takımı yoksa önce kurar
	_davet_bekci()
	_durum_bekci()
	Ses.muzik(true)
	Anlatim.dizin_yukle_gerekirse()      # Ses Kaydı kayıtlarının listesi (arka planda)
	_yarim_mac_sor.call_deferred()
	if str(Ayar.mac.get("rovans", "")) != "":                 # maç sonu "Rövanş": aynı arkadaşa yeni davet
		var r: String = Ayar.mac.rovans; Ayar.mac.erase("rovans")
		_davet_gonder.call_deferred(r)

# Uygulama maç sırasında kapandıysa: devam et ya da bırak (lig maçında hükmen)
func _yarim_mac_sor():
	var d := YarimMac.oku()
	if d.is_empty(): return
	var mac: Dictionary = d.get("mac", {})
	var s: Array = d.get("skor", [0, 0])
	var lig := str(mac.get("tur", "")) == "lig"
	var rk := str(mac.get("rakip_adi", ""))
	Tema.onay(self, "Yarım kalan maç", "%s maçın %d-%d sürüyordu (%d. yarı). Kaldığın yerden devam edebilirsin.%s" % [
			(rk + " ile") if rk != "" else "Hazırlık", int(s[0]), int(s[1]), int(d.get("devre", 1)),
			"\nBırakırsan 0-3 hükmen yenik sayılırsın." if lig else ""],
		"Devam et", "Bırak", func():
			Ayar.mac = mac.duplicate(); Ayar.mac["devam"] = true
			Ses.muzik(false); get_tree().change_scene_to_file("res://ana.tscn"),
		func(): YarimMac.hukmen(d, int(s[0]), int(s[1])) if lig else YarimMac.sil())

func _process(dt: float):
	_t += dt

# güvenli alan: menünün kökü çentik / köşe payları kadar içeri çekilir (arka plan 3B sahne kenara kadar görünür)
func _guvenli_uygula():
	if ui == null: return
	var k := Tema.guvenli_kenar()
	ui.offset_left = k.x; ui.offset_top = k.y; ui.offset_right = -k.z; ui.offset_bottom = -k.w
func _ui_kur():
	var cl := CanvasLayer.new(); add_child(cl)
	ui = Control.new(); cl.add_child(ui); ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_guvenli_uygula()
	var gt_z := Timer.new(); gt_z.wait_time = 1.0; gt_z.autostart = true; add_child(gt_z); gt_z.timeout.connect(_guvenli_uygula)
	# okunurluk geçişi: solda biraz daha koyu (arka plan teması kendi tonunda)
	var gec := TextureRect.new(); ui.add_child(gec); gec.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var gt := GradientTexture2D.new(); var gr := Gradient.new()
	gr.set_color(0, Color(0.02, 0.035, 0.06, 0.45)); gr.set_color(1, Color(0.02, 0.035, 0.06, 0.0))
	gt.gradient = gr; gt.fill_from = Vector2(0, 0); gt.fill_to = Vector2(1, 0); gt.width = 64; gt.height = 4
	gec.texture = gt; gec.stretch_mode = TextureRect.STRETCH_SCALE; gec.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var kok := HBoxContainer.new(); ui.add_child(kok); kok.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	kok.add_theme_constant_override("separation", 0)
	# ── sol ray ──
	var ray := PanelContainer.new(); kok.add_child(ray)
	var rs := Tema.kutu_stil(Color(0.015, 0.025, 0.045, 0.92), 0); rs.content_margin_left = 14; rs.content_margin_right = 14
	rs.content_margin_top = 18; rs.border_width_right = 2; rs.border_color = Tema.CIZGI
	ray.add_theme_stylebox_override("panel", rs); ray.custom_minimum_size = Vector2(210, 0)
	var rv := VBoxContainer.new(); rv.add_theme_constant_override("separation", 6); ray.add_child(rv)
	var logo := VBoxContainer.new(); logo.add_theme_constant_override("separation", -14); rv.add_child(logo)
	logo.add_child(Tema.etiket("SAHA", 44, Tema.YAZI, false, "Bold"))
	logo.add_child(Tema.etiket("FUTBOL", 44, Tema.VURGU, false, "Bold"))
	var bosl := Control.new(); bosl.custom_minimum_size = Vector2(0, 14); rv.add_child(bosl)
	for sk in SEKMELER:
		var b := Button.new(); b.custom_minimum_size = Vector2(0, 58); b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text = "      " + sk[1]; b.add_theme_font_size_override("font_size", 26)
		var ik := Simge.yeni(sk[2], 26, Tema.SOLUK); b.add_child(ik); ik.position = Vector2(16, 16)
		b.set_meta("simge", ik)
		b.pressed.connect(func(): Ses.tus(); sec(sk[0]))
		rv.add_child(b); sekme_dugmeleri[sk[0]] = b
	# ── sağ: üst çubuk + sayfa ──
	var sag := VBoxContainer.new(); sag.size_flags_horizontal = Control.SIZE_EXPAND_FILL; kok.add_child(sag)
	sag.add_theme_constant_override("separation", 0)
	var ust := MarginContainer.new(); sag.add_child(ust)
	for k in [["left", 34], ["right", 30], ["top", 14], ["bottom", 4]]: ust.add_theme_constant_override("margin_" + k[0], k[1])
	var uh := HBoxContainer.new(); uh.add_theme_constant_override("separation", 14); ust.add_child(uh)
	var bas_yazi := Tema.etiket("", 30, Tema.YAZI, false, "Bold"); bas_yazi.name = "SayfaBasligi"; uh.add_child(bas_yazi)
	var bos := Control.new(); bos.size_flags_horizontal = Control.SIZE_EXPAND_FILL; uh.add_child(bos)
	# oyuncu kartı
	var pk := Tema.kart(Color(0.06, 0.09, 0.15, 0.9)); uh.add_child(pk)
	(pk.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_top = 6; (pk.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_bottom = 6
	(pk.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_left = 8
	var ph := HBoxContainer.new(); ph.add_theme_constant_override("separation", 12); pk.add_child(ph)
	var ad: String = Ayar.profil.ad if Ayar.profil.ad != "" else "Misafir"
	var av := PanelContainer.new(); av.add_theme_stylebox_override("panel", Tema.kutu_stil(Tema.VURGU, 22)); av.custom_minimum_size = Vector2(44, 44)
	var avh := Tema.etiket(ad.substr(0, 1).to_upper(), 24, Color(0.05, 0.05, 0.06), false, "Bold"); avh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	av.add_child(avh); ph.add_child(av)
	var pv := VBoxContainer.new(); pv.add_theme_constant_override("separation", -6); ph.add_child(pv)
	pv.add_child(Tema.etiket(ad, 24, Tema.YAZI, false, "Bold"))
	pv.add_child(Tema.etiket(Ayar.profil.get("takim", "") if str(Ayar.profil.get("takim", "")) != "" else "Takım seçilmedi", 17, Tema.SOLUK))
	var slh := HBoxContainer.new(); slh.add_theme_constant_override("separation", 6); ph.add_child(slh)
	slh.add_child(Simge.yeni("para", 26, Tema.VURGU))
	_sl_yazi = Tema.etiket("%s" % _sayi(maxi(0, int(Ayar.profil.sl))), 26, Tema.VURGU, false, "Bold"); slh.add_child(_sl_yazi)
	var zil := Button.new(); zil.custom_minimum_size = Vector2(58, 58); uh.add_child(zil)
	var zs := Simge.yeni("zil", 30, Tema.YAZI); zil.add_child(zs); zs.position = Vector2(14, 14)
	zil.pressed.connect(func(): Ses.tus(); _bildirimler())
	var n := Ortak.son_bildirimler().size()
	if n > 0:
		_zil_rozet = Tema.rozet(str(mini(n, 9)), Tema.KIRMIZI, 15, false); zil.add_child(_zil_rozet); _zil_rozet.position = Vector2(36, -4)
	# sayfa
	var orta := MarginContainer.new(); orta.size_flags_vertical = Control.SIZE_EXPAND_FILL; sag.add_child(orta)
	for k in [["left", 34], ["right", 30], ["top", 8], ["bottom", 14]]: orta.add_theme_constant_override("margin_" + k[0], k[1])
	var kay := ScrollContainer.new(); kay.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; orta.add_child(kay)
	kay.scroll_deadzone = 14; _kaydirici = kay
	icerik = VBoxContainer.new(); icerik.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	icerik.add_theme_constant_override("separation", 14); kay.add_child(icerik)

static func _sayi(n: int) -> String:
	var s := str(absi(n)); var r := ""
	while s.length() > 3: r = "." + s.substr(s.length() - 3) + r; s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + r

func sec(ad: String):
	if not sekme_dugmeleri.has(ad): ad = "ana"
	secili = ad
	Ortak.ekran("menü: " + ad)
	for k in sekme_dugmeleri:
		var b: Button = sekme_dugmeleri[k]
		var acik: bool = k == ad
		var st := Tema.kutu_stil(Color(Tema.VURGU, 0.14) if acik else Color(0, 0, 0, 0), 10)
		if acik: st.border_width_left = 4; st.border_color = Tema.VURGU
		for d in ["normal", "hover", "focus", "pressed", "hover_pressed"]: b.add_theme_stylebox_override(d, st)
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(c, Tema.VURGU if acik else Tema.SOLUK)
		var ik: Simge = b.get_meta("simge"); ik.renk = Tema.VURGU if acik else Tema.SOLUK; ik.queue_redraw()
	for sk in SEKMELER:
		if sk[0] == ad: (ui.find_child("SayfaBasligi", true, false) as Label).text = sk[1] if ad != "ana" else "Hoş geldin, " + (Ayar.profil.ad if Ayar.profil.ad != "" else "Misafir")
	for c in icerik.get_children(): c.queue_free()
	_kaydirici.scroll_vertical = 0
	_kaydirma_ayarla.call_deferred()
	match ad:
		"ana": _ana_sayfa()
		"lig": _lig()
		"arkadas": _arkadas()
		"takim": _takim()
		"antrenman": _antrenman()
		"ayarlar": _ayarlar()

# Ayarlar gibi uzun sayfalar parmakla aşağı kaysın: düğmeler, etiketler ve satırlar sürüklemeyi kaydırıcıya geçirir
# (önceden düğme/anahtar/seçim kutuları dokunuşu yutuyor, sayfa kaymıyordu). Kaydırıcı ve yazı kutuları kendisi tutar.
func _kaydirma_ayarla():
	for c in icerik.find_children("*", "Control", true, false):
		if c is Slider or c is LineEdit or c is TextEdit: continue
		(c as Control).mouse_filter = Control.MOUSE_FILTER_PASS
	await get_tree().process_frame
	for c in icerik.find_children("*", "Control", true, false):
		if c is Slider or c is LineEdit or c is TextEdit or c is Simge or c is Simge.Arma: continue
		(c as Control).mouse_filter = Control.MOUSE_FILTER_PASS

# bölüm başlığı: altın çizgi + büyük harf
func _baslik(s_: String):
	if _alt_sayfa:                    # alt sayfa (Transfer, Sponsorlar…): üst başlık da o sayfanın adı olur
		_alt_sayfa = false; (ui.find_child("SayfaBasligi", true, false) as Label).text = s_; return
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10)
	var c := ColorRect.new(); c.color = Tema.VURGU; c.custom_minimum_size = Vector2(5, 26); c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(c); h.add_child(Tema.etiket(s_.to_upper(), 26, Tema.YAZI, false, "Bold"))
	icerik.add_child(h)
func _not(s_: String): icerik.add_child(Tema.etiket(s_, 21, Tema.SOLUK, true))

# kart içinde dikey kutu
func _kart(ebeveyn: Control = null, renk := Tema.KART) -> VBoxContainer:
	var k := Tema.kart(renk); (ebeveyn if ebeveyn else icerik).add_child(k)
	k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); k.add_child(v)
	return v

# dokunulabilir kutucuk: simge, başlık, alt yazı (kartın tamamı düğme)
func _kutucuk(ebeveyn: Control, simge: String, renk: Color, baslik: String, alt: String, f: Callable) -> Button:
	var b := Button.new(); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.custom_minimum_size = Vector2(0, 150)
	var st := Tema.kutu_stil(Tema.KART, 16, Tema.CIZGI); var st2 := Tema.kutu_stil(Tema.KART.lightened(0.08), 16, Color(renk, 0.8))
	for d in ["normal", "hover", "focus"]: b.add_theme_stylebox_override(d, st)
	b.add_theme_stylebox_override("pressed", st2); b.add_theme_stylebox_override("hover_pressed", st2)
	b.pressed.connect(func(): Ses.tus(); f.call())
	var m := MarginContainer.new(); b.add_child(m); m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for k in [["left", 20], ["right", 16], ["top", 16], ["bottom", 14]]: m.add_theme_constant_override("margin_" + k[0], k[1])
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 2); m.add_child(v); v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dairek := PanelContainer.new(); dairek.add_theme_stylebox_override("panel", Tema.kutu_stil(Color(renk, 0.18), 24))
	dairek.custom_minimum_size = Vector2(50, 50); dairek.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var sm := Simge.yeni(simge, 28, renk); dairek.add_child(sm); v.add_child(dairek)
	var bs := Control.new(); bs.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(bs)
	v.add_child(Tema.etiket(baslik, 28, Tema.YAZI, false, "Bold"))
	v.add_child(Tema.etiket(alt, 18, Tema.SOLUK))
	for c in v.find_children("*", "Control", true, false): (c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	ebeveyn.add_child(b)
	return b

func _takim_karti(ad: String, ev: bool) -> VBoxContainer:
	var v := VBoxContainer.new(); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_theme_constant_override("separation", 6)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tk := Takimlar.bul(ad)
	if tk.is_empty(): tk = {"forma": Color(0.4, 0.45, 0.5), "sort": Color.WHITE, "kisa": ad.substr(0, 3).to_upper()}
	var arma := Simge.Arma.yeni(tk, 86); arma.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.add_child(arma)
	var l := Tema.etiket(ad, 24, Tema.YAZI, false, "Bold"); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l)
	var l2 := Tema.etiket("İÇ SAHA" if ev else "DEPLASMAN", 15, Tema.SOLUK, false, "Bold"); l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l2)
	return v

# ───────── ANA SAYFA ─────────
func _ana_sayfa():
	var takim: String = Ayar.profil.takim
	if takim != "" and Kariyer.kovuldu():                  # görevden alındın: teklif seçmeden maç oynanmaz
		_kariyer_teklif_karti(true)
		return
	var m := Lig.siradaki(takim) if takim != "" else {}
	# Z20: üstte iki sütun — solda sıradaki maç (geniş), sağda kulüp durumu
	var ust2 := HBoxContainer.new(); ust2.add_theme_constant_override("separation", 14); icerik.add_child(ust2)
	var kv := _kart(ust2, Color(0.07, 0.1, 0.17, 0.94))
	kv.get_parent().size_flags_stretch_ratio = 2.0
	if takim != "": _kulup_durumu(ust2, takim)
	var ust := HBoxContainer.new(); kv.add_child(ust)
	ust.add_child(Tema.ust_yazi(("Sıradaki maç · Lig · %d. hafta" % int(m.get("hafta", 1))) if not m.is_empty() else "Hazırlık maçı", Tema.VURGU))
	var bs := Control.new(); bs.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ust.add_child(bs)
	ust.add_child(Tema.ust_yazi("Sezon %d" % Lig.sezon()))
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); kv.add_child(h)
	var ev_ad: String; var dep_ad: String
	if not m.is_empty(): ev_ad = m.ev; dep_ad = m.dep
	else:
		ev_ad = takim if takim != "" else Takimlar.liste()[0].ad
		dep_ad = _rastgele_rakip(ev_ad)
	h.add_child(_takim_karti(ev_ad, true))
	var vs := VBoxContainer.new(); vs.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(vs)
	var vl := Tema.etiket("VS", 46, Tema.VURGU, false, "Bold"); vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; vs.add_child(vl)
	h.add_child(_takim_karti(dep_ad, false))
	var oyna := Tema.dugme("OYNA", func():
		if takim == "": sec("lig"); return
		if m.is_empty(): mac_baslat("serbest", {"rakip_adi": dep_ad})
		else:
			var rakip: String = m.dep if m.ev == takim else m.ev
			mac_baslat("lig", {"rakip_adi": rakip, "fikstur_id": str(m.id), "ev_sahibi": m.ev == takim}), true, 32)
	oyna.custom_minimum_size = Vector2(0, 66)
	kv.add_child(oyna)
	# Z20: kutucuklar — 4 sütunluk ızgara, eşit boy (oyna · kulüp · dünya)
	var g := GridContainer.new(); g.columns = 4; g.add_theme_constant_override("h_separation", 14); g.add_theme_constant_override("v_separation", 14); icerik.add_child(g)
	var spl := Sponsorluk.hepsi()
	var tek := sponsor_teklifleri().size()
	for d in [["top", Tema.KIRMIZI, "Hızlı maç", "Yapay zekâya karşı", func(): mac_baslat("serbest", {"rakip_adi": _rastgele_rakip(takim)})],
			["arkadas", Tema.VURGU2, "Arkadaşla oyna", "Davet · turnuva · lig", func(): sec("arkadas")],
			["koni", Tema.MAVI, "Antrenman", "15 çalışma modu", func(): sec("antrenman")],
			["kupa", Tema.VURGU, "Lig ve kupa", "Tablo · istatistik", func(): sec("lig")],
			["ev", Tema.YESIL, "Stadyum", "%d. seviye · tesisler" % Tesis.seviye(), _stadyum_sayfasi],
			["transfer", Color(0.75, 0.45, 1.0), "Transfer", "Satın al · kirala", _transfer],
			["sponsor", Tema.VURGU, "Sponsor", ("%d aktif" % spl.size() + (" · %d teklif" % tek if tek > 0 else "")) if not spl.is_empty() else ("%d yeni teklif" % tek if tek > 0 else "Teklif yok"), _sponsorlar],
			["siralama", Color(0.3, 0.85, 0.95), "Sıralama", "Oyuncu puanları", _siralama],
			["kutlama", Memnuniyet.durum()[2], "Taraftar", "%s · %d/100" % [Memnuniyet.durum()[1], roundi(Memnuniyet.deger())], _taraftar_sayfasi],
			["kalkan", Color(1.0, 0.78, 0.3), "Müze ve tarih", "%d kupa · rekorlar" % Muze.kupalar().size(), _muze_sayfasi],
			["para", Color(0.35, 0.85, 0.6), "Kulüp yönetimi", ("Yönetim kurulu toplantısı!" if Finans.toplanti_bekliyor() else ("Kamp seçimi bekliyor" if Kamp.secilebilir() else "Finans · kamp · milli takım")), _kulup_sayfasi],
			["mesaj", Color(0.6, 0.7, 1.0), "Haberler", ("%d yeni haber" % Haberler.okunmamis()) if Haberler.okunmamis() > 0 else "Manşetler · sosyal medya", func(): _haberler_sayfasi()]]:
		var b := _kutucuk(g, d[0], d[1], d[2], d[3], d[4]); b.custom_minimum_size = Vector2(0, 132)
	_haber_seridi()

# ── Taraftar: memnuniyet (iyisiyle kötüsüyle) ve ezeli rakip (2026-12-20) ──
func _taraftar_sayfasi():
	_temizle(); _baslik("Taraftar")
	var d: Array = Memnuniyet.durum(); var v := Memnuniyet.deger()
	var kv := _kart()
	var ust := HBoxContainer.new(); ust.add_theme_constant_override("separation", 18); kv.add_child(ust)
	var sol := VBoxContainer.new(); sol.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ust.add_child(sol)
	sol.add_child(Tema.ust_yazi("Taraftar memnuniyeti", Tema.VURGU))
	sol.add_child(Tema.etiket("%s · %d/100" % [d[1], roundi(v)], 36, d[2], false, "Bold"))
	sol.add_child(Tema.etiket(d[3], 20, Tema.SOLUK, true))
	# gösterge çubuğu: 7 durumun bölgeleri ve şimdiki değer
	var gst := Control.new(); gst.custom_minimum_size = Vector2(0, 46); kv.add_child(gst)
	gst.draw.connect(func():
		var w := gst.size.x; var h := 18.0
		var sinir := [0, 12, 25, 40, 55, 75, 90, 100]
		for i in 7:
			var x0: float = w * float(sinir[i]) / 100.0; var x1: float = w * float(sinir[i + 1]) / 100.0
			var dd: Array = Memnuniyet.DURUMLAR[6 - i]
			gst.draw_rect(Rect2(x0 + 1, 4, x1 - x0 - 2, h), Color(dd[2], 0.85 if v >= sinir[i] and v < sinir[i + 1] else 0.35))
		var px := w * v / 100.0
		gst.draw_colored_polygon(PackedVector2Array([Vector2(px, 24), Vector2(px - 9, 40), Vector2(px + 9, 40)]), Color.WHITE))
	# etkiler
	_baslik("Şu anki etkiler")
	var ev := _kart()
	var etkiler := []
	var dc := Memnuniyet.doluluk_carpani(); var mc := Memnuniyet.magaza_carpani()
	etkiler.append(["Stat doluluğu", ("yüzde %+d" % roundi((dc - 1.0) * 100.0)) if absf(dc - 1.0) > 0.01 else "normal", dc >= 1.0])
	etkiler.append(["Mağaza satışları", ("yüzde %+d" % roundi((mc - 1.0) * 100.0)) if absf(mc - 1.0) > 0.01 else "normal", mc >= 1.0])
	etkiler.append(["Tribün coşkusu", "yüzde %d" % roundi(Memnuniyet.cosku_carpani() * 100.0), Memnuniyet.cosku_carpani() >= 1.0])
	if Memnuniyet.her_mac_koreo(): etkiler.append(["Koreografi", "her iç saha maçında", true])
	if Memnuniyet.islik(): etkiler.append(["Islık ve yuhalama", "iç sahada gol yiyince", false])
	if Memnuniyet.protesto(): etkiler.append(["Protesto", "pankart ve beyaz mendiller, yönetim güveni düşüyor", false])
	if v >= 75.0: etkiler.append(["Takım morali", "her maç artıyor", true])
	elif v < 40.0: etkiler.append(["Takım morali", "her maç düşüyor", false])
	for e in etkiler:
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); ev.add_child(h)
		h.add_child(Tema.rozet("İYİ" if e[2] else "KÖTÜ", Tema.YESIL if e[2] else Tema.KIRMIZI, 14, e[2]))
		var a := Tema.etiket(str(e[0]), 21, Tema.YAZI, false, "Bold"); a.custom_minimum_size.x = 260; h.add_child(a)
		h.add_child(Tema.etiket(str(e[1]), 21, Tema.SOLUK, true))
	ev.add_child(Tema.etiket("Neler etkiler: maç sonuçları (derbide iki kat), seriler, bilet ve mağaza fiyatları, kupadan elenme ve kupa kazanma, şampiyonluk ya da küme düşme, sezon hedefi, yıldız oyuncu satışı ya da yıldız transferi, basın toplantısındaki sözlerin, stadyum büyütme.", 18, Tema.SOLUK, true))
	# son değişimler
	var g: Array = Memnuniyet.veri().get("gecmis", [])
	if not g.is_empty():
		_baslik("Son değişimler")
		var gk := _kart()
		for x in g.slice(0, 12):
			var h2 := HBoxContainer.new(); h2.add_theme_constant_override("separation", 10); gk.add_child(h2)
			var dg := float(x.d)
			var r := Tema.etiket("%+.1f" % dg, 21, Tema.YESIL if dg >= 0.0 else Tema.KIRMIZI, false, "Bold"); r.custom_minimum_size.x = 70; h2.add_child(r)
			var n := Tema.etiket(str(x.neden), 20, Tema.YAZI, true); n.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h2.add_child(n)
			h2.add_child(Tema.etiket("%d · %s" % [roundi(float(x.deger)), Haberler.zaman_yazi(int(x.t))], 17, Tema.SOLUK))
	# ezeli rakip
	_baslik("Ezeli rakip")
	var rv := Rakiplik.veri()
	var rk := _kart()
	var rh := HBoxContainer.new(); rh.add_theme_constant_override("separation", 16); rk.add_child(rh)
	rh.add_child(Simge.Arma.yeni(Takimlar.bul(str(rv.ad)), 72))
	var rs := VBoxContainer.new(); rs.size_flags_horizontal = Control.SIZE_EXPAND_FILL; rh.add_child(rs)
	rs.add_child(Tema.etiket(str(rv.ad), 30, Tema.YAZI, false, "Bold"))
	rs.add_child(Tema.etiket("Rekabet: %d galibiyet · %d beraberlik · %d mağlubiyet · goller %d–%d" % [int(rv.g), int(rv.b), int(rv.m), int(rv.attik), int(rv.yedik)], 20, Tema.SOLUK, true))
	if not rv.en_buyuk.is_empty(): rs.add_child(Tema.etiket("En farklı galibiyet: %d-%d (sezon %d)" % [int(rv.en_buyuk.attik), int(rv.en_buyuk.yedik), int(rv.en_buyuk.sezon)], 19, Tema.YESIL))
	if not rv.en_agir.is_empty(): rs.add_child(Tema.etiket("En ağır yenilgi: %d-%d (sezon %d)" % [int(rv.en_agir.attik), int(rv.en_agir.yedik), int(rv.en_agir.sezon)], 19, Tema.KIRMIZI))
	var sm: Array = rv.get("maclar", [])
	if not sm.is_empty():
		var hs := HBoxContainer.new(); hs.add_theme_constant_override("separation", 6); rs.add_child(hs)
		hs.add_child(Tema.etiket("Son maçlar:", 18, Tema.SOLUK))
		for x in sm.slice(0, 8):
			var sn := "G" if int(x.attik) > int(x.yedik) else ("B" if int(x.attik) == int(x.yedik) else "M")
			hs.add_child(Tema.rozet("%s %d-%d" % [sn, int(x.attik), int(x.yedik)], {"G": Tema.YESIL, "B": Tema.SOLUK, "M": Tema.KIRMIZI}[sn], 14, sn != "M"))
	rk.add_child(Tema.etiket("Ezeli rakiple her resmî maç derbidir: tribün daha coşkulu ve koreografili, maç daha sert geçer; taraftar memnuniyetine ve takım moraline etkisi iki kat.", 18, Tema.SOLUK, true))
	var db := Tema.dugme("Ezeli rakibi değiştir" if Rakiplik.degistirebilir() else "Bu sezon değiştirildi", func():
		var adlar: Array = Lig.takimlar().filter(func(x): return x != str(Ayar.profil.get("takim", "")) and x != str(rv.ad))
		_liste_sec("Yeni ezeli rakip (sezonda bir kez; rekabet geçmişi sıfırlanır)", adlar, func(i):
			var hata := Rakiplik.sec(adlar[i])
			if hata != "": _mesaj("Olmadı", hata)
			_taraftar_sayfasi()), false, 19)
	db.disabled = not Rakiplik.degistirebilir(); rk.add_child(db)
	icerik.add_child(Tema.dugme("‹ Ana sayfa", func(): sec("ana"), false, 20))

# ── Kulüp yönetimi (2026-12-20): finans, yönetim kurulu, kamp ve hazırlık turnuvası, milli takım, hakemler ──
func _kulup_sayfasi():
	_temizle(); _baslik("Kulüp yönetimi")
	if Finans.toplanti_bekliyor(): _yonetim_kurulu_penceresi()
	var f := Finans.veri()
	# finans özeti
	var oz := Finans.sezon_ozet()
	var kv := _kart()
	var ust := HBoxContainer.new(); ust.add_theme_constant_override("separation", 24); kv.add_child(ust)
	for x in [["Kasa", "%s SL" % _sayi(int(Ayar.profil.sl)), Tema.VURGU], ["Bu sezon gelir", "+%s SL" % _sayi(int(oz.gelir)), Tema.YESIL], ["Bu sezon gider", "%s SL" % _sayi(int(oz.gider)), Tema.KIRMIZI],
			["Transfer bütçesi", "%s / %s SL" % [_sayi(Finans.kalan_butce()), _sayi(int(f.transfer_butce))], Tema.YAZI]]:
		var b := VBoxContainer.new(); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ust.add_child(b)
		b.add_child(Tema.ust_yazi(x[0])); b.add_child(Tema.etiket(x[1], 26, x[2], false, "Bold"))
	# maaş tavanı çubuğu
	var mk := Finans.maas_kullanim(); var tv := maxi(1, Finans.tavan())
	kv.add_child(Tema.etiket("Maaşlar: maç başına %d SL / tavan %d SL" % [mk, tv], 20, Tema.YAZI))
	var cb := ProgressBar.new(); cb.max_value = tv; cb.value = mk; cb.show_percentage = false; cb.custom_minimum_size = Vector2(0, 14); kv.add_child(cb)
	# kredi
	var kr := Finans.kredi()
	_baslik("Banka kredisi")
	var kk := _kart()
	if kr.is_empty():
		kk.add_child(Tema.etiket("Aktif kredin yok. Kredi alırsan para hemen kasaya girer; her resmî maçtan sonra taksit ödenir.", 19, Tema.SOLUK, true))
		var kh := HBoxContainer.new(); kh.add_theme_constant_override("separation", 10); kk.add_child(kh)
		for i in Finans.KREDILER.size():
			var k: Array = Finans.KREDILER[i]
			var b2 := Tema.dugme("%s SL · faiz yüzde %d · %d taksit" % [_sayi(int(k[0])), roundi(float(k[1]) * 100.0), int(k[2])], func():
				Tema.onay(self, "Kredi", "%s SL kredi alınsın mı? Toplam geri ödeme %s SL; kredi varken yönetim kurulu daha temkinli davranır." % [_sayi(int(k[0])), _sayi(int(k[0] * (1.0 + k[1])))], "Al", "Vazgeç", func():
					var h := Finans.kredi_al(i)
					if h != "": _mesaj("Olmadı", h)
					_kulup_sayfasi()), false, 18)
			b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL; kh.add_child(b2)
	else:
		kk.add_child(Tema.etiket("Kalan borç %s SL · maç başına taksit %s SL (faiz yüzde %d)" % [_sayi(int(kr.kalan)), _sayi(int(kr.taksit)), roundi(float(kr.faiz) * 100.0)], 21, Tema.KIRMIZI, true, "Bold"))
		kk.add_child(Tema.dugme("Krediyi şimdi kapat · %s SL" % _sayi(int(kr.kalan)), func():
			var h := Finans.kredi_kapat()
			if h != "": _mesaj("Olmadı", h)
			_kulup_sayfasi(), false, 19))
	# yönetim kurulu
	_baslik("Yönetim kurulu")
	var yk := _kart()
	var t: Dictionary = f.get("toplanti", {})
	yk.add_child(Tema.etiket("Kurulun havası: %d/100 (yönetim güveni, taraftar, kasa ve borca göre)" % roundi(Finans.kurul_havasi()), 20, Tema.YAZI, true))
	if not t.is_empty():
		yk.add_child(Tema.etiket("Son toplantı (sezon %d): %s" % [int(t.sezon), t.cevap], 20, Tema.YESIL if t.olumlu else Tema.KIRMIZI, true))
		yk.add_child(Tema.etiket("Kurulun beklentisi: " + ", ".join(t.get("talepler", [])), 19, Tema.SOLUK, true))
	yk.add_child(Tema.etiket("Kurul her sezon başında ve 17. haftadan sonra toplanır.", 18, Tema.SOLUK, true))
	# kamp ve hazırlık turnuvası
	_baslik("Sezon öncesi kamp")
	var km := _kart(); var kp := Kamp.veri()
	if Kamp.secilebilir():
		km.add_child(Tema.etiket("Sezon başlamadan kamp yerini seç: moral ve ilk 6 resmî maç için kondisyon üstünlüğü verir; kampın sonunda hazırlık turnuvası oynanır.", 19, Tema.SOLUK, true))
		var gr := GridContainer.new(); gr.columns = 3; gr.add_theme_constant_override("h_separation", 10); gr.add_theme_constant_override("v_separation", 10); km.add_child(gr)
		for y in Kamp.YERLER:
			var d: Dictionary = Kamp.YERLER[y]
			var b3 := Tema.dugme("%s · %s SL\nmoral +%d · kondisyon +yüzde %d" % [d.ad, _sayi(int(d.fiyat)), int(d.moral), roundi(float(d.form) * 100.0)], func():
				var h := Kamp.sec(y)
				if h != "": _mesaj("Olmadı", h)
				_kulup_sayfasi(), false, 17)
			b3.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b3.custom_minimum_size = Vector2(0, 74); b3.tooltip_text = d.anlat; gr.add_child(b3)
	elif str(kp.yer) != "":
		var d2: Dictionary = Kamp.YERLER[kp.yer]
		km.add_child(Tema.etiket("Kamp: %s · kondisyon üstünlüğü %d resmî maç daha sürer" % [d2.ad, int(kp.kalan)], 21, Tema.YAZI, true, "Bold"))
		var tr: Dictionary = kp.get("turnuva", {})
		if not tr.is_empty():
			km.add_child(Tema.etiket("%s · rakipler: %s%s" % [tr.ad, ", ".join(tr.rakipler), (" · sonuç: " + str(tr.sonuc)) if str(tr.sonuc) != "" else ""], 19, Tema.SOLUK, true))
			var sm := Kamp.siradaki_mac()
			if not sm.is_empty():
				km.add_child(Tema.dugme("%s %s · %s ile oyna" % [tr.ad, "FİNALİ" if sm.final else "yarı finali", sm.rakip], func():
					mac_baslat("serbest", {"rakip_adi": sm.rakip, "hazirlik": true, "final": sm.final, "turnuva_adi": sm.ad, "ev_sahibi": true}), true, 21))
	else: km.add_child(Tema.etiket("Bu sezon kamp yapılmadı (kamp yalnız ilk lig maçından önce seçilebilir).", 19, Tema.SOLUK, true))
	# milli takım
	_baslik("Milli takım")
	var mt := _kart()
	var mg: Array = Milli.veri().get("gecmis", [])
	mt.add_child(Tema.etiket("Milli aralar: lig %s. haftalardan sonra. Formdaki güçlü oyuncuların çağrılır: moral ve piyasa değeri artar, sakatlanma riski vardır." % ", ".join(Milli.ARALAR.map(func(x): return str(x))), 19, Tema.SOLUK, true))
	for x in mg.slice(0, 6):
		mt.add_child(Tema.etiket("Sezon %d, %d. hafta · Türkiye %d-%d %s · %s%s" % [int(x.sezon), int(x.hafta), int(x.skor[0]), int(x.skor[1]), x.rakip, ", ".join(x.cagrilanlar), (" · sakat: " + ", ".join(x.sakat)) if not (x.sakat as Array).is_empty() else ""], 19, Tema.YAZI, true))
	# hakemler
	_baslik("Hakemler")
	var hk := _kart()
	var hg := GridContainer.new(); hg.columns = 4; hg.add_theme_constant_override("h_separation", 18); hk.add_child(hg)
	for b4 in ["Hakem", "Tarz", "Maçların", "Kart ort."]: hg.add_child(Tema.etiket(b4, 17, Tema.SOLUK, false, "Bold"))
	for h in HakemKadrosu.HAKEMLER:
		var st := HakemKadrosu.istatistik(h.ad)
		hg.add_child(Tema.etiket(h.ad, 19, Tema.YAZI, false, "Bold"))
		hg.add_child(Tema.etiket(HakemKadrosu.tarif(h).get_slice(" · ", 1) + " · " + h.unvan, 18, Tema.SOLUK))
		hg.add_child(Tema.etiket(str(int(st.mac)), 18))
		hg.add_child(Tema.etiket(("%.1f" % (float(st.kart) / float(st.mac))) if int(st.mac) > 0 else "—", 18))
	# defter
	_baslik("Gelir-gider defteri")
	var df := _kart()
	var dl: Array = f.get("defter", [])
	if dl.is_empty(): df.add_child(Tema.etiket("Henüz kayıt yok.", 19, Tema.SOLUK))
	for x in dl.slice(0, 25):
		var h2 := HBoxContainer.new(); df.add_child(h2)
		var a := Tema.etiket(str(x.kalem), 19, Tema.YAZI); a.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h2.add_child(a)
		h2.add_child(Tema.etiket(("+" if int(x.tutar) > 0 else "") + _sayi(int(x.tutar)) + " SL", 19, Tema.YESIL if int(x.tutar) > 0 else Tema.KIRMIZI, false, "Bold"))
	icerik.add_child(Tema.dugme("‹ Ana sayfa", func(): sec("ana"), false, 20))

# Yönetim kurulu toplantısı: kurul bütçeyi ve maaş tavanını belirler; kullanıcı bir talepte bulunur
func _yonetim_kurulu_penceresi():
	var cl := CanvasLayer.new(); cl.layer = 80; add_child(cl)
	var ort := ColorRect.new(); ort.color = Color(0, 0, 0, 0.7); cl.add_child(ort); ort.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := Tema.panel(); cl.add_child(p); p.custom_minimum_size = Vector2(860, 0)
	p.position = Vector2((get_viewport().get_visible_rect().size.x - 860) * 0.5, 60)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); p.add_child(v)
	v.add_child(Tema.etiket("YÖNETİM KURULU TOPLANTISI", 28, Tema.VURGU, false, "Bold"))
	var hava := Finans.kurul_havasi()
	v.add_child(Tema.etiket("Başkan: \"Hocam, %s. Önerimiz: transfer bütçesi %s SL, maaş tavanı maç başına %d SL. Sizin bir talebiniz var mı?\"" % [
		"sonuçlardan memnunuz" if hava >= 60.0 else ("durum kritik, dikkatli olmalıyız" if hava < 35.0 else "beklentimiz yüksek"), _sayi(Finans.onerilen_butce()), Finans.onerilen_tavan()], 21, Tema.YAZI, true))
	v.add_child(Tema.etiket("Kurulun havası %d/100 — talebinin kabul şansı buna bağlı." % roundi(hava), 18, Tema.SOLUK, true))
	for d in [["butce", "Transfer bütçesini artırın"], ["tavan", "Maaş tavanını yükseltin"], ["stadyum", "Stadyum büyütmesine destek verin"], ["yok", "Önerinizi kabul ediyorum"]]:
		v.add_child(Tema.dugme(d[1], func():
			var r := Finans.toplanti_yap(d[0])
			cl.queue_free()
			_mesaj("Toplantı sonucu", "%s\nTransfer bütçesi: %s SL · Maaş tavanı: %d SL" % [r[1], _sayi(int(Finans.veri().transfer_butce)), Finans.tavan()])
			_kulup_sayfasi(), d[0] == "yok", 20))

# ── Kupa müzesi ve kulüp tarihi (2026-12-20) ──
func _muze_sayfasi():
	_temizle(); _baslik("Kupa müzesi")
	var mv := Muze.veri()
	var tk := Takimlar.bul(str(Ayar.profil.get("takim", "")))
	var vit := MuzeVitrin.new(); icerik.add_child(vit)
	vit.kur(Muze.kupalar(), tk.get("forma", Tema.VURGU) if not tk.is_empty() else Tema.VURGU)
	var kv := _kart()
	var kh := HBoxContainer.new(); kh.add_theme_constant_override("separation", 10); kv.add_child(kh)
	for t in Muze.KUPA_TURLERI:
		var n := Muze.kupa_sayisi(t)
		kh.add_child(Tema.rozet("%s × %d" % [Muze.KUPA_TURLERI[t][0], n], Muze.KUPA_TURLERI[t][1] if n > 0 else Color(0.4, 0.42, 0.48), 15, n > 0))
	kv.add_child(Tema.etiket("Vitrini parmağınla sağa sola kaydırabilirsin. Kazanılmamış kupalar yarı saydam durur.", 17, Tema.SOLUK, true))
	# kulüp tarihi
	_baslik("Kulüp tarihi")
	var tt: Dictionary = mv.toplam
	var tv := _kart()
	tv.add_child(Tema.etiket("İlk sezon: %d · Resmî maç: %d · %d galibiyet, %d beraberlik, %d mağlubiyet · Goller %d–%d" % [int(mv.get("kurulus", 1)), int(tt.mac), int(tt.g), int(tt.b), int(tt.m), int(tt.a), int(tt.y)], 21, Tema.YAZI, true))
	var ar: Array = mv.arsiv
	if ar.is_empty(): tv.add_child(Tema.etiket("Sezon arşivi ilk sezon bitince dolmaya başlar.", 19, Tema.SOLUK, true))
	else:
		var gr := GridContainer.new(); gr.columns = 7; gr.add_theme_constant_override("h_separation", 18); tv.add_child(gr)
		for b in ["Sezon", "Lig", "Sıra", "Puan", "G-B-M", "Kupa / Avrupa", "Golcü"]: gr.add_child(Tema.etiket(b, 17, Tema.SOLUK, false, "Bold"))
		for i in range(ar.size() - 1, -1, -1):
			var x: Dictionary = ar[i]
			for c in [str(x.sezon), str(x.lig), "%d." % int(x.sira), str(x.get("puan", "-")), "%s-%s-%s" % [x.get("g", "-"), x.get("b", "-"), x.get("m", "-")],
					" / ".join([str(x.get("kupa", "")), str(x.get("avrupa", ""))].filter(func(q): return q != "")), str(x.get("golcu", "-"))]:
				gr.add_child(Tema.etiket(c if c != "" else "-", 18, Tema.VURGU if int(x.sira) == 1 else Tema.YAZI))
	# rekorlar
	_baslik("Kulüp rekorları")
	var rkv := _kart()
	var r: Dictionary = mv.rekor
	var rek := [["farkli_g", "En farklı galibiyet", func(x): return "%d-%d %s (sezon %d)" % [int(x.attik), int(x.yedik), x.rakip, int(x.sezon)]],
		["agir_m", "En ağır yenilgi", func(x): return "%d-%d %s (sezon %d)" % [int(x.attik), int(x.yedik), x.rakip, int(x.sezon)]],
		["gollu", "En gollü maç", func(x): return "%d-%d %s (sezon %d)" % [int(x.attik), int(x.yedik), x.rakip, int(x.sezon)]],
		["yenilmezlik", "En uzun yenilmezlik", func(x): return "%d maç (sezon %d)" % [int(x.deger), int(x.sezon)]],
		["galibiyet_seri", "En uzun galibiyet serisi", func(x): return "%d maç (sezon %d)" % [int(x.deger), int(x.sezon)]],
		["sezon_puan", "Bir sezonda en çok puan", func(x): return "%d (sezon %d)" % [int(x.deger), int(x.sezon)]],
		["sezon_gol", "Bir sezonda en çok gol", func(x): return "%d (sezon %d)" % [int(x.deger), int(x.sezon)]],
		["tek_mac_gol", "Bir maçta en çok gol (oyuncu)", func(x): return "%s · %d gol · %s (sezon %d)" % [x.oyuncu, int(x.deger), x.rakip, int(x.sezon)]]]
	var var_mi := false
	for x in rek:
		if not r.has(x[0]): continue
		var_mi = true
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); rkv.add_child(h)
		var a := Tema.etiket(x[1], 20, Tema.SOLUK); a.custom_minimum_size.x = 320; h.add_child(a)
		h.add_child(Tema.etiket(x[2].call(r[x[0]]), 20, Tema.YAZI, true, "Bold"))
	if not var_mi: rkv.add_child(Tema.etiket("Resmî maçlar oynadıkça rekorlar burada birikir.", 19, Tema.SOLUK, true))
	# efsaneler
	_baslik("Kulüp efsaneleri")
	var ef := HBoxContainer.new(); ef.add_theme_constant_override("separation", 14); icerik.add_child(ef)
	for alan in [["gol", "Tüm zamanların golcüleri"], ["mac", "En çok maça çıkanlar"], ["asist", "Asist kralları"], ["adam", "Maçın adamı"]]:
		var k := _kart(ef); k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		k.add_child(Tema.ust_yazi(alan[1], Tema.VURGU))
		var l := Muze.efsaneler(alan[0], 8)
		if l.is_empty(): k.add_child(Tema.etiket("—", 18, Tema.SOLUK))
		for i in l.size():
			k.add_child(Tema.etiket("%d. %s · %d" % [i + 1, l[i][0], int(l[i][1].get(alan[0], 0))], 18, Tema.VURGU if i == 0 else Tema.YAZI))
	icerik.add_child(Tema.dugme("‹ Ana sayfa", func(): sec("ana"), false, 20))

# ── Haberler ve sosyal medya (2026-12-19) ──
func _haber_seridi():
	var l := Haberler.liste()
	if l.is_empty(): return
	var kv := _kart()
	var ust := HBoxContainer.new(); ust.add_theme_constant_override("separation", 10); kv.add_child(ust)
	ust.add_child(Tema.ust_yazi("Haberler · sosyal medya", Tema.VURGU))
	var ok_ := Haberler.okunmamis()
	if ok_ > 0:
		var rz := Tema.rozet("%d yeni" % ok_, Tema.KIRMIZI, 15, false); rz.size_flags_vertical = Control.SIZE_SHRINK_CENTER; ust.add_child(rz)
	var bs := Control.new(); bs.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ust.add_child(bs)
	ust.add_child(Tema.dugme("Tümü ›", func(): _haberler_sayfasi(), false, 18))
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); kv.add_child(h)
	var secilen := []
	var m := Haberler.liste("manset"); var so := Haberler.liste("sosyal")
	if m.size() > 0: secilen.append(m[0])
	if m.size() > 1: secilen.append(m[1])
	if so.size() > 0: secilen.append(so[0])
	for x in secilen:
		var c := PanelContainer.new(); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var st := Tema.kutu_stil(Color(1, 1, 1, 0.04), 10); st.content_margin_left = 12; st.content_margin_right = 12; st.content_margin_top = 8; st.content_margin_bottom = 8
		c.add_theme_stylebox_override("panel", st); h.add_child(c)
		var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 2); c.add_child(v)
		if str(x.tur) == "sosyal":
			v.add_child(Tema.etiket(str(x.kaynak), 16, Tema.MAVI, false, "Bold"))
			var t := Tema.etiket(str(x.metin), 19, Tema.YAZI, true); t.max_lines_visible = 2; v.add_child(t)
		else:
			v.add_child(Tema.etiket("%s · %s" % [x.get("kaynak", ""), Haberler.zaman_yazi(int(x.z))], 15, Tema.SOLUK))
			var t2 := Tema.etiket(str(x.baslik), 21, Tema.YAZI, true, "Bold"); t2.max_lines_visible = 2; v.add_child(t2)
		_dokunulur(c, func(): _haberler_sayfasi("sosyal" if str(x.tur) == "sosyal" else "manset"))

var _haber_sekme := "manset"
func _haberler_sayfasi(sekme := ""):
	if sekme != "": _haber_sekme = sekme
	_temizle(); _baslik("Haberler")
	var ust := HBoxContainer.new(); ust.add_theme_constant_override("separation", 8); icerik.add_child(ust)
	for d in [["manset", "Manşetler"], ["sosyal", "Sosyal medya"]]:
		var b := Tema.dugme(d[1], func(): _haberler_sayfasi(d[0]), d[0] == _haber_sekme, 20)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.custom_minimum_size = Vector2(0, 50); ust.add_child(b)
	var l := Haberler.liste(_haber_sekme)
	if l.is_empty(): _not("Henüz haber yok. Maç oynadıkça, basın toplantısı yaptıkça ve transfer yaptıkça haberler burada çıkar.")
	var son := int(Ayar.profil.get("haber_okunan", 0))
	for x in l.slice(0, 40):
		var yeni: bool = int(x.id) > son
		if _haber_sekme == "sosyal": _sosyal_karti(x, yeni)
		else: _manset_karti(x, yeni)
	Haberler.okundu()
	icerik.add_child(Tema.dugme("‹ Ana sayfa", func(): sec("ana"), false, 20))

func _manset_karti(x: Dictionary, yeni: bool):
	var kv := _kart()
	var ust := HBoxContainer.new(); ust.add_theme_constant_override("separation", 8); kv.add_child(ust)
	var renk: Color = {"manset": Tema.VURGU, "basin": Tema.KIRMIZI, "transfer": Color(0.75, 0.45, 1.0), "kulup": Tema.YESIL}.get(str(x.tur), Tema.VURGU)
	ust.add_child(Tema.rozet(str(x.get("etiket", "Haber")).to_upper(), renk, 14))
	if yeni: ust.add_child(Tema.rozet("YENİ", Tema.KIRMIZI, 14, false))
	ust.add_child(Tema.etiket("%s · %s" % [x.get("kaynak", ""), Haberler.zaman_yazi(int(x.z))], 16, Tema.SOLUK))
	kv.add_child(Tema.etiket(str(x.baslik), 28, Tema.YAZI, true, "Bold"))
	if str(x.get("metin", "")) != "": kv.add_child(Tema.etiket(str(x.metin), 20, Tema.SOLUK, true))

func _sosyal_karti(x: Dictionary, yeni: bool):
	var kv := _kart()
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); kv.add_child(h)
	var tk := Takimlar.bul(str(x.get("takim", "")))
	var renk: Color = tk.get("forma", Tema.MAVI) if not tk.is_empty() else Tema.MAVI
	var av := PanelContainer.new(); av.custom_minimum_size = Vector2(52, 52); av.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	av.add_theme_stylebox_override("panel", Tema.kutu_stil(renk, 26, Color(1, 1, 1, 0.3)))
	var harf := Tema.etiket(str(x.kaynak).substr(1, 1).to_upper(), 24, Color.WHITE, false, "Bold"); harf.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; harf.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	av.add_child(harf); h.add_child(av)
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 4); h.add_child(v)
	var ust := HBoxContainer.new(); ust.add_theme_constant_override("separation", 8); v.add_child(ust)
	ust.add_child(Tema.etiket(str(x.kaynak), 19, Tema.YAZI, false, "Bold"))
	if str(x.get("ruh", "")) == "rakip": ust.add_child(Tema.rozet("RAKİP TARAFTAR", Color(0.5, 0.52, 0.58), 13, false))
	if yeni: ust.add_child(Tema.rozet("YENİ", Tema.KIRMIZI, 13, false))
	ust.add_child(Tema.etiket("· " + Haberler.zaman_yazi(int(x.z)), 16, Tema.SOLUK))
	v.add_child(Tema.etiket(str(x.metin), 22, Tema.YAZI, true))
	var alt := HBoxContainer.new(); alt.add_theme_constant_override("separation", 6); v.add_child(alt)
	alt.add_child(Simge.yeni("kalp", 18, Tema.KIRMIZI))
	alt.add_child(Tema.etiket("%s beğeni" % Haberler.begeni_yazi(int(x.get("begeni", 0))), 17, Tema.SOLUK))

# ── Sahada sürükle-bırak kadro ve diziliş ──
func _dizilis_sayfasi():
	_temizle(); _baslik("Diziliş ve ilk 11")
	var k: Array = Kadro.kullanici()
	var dz := str(Ayar.profil.get("dizilis", "4-4-2"))
	var ust := HBoxContainer.new(); ust.add_theme_constant_override("separation", 8); icerik.add_child(ust)
	for d in Dizilis.LISTE.keys():
		var b := Tema.dugme(d, func(): Ayar.profil["dizilis"] = d; Ayar.kaydet(); _dizilis_sayfasi(), d == dz, 20)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ust.add_child(b)
	# rakibe göre öneri
	var takim: String = Ayar.profil.takim
	var sm := Lig.siradaki(takim) if takim != "" else {}
	var oneri := dz
	var oneri_yazi := ""
	if not sm.is_empty():
		var rakip: String = sm.dep if sm.ev == takim else sm.ev
		var fark := Kariyer.guc(rakip) - Kariyer.guc(takim)
		oneri = "5-3-2" if fark > 6 else ("4-2-3-1" if fark > 2 else ("4-3-3" if fark < -4 else "4-4-2"))
		oneri_yazi = "Sıradaki rakip %s (%s): önerilen diziliş %s." % [rakip, "senden güçlü" if fark > 2 else ("senden zayıf" if fark < -4 else "denk"), oneri]
	var oh := HBoxContainer.new(); oh.add_theme_constant_override("separation", 10); icerik.add_child(oh)
	var ol := Tema.etiket(oneri_yazi if oneri_yazi != "" else "Oyuncuyu sürükleyip başka bir oyuncunun üstüne bırak (ya da sırayla iki oyuncuya dokun): yerleri değişir.", 19, Tema.SOLUK, true)
	ol.size_flags_horizontal = Control.SIZE_EXPAND_FILL; oh.add_child(ol)
	var ob := Tema.dugme("Önerilen 11'i diz (%s)" % oneri, func():
		Ayar.profil["dizilis"] = oneri
		var sira := KadroSaha.en_iyi_sira(k, oneri)
		var yeni := []
		for i in sira: yeni.append(k[i])
		Ayar.profil.kadro = yeni; Ayar.kaydet(); _dizilis_sayfasi(), true, 20)
	ob.custom_minimum_size = Vector2(300, 52); oh.add_child(ob)
	var ks := KadroSaha.new(); icerik.add_child(ks); ks.kur(k, dz)
	ks.degisti.connect(func(i, j):
		var x = k[i]; k[i] = k[j]; k[j] = x
		Ayar.profil.kadro = k; Ayar.kaydet(); _dizilis_sayfasi())
	# kaptan ve duran top uzmanları
	var gk := _kart()
	var adlar := []; var nolar := []
	for o in k.slice(0, 11): adlar.append("%d %s %s" % [o.no, o.ad, o.soyad]); nolar.append(int(o.no))
	var kpt := 0
	for i in mini(11, k.size()): if k[i].get("kaptan", false): kpt = i
	var gh := GridContainer.new(); gh.columns = 2; gh.add_theme_constant_override("h_separation", 16); gk.add_child(gh)
	var kc := Tema.secenek("Kaptan", adlar, kpt, func(i):
		for o in k: o["kaptan"] = false
		k[i]["kaptan"] = true; Ayar.profil.kadro = k; Ayar.kaydet(); _dizilis_sayfasi())
	kc.size_flags_horizontal = Control.SIZE_EXPAND_FILL; gh.add_child(kc)
	var uz: Dictionary = Ayar.profil.get("uzman", {})
	for x in [["penalti", "Penaltıcı", ["penalti"]], ["serbest_sag", "Frikikçi", ["serbest_sag", "serbest_sol"]], ["korner_sag", "Kornerci", ["korner_sag", "korner_sol"]]]:
		var sec_i := nolar.find(int(uz.get(x[0], -1)))
		var sc := Tema.secenek(x[1], ["Otomatik"] + adlar, sec_i + 1, func(i):
			for anahtar in x[2]: uz[anahtar] = -1 if i == 0 else nolar[i - 1]
			Ayar.profil["uzman"] = uz; Ayar.kaydet())
		sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL; gh.add_child(sc)
	for h in gh.get_children():                            # dar sayfa: etiket ve seçim kutusu küçültülür
		(h.get_child(0) as Control).custom_minimum_size.x = 120
		(h.get_child(1) as Control).custom_minimum_size.x = 230
	icerik.add_child(Tema.dugme("‹ Takım", func(): sec("takim")))

# ── Altyapı akademisi ve gözlemci ──
func _akademi_sayfasi():
	_temizle(); _baslik("Altyapı akademisi")
	var g := Akademi.gencler()
	var k := _kart(); k.add_theme_constant_override("separation", 6)
	k.add_child(Tema.etiket("%d / %d genç · potansiyel gözlemci tahminidir (gözlemci seviyesi %d)" % [g.size(), Akademi.EN_COK, Akademi.gozlemci_seviye()], 19, Tema.SOLUK, true))
	var kd: Array = Kadro.kullanici()
	for i in g.size():
		var o: Dictionary = g[i]
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); k.add_child(h)
		h.add_child(Tema.rozet(str(o.mevki), Tema.mevki_rengi(str(o.mevki)), 16))
		var e := Tema.etiket("%s %s · %d yaş" % [o.ad, o.soyad, int(o.yas)], 21, Tema.YAZI, false, "Bold"); e.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(e)
		h.add_child(Tema.etiket("güç", 16, Tema.SOLUK)); h.add_child(Tema.rozet(str(o.guc), Tema.guc_rengi(int(o.guc)), 18))
		h.add_child(Tema.etiket("pot.", 16, Tema.SOLUK)); h.add_child(Tema.etiket(Akademi.tahmin(o), 20, Tema.VURGU, false, "Bold"))
		var adlar := []
		for j in kd.size(): adlar.append("%s · %s %s (%d)" % [kd[j].mevki, kd[j].ad, kd[j].soyad, int(kd[j].guc)])
		var ab := Tema.dugme("A takıma al", func():
			_liste_sec("Kim kulüpten ayrılsın?", adlar, func(j):
				var n := Akademi.a_takima_al(i, j)
				_mesaj("Akademi", n); _akademi_sayfasi()), true, 18)
		ab.custom_minimum_size = Vector2(170, 48); h.add_child(ab)
		var sb := Tema.dugme("Bırak", func(): Tema.onay(self, "Serbest bırak", "%s %s akademiden ayrılsın mı?" % [o.ad, o.soyad], "Bırak", "Vazgeç", func(): Akademi.serbest_birak(i); _akademi_sayfasi(), func(): pass), false, 18)
		sb.custom_minimum_size = Vector2(100, 48); h.add_child(sb)
	_not("Gençler lig maçlarından sonra potansiyellerine doğru gelişir (antrenman merkezi hızlandırır). 20 yaşına giren genç A takıma alınmazsa ayrılır. Her yeni sezon altyapıdan 2 genç gelir.")
	_baslik("Gözlemci")
	var gk := _kart()
	var gv := Akademi.gozlem()
	if not gv.is_empty() and int(gv.get("kalan", 0)) > 0:
		gk.add_child(Tema.etiket("Gözlemci %s bölgesinde: %d lig maçı sonra rapor gelir." % [Akademi.BOLGELER[gv.bolge][0], int(gv.kalan)], 21, Tema.YAZI, true))
	else:
		var bh := HBoxContainer.new(); bh.add_theme_constant_override("separation", 10); gk.add_child(bh)
		for b in Akademi.BOLGELER:
			var bd: Array = Akademi.BOLGELER[b]
			var bb := Tema.dugme("%s · %s SL" % [bd[0], _sayi(int(bd[1]))], func():
				if Akademi.gozlemci_gonder(b): _akademi_sayfasi()
				else: _mesaj("Bakiye yetersiz", "Gözlemci için %s SL gerekiyor." % _sayi(int(bd[1]))), true, 20)
			bb.size_flags_horizontal = Control.SIZE_EXPAND_FILL; bh.add_child(bb)
		gk.add_child(Tema.etiket("Gözlemciyi bir bölgeye gönder: 3 lig maçı sonra 3 yetenekli genci raporlar.", 18, Tema.SOLUK, true))
	var sv := Akademi.gozlemci_seviye()
	if sv < 3:
		var f: int = Akademi.GOZLEMCI_FIYAT[sv]
		gk.add_child(Tema.dugme("Gözlemciyi geliştir (seviye %d → %d, tahmin daha kesin, raporda daha yetenekli gençler) · %s SL" % [sv, sv + 1, _sayi(f)], func():
			if Akademi.gozlemci_yukselt(): _akademi_sayfasi()
			else: _mesaj("Bakiye yetersiz", "%s SL gerekiyor." % _sayi(f)), false, 18))
	var rp := Akademi.rapor()
	if not rp.is_empty():
		_baslik("Gözlemci raporu")
		var rk := _kart(); rk.add_theme_constant_override("separation", 6)
		for i in rp.size():
			var o: Dictionary = rp[i]
			var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); rk.add_child(h)
			var e := Tema.etiket("%s · %s %s · %d yaş · güç %d · pot. %s" % [o.mevki, o.ad, o.soyad, int(o.yas), int(o.guc), Akademi.tahmin(o)], 20, Tema.YAZI, true)
			e.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(e)
			var al := Tema.dugme("Akademiye al · %s SL" % _sayi(int(o.ucret)), func():
				var n := Akademi.rapordan_al(i)
				if n != "": _mesaj("Akademi", n)
				_akademi_sayfasi(), true, 18)
			al.custom_minimum_size = Vector2(250, 48); h.add_child(al)
	icerik.add_child(Tema.dugme("‹ Takım", func(): sec("takim")))

# liste içinden seçim penceresi
func _liste_sec(baslik: String, secenekler: Array, f: Callable):
	var cl := CanvasLayer.new(); cl.layer = 80; add_child(cl)
	var ort := ColorRect.new(); ort.color = Color(0, 0, 0, 0.6); cl.add_child(ort); ort.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := Tema.panel(); cl.add_child(p); p.custom_minimum_size = Vector2(720, 460)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8); p.add_child(v)
	v.add_child(Tema.etiket(baslik, 26, Tema.VURGU, false, "Bold"))
	var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(0, 330); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(sc)
	var lv := VBoxContainer.new(); lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(lv)
	for i in secenekler.size():
		var b := Tema.dugme(str(secenekler[i]), func(): cl.queue_free(); f.call(i), false, 19)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT; lv.add_child(b)
	v.add_child(Tema.dugme("Vazgeç", func(): cl.queue_free(), false, 20))
	await get_tree().process_frame
	if is_instance_valid(p): p.position = (get_viewport().get_visible_rect().size - p.size) * 0.5

# ── Teknik direktör kariyeri ──
func _kariyer_teklif_karti(kovuldu: bool):
	var k := _kart(null, Color(0.16, 0.05, 0.05, 0.95) if kovuldu else Tema.KART)
	if kovuldu:
		k.add_child(Tema.etiket("GÖREVDEN ALINDIN", 34, Tema.KIRMIZI, false, "Bold"))
		k.add_child(Tema.etiket("Yönetim seninle yollarını ayırdı. Devam etmek için gelen tekliflerden birini seç: o kulübün kadrosu, renkleri ve stadyumuyla devam edersin; eski kulübün ligde kalır.", 21, Tema.YAZI, true))
	else:
		k.add_child(Tema.ust_yazi("Kulüp teklifleri", Tema.VURGU))
	for ad in Kariyer.teklifler():
		var tk := Takimlar.bul(ad)
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); k.add_child(h)
		h.add_child(Simge.Arma.yeni(tk, 48))
		var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(v)
		v.add_child(Tema.etiket(ad, 24, Tema.YAZI, false, "Bold"))
		var lg := "Saha 1. Lig" if Lig.uyeler("bir").has(ad) else "Saha Süper Lig"
		v.add_child(Tema.etiket("%s · güç %d" % [lg, int(tk.get("guc", 60))], 18, Tema.SOLUK))
		var b := Tema.dugme("Kabul et", func():
			Tema.onay(self, "Kulüp değiştir", "%s teklifini kabul ediyor musun? Kadron, renklerin ve stadyumun bu kulübünkiyle değişir." % ad, "Kabul et", "Vazgeç", func():
				Kariyer.kulup_degistir(ad)
				_mesaj("Yeni görev", "%s teknik direktörüsün. Sezon hedefin: %s" % [ad, Kariyer.hedef_adi()])
				get_tree().reload_current_scene(), func(): pass), true, 22)
		b.custom_minimum_size = Vector2(180, 56); h.add_child(b)
	if not kovuldu and not Kariyer.teklifler().is_empty():
		k.add_child(Tema.dugme("Teklifleri reddet, kulübümde kalayım", func(): Kariyer.teklifi_reddet(); _kariyer_sayfasi(), false, 20))

func _kariyer_sayfasi():
	_temizle(); _baslik("Teknik direktör kariyeri")
	var k := _kart()
	var t := Kariyer.td()
	k.add_child(Tema.etiket("%s · %s · %s" % [Ayar.profil.ad, Ayar.profil.takim, Lig.lig_adi()], 24, Tema.YAZI, false, "Bold"))
	for x in [["Sezon %d hedefi" % Lig.sezon(), Kariyer.hedef_adi()], ["Yönetim güveni", "%d / 100" % Kariyer.guven()], ["İtibar", "%d / 100" % Kariyer.itibar()]]:
		var h := HBoxContainer.new(); k.add_child(h)
		var l := Tema.etiket(x[0], 20, Tema.SOLUK); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l)
		h.add_child(Tema.etiket(x[1], 21, Tema.YAZI, false, "Bold"))
	var pb := ProgressBar.new(); pb.max_value = 100; pb.value = Kariyer.guven(); pb.show_percentage = false; pb.custom_minimum_size = Vector2(0, 18); k.add_child(pb)
	_not("Güven, hedefin gerektirdiği maç başı puana göre her resmî maçtan sonra değişir. 30'un altı uyarı, 0 görevden alınma demektir. Hedefi tutturursan itibarın artar ve güçlü kulüpler teklif yapar.")
	if not Kariyer.teklifler().is_empty(): _kariyer_teklif_karti(Kariyer.kovuldu())
	_baslik("Kariyer geçmişi")
	var g := _kart(); g.add_theme_constant_override("separation", 4)
	var gl: Array = t.get("gecmis", [])
	if gl.is_empty(): g.add_child(Tema.etiket("Henüz tamamlanmış sezon yok.", 20, Tema.SOLUK))
	for i in range(gl.size() - 1, -1, -1):
		var e: Dictionary = gl[i]
		var y := ("Sezon %d · %s · %s" % [int(e.sezon), e.kulup, e.olay]) if e.has("olay") else ("Sezon %d · %s · %s %d. · hedef: %s %s" % [int(e.sezon), e.kulup, e.get("lig", ""), int(e.get("sira", 0)), e.get("hedef", ""), "✓" if e.get("tuttu", false) else "✗"])
		g.add_child(Tema.etiket(y, 19, Tema.YAZI, true))
	icerik.add_child(Tema.dugme("‹ Takım", func(): sec("takim")))

# Kulüp durumu kartı (Z20): lig sırası ve puan, son 5 maç formu, moral, stadyum, kadro gücü
func _kulup_durumu(ebeveyn: Control, takim: String):
	var k := _kart(ebeveyn); k.get_parent().size_flags_stretch_ratio = 1.0
	k.add_child(Tema.ust_yazi("Kulüp durumu", Tema.VURGU))
	var tb := Lig.tablo(); var sira := 0; var puan := 0
	for i in tb.size(): if tb[i][0] == takim: sira = i + 1; puan = int(tb[i][4])
	var satir := func(ad: String, deger: Control):
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); k.add_child(h)
		var l := Tema.etiket(ad, 19, Tema.SOLUK); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l)
		h.add_child(deger)
	var oynanan := int(tb[sira - 1][1]) if sira > 0 else 0
	satir.call("Lig sırası", Tema.etiket(("%d. · %d puan" % [sira, puan]) if oynanan > 0 else "Sezon başlamadı", 21, Tema.YAZI, false, "Bold"))
	# form: son 5 maç (G/B/M)
	var form := HBoxContainer.new(); form.add_theme_constant_override("separation", 4)
	var son := []
	var sn := Lig.sonuclar()
	for f in Lig.fikstur():
		if (f.ev == takim or f.dep == takim) and sn.has(f.id) and sn[f.id] is Dictionary and sn[f.id].get("skor") is Array:
			var sk: Array = sn[f.id].skor
			var a := int(sk[0]) if f.ev == takim else int(sk[1]); var b := int(sk[1]) if f.ev == takim else int(sk[0])
			son.append("G" if a > b else ("B" if a == b else "M"))
	for x in son.slice(maxi(0, son.size() - 5)):
		form.add_child(Tema.rozet(x, Tema.YESIL if x == "G" else (Tema.KIRMIZI if x == "M" else Color(0.6, 0.62, 0.66)), 16))
	if son.is_empty(): form.add_child(Tema.etiket("—", 21, Tema.SOLUK))
	satir.call("Form", form)
	satir.call("Sezon hedefi", Tema.etiket(Kariyer.hedef_adi(), 19, Tema.YAZI, false, "Bold"))
	var gv := Kariyer.guven()
	satir.call("Yönetim güveni", Tema.etiket("%d/100" % gv, 21, Tema.KIRMIZI if gv < 30 else (Tema.YESIL if gv >= 70 else Tema.YAZI), false, "Bold"))
	satir.call("Takım morali", Tema.etiket("%d/100" % int(Ayar.profil.get("moral", 50)), 21, Tema.YAZI, false, "Bold"))
	satir.call("Stadyum", Tema.etiket(Tesis.STADYUM[Tesis.seviye()].ad, 21, Tema.YAZI, false, "Bold"))
	var kd := Kadro.kullanici().slice(0, 11); var ort := 0.0
	for o in kd: ort += float(o.guc)
	satir.call("İlk 11 gücü", Tema.rozet(str(roundi(ort / maxf(kd.size(), 1))), Tema.guc_rengi(roundi(ort / maxf(kd.size(), 1))), 18))

func _rastgele_rakip(ben: String) -> String:
	var l: Array = Takimlar.liste().filter(func(x): return x.ad != ben)
	return l[randi() % l.size()].ad if not l.is_empty() else "DEP"

func mac_baslat(tur: String, ek := {}):
	# maç öncesi ayarlar (hava, saat, rüzgâr): antrenman, çevrimiçi ve rastgele maç dışında her maçta sorulur
	if tur in ["serbest", "lig", "kupa", "avrupa"] and not ek.has("ag_rol") and not ek.has("rastgele") and not ek.get("ayar_tamam", false):
		_mac_ayarlari(tur, ek); return
	Ayar.mac = {"tur": tur, "hava": Ayar.hava, "saat": Ayar.saat, "ruzgar": Ayar.ruzgar, "hava_degisim": Ayar.hava_degisim, "rakip": ek.get("rakip", "DEP"), "donus_sekmesi": secili}
	for k in ek: Ayar.mac[k] = ek[k]
	var ph := str(Ortak.ayar("varsayilan_hava", "oyuncu")); var ps := str(Ortak.ayar("varsayilan_saat", "oyuncu"))
	if ph != "oyuncu" and tur != "antrenman" and not ek.has("rastgele"): Ayar.mac.hava = ph          # Admin Paneli → Maç havası / saati
	if ps != "oyuncu" and tur != "antrenman" and not ek.has("rastgele"): Ayar.mac.saat = ps
	if ek.has("ag_rol"): Ayar.mac.hava = "gunesli"; Ayar.mac.saat = "aksam"     # iki cihazda aynı sahne
	if tur in ["lig", "kupa", "avrupa", "serbest"] and not ek.has("ag_rol") and not Ayar.mac.has("hakem"):    # hakem ataması (maç öncesi açıklanır)
		var kml := str(ek.get("fikstur_id", ek.get("kupa_id", ek.get("avrupa_id", Time.get_date_string_from_system() + str(ek.get("rakip_adi", ""))))))
		Ayar.mac["hakem"] = HakemKadrosu.ata(tur + kml, Rakiplik.derbi_mi(str(ek.get("rakip_adi", ""))) or bool(ek.get("final", false))).ad
	Ses.muzik(false)
	get_tree().change_scene_to_file("res://ana.tscn")

# ───────── MAÇ ÖNCESİ AYARLAR ─────────
# Hava (9 tür + rastgele, her birinin kısa açıklaması), saat (gündüz, ikindi, akşam, gece), rüzgâr. Seçimler bir
# sonraki maç için hatırlanır. Yönetim Paneli havayı / saati sabitlediyse o satır kilitli gösterilir.
const HAVA_ACIKLAMA := {"rastgele": "Her maçta farklı hava", "acik": "Bulutsuz gök, keskin gölgeler", "parcali": "Akan bulutlar, yer yer gölge",
	"kapali": "Gri gök, yumuşak ışık", "sisli": "Uzak kale puslu; görüş azalır", "ciseleme": "Hafif yağmur, nemli zemin; top biraz kayar",
	"yagmur": "Islak zemin: top hızlı kayar, oyuncular geç durur", "firtina": "Sağanak, şimşek ve gök gürültüsü, sert rüzgâr",
	"hafif_kar": "Kar yağar, zemin yavaş beyazlar; top ağırlaşır", "kar": "Yoğun kar: çizgiler örtülür, karda izler kalır, top yavaş"}
func _mac_ayarlari(tur: String, ek: Dictionary):
	if is_instance_valid(_katman): _katman.queue_free()
	_katman = ColorRect.new(); (_katman as ColorRect).color = Color(0, 0, 0, 0.75)
	ui.add_child(_katman); _katman.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := Tema.panel(); p.custom_minimum_size = Vector2(1060, 0)
	_katman.add_child(p); p.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH; p.grow_vertical = Control.GROW_DIRECTION_BOTH
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); p.add_child(v)
	v.add_child(Tema.etiket("Maç ayarları", 30, Tema.VURGU, false, "Bold"))
	var ph := str(Ortak.ayar("varsayilan_hava", "oyuncu")); var ps := str(Ortak.ayar("varsayilan_saat", "oyuncu"))
	var secim := {"hava": Ayar.hava if Ayar.hava in HAVA_ACIKLAMA else "rastgele", "saat": Ayar.saat, "ruzgar": Ayar.ruzgar, "hava_degisim": Ayar.hava_degisim}
	var aciklama := Tema.etiket("", 19, Tema.SOLUK, true)
	var satir := func(baslik: String, anahtar: String, degerler: Array, adlar: Array, kilitli: bool) -> HBoxContainer:
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 6)
		var l := Tema.etiket(baslik, 20, Tema.SOLUK); l.custom_minimum_size = Vector2(110, 0); h.add_child(l)
		h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var dugmeler := []
		for i in degerler.size():
			var b := Button.new(); b.text = adlar[i]; b.toggle_mode = true; b.custom_minimum_size = Vector2(0, 50)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.add_theme_font_override("font", Tema.yazi("Bold")); b.add_theme_font_size_override("font_size", 17)
			b.button_pressed = secim[anahtar] == degerler[i]; b.disabled = kilitli
			for d in ["normal", "hover", "focus", "disabled"]: b.add_theme_stylebox_override(d, Tema.kutu_stil(Color(1, 1, 1, 0.05), 10, Color(1, 1, 1, 0.12)))
			for d in ["pressed", "hover_pressed"]: b.add_theme_stylebox_override(d, Tema.kutu_stil(Color(Tema.VURGU, 0.22), 10, Tema.VURGU))
			b.pressed.connect(func():
				secim[anahtar] = degerler[i]
				for x in dugmeler: x.button_pressed = x == b
				if anahtar == "hava": aciklama.text = HAVA_ACIKLAMA.get(degerler[i], "")
				Ses.tus())
			dugmeler.append(b); h.add_child(b)
		return h
	var hv := ["rastgele", "acik", "parcali", "kapali", "sisli", "ciseleme", "yagmur", "firtina", "hafif_kar", "kar"]
	var hv_ad := ["Rastgele", "Açık", "Parçalı", "Kapalı", "Sisli", "Çisenti", "Yağmur", "Fırtına", "Hafif kar", "Kar"]
	v.add_child(satir.call("Hava", "hava", hv.slice(0, 5), hv_ad.slice(0, 5), ph != "oyuncu"))
	v.add_child(satir.call("", "hava", hv.slice(5), hv_ad.slice(5), ph != "oyuncu"))
	aciklama.text = HAVA_ACIKLAMA.get(secim.hava, "") if ph == "oyuncu" else "Hava bu dönem Yönetim tarafından sabitlendi."
	v.add_child(aciklama)
	v.add_child(satir.call("Değişim", "hava_degisim", ["rastgele", "sabit", "degisken"], ["Bazen değişsin", "Sabit kalsın", "Mutlaka değişsin"], false))
	v.add_child(satir.call("Saat", "saat", ["gunduz", "ikindi", "aksam", "gece"], ["Gündüz", "İkindi", "Akşam", "Gece"], ps != "oyuncu"))
	v.add_child(satir.call("Rüzgâr", "ruzgar", ["rastgele", "yok", "hafif", "orta", "sert"], ["Rastgele", "Yok", "Hafif", "Orta", "Sert"], false))
	var alt := HBoxContainer.new(); alt.add_theme_constant_override("separation", 12); v.add_child(alt)
	var vaz := Tema.dugme("Vazgeç", func(): _katman.queue_free(), false, 22); vaz.size_flags_horizontal = Control.SIZE_EXPAND_FILL; alt.add_child(vaz)
	var bas := Tema.dugme("Maça başla", func():
		Ayar.hava = secim.hava; Ayar.saat = secim.saat; Ayar.ruzgar = secim.ruzgar; Ayar.hava_degisim = secim.hava_degisim; Ayar.kaydet()
		var e := ek.duplicate(); e["ayar_tamam"] = true
		mac_baslat(tur, e), true, 24)
	bas.size_flags_horizontal = Control.SIZE_EXPAND_FILL; alt.add_child(bas)

# ───────── LİG ─────────
# tablo satırı: sıra, arma, takım, O, AG, Av, P (kullanıcının takımı vurgulu)
func _tablo_satiri(v: VBoxContainer, hucreler: Array, baslik := false, vurgu := false, tk := {}):
	var sat := PanelContainer.new()
	var st := Tema.kutu_stil(Color(Tema.VURGU, 0.16) if vurgu else Color(0, 0, 0, 0), 8); st.content_margin_top = 4; st.content_margin_bottom = 4
	sat.add_theme_stylebox_override("panel", st); v.add_child(sat)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); sat.add_child(h)
	for i in hucreler.size():
		if i == 1 and not baslik:
			var ar := Simge.Arma.yeni(tk, 30); ar.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(ar)
		var l := Tema.etiket(str(hucreler[i]), 18 if baslik else 24, Tema.SOLUK if baslik else (Tema.VURGU if vurgu and i in [1, 5] else Tema.YAZI), false, "Bold" if (i == 5 or baslik) else "")
		if i == 1: l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		else: l.custom_minimum_size = Vector2(46, 0); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if i == 1 and baslik: l.text = "      " + l.text
		h.add_child(l)

func _lig():
	var takim: String = Ayar.profil.takim
	var tablo := Lig.tablo()
	if takim == "":
		var sv := _kart()
		sv.add_child(Tema.etiket("Lig maçı oynamak için önce takımını kur", 26, Tema.YAZI, false, "Bold"))
		sv.add_child(Tema.dugme("Takımını kur", _takim_kur, true, 24))
	# Z20: alt sekmeler (uzun tek sayfa yerine): Maçlar · Puan durumu · İstatistikler · Kupa · Fikstür
	var sb := HBoxContainer.new(); sb.add_theme_constant_override("separation", 8); icerik.add_child(sb)
	for x in [["maclar", "Maçlar"], ["tablo", "Puan durumu"], ["istatistik", "İstatistikler"], ["kupa", "Saha Kupası"], ["avrupa", "Avrupa"], ["fikstur", "Fikstür"]]:
		var b0 := Tema.dugme(x[1], func(): _lig_sekme = x[0]; sec("lig"), _lig_sekme == x[0], 21)
		b0.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b0.custom_minimum_size = Vector2(0, 52); sb.add_child(b0)
	var sinir := [icerik.get_child_count()]
	var m := Lig.siradaki(takim) if takim != "" else {}
	if takim != "": Avrupa.gecmisi_simule(takim)       # kullanıcının olmadığı Avrupa maçları kendiliğinden sonuçlanır
	var km := Kupa.siradaki(takim) if takim != "" else {}
	var am := Avrupa.siradaki(takim) if takim != "" and km.is_empty() else {}
	if not am.is_empty():                              # Avrupa Kupası maçı (kendi teması)
		var ak := _kart(null, Color(Avrupa.RENK, 0.96))
		var aks := (ak.get_parent().get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
		aks.border_color = Avrupa.RENK2; aks.set_border_width_all(2); ak.get_parent().add_theme_stylebox_override("panel", aks)
		var rakip_a: String = am.dep if am.ev == takim else am.ev
		var ah := HBoxContainer.new(); ah.add_theme_constant_override("separation", 16); ak.add_child(ah)
		ah.add_child(AvrupaAmblem.yeni(64))
		var av := VBoxContainer.new(); av.size_flags_horizontal = Control.SIZE_EXPAND_FILL; av.add_theme_constant_override("separation", 0); ah.add_child(av)
		av.add_child(Tema.ust_yazi("%s · %s · %s" % [Avrupa.AD, Avrupa.tur_adi(am), "iç saha" if am.ev == takim else "deplasman"], Avrupa.RENK2))
		av.add_child(Tema.etiket("%s – %s" % [am.ev, am.dep], 28, Tema.YAZI, false, "Bold"))
		av.add_child(Tema.etiket("Tek maç · beraberlikte uzatma ve penaltılar" if Avrupa.eleme_mi(am) else "Grup maçı · ilk 2 çeyrek finale", 18, Tema.SOLUK))
		var ab := Tema.dugme("OYNA", func(): mac_baslat("avrupa", {"rakip_adi": rakip_a, "avrupa_id": str(am.id), "ev_sahibi": am.ev == takim, "eleme": Avrupa.eleme_mi(am), "final": Avrupa.final_mi(am)}), true, 28)
		ab.custom_minimum_size = Vector2(180, 60); ab.size_flags_vertical = Control.SIZE_SHRINK_CENTER; ah.add_child(ab)
		m = {}
		if not Lig.siradaki(takim).is_empty(): ak.add_child(Tema.etiket("Lig maçın bu Avrupa maçından sonra oynanır.", 18, Tema.SOLUK))
	if not km.is_empty():                              # sıradaki maç kupa maçıysa önce o (lig haftası arasında)
		var kk := _kart(null, Color(0.12, 0.09, 0.03, 0.94))
		var rakip_k: String = km.dep if km.ev == takim else km.ev
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 16); kk.add_child(h)
		h.add_child(Simge.yeni("kupa", 58, Tema.VURGU))
		var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 0); h.add_child(v)
		v.add_child(Tema.ust_yazi("%s · %s · %s" % [Kupa.AD, Kupa.tur_adi(km), "iç saha" if km.ev == takim else "deplasman"], Tema.VURGU))
		v.add_child(Tema.etiket("%s – %s" % [km.ev, km.dep], 28, Tema.YAZI, false, "Bold"))
		v.add_child(Tema.etiket("Tek maç · beraberlikte uzatma ve penaltılar", 18, Tema.SOLUK))
		var kb := Tema.dugme("OYNA", func(): mac_baslat("kupa", {"rakip_adi": rakip_k, "kupa_id": str(km.id), "ev_sahibi": km.ev == takim, "final": Kupa.final_mi(km)}), true, 28)
		kb.custom_minimum_size = Vector2(180, 60); kb.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(kb)
		m = {}                                         # lig maçı kupa maçından sonra
		if Lig.siradaki(takim).is_empty() == false:
			kk.add_child(Tema.etiket("Lig maçın bu kupa maçından sonra oynanır.", 18, Tema.SOLUK))
	if takim != "" and km.is_empty() and am.is_empty():
		var kv := _kart(null, Color(0.07, 0.1, 0.17, 0.94))
		if m.is_empty():
			_sezon_odulu(kv, tablo, takim)
			kv.add_child(Tema.ust_yazi("Fikstür tamamlandı", Tema.VURGU))
			kv.add_child(Tema.etiket("Oynanacak lig maçın kalmadı. Kalan diğer maçları izleyebilir ya da simüle edebilirsin; hepsi bitince yeni sezonu başlat.", 21, Tema.SOLUK, true))
			var sh := HBoxContainer.new(); sh.add_theme_constant_override("separation", 12); kv.add_child(sh)
			var ys := Tema.dugme("Yeni sezonu başlat", func():
				Tema.onay(self, "Yeni sezon", "Sezon %d başlasın mı? Puan tablosu sıfırlanır (kadron ve SL bakiyen aynı kalır)." % (Lig.sezon() + 1),
					"Başlat", "Vazgeç", func():
						var tb_ := Lig.tablo(); var sr_ := 18
						for i_ in tb_.size(): if tb_[i_][0] == Ayar.profil.takim: sr_ = i_ + 1
						var ks_: Array = Kulup.sezon_sonu(sr_, Lig.kademe())      # müze arşivi, taraftar (biten sezonla)
						var kn: Array = ks_ + Kariyer.sezon_sonu(sr_, Lig.kademe()) + Lig.yeni_sezon()     # kariyer hedefi, düşme / çıkma
						var sn: Array = kn + Sozlesme.sezon_sonu() + Akademi.sezon_sonu()                  # Z14: kiralıklar biter, sözleşmesi bitenler ayrılır
						sn.append("Kulüp yönetimi: yönetim kurulu toplanıyor ve sezon öncesi kamp yerini seçebilirsin.")
						sec("lig")
						if not sn.is_empty(): _mesaj("Sezon %d başladı" % Lig.sezon(), "\n".join(sn)), func(): pass), true)
			ys.disabled = not Lig.diger_maclar(takim).is_empty(); ys.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sh.add_child(ys)
			var hz := Tema.dugme("Hazırlık maçı", func(): mac_baslat("serbest", {"rakip_adi": _rastgele_rakip(takim)}), false)
			hz.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sh.add_child(hz)
		else:
			var rakip: String = m.dep if m.ev == takim else m.ev
			var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 16); kv.add_child(h)
			var ar := Simge.Arma.yeni(Takimlar.bul(rakip), 58); h.add_child(ar)
			var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 0); h.add_child(v)
			v.add_child(Tema.ust_yazi("%d. hafta · %s" % [int(m.get("hafta", 1)), "iç saha" if m.ev == takim else "deplasman"], Tema.VURGU))
			v.add_child(Tema.etiket("%s – %s" % [m.ev, m.dep], 28, Tema.YAZI, false, "Bold"))
			var ev_tk := Takimlar.bul(m.ev)
			if not ev_tk.is_empty(): v.add_child(Tema.etiket(ev_tk.stadyum, 19, Tema.SOLUK))
			var hk_ := HakemKadrosu.ata("lig" + str(m.id), Rakiplik.derbi_mi(rakip))
			v.add_child(Tema.etiket("Hakem: " + HakemKadrosu.tarif(hk_) + ("  ·  DERBİ" if Rakiplik.derbi_mi(rakip) else ""), 18, Tema.VURGU if Rakiplik.derbi_mi(rakip) else Tema.SOLUK, true))
			var ri := Tema.dugme("Rakibi incele", func(): _rakibi_incele(rakip), false, 20)
			ri.custom_minimum_size = Vector2(190, 60); ri.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(ri)
			var b := Tema.dugme("OYNA", func(): mac_baslat("lig", {"rakip_adi": rakip, "fikstur_id": str(m.id), "ev_sahibi": m.ev == takim}), true, 28)
			b.custom_minimum_size = Vector2(180, 60); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(b)
	_diger_maclar(takim)
	sinir.append(icerik.get_child_count())
	_kupa_bolumu(takim)
	sinir.append(icerik.get_child_count())
	_avrupa_bolumu(takim)
	sinir.append(icerik.get_child_count())
	# puan durumu: kendi ligin ya da diğer lig (simüle)
	var pk := HBoxContainer.new(); pk.add_theme_constant_override("separation", 8); icerik.add_child(pk)
	for x in [[Lig.kademe(), Lig.lig_adi()], [Lig.diger_kademe(), Lig.lig_adi(Lig.diger_kademe())]]:
		var pb := Tema.dugme(x[1], func(): _tablo_lig = x[0]; sec("lig"), (_tablo_lig if _tablo_lig != "" else Lig.kademe()) == x[0], 20)
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL; pk.add_child(pb)
	var diger_gor := _tablo_lig != "" and _tablo_lig != Lig.kademe()
	if diger_gor: tablo = Lig.diger_tablo()
	_baslik("%s · Puan durumu · Sezon %d" % [Lig.lig_adi(_tablo_lig if diger_gor else ""), Lig.sezon()])
	var tv := _kart()
	tv.add_theme_constant_override("separation", 2)
	_tablo_satiri(tv, ["#", "Takım", "O", "AG", "Av", "P"], true)
	for i in tablo.size():
		var r: Array = tablo[i]
		var gk := (_tablo_lig if diger_gor else Lig.kademe())
		var bolge := ""
		if gk == "super" and i >= tablo.size() - Lig.DUSME: bolge = "▼ "
		elif gk == "bir" and i < Lig.DUSME: bolge = "▲ "
		_tablo_satiri(tv, [i + 1, bolge + str(r[0]), r[1], r[2], r[3], r[4]], false, r[0] == takim, Takimlar.bul(r[0]))
	_not("Sezon sonunda Süper Lig'in son %d takımı (▼) 1. Lig'e düşer, 1. Lig'in ilk %d takımı (▲) Süper Lig'e çıkar.%s" % [Lig.DUSME, Lig.DUSME, " Bu lig maç maç simüle edilir (senin oynadığın haftaya kadar)." if diger_gor else ""])
	sinir.append(icerik.get_child_count())
	_istatistikler(takim)
	sinir.append(icerik.get_child_count())
	# fikstür: takımın sonraki maçları
	if takim != "":
		var sonuc := Lig.sonuclar(); var kalan := []
		for f in Lig.fikstur():
			if (f.ev == takim or f.dep == takim): kalan.append(f)
		if not kalan.is_empty():
			_baslik("Fikstür")
			var fv := _kart(); fv.add_theme_constant_override("separation", 4)
			for f in kalan:
				var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); fv.add_child(h)
				h.add_child(Tema.rozet("%d" % int(f.hafta), Tema.KUTU, 18, false))
				var l := Tema.etiket("%s – %s" % [f.ev, f.dep], 22); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l)
				var sk = sonuc.get(f.id)
				if sk is Dictionary and sk.get("skor") is Array and sk.skor.size() >= 2:
					h.add_child(Tema.rozet("%d – %d" % [int(sk.skor[0]), int(sk.skor[1])], Tema.YAZI, 20))
				else:
					h.add_child(Tema.etiket("oynanmadı", 18, Tema.SOLUK))
	sinir.append(icerik.get_child_count())
	# seçili alt sekmenin dışındaki bölümler kaldırılır (bölüm sınırları: maçlar · kupa · tablo · istatistik · fikstür)
	var sekmeler := ["maclar", "kupa", "avrupa", "tablo", "istatistik", "fikstur"]
	var cocuklar := icerik.get_children()
	for i in sekmeler.size():
		if sekmeler[i] == _lig_sekme: continue
		for j in range(sinir[i], sinir[i + 1]): cocuklar[j].queue_free()
	if _lig_sekme == "maclar":
		var kalan_kutu := _kart()
		var tb0 := Lig.tablo(); var sira := 0
		for i in tb0.size(): if tb0[i][0] == takim: sira = i + 1
		if sira > 0 and int(tb0[sira - 1][1]) == 0: kalan_kutu.add_child(Tema.etiket("Sezon %d başlıyor: ilk maçını oyna." % Lig.sezon(), 22, Tema.YAZI, true, "Bold"))
		elif sira > 0: kalan_kutu.add_child(Tema.etiket("Ligde %d. sıradasın · %d puan · %d maç" % [sira, int(tb0[sira - 1][4]), int(tb0[sira - 1][1])], 22, Tema.YAZI, true, "Bold"))
	if _lig_sekme == "fikstur" and icerik.get_child_count() <= sinir[5] + 1: _not("Takımını kurunca fikstürün burada görünür.")
	_not("Çevrimdışıyken maç sonucu cihazda bekler, bağlantı gelince gönderilir.")

# Y7: haftanın diğer maçları — izle (yapay zekâlar oynar, hız 1×/2×/4×) ya da hızlı simülasyon; sonuç tabloya işlenir
# Gol ve asist krallığı (Z15): ilk 10; kullanıcının oyuncuları vurgulu
var _ist_tur := "gol"
var _lig_sekme := "maclar"
var _tablo_lig := ""
func _istatistikler(takim: String):
	var ist := Lig.istatistik()
	_baslik("İstatistikler · Sezon %d" % Lig.sezon())
	var kv := _kart(); kv.add_theme_constant_override("separation", 4)
	var th := HBoxContainer.new(); th.add_theme_constant_override("separation", 10); kv.add_child(th)
	for x in [["gol", "Gol krallığı"], ["asist", "Asist krallığı"], ["sari", "Kartlar"]]:
		var b := Tema.dugme(x[1], func(): _ist_tur = x[0]; sec("lig"), _ist_tur == x[0], 20)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; th.add_child(b)
	var l: Array = ist.get(_ist_tur, [])
	if l.is_empty():
		kv.add_child(Tema.etiket("Bu sezon henüz kayıt yok. Maçlar oynandıkça (simüle edilenler dahil) liste dolar.", 20, Tema.SOLUK, true))
		return
	for i in mini(10, l.size()):
		var r: Array = l[i]
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); kv.add_child(h)
		var sira := Tema.etiket("%d" % (i + 1), 22, Tema.VURGU if i < 3 else Tema.SOLUK, false, "Bold"); sira.custom_minimum_size = Vector2(36, 0); h.add_child(sira)
		var ar := Simge.Arma.yeni(Takimlar.bul(str(r[1])), 30); ar.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(ar)
		var tam := str(r[0])
		var kd: Array = Kadro.kullanici() if str(r[1]) == takim else Kadro.takim_kadrosu(str(r[1]))
		for o in kd: if str(o.get("soyad", "")) == tam: tam = "%s %s" % [o.ad, o.soyad]; break
		var ad := Tema.etiket(tam, 22, Tema.VURGU2 if str(r[1]) == takim else Tema.YAZI, false, "Bold" if str(r[1]) == takim else "")
		ad.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(ad)
		h.add_child(Tema.etiket(str(r[1]), 18, Tema.SOLUK))
		var n := Tema.rozet(str(r[2]), Tema.VURGU if _ist_tur != "sari" else Color(1, 0.85, 0.1), 20); n.custom_minimum_size = Vector2(54, 0); h.add_child(n)

func _diger_maclar(takim: String):
	var l := Lig.diger_maclar(takim) + Kupa.diger_maclar(takim)
	if l.is_empty(): return
	_baslik("Diğer maçlar · %d maç bekliyor" % l.size())
	var kv := _kart(); kv.add_theme_constant_override("separation", 6)
	for f in l:
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); kv.add_child(h)
		var kupa_mi: bool = f.has("tur")
		h.add_child(Tema.rozet("K" if kupa_mi else "%d" % int(f.hafta), Tema.VURGU if kupa_mi else Tema.KUTU, 18, false))
		h.add_child(Simge.Arma.yeni(Takimlar.bul(f.ev), 34))
		var e := Tema.etiket("%s – %s" % [f.ev, f.dep], 22); e.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(e)
		h.add_child(Simge.Arma.yeni(Takimlar.bul(f.dep), 34))
		var iz := Tema.dugme("İzle", func():
			if kupa_mi: mac_baslat("kupa", {"izle": true, "ev_adi": f.ev, "rakip_adi": f.dep, "kupa_id": str(f.id), "ev_sahibi": true, "final": Kupa.final_mi(f)})
			else: mac_baslat("lig", {"izle": true, "ev_adi": f.ev, "rakip_adi": f.dep, "fikstur_id": str(f.id), "ev_sahibi": true}), false, 20)
		iz.custom_minimum_size = Vector2(110, 54); h.add_child(iz)
		var sm := Tema.dugme("Simüle et", func():
			_mesaj("Simülasyon", _simule_yazi(f)); sec("lig"), true, 20)
		sm.custom_minimum_size = Vector2(150, 54); h.add_child(sm)
	if l.size() > 1:
		kv.add_child(Tema.dugme("Hepsini simüle et", func():
			var satir := []
			for f in l: satir.append(_simule_yazi(f))
			_mesaj("Simülasyon", "\n".join(satir)); sec("lig"), false, 22))

func _simule_yazi(f: Dictionary) -> String:
	if f.has("tur"):
		var sk := Kupa.simule_et(f)
		return "%s %d – %d %s%s" % [f.ev, sk[0], sk[1], f.dep, (" (pen. %d-%d)" % [sk[2][0], sk[2][1]]) if (sk[2] as Array).size() == 2 else ""]
	var s := Lig.simule_et(f); Sunucu.lig_bekleyenleri_gonder()
	return "%s %d – %d %s" % [f.ev, s[0], s[1], f.dep]

# Avrupa Kupası bölümü: 4 grup tablosu (ilk 2 geçer), grup maçları, eleme turları, şampiyon — kendi teması
func _avrupa_bolumu(takim: String):
	var v := Avrupa.veri()
	var bas := _kart(null, Color(Avrupa.RENK, 0.96))
	var bh := HBoxContainer.new(); bh.add_theme_constant_override("separation", 14); bas.add_child(bh)
	bh.add_child(AvrupaAmblem.yeni(70))
	var bv := VBoxContainer.new(); bv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; bh.add_child(bv)
	bv.add_child(Tema.etiket(Avrupa.AD.to_upper() + " · SEZON %d" % Lig.sezon(), 26, Avrupa.RENK2, false, "Bold"))
	var kat := Avrupa.katiliyor(takim)
	bv.add_child(Tema.etiket("Takımın bu sezon katılıyor." if kat else "Takımın bu sezon katılmıyor: Süper Lig'i ilk 4'te bitiren sonraki sezon katılır.", 19, Tema.SOLUK, true))
	var sp := Avrupa.sampiyon()
	if sp != "": bv.add_child(Tema.etiket("ŞAMPİYON: " + sp, 24, Tema.VURGU, false, "Bold"))
	var gg := GridContainer.new(); gg.columns = 2; gg.add_theme_constant_override("h_separation", 14); gg.add_theme_constant_override("v_separation", 14); icerik.add_child(gg)
	for g in Avrupa.GRUPLAR:
		var k := _kart(gg, Color(Avrupa.RENK, 0.9)); k.add_theme_constant_override("separation", 2)
		k.add_child(Tema.ust_yazi("%s GRUBU" % g, Avrupa.RENK2))
		var tb := Avrupa.grup_tablosu(g)
		for i in tb.size():
			var r: Array = tb[i]
			var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); k.add_child(h)
			h.add_child(Tema.etiket("%d" % (i + 1), 18, Avrupa.RENK2 if i < 2 else Tema.SOLUK, false, "Bold"))
			h.add_child(Simge.Arma.yeni(Takimlar.bul(r[0]), 26))
			var e := Tema.etiket(str(r[0]), 19, Tema.VURGU if r[0] == takim else Tema.YAZI, false, "Bold" if r[0] == takim else ""); e.size_flags_horizontal = Control.SIZE_EXPAND_FILL; e.clip_text = true; h.add_child(e)
			h.add_child(Tema.etiket("%d  %+d  %d P" % [r[1], r[7], r[8]], 18, Tema.SOLUK))
	# eleme turları
	for e in v.eleme:
		_baslik("%s · ligin %d. haftasından sonra" % [e.ad, int(e.hafta)])
		var ek := _kart(null, Color(Avrupa.RENK, 0.9)); ek.add_theme_constant_override("separation", 4)
		if (e.maclar as Array).is_empty(): ek.add_child(Tema.etiket("Eşleşmeler önceki tur bitince belli olur.", 19, Tema.SOLUK)); continue
		for m in e.maclar:
			var sk := "%d – %d" % [int(m.skor[0]), int(m.skor[1])] if m.has("skor") else "–"
			if m.has("pen") and (m.pen as Array).size() == 2: sk += " (pen. %d-%d)" % [int(m.pen[0]), int(m.pen[1])]
			ek.add_child(Tema.etiket("%s  %s  %s" % [m.ev, sk, m.dep], 20, Tema.VURGU if (m.ev == takim or m.dep == takim) else Tema.YAZI))
	# takımın grup maçları
	if kat:
		_baslik("Grup maçların")
		var fk := _kart(null, Color(Avrupa.RENK, 0.9)); fk.add_theme_constant_override("separation", 4)
		for m in v.maclar:
			if m.ev != takim and m.dep != takim: continue
			var sk2 := "%d – %d" % [int(m.skor[0]), int(m.skor[1])] if m.has("skor") else "ligin %d. haftasından sonra" % int(m.hafta)
			fk.add_child(Tema.etiket("%d. maç · %s – %s · %s" % [int(m.gun), m.ev, m.dep, sk2], 19, Tema.YAZI))

# Saha Kupası bölümü: turlar, sonuçlar, elenenler; şampiyon
func _kupa_bolumu(takim: String):
	var v := Kupa.veri()
	_baslik("%s · Sezon %d" % [Kupa.AD, Lig.sezon()])
	var kv := _kart(); kv.add_theme_constant_override("separation", 4)
	var sp := Kupa.sampiyon()
	if sp != "": kv.add_child(Tema.etiket("Şampiyon: %s" % sp, 24, Tema.VURGU, false, "Bold"))
	for tur in v.turlar:
		if (tur.maclar as Array).is_empty():
			kv.add_child(Tema.etiket("%s · %d. haftadan sonra (kura önceki tur bitince)" % [tur.ad, int(tur.hafta)], 18, Tema.SOLUK)); continue
		kv.add_child(Tema.ust_yazi("%s · %d. haftadan sonra" % [tur.ad, int(tur.hafta)], Tema.VURGU))
		for mm in tur.maclar:
			var y := "%s – %s" % [mm.ev, mm.dep]
			if mm.has("kazanan"):
				y = "%s %d – %d %s" % [mm.ev, mm.skor[0], mm.skor[1], mm.dep]
				if (mm.get("pen", []) as Array).size() == 2: y += "  (pen. %d-%d)" % [mm.pen[0], mm.pen[1]]
			kv.add_child(Tema.etiket(y, 20, Tema.VURGU if (mm.ev == takim or mm.dep == takim) else Tema.YAZI))

# Sezon ödülü (istem §6.1): fikstür bitince takımın sırasına göre bir kez SL. Tutarlar Admin Paneli → Lig → Sezon
# ödülleri (virgülle, 1.'den başlayarak); yoksa 10000, 6000, 3000, 1000.
func _sezon_odulu(kv: Control, tablo: Array, takim: String):
	var sira := -1
	for i in tablo.size(): if tablo[i][0] == takim: sira = i
	if sira < 0 or int(tablo[sira][1]) == 0: return
	var tutar := []
	for x in str(Ortak.ayar("sezon_odulleri", "10000,6000,3000,1000")).split(","):
		if x.strip_edges().is_valid_int(): tutar.append(int(x))
	var odul: int = tutar[sira] if sira < tutar.size() else (tutar[-1] if not tutar.is_empty() else 0)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 16); kv.add_child(h)
	h.add_child(Simge.yeni("kupa", 54, Tema.VURGU if sira == 0 else Tema.YAZI))
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(v)
	v.add_child(Tema.etiket(("ŞAMPİYON! " if sira == 0 else "") + "Sezon %d · %d. sıra · %d puan" % [Lig.sezon(), sira + 1, int(tablo[sira][4])], 26, Tema.VURGU if sira == 0 else Tema.YAZI, false, "Bold"))
	var alindi: bool = int(Ayar.profil.get("sezon_odul", 0)) == Lig.sezon()
	v.add_child(Tema.etiket("Sezon ödülü: %s SL%s" % [_sayi(odul), " · alındı" if alindi else ""], 21, Tema.SOLUK))
	if not alindi and odul > 0:
		var b := Tema.dugme("Ödülü al", func():
			Ayar.profil["sezon_odul"] = Lig.sezon(); Ayar.profil.sl = int(Ayar.profil.sl) + odul; Ayar.kaydet()
			_mesaj("Sezon ödülü", "%s SL hesabına eklendi." % _sayi(odul)); sec("lig"), true, 22)
		b.custom_minimum_size = Vector2(200, 60); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(b)
	kv.add_child(Tema.ayirici())

# Rakibi incele: güç, tablo sırası, son 5 maç, ilk 11 (maçta karşına çıkacak kadro)
func _rakibi_incele(rakip: String):
	_temizle()
	_baslik("Rakibi incele · " + rakip)
	var tk := Takimlar.bul(rakip)
	var guc: int = int(tk.get("guc", 72)) - 15 if not tk.is_empty() else 57
	var kv := _kart()
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 18); kv.add_child(h)
	h.add_child(Simge.Arma.yeni(tk, 72))
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(v)
	var tablo := Lig.tablo(); var sira := 0; var satir := []
	for i in tablo.size(): if tablo[i][0] == rakip: sira = i + 1; satir = tablo[i]
	v.add_child(Tema.etiket(rakip, 30, Tema.YAZI, false, "Bold"))
	v.add_child(Tema.etiket("Takım gücü %d · %s" % [int(tk.get("guc", 72)), ("%d. sıra · %d puan · averaj %+d" % [sira, int(satir[4]), int(satir[3])]) if sira > 0 else "ligde değil"], 21, Tema.SOLUK))
	if not tk.is_empty(): v.add_child(Tema.etiket("Stadyum: " + str(tk.stadyum), 20, Tema.SOLUK))
	# son 5 maç
	var s := Lig.sonuclar(); var form := []
	for f in Lig.fikstur():
		if (f.ev == rakip or f.dep == rakip) and s.has(f.id):
			var sk = s[f.id].get("skor", [0, 0])
			var a: int = int(sk[0]) if f.ev == rakip else int(sk[1]); var b: int = int(sk[1]) if f.ev == rakip else int(sk[0])
			form.append(["G" if a > b else ("B" if a == b else "M"), "%s %d–%d" % [f.dep if f.ev == rakip else f.ev, a, b]])
	var fh := HBoxContainer.new(); fh.add_theme_constant_override("separation", 8); kv.add_child(fh)
	fh.add_child(Tema.etiket("Son maçlar:", 21, Tema.SOLUK))
	if form.is_empty(): fh.add_child(Tema.etiket("henüz maç yok", 21, Tema.SOLUK))
	for x in form.slice(maxi(0, form.size() - 5)):
		fh.add_child(Tema.rozet(x[0], Tema.YESIL if x[0] == "G" else (Tema.VURGU if x[0] == "B" else Tema.KIRMIZI), 20))
	# ilk 11
	_baslik("Muhtemel ilk 11")
	var kadro := Kadro.takim_kadrosu(rakip, guc).slice(0, 11)
	var en: Dictionary = kadro[0]
	for o in kadro: if int(o.get("guc", 0)) > int(en.get("guc", 0)): en = o
	var lv := _kart(); lv.add_theme_constant_override("separation", 2)
	for o in kadro:
		var r := HBoxContainer.new(); r.add_theme_constant_override("separation", 12); lv.add_child(r)
		r.add_child(Tema.rozet(str(o.get("no", "")), Tema.KUTU, 18, false))
		var l := Tema.etiket("%s %s" % [o.get("ad", ""), o.get("soyad", "")], 22); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; r.add_child(l)
		r.add_child(Tema.etiket(str(o.get("mevki", "")), 19, Tema.SOLUK))
		r.add_child(Tema.rozet(str(o.get("guc", "")), Tema.VURGU if o == en else Tema.YAZI, 18))
	_not("En güçlü oyuncusu: %s %s (%s). Onu yakından takip et." % [en.get("ad", ""), en.get("soyad", ""), en.get("mevki", "")])
	icerik.add_child(Tema.dugme("‹ Lig", func(): sec("lig")))

# ───────── ARKADAŞ MAÇI ─────────
# Çevrimiçi: davet gönderen ev sahibi olur (maçı onun telefonu çalıştırır), kabul eden misafirdir.
var _davet_zaman := 0.0
func _arkadas():
	var kv := _kart()
	if Ortak.oyuncu.get("misafir", true) or Sunucu.kimlik_belirteci == "":
		kv.add_child(Tema.ust_yazi("Çevrimiçi maç", Tema.VURGU))
		kv.add_child(Tema.etiket("Çevrimiçi maç için hesabınla giriş yapmış olman gerekiyor (misafir ve çevrim dışı oynanamaz).", 22, Tema.SOLUK, true))
	else:
		kv.add_child(Tema.ust_yazi("Arkadaşını davet et", Tema.VURGU))
		kv.add_child(Tema.etiket("Arkadaşının oyundaki adını yaz. Kabul edince ikiniz aynı maçı oynarsınız; maçı senin telefonun yönetir.", 21, Tema.SOLUK, true))
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); kv.add_child(h)
		var ad := LineEdit.new(); ad.placeholder_text = "Arkadaşının adı"; ad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ad.custom_minimum_size = Vector2(0, 60); h.add_child(ad)
		var b := Tema.dugme("Davet gönder", func(): _davet_gonder(ad.text.strip_edges()), true); b.custom_minimum_size = Vector2(220, 60); h.add_child(b)
		_baslik("Gelen davetler")
		var dk := _kart()
		var liste := VBoxContainer.new(); liste.name = "Davetler"; dk.add_child(liste)
		liste.add_child(Tema.etiket("Yükleniyor…", 22, Tema.SOLUK))
		_davetleri_yukle(liste)
		# oda kodu: kodu alan arkadaş (adını bilmesen de) odaya katılır
		_baslik("Oda")
		var ok_ := _kart()
		var oh := HBoxContainer.new(); oh.add_theme_constant_override("separation", 12); ok_.add_child(oh)
		var kur := Tema.dugme("Oda kur", _oda_kur, true, 22); kur.custom_minimum_size = Vector2(170, 60); oh.add_child(kur)
		var kod := LineEdit.new(); kod.placeholder_text = "Oda kodu (4 hane)"; kod.max_length = 4
		kod.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER; kod.custom_minimum_size = Vector2(0, 60); kod.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		oh.add_child(kod)
		var kat := Tema.dugme("Katıl", func(): _odaya_katil(kod.text.strip_edges()), false, 22); kat.custom_minimum_size = Vector2(150, 60); oh.add_child(kat)
		var sureler := [4, 6, 8, 10]
		ok_.add_child(Tema.secenek("Maç süresi (oda sahibi belirler)", sureler.map(func(x): return "%d dk" % x), maxi(0, sureler.find(_oda_sure)), func(i): _oda_sure = sureler[i]))
		# turnuva
		_baslik("Turnuva")
		var tk := _kart()
		tk.add_child(Tema.etiket("4 ya da 8 kişilik eleme turnuvası: kur, kodu paylaş, dolunca başlat. Maçlar arkadaş maçı olarak oynanır.", 21, Tema.SOLUK, true))
		var th := HBoxContainer.new(); th.add_theme_constant_override("separation", 12); tk.add_child(th)
		var tb := Tema.dugme("Turnuvalarım (%d)" % Turnuva.kayitli().size(), _turnuvalar, true, 22); tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL; th.add_child(tb)
		# arkadaş ligi (Z16)
		_baslik("Arkadaş ligi")
		var alk := _kart()
		alk.add_child(Tema.etiket("Arkadaşlarınla 3–10 kişilik özel lig: herkesle bir ya da iki maç, puan tablosu, şampiyon. Maçlar arkadaş maçı olarak, istediğin sırayla oynanır.", 21, Tema.SOLUK, true))
		var alb := Tema.dugme("Arkadaş liglerim (%d)" % ArkadasLigi.kayitli().size(), _arkadas_ligleri, true, 22); alk.add_child(alb)
		# canlı maçlar (izle)
		_baslik("Canlı maçlar")
		var cv := _kart(); var cl := VBoxContainer.new(); cl.add_theme_constant_override("separation", 6); cv.add_child(cl)
		cl.add_child(Tema.etiket("Yükleniyor…", 21, Tema.SOLUK))
		_canli_yukle(cl)
		# arkadaşlar
		_baslik("Arkadaşlarım")
		var ak := _kart()
		var eh := HBoxContainer.new(); eh.add_theme_constant_override("separation", 12); ak.add_child(eh)
		var yeni := LineEdit.new(); yeni.placeholder_text = "Arkadaş ekle (oyundaki adı)"; yeni.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		yeni.custom_minimum_size = Vector2(0, 56); eh.add_child(yeni)
		var ekle := Tema.dugme("İstek gönder", func(): _arkadas_istek(yeni.text.strip_edges()), false, 20); ekle.custom_minimum_size = Vector2(200, 56); eh.add_child(ekle)
		var al := VBoxContainer.new(); al.add_theme_constant_override("separation", 6); ak.add_child(al)
		al.add_child(Tema.etiket("Yükleniyor…", 21, Tema.SOLUK))
		_arkadaslari_yukle(al)
	_baslik("Bu cihazda")
	var g := HBoxContainer.new(); g.add_theme_constant_override("separation", 14); icerik.add_child(g)
	_kutucuk(g, "top", Tema.KIRMIZI, "Hızlı maç", "Yapay zekâya karşı", func(): mac_baslat("serbest", {"rakip_adi": _rastgele_rakip(Ayar.profil.takim)}))
	_kutucuk(g, "koni", Tema.MAVI, "Antrenman", "Tek başına çalış", func(): sec("antrenman"))

# Menünün her yerinde gelen davet haberi (10 sn'de bir): kutu çıkar, "Tamam" Arkadaş sekmesini açar
var _haber_verilen := {}
func _davet_bekci() -> void:
	while is_inside_tree():
		if Sunucu.kimlik_belirteci != "" and Ayar.profil.ad != "" and secili != "arkadas":
			var v = await Sunucu.oku("davetler/" + Ortak.profil_of(Ayar.profil.ad))
			if v is Dictionary:
				for g in v:
					var d: Dictionary = v[g]
					var anahtar := "%s:%s" % [g, d.get("mac", "")]
					if _haber_verilen.has(anahtar) or Time.get_unix_time_from_system() - float(d.get("t", 0)) / 1000.0 > 600.0: continue
					_haber_verilen[anahtar] = true
					Ses.cal("duduk", 0.4)
					Ortak.kutu("Maç daveti", "%s seni çevrimiçi maça davet ediyor." % d.get("ad", "?"), "davet:" + anahtar, func(): if is_inside_tree(): sec("arkadas"))
		await get_tree().create_timer(10.0).timeout

func _davetleri_yukle(liste: VBoxContainer) -> void:
	var benim := Ortak.profil_of(Ayar.profil.ad)
	var v = await Sunucu.oku("davetler/" + benim)
	if not is_instance_valid(liste): return
	for c in liste.get_children(): c.queue_free()
	var var_mi := false
	if v is Dictionary:
		for gonderen in v:
			var d: Dictionary = v[gonderen]
			if Time.get_unix_time_from_system() - float(d.get("t", 0)) / 1000.0 > 600.0: continue      # 10 dk'dan eski davet
			var_mi = true
			var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12)
			h.add_child(Tema.etiket("%s seni maça davet ediyor" % d.get("ad", "?"), 24, Tema.YAZI, true))
			var b := Tema.dugme("Kabul et", func(): _davet_kabul(gonderen, d), true, 22); b.custom_minimum_size = Vector2(200, 52); h.add_child(b)
			liste.add_child(h)
	if not var_mi: liste.add_child(Tema.etiket("Davet yok.", 22, Tema.SOLUK))
	# sekme açık kaldıkça 4 sn'de bir yenile
	await get_tree().create_timer(4.0).timeout
	if is_instance_valid(liste) and secili == "arkadas": _davetleri_yukle(liste)

func _davet_gonder(ad: String, ek := {}) -> void:
	if ad.length() < 2: _mesaj("Davet", "Arkadaşının adını yaz."); return
	var id := "%d%04d" % [Time.get_unix_time_from_system(), randi() % 10000]
	var benim := Ortak.profil_of(Ayar.profil.ad)
	var kayit := {"ev": Sunucu.kullanici_id, "ev_ad": Ayar.profil.ad, "durum": "bekliyor", "t": {".sv": "timestamp"}, "sure": _oda_sure}
	for k in ek: kayit[k] = ek[k]
	var ok: bool = await Sunucu.yaz("maclar/" + id, kayit)
	ok = ok and await Sunucu.yaz("davetler/%s/%s" % [Ortak.profil_of(ad), benim], {"ad": Ayar.profil.ad, "mac": id, "t": {".sv": "timestamp"}})
	if not ok: _mesaj("Davet", "Davet gönderilemedi (internet bağlantısını kontrol et)."); return
	# bekleme ekranı: kabul edilince maç başlar (en çok 2 dk)
	_mesaj("Davet gönderildi", "%s bekleniyor… Kabul edince maç kendiliğinden başlar." % ad)
	var iptal := [false]
	(_katman.find_children("*", "Button", true, false)[0] as Button).text = "İptal"
	(_katman.find_children("*", "Button", true, false)[0] as Button).pressed.connect(func(): iptal[0] = true)
	for i in 60:
		await get_tree().create_timer(2.0).timeout
		if iptal[0]: break
		var m = await Sunucu.oku("maclar/" + id)
		if m is Dictionary and m.has("dep"):
			var mb := {"ag_rol": "ev", "ag_mac": id, "ev_ad": Ayar.profil.ad, "dep_ad": str(m.get("dep_ad", ad)), "sure_dk": _oda_sure}
			for k in ek: mb[k] = ek[k]
			mac_baslat("arkadas", mb)
			return
	Sunucu.yaz("davetler/%s/%s" % [Ortak.profil_of(ad), benim], null)
	if not iptal[0] and is_instance_valid(_katman): _katman.queue_free(); _mesaj("Davet", "%s daveti kabul etmedi." % ad)

func _davet_kabul(gonderen: String, d: Dictionary) -> void:
	var id: String = str(d.get("mac", ""))
	var m = await Sunucu.oku("maclar/" + id)
	if not (m is Dictionary) or m.has("dep"): _mesaj("Davet", "Bu davet artık geçerli değil."); return
	await Sunucu.yaz("maclar/%s/dep" % id, Sunucu.kullanici_id)
	await Sunucu.yaz("maclar/%s/dep_ad" % id, Ayar.profil.ad)
	Sunucu.yaz("davetler/%s/%s" % [Ortak.profil_of(Ayar.profil.ad), gonderen], null)
	var mb := {"ag_rol": "dep", "ag_mac": id, "ev_ad": str(m.get("ev_ad", "?")), "dep_ad": Ayar.profil.ad}
	if m.has("turnuva"): mb["turnuva"] = str(m.turnuva); mb["eslesme"] = str(m.get("eslesme", ""))
	if m.has("arkadas_ligi"): mb["arkadas_ligi"] = str(m.arkadas_ligi); mb["eslesme"] = str(m.get("eslesme", ""))
	mac_baslat("arkadas", mb)

var _oda_sure := 6

# ───────── ARKADAŞ LİGİ (Z16) ─────────
func _arkadas_ligleri():
	_temizle(); _baslik("Arkadaş ligi")
	var kv := _kart()
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); kv.add_child(h)
	var ad := LineEdit.new(); ad.placeholder_text = "Lig adı"; ad.text = "%s Ligi" % Ayar.profil.ad; ad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ad.custom_minimum_size = Vector2(0, 58); h.add_child(ad)
	var rov := [true]
	h.add_child(Tema.secenek("Maç", ["Rövanşlı", "Tek maç"], 0, func(i): rov[0] = i == 0))
	var kur := Tema.dugme("Kur", func():
		var kod: String = await ArkadasLigi.kur(ad.text.strip_edges() if ad.text.strip_edges() != "" else "Arkadaş Ligi", rov[0])
		if kod == "": _mesaj("Arkadaş ligi", "Kurulamadı (internet bağlantısını kontrol et).")
		else: _arkadas_ligi_ac(kod), true, 22)
	kur.custom_minimum_size = Vector2(130, 58); h.add_child(kur)
	var h2 := HBoxContainer.new(); h2.add_theme_constant_override("separation", 12); kv.add_child(h2)
	var kod_g := LineEdit.new(); kod_g.placeholder_text = "Lig kodu (6 hane)"; kod_g.max_length = 6; kod_g.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	kod_g.size_flags_horizontal = Control.SIZE_EXPAND_FILL; kod_g.custom_minimum_size = Vector2(0, 58); h2.add_child(kod_g)
	var kat := Tema.dugme("Katıl", func():
		var hata: String = await ArkadasLigi.katil(kod_g.text.strip_edges())
		if hata != "": _mesaj("Arkadaş ligi", hata)
		else: _arkadas_ligi_ac(kod_g.text.strip_edges()), false, 22)
	kat.custom_minimum_size = Vector2(130, 58); h2.add_child(kat)
	_baslik("Liglerim")
	var lv := _kart()
	if ArkadasLigi.kayitli().is_empty(): lv.add_child(Tema.etiket("Henüz bir arkadaş liginde değilsin.", 21, Tema.SOLUK))
	for kod in ArkadasLigi.kayitli():
		lv.add_child(Tema.dugme("Lig " + str(kod), func(): _arkadas_ligi_ac(kod), false, 22))
	icerik.add_child(Tema.dugme("‹ Arkadaş", func(): sec("arkadas")))

func _arkadas_ligi_ac(kod: String, veri = null):
	_temizle(); _baslik("Arkadaş ligi · " + kod)
	var t = veri
	if t == null:
		icerik.add_child(Tema.etiket("Yükleniyor…", 22, Tema.SOLUK))
		t = await Sunucu.oku(ArkadasLigi.YOL + kod)
		if not is_inside_tree(): return
		_temizle()
		if t is Dictionary: await ArkadasLigi.ilerlet(kod, t)
	if not (t is Dictionary):
		ArkadasLigi._kayit_sil(kod); _mesaj("Arkadaş ligi", "Lig bulunamadı (silinmiş olabilir)."); _arkadas_ligleri(); return
	var durum := str(t.get("durum", "kayit"))
	var kurucu: bool = str(t.get("kurucu", "")) == ArkadasLigi.benim()
	var uy: Dictionary = t.get("uyeler", {})
	_baslik("%s · %s" % [t.get("ad", "Arkadaş Ligi"), "rövanşlı" if t.get("rovans", false) else "tek maç"])
	var kv := _kart()
	kv.add_child(Tema.etiket("Kod: %s · Durum: %s · Katılımcı: %d/10" % [kod, {"kayit": "kayıt açık", "basladi": "sürüyor", "bitti": "bitti"}.get(durum, durum), uy.size()], 22, Tema.YAZI, true))
	if t.has("sampiyon"):
		var sh := HBoxContainer.new(); sh.add_theme_constant_override("separation", 12); kv.add_child(sh)
		sh.add_child(Simge.yeni("kupa", 44, Tema.VURGU)); sh.add_child(Tema.etiket("ŞAMPİYON: " + str(t.sampiyon), 30, Tema.VURGU, false, "Bold"))
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); kv.add_child(h)
	if durum == "kayit":
		kv.add_child(Tema.etiket(", ".join(uy.values().map(func(x): return str(x.get("ad", "?")))), 20, Tema.SOLUK, true))
		h.add_child(Tema.dugme("Kodu paylaş", func(): OS.shell_open("https://wa.me/?text=" + ("SAHA FUTBOL arkadaş ligine katıl! Kod: %s (Arkadaş › Arkadaş ligi › Katıl)" % kod).uri_encode()), false, 20))
		if kurucu:
			var bb := Tema.dugme("Başlat", func():
				if await ArkadasLigi.baslat(kod, t): _arkadas_ligi_ac(kod)
				else: _mesaj("Arkadaş ligi", "Başlatılamadı (en az 3 kişi gerekir)."), true, 20)
			bb.disabled = uy.size() < 3; h.add_child(bb)
	h.add_child(Tema.dugme("Yenile", func(): _arkadas_ligi_ac(kod), false, 20))
	if kurucu: h.add_child(Tema.dugme("Sil", func(): Tema.onay(self, "Ligi sil", "Lig herkes için silinsin mi?", "Sil", "Vazgeç", func(): await ArkadasLigi.sil(kod); _arkadas_ligleri()), false, 20))
	elif durum != "bitti": h.add_child(Tema.dugme("Ayrıl", func(): Tema.onay(self, "Ligden ayrıl", "Ayrılırsan kalan maçların hükmen 0-3 kaybedilir.", "Ayrıl", "Vazgeç", func(): await ArkadasLigi.ayril(kod, t); _arkadas_ligleri()), false, 20))
	if durum == "kayit":
		icerik.add_child(Tema.dugme("‹ Arkadaş ligleri", _arkadas_ligleri)); return
	# maçlarım
	var mm := ArkadasLigi.maclarim(t)
	if not mm.is_empty() and durum == "basladi":
		_baslik("Oynanacak maçların")
		var mv := _kart(); mv.add_theme_constant_override("separation", 6)
		for x in mm:
			var r := HBoxContainer.new(); r.add_theme_constant_override("separation", 12); mv.add_child(r)
			r.add_child(Tema.rozet("%d. hafta" % int(x[2]), Tema.KUTU, 17, false))
			var e := Tema.etiket(("%s – %s" % [Ayar.profil.ad, x[1]]) if x[3] else ("%s – %s" % [x[1], Ayar.profil.ad]), 22); e.size_flags_horizontal = Control.SIZE_EXPAND_FILL; r.add_child(e)
			var ob := Tema.dugme("Davet et ve oyna", func(): _davet_gonder(str(x[1]), {"arkadas_ligi": kod, "eslesme": str(x[0])}), true, 20)
			ob.custom_minimum_size = Vector2(230, 50); r.add_child(ob)
	# puan tablosu
	_baslik("Puan durumu")
	var tv := _kart(); tv.add_theme_constant_override("separation", 2)
	var bas := ["#", "Oyuncu", "O", "G", "B", "M", "Av", "P"]
	var ust := HBoxContainer.new(); ust.add_theme_constant_override("separation", 10); tv.add_child(ust)
	for i in bas.size():
		var l := Tema.etiket(bas[i], 17, Tema.SOLUK, false, "Bold"); l.custom_minimum_size = Vector2(44 if i != 1 else 0, 0)
		if i == 1: l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		else: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ust.add_child(l)
	var tb := ArkadasLigi.tablo(t)
	for i in tb.size():
		var s_: Array = tb[i]
		var r := HBoxContainer.new(); r.add_theme_constant_override("separation", 10); tv.add_child(r)
		var ben: bool = str(s_[0]) == str(Ayar.profil.ad)
		for j in [-1, 0, 1, 2, 3, 4, 7, 8]:
			var y := str(i + 1) if j == -1 else str(s_[j])
			if j == 0 and ArkadasLigi._ayrildi_mi(t, str(s_[0])): y += " (ayrıldı)"
			var l := Tema.etiket(y, 22, Tema.VURGU if ben else Tema.YAZI, false, "Bold" if (ben or j == 8) else "")
			l.custom_minimum_size = Vector2(44 if j != 0 else 0, 0)
			if j == 0: l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			else: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			r.add_child(l)
	# fikstür ve sonuçlar
	_baslik("Fikstür")
	var fv := _kart(); fv.add_theme_constant_override("separation", 4)
	var anahtarlar: Array = t.get("maclar", {}).keys()
	anahtarlar.sort_custom(func(a, b): return int(t.maclar[a].hafta) < int(t.maclar[b].hafta) or (int(t.maclar[a].hafta) == int(t.maclar[b].hafta) and str(a) < str(b)))
	for k in anahtarlar:
		var m: Dictionary = t.maclar[k]
		var r := HBoxContainer.new(); r.add_theme_constant_override("separation", 12); fv.add_child(r)
		r.add_child(Tema.rozet("%d" % int(m.hafta), Tema.KUTU, 17, false))
		var e := Tema.etiket("%s – %s" % [m.a, m.b], 21); e.size_flags_horizontal = Control.SIZE_EXPAND_FILL; r.add_child(e)
		if m.has("skor"): r.add_child(Tema.rozet("%d – %d%s" % [int(m.skor[0]), int(m.skor[1]), " hükmen" if m.get("hukmen", false) else ""], Tema.YAZI, 18))
		else: r.add_child(Tema.etiket("oynanmadı", 18, Tema.SOLUK))
	icerik.add_child(Tema.dugme("‹ Arkadaş ligleri", _arkadas_ligleri))

# ───────── TURNUVA ─────────
func _turnuvalar():
	_temizle(); _baslik("Turnuva")
	var kv := _kart()
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); kv.add_child(h)
	var ad := LineEdit.new(); ad.placeholder_text = "Turnuva adı"; ad.text = "%s Kupası" % Ayar.profil.ad; ad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ad.custom_minimum_size = Vector2(0, 58); h.add_child(ad)
	var boy := [4]
	var bs := Tema.secenek("Kişi", ["4", "8"], 0, func(i): boy[0] = [4, 8][i]); h.add_child(bs)
	var kur := Tema.dugme("Kur", func():
		var kod: String = await Turnuva.kur(ad.text.strip_edges() if ad.text.strip_edges() != "" else "Turnuva", boy[0])
		if kod == "": _mesaj("Turnuva", "Kurulamadı (internet bağlantısını kontrol et).")
		else: _turnuva_ac(kod), true, 22)
	kur.custom_minimum_size = Vector2(130, 58); h.add_child(kur)
	var h2 := HBoxContainer.new(); h2.add_theme_constant_override("separation", 12); kv.add_child(h2)
	var kod_g := LineEdit.new(); kod_g.placeholder_text = "Turnuva kodu (6 hane)"; kod_g.max_length = 6; kod_g.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	kod_g.size_flags_horizontal = Control.SIZE_EXPAND_FILL; kod_g.custom_minimum_size = Vector2(0, 58); h2.add_child(kod_g)
	var kat := Tema.dugme("Katıl", func():
		var hata: String = await Turnuva.katil(kod_g.text.strip_edges())
		if hata != "": _mesaj("Turnuva", hata)
		else: _turnuva_ac(kod_g.text.strip_edges()), false, 22)
	kat.custom_minimum_size = Vector2(130, 58); h2.add_child(kat)
	_baslik("Turnuvalarım")
	var lv := _kart()
	if Turnuva.kayitli().is_empty(): lv.add_child(Tema.etiket("Henüz bir turnuvada değilsin.", 21, Tema.SOLUK))
	for kod in Turnuva.kayitli():
		var b := Tema.dugme("Turnuva " + str(kod), func(): _turnuva_ac(kod), false, 22); lv.add_child(b)
	icerik.add_child(Tema.dugme("‹ Arkadaş", func(): sec("arkadas")))

func _turnuva_ac(kod: String):
	_temizle(); _baslik("Turnuva · " + kod)
	icerik.add_child(Tema.etiket("Yükleniyor…", 22, Tema.SOLUK))
	var t = await Sunucu.oku("turnuvalar/" + kod)
	if not is_inside_tree(): return
	_temizle()
	if not (t is Dictionary):
		Turnuva._kayit_sil(kod); _mesaj("Turnuva", "Turnuva bulunamadı (silinmiş olabilir)."); _turnuvalar(); return
	await Turnuva.ilerlet(kod, t)
	var boyut := int(t.get("boyut", 4)); var durum := str(t.get("durum", "kayit"))
	var kurucu: bool = str(t.get("kurucu", "")) == Turnuva.benim()
	_baslik("%s · %d kişilik" % [t.get("ad", "Turnuva"), boyut])
	var kv := _kart()
	var uy: Dictionary = t.get("uyeler", {})
	kv.add_child(Tema.etiket("Kod: %s · Durum: %s · Katılımcı: %d/%d" % [kod, {"kayit": "kayıt açık", "basladi": "sürüyor", "bitti": "bitti"}.get(durum, durum), uy.size(), boyut], 22, Tema.YAZI, true))
	kv.add_child(Tema.etiket(", ".join(uy.values().map(func(x): return str(x.get("ad", "?")) + (" (ayrıldı)" if x.get("ayrildi", false) else ""))), 20, Tema.SOLUK, true))
	if t.has("sampiyon"): kv.add_child(Tema.etiket("ŞAMPİYON: " + str(t.sampiyon), 30, Tema.VURGU, false, "Bold"))
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); kv.add_child(h)
	if durum == "kayit":
		h.add_child(Tema.dugme("Kodu paylaş", func(): OS.shell_open("https://wa.me/?text=" + ("SAHA FUTBOL turnuvasına katıl! Kod: %s (Arkadaş › Turnuva › Katıl)" % kod).uri_encode()), false, 20))
		if kurucu and uy.size() == boyut:
			h.add_child(Tema.dugme("Başlat", func():
				if await Turnuva.baslat(kod, t): _turnuva_ac(kod)
				else: _mesaj("Turnuva", "Başlatılamadı."), true, 20))
	var sira := Turnuva.siradaki(t)
	if durum == "basladi" and not sira.is_empty():
		h.add_child(Tema.dugme("Maçı oyna: %s" % sira[1], func(): _davet_gonder(str(sira[1]), {"turnuva": kod, "eslesme": str(sira[0])}), true, 20))
	h.add_child(Tema.dugme("Yenile", func(): _turnuva_ac(kod), false, 20))
	if kurucu: h.add_child(Tema.dugme("Sil", func(): Tema.onay(self, "Turnuvayı sil", "Turnuva herkes için silinsin mi?", "Sil", "Vazgeç", func(): await Turnuva.sil(kod); _turnuvalar()), false, 20))
	elif durum != "bitti": h.add_child(Tema.dugme("Ayrıl", func(): Tema.onay(self, "Turnuvadan ayrıl", "Ayrılırsan kalan maçların hükmen kaybedilir.", "Ayrıl", "Vazgeç", func(): await Turnuva.ayril(kod, t); _turnuvalar()), false, 20))
	# eşleşme ağacı
	var maclar: Dictionary = t.get("maclar", {})
	var tur := 1
	while true:
		var l := []
		for i in 8:
			if maclar.has("%d_%d" % [tur, i]): l.append(maclar["%d_%d" % [tur, i]])
		if l.is_empty(): break
		_baslik(Turnuva.tur_adi(tur, boyut))
		var tv := _kart(); tv.add_theme_constant_override("separation", 4)
		for m in l:
			var r := HBoxContainer.new(); r.add_theme_constant_override("separation", 12); tv.add_child(r)
			var e := Tema.etiket("%s – %s" % [m.a, m.b], 22); e.size_flags_horizontal = Control.SIZE_EXPAND_FILL; r.add_child(e)
			if m.has("kazanan"):
				var sk: Array = m.get("skor", [0, 0])
				r.add_child(Tema.rozet("%d – %d%s%s" % [int(sk[0]), int(sk[1]), (" (pen. %s)" % m.pen) if m.has("pen") else "", " hükmen" if m.get("hukmen", false) else ""], Tema.YAZI, 18))
				r.add_child(Tema.etiket("› " + str(m.kazanan), 20, Tema.VURGU))
			else: r.add_child(Tema.etiket("oynanmadı", 18, Tema.SOLUK))
		tur += 1
	icerik.add_child(Tema.dugme("‹ Turnuvalar", _turnuvalar))

# ── Çevrimiçi durum: menüdeyken 30 sn'de bir "cevrimici/<profil>" (ad, zaman, durum) yazılır; 90 sn'den eskisi çevrim dışı ──
func _durum_bekci() -> void:
	while is_inside_tree():
		if Sunucu.kimlik_belirteci != "" and str(Ayar.profil.get("ad", "")) != "":
			Sunucu.yaz("cevrimici/" + Ortak.profil_of(Ayar.profil.ad), {"ad": Ayar.profil.ad, "d": "menüde", "t": {".sv": "timestamp"}})
		await get_tree().create_timer(30.0).timeout

func _arkadas_istek(ad: String) -> void:
	if ad.length() < 2 or Ortak.profil_of(ad) == Ortak.profil_of(Ayar.profil.ad): _mesaj("Arkadaş ekle", "Arkadaşının oyundaki adını yaz."); return
	var ben := Ortak.profil_of(Ayar.profil.ad); var o := Ortak.profil_of(ad)
	var var_olan = await Sunucu.oku("arkadaslar/%s/%s" % [ben, o])
	if var_olan is Dictionary and str(var_olan.get("durum", "")) == "arkadas": _mesaj("Arkadaş ekle", "%s zaten arkadaşın." % ad); return
	var ok: bool = await Sunucu.yaz("arkadaslar/%s/%s" % [o, ben], {"ad": Ayar.profil.ad, "durum": "istek", "t": {".sv": "timestamp"}})
	ok = ok and await Sunucu.yaz("arkadaslar/%s/%s" % [ben, o], {"ad": ad, "durum": "gonderildi", "t": {".sv": "timestamp"}})
	_mesaj("Arkadaş ekle", ("İstek gönderildi. %s kabul edince listende görünür." % ad) if ok else "Gönderilemedi (internet bağlantısını kontrol et).")
	if ok and secili == "arkadas": sec("arkadas")

func _arkadas_yanit(o: String, ad: String, kabul: bool) -> void:
	var ben := Ortak.profil_of(Ayar.profil.ad)
	if kabul:
		await Sunucu.yaz("arkadaslar/%s/%s" % [ben, o], {"ad": ad, "durum": "arkadas", "t": {".sv": "timestamp"}})
		await Sunucu.yaz("arkadaslar/%s/%s" % [o, ben], {"ad": Ayar.profil.ad, "durum": "arkadas", "t": {".sv": "timestamp"}})
	else:
		await Sunucu.yaz("arkadaslar/%s/%s" % [ben, o], null)
		await Sunucu.yaz("arkadaslar/%s/%s" % [o, ben], null)
	if secili == "arkadas": sec("arkadas")

func _arkadaslari_yukle(al: VBoxContainer) -> void:
	var ben := Ortak.profil_of(Ayar.profil.ad)
	var v = await Sunucu.oku("arkadaslar/" + ben)
	if not is_instance_valid(al): return
	for c in al.get_children(): c.queue_free()
	if not (v is Dictionary) or v.is_empty():
		al.add_child(Tema.etiket("Henüz arkadaşın yok. Adını yazıp istek gönder.", 21, Tema.SOLUK, true)); return
	var simdi := Time.get_unix_time_from_system()
	var sirali: Array = v.keys()
	sirali.sort_custom(func(a, b): return int(v[a].get("durum", "") == "istek") > int(v[b].get("durum", "") == "istek"))
	for o in sirali:
		var x: Dictionary = v[o]
		var ad := str(x.get("ad", o)); var du := str(x.get("durum", ""))
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); al.add_child(h)
		var nokta := ColorRect.new(); nokta.custom_minimum_size = Vector2(14, 14); nokta.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		nokta.color = Tema.SOLUK; h.add_child(nokta)
		var l := Tema.etiket(ad, 24); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l)
		var dl := Tema.etiket("", 19, Tema.SOLUK); h.add_child(dl)
		match du:
			"istek":
				dl.text = "seni arkadaş olarak eklemek istiyor"
				var k := Tema.dugme("Kabul", func(): _arkadas_yanit(o, ad, true), true, 20); k.custom_minimum_size = Vector2(120, 50); h.add_child(k)
				var r := Tema.dugme("Reddet", func(): _arkadas_yanit(o, ad, false), false, 20); r.custom_minimum_size = Vector2(120, 50); h.add_child(r)
			"gonderildi":
				dl.text = "istek bekliyor"
				var r := Tema.dugme("Geri al", func(): _arkadas_yanit(o, ad, false), false, 20); r.custom_minimum_size = Vector2(120, 50); h.add_child(r)
			_:
				var c = await Sunucu.oku("cevrimici/" + str(o))
				if not is_instance_valid(al): return
				var acik: bool = c is Dictionary and simdi - float(c.get("t", 0)) / 1000.0 < 90.0
				nokta.color = Tema.YESIL if acik else Tema.SOLUK
				dl.text = (str(c.get("d", "çevrimiçi")) if acik else "çevrim dışı")
				var d := Tema.dugme("Davet et", func(): _davet_gonder(ad), true, 20); d.custom_minimum_size = Vector2(140, 50); d.disabled = not acik; h.add_child(d)
				var r := Tema.dugme("Sil", func(): Tema.onay(self, "Arkadaşlıktan çıkar", "%s listenden silinsin mi?" % ad, "Sil", "Vazgeç", func(): _arkadas_yanit(o, ad, false)), false, 20)
				r.custom_minimum_size = Vector2(90, 50); h.add_child(r)

# Canlı maçlar: son 2 dakikada güncellenen çevrimiçi maçlar; "İzle" ile maç seyirci olarak izlenir (girdi yok)
func _canli_yukle(cl: VBoxContainer) -> void:
	var v = await Sunucu.oku("canli")
	if not is_instance_valid(cl): return
	for c in cl.get_children(): c.queue_free()
	var simdi := Time.get_unix_time_from_system(); var var_mi := false
	if v is Dictionary:
		for id in v:
			var x: Dictionary = v[id]
			if simdi - float(x.get("t", 0)) / 1000.0 > 120.0: continue
			var_mi = true
			var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); cl.add_child(h)
			h.add_child(Tema.rozet("CANLI", Tema.KIRMIZI, 16))
			var sk: Array = x.get("skor", [0, 0])
			var l := Tema.etiket("%s  %d – %d  %s   %d'" % [x.get("ev_ad", "?"), int(sk[0]), int(sk[1]), x.get("dep_ad", "?"), int(x.get("dk", 0))], 22)
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l)
			var b := Tema.dugme("İzle", func(): mac_baslat("izle", {"ag_rol": "izle", "ag_mac": str(id), "ev_ad": str(x.get("ev_ad", "EV")), "dep_ad": str(x.get("dep_ad", "DEP"))}), true, 20)
			b.custom_minimum_size = Vector2(130, 50); h.add_child(b)
	if not var_mi: cl.add_child(Tema.etiket("Şu an oynanan çevrimiçi maç yok.", 21, Tema.SOLUK))

# ── Oda kodu: kuran ev sahibi olur; 4 haneli kodu alan arkadaş "Katıl" ile maça girer (10 dk geçerli) ──
func _oda_kur() -> void:
	var id := "%d%04d" % [Time.get_unix_time_from_system(), randi() % 10000]
	var kod := "%04d" % (randi() % 10000)
	var ok: bool = await Sunucu.yaz("maclar/" + id, {"ev": Sunucu.kullanici_id, "ev_ad": Ayar.profil.ad, "durum": "bekliyor", "t": {".sv": "timestamp"}, "sure": _oda_sure})
	ok = ok and await Sunucu.yaz("odalar/" + kod, {"mac": id, "ev_ad": Ayar.profil.ad, "t": {".sv": "timestamp"}})
	if not ok: _mesaj("Oda", "Oda kurulamadı (internet bağlantısını kontrol et)."); return
	_mesaj("Oda kodu: " + kod, "Kodu arkadaşına ver: Arkadaş › Oda › kodu yaz › Katıl. Katılınca maç kendiliğinden başlar.")
	var iptal := [false]
	var dugmeler := _katman.find_children("*", "Button", true, false)
	(dugmeler[0] as Button).text = "İptal"
	(dugmeler[0] as Button).pressed.connect(func(): iptal[0] = true)
	var pay := Tema.dugme("Kodu paylaş", func(): OS.shell_open("https://wa.me/?text=" + ("SAHA FUTBOL maçına gel! Oda kodu: %s (Arkadaş › Oda › Katıl)" % kod).uri_encode()), false, 20)
	(dugmeler[0] as Button).get_parent().add_child(pay)
	for i in 300:
		await get_tree().create_timer(2.0).timeout
		if iptal[0]: break
		var m = await Sunucu.oku("maclar/" + id)
		if m is Dictionary and m.has("dep"):
			Sunucu.yaz("odalar/" + kod, null)
			mac_baslat("arkadas", {"ag_rol": "ev", "ag_mac": id, "ev_ad": Ayar.profil.ad, "dep_ad": str(m.get("dep_ad", "Rakip")), "sure_dk": _oda_sure})
			return
	Sunucu.yaz("odalar/" + kod, null)
	if not iptal[0] and is_instance_valid(_katman): _katman.queue_free(); _mesaj("Oda", "Kimse katılmadı, oda kapandı.")

func _odaya_katil(kod: String) -> void:
	if not kod.is_valid_int() or kod.length() != 4: _mesaj("Oda", "4 haneli oda kodunu yaz."); return
	var o = await Sunucu.oku("odalar/" + kod)
	if not (o is Dictionary) or Time.get_unix_time_from_system() - float(o.get("t", 0)) / 1000.0 > 600.0:
		_mesaj("Oda", "Bu kodla açık oda yok."); return
	_davet_kabul("oda", {"mac": str(o.get("mac", ""))})

# ───────── TAKIM ─────────
func _takim():
	var g := GridContainer.new(); g.columns = 3; g.add_theme_constant_override("h_separation", 12); g.add_theme_constant_override("v_separation", 12); icerik.add_child(g)
	for d in [["kalkan", "Takımım", "Ad, arma, renkler", Tema.VURGU2, _takim_kur], ["transfer", "Transfer", "Günlük piyasa", Color(0.75, 0.45, 1.0), _transfer], ["forma", "Forma", "Renkleri düzenle", Tema.KIRMIZI, _forma_duzenle],
			["top", "Duran top", "Uzmanlar", Tema.MAVI, _uzmanlar], ["sponsor", "Sponsor", "Teklifler", Tema.VURGU, _sponsorlar], ["ev", "Stadyum", "Tesisler · %d. seviye" % Tesis.seviye(), Tema.YESIL, _stadyum_sayfasi],
			["kupa", "Kariyer", "Hedef · güven · teklifler", Tema.VURGU, _kariyer_sayfasi],
			["siralama", "Akademi", "Gençler · gözlemci", Color(0.3, 0.85, 0.95), _akademi_sayfasi],
			["koni", "Diziliş", "Sahada sürükle-bırak", Tema.YESIL, _dizilis_sayfasi]]:
		_kutucuk(g, d[0], d[3], d[1], d[2], d[4]).custom_minimum_size = Vector2(0, 116)
	_teklif_uret()
	var tek: Array = Ayar.profil.get("teklifler", [])
	if not tek.is_empty():
		_baslik("Gelen transfer teklifleri")
		var tv := _kart()
		for t in tek:
			var o = _kadroda(int(t.no))
			if o == null: continue
			var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); tv.add_child(h)
			var l := Tema.etiket("%s, %s %s için %s SL teklif etti (değer %s SL)" % [t.kulup, o.ad, o.soyad, _sayi(int(t.tutar)), _sayi(Kadro.fiyat(o))], 21, Tema.YAZI, true)
			h.add_child(l)
			var b := Tema.dugme("Kabul et", func(): _sat(t), true, 20); b.custom_minimum_size = Vector2(150, 50); h.add_child(b)
			var b2 := Tema.dugme("Reddet", func(): _teklif_sil(t); sec("takim"), false, 20); b2.custom_minimum_size = Vector2(130, 50); h.add_child(b2)
	_baslik("Kadro")
	if _yer_degis >= 0:
		var k0: Array = Kadro.kullanici()
		if _yer_degis < k0.size(): _not("Yer değiştir: %s %s ile değişecek oyuncuya dokun." % [k0[_yer_degis].ad, k0[_yer_degis].soyad])
	_kadro_tablosu(Kadro.kullanici(), func(_o): pass, "")
	_not("İlk 11 üstte; soluk satırlar yedek. Hız, şut ve pas değerleri maçta oyuncunun en yüksek hızını, şut ve pas isabetini belirler. Yetenek yıldızı çalım hareketlerini belirler: makas ve topuk 2 yıldız, rabona 3, Zidane dönüşü 4 yıldız ister; yıldızı yetmeyen oyuncu çoğu zaman beceremez.")

# Kadro/piyasa tablosu: no · mevki rozeti · ad · güç rozeti · hız/şut/pas · (isteğe bağlı düğme)
func _kadro_tablosu(liste: Array, dugme: Callable, dugme_yazi: String):
	var v := _kart(); v.add_theme_constant_override("separation", 2)
	var bh := HBoxContainer.new(); bh.add_theme_constant_override("separation", 12); v.add_child(bh)
	for x in [["No", 44], ["Mevki", 66], ["Oyuncu", 0], ["Güç", 60], ["Hız", 50], ["Şut", 50], ["Pas", 50], ["Yetenek", 92]] + ([[dugme_yazi, 292]] if dugme_yazi != "" else []):
		var l := Tema.etiket(x[0].to_upper(), 16, Tema.SOLUK, false, "Bold"); l.custom_minimum_size = Vector2(x[1], 0)
		if x[1] == 0: l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		else: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bh.add_child(l)
	for i in liste.size():
		var o: Dictionary = liste[i]
		var sat := PanelContainer.new(); var st := Tema.kutu_stil(Color(1, 1, 1, 0.035) if i % 2 == 0 else Color(0, 0, 0, 0), 8)
		st.content_margin_top = 5; st.content_margin_bottom = 5; sat.add_theme_stylebox_override("panel", st); v.add_child(sat)
		if dugme_yazi == "" and i == 11: v.move_child(sat, v.get_child_count() - 1)
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); sat.add_child(h)
		if dugme_yazi == "": _dokunulur(sat, func(): _kadro_dokun(o))
		var soluk: bool = dugme_yazi == "" and i >= 11
		h.modulate = Color(1, 1, 1, 0.55) if soluk else Color.WHITE
		var no := Tema.etiket(str(o.no) if int(o.no) > 0 else "–", 22, Tema.SOLUK, false, "Bold"); no.custom_minimum_size = Vector2(44, 0); no.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; h.add_child(no)
		var mv := Tema.rozet(o.mevki, Tema.mevki_rengi(o.mevki), 17); mv.custom_minimum_size = Vector2(66, 0); mv.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(mv)
		var ad := Tema.etiket("%s %s%s" % [o.ad, o.soyad, "  (K)" if o.get("kaptan", false) else ""], 23, Tema.YAZI, false, "Bold" if o.get("ozel", false) else "")
		ad.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ad.clip_text = true; h.add_child(ad)
		var dy := Kadro.durum_yazisi(o)
		if dy != "": h.add_child(Tema.rozet(dy, Tema.KIRMIZI, 15, false))
		elif int(o.get("sari_birikim", 0)) > 0: h.add_child(Tema.rozet("%d SARI" % int(o.sari_birikim), Color(1, 0.85, 0.1), 15))
		var sr := Kadro.sozlesme_rozeti(o) if dugme_yazi == "" else ""
		if sr != "": h.add_child(Tema.rozet(sr, Tema.MAVI if sr != "SON SEZON" else Color(1.0, 0.55, 0.15), 15, false))
		var gr := Tema.rozet(str(o.guc), Tema.guc_rengi(int(o.guc)), 20); gr.custom_minimum_size = Vector2(60, 0); gr.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(gr)
		for k in ["hiz", "sut", "pas"]:
			var l := Tema.etiket(str(o[k]), 22, Tema.guc_rengi(int(o[k])).lerp(Tema.YAZI, 0.45)); l.custom_minimum_size = Vector2(50, 0); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; h.add_child(l)
		var yld: int = Mac.yetenek(o)
		var yl := Yildizlar.new(yld, 14.0); yl.custom_minimum_size.x = 92; yl.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(yl)
		if dugme_yazi != "": dugme.call(o, h)

var _alt_sayfa := false
func _temizle():
	_alt_sayfa = true
	_kaydirici.scroll_vertical = 0
	_kaydirma_ayarla.call_deferred()
	for c in icerik.get_children(): c.queue_free()

var _kiralik_modu := false
func _transfer():
	_temizle()
	_baslik("Transfer piyasası")
	var kv := _kart()
	var h := HBoxContainer.new(); kv.add_child(h)
	var l := Tema.etiket("Satın aldığın oyuncu, kadronda aynı mevkideki en zayıf oyuncunun yerine geçer; gidenin değerinin yarısı hesabına döner. Piyasa her gün yenilenir. Önce kulübüyle pazarlık edersin, sonra menajeriyle maaşta anlaşırsın.", 20, Tema.SOLUK, true)
	h.add_child(l)
	var dn0 := Pazarlik.donem()
	var dk := _kart(null, Color(0.35, 0.06, 0.08, 0.95) if dn0.son_gun else (Color(0.06, 0.2, 0.1, 0.95) if dn0.acik else Color(0.12, 0.12, 0.15, 0.95)))
	dk.add_child(Tema.etiket(("TRANSFERİN SON GÜNÜ! " if dn0.son_gun else "") + str(dn0.ad) + ("" if dn0.acik else (" · %d. haftada açılır" % int(dn0.bitis) if int(dn0.bitis) > 0 else " · sezon sonunda açılır")), 24, Tema.VURGU if dn0.son_gun else Tema.YAZI, true, "Bold"))
	if dn0.son_gun: dk.add_child(Tema.etiket("Bazı kulüpler oyuncularını yüzde 15–25 indirimle elden çıkarıyor; yıldızların fiyatı ise şişti. Kulüplerden son dakika teklifleri de gelebilir.", 19, Tema.SOLUK, true))
	dk.add_child(Tema.etiket("Transfer bütçesi: %s SL kaldı · Maaşlar %d / %d SL (maç başına tavan)" % [_sayi(Finans.kalan_butce()), Finans.maas_kullanim(), Finans.tavan()], 19, Tema.SOLUK, true))
	var bh := HBoxContainer.new(); bh.add_theme_constant_override("separation", 6); h.add_child(bh)
	bh.add_child(Simge.yeni("para", 28, Tema.VURGU)); bh.add_child(Tema.etiket(_sayi(int(Ayar.profil.sl)), 30, Tema.VURGU, false, "Bold"))
	var alinan: Array = Ayar.profil.get("alinan", [])
	var mh := HBoxContainer.new(); mh.add_theme_constant_override("separation", 10); icerik.add_child(mh)
	for x in [["Satın al", false], ["Kirala (sezon sonuna kadar)", true]]:
		var mb := Tema.dugme(x[0], func(): _kiralik_modu = x[1]; _transfer(), _kiralik_modu == x[1], 20)
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL; mh.add_child(mb)
	if _kiralik_modu:
		_not("Kiralanan oyuncu sezon sonuna kadar oynar, aynı mevkideki en zayıf oyuncun o süre kadro dışı kalır ve sezon sonunda döner. Bedel: değerin 1/5'i.")
		_kadro_tablosu(Kadro.piyasa(), func(o: Dictionary, sat: HBoxContainer):
			var anahtar := "%s-%s-%s" % [Time.get_date_string_from_system(), o.ad, o.soyad]
			var bedel := Sozlesme.kiralik_bedel(o)
			var b := Tema.dugme("Kirala · %s SL" % _sayi(bedel), func():
				var n := Sozlesme.kirala(o)
				if n == "": _mesaj("Kiralanamadı", "Bakiye yetersiz ya da uygun yer yok."); return
				var al: Array = Ayar.profil.get("alinan", []); al.append(anahtar); Ayar.profil["alinan"] = al; Ayar.kaydet()
				_mesaj("Kiralık oyuncu geldi", n); _transfer(), true, 20)
			b.custom_minimum_size = Vector2(292, 48)
			b.disabled = alinan.has(anahtar) or int(Ayar.profil.sl) < bedel
			if alinan.has(anahtar): b.text = "Alındı"
			if b.disabled: b.modulate = Color(1, 1, 1, 0.45)
			sat.add_child(b), "Kirala")
		icerik.add_child(Tema.dugme("‹ Takım", func(): sec("takim")))
		return
	var dn := Pazarlik.donem()
	_kadro_tablosu(Kadro.piyasa(), func(o: Dictionary, sat: HBoxContainer):
		var anahtar := "%s-%s-%s" % [Time.get_date_string_from_system(), o.ad, o.soyad]
		var fiyat := Pazarlik.fiyat(o)
		var pd := Pazarlik.durum(anahtar, o)
		var b := Tema.dugme(("İndirimli · %s SL" if Pazarlik.indirimli(o) else "Pazarlık · %s SL") % _sayi(fiyat), func(): _pazarlik_penceresi(o, anahtar), true, 19)
		b.custom_minimum_size = Vector2(250, 48)
		b.disabled = alinan.has(anahtar) or pd.durum == "bitti" or not dn.acik
		if alinan.has(anahtar): b.text = "Alındı"
		elif pd.durum == "bitti": b.text = "Görüşme bitti"
		elif not dn.acik: b.text = "Dönem kapalı"
		if b.disabled: b.modulate = Color(1, 1, 1, 0.45)
		sat.add_child(b), "Pazarlık")
	icerik.add_child(Tema.dugme("‹ Takım", func(): sec("takim")))

# ── Stadyum ve tesisler (Z11) ──
var _st_onizle := 0
func _stadyum_sayfasi():
	_temizle()
	_baslik("Stadyum ve tesisler")
	var sv := Tesis.seviye()
	if _st_onizle == 0: _st_onizle = mini(sv + 1, Tesis.EN_YUKSEK)
	var kv := _kart()
	var ust := HBoxContainer.new(); ust.add_theme_constant_override("separation", 10); kv.add_child(ust)
	var tk := Takimlar.bul(str(Ayar.profil.get("takim", "")))
	var sad: String = tk.get("stadyum", "Stadyum") if not tk.is_empty() else "Stadyum"
	var bl := Tema.etiket("%s · %d. seviye: %s · %s kişilik" % [sad, sv, Tesis.STADYUM[sv].ad, _sayi(Tesis.kapasite(sv))], 24, Tema.YAZI, true, "Bold")
	bl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ust.add_child(bl)
	var bh := HBoxContainer.new(); bh.add_theme_constant_override("separation", 6); ust.add_child(bh)
	bh.add_child(Simge.yeni("para", 28, Tema.VURGU)); bh.add_child(Tema.etiket(_sayi(int(Ayar.profil.sl)), 30, Tema.VURGU, false, "Bold"))
	# seviye seçici (önizleme)
	var sec_h := HBoxContainer.new(); sec_h.add_theme_constant_override("separation", 8); kv.add_child(sec_h)
	for i in range(1, Tesis.EN_YUKSEK + 1):
		var yazi := "%d · %s" % [i, Tesis.STADYUM[i].ad]
		var b := Tema.dugme(yazi, func(): _st_onizle = i; _stadyum_sayfasi(), i == _st_onizle, 18)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.custom_minimum_size = Vector2(0, 46)
		if i == sv: b.text = "✓ " + yazi
		sec_h.add_child(b)
	var on := StadyumOnizleme.new(); kv.add_child(on)
	on.goster(_st_onizle, tk.get("koltuk", Color(0.82, 0.08, 0.1)) if not tk.is_empty() else Color(0.82, 0.08, 0.1))
	var d: Dictionary = Tesis.STADYUM[_st_onizle]
	kv.add_child(Tema.etiket("%s · %s kişilik%s" % [d.ad, _sayi(Tesis.kapasite(_st_onizle)), " · canlı TV ekranı" if int(d.tv) > 0 else ""], 22, Tema.VURGU, true, "Bold"))
	kv.add_child(Tema.etiket(d.anlat, 20, Tema.SOLUK, true))
	if _st_onizle == sv + 1:
		var f: int = d.fiyat
		var yb := Tema.dugme("Yükselt · %s SL" % _sayi(f), func():
			if Tesis.yukselt_stadyum():
				_st_onizle = mini(Tesis.seviye() + 1, Tesis.EN_YUKSEK); _stadyum_sayfasi()
				_mesaj("Stadyum yükseltildi", "Yeni stadyumun: %s. İç saha maçlarında bilet geliri de arttı." % Tesis.STADYUM[Tesis.seviye()].ad)
			else: _mesaj("Bakiye yetersiz", "Bu yükseltme için %s SL gerekiyor." % _sayi(f)), true, 22)
		yb.custom_minimum_size = Vector2(0, 56)
		if int(Ayar.profil.sl) < f: yb.modulate = Color(1, 1, 1, 0.5)
		kv.add_child(yb)
	elif _st_onizle > sv + 1:
		kv.add_child(Tema.etiket("Önce %d. seviyeye yükseltmelisin." % (sv + 1), 20, Tema.SOLUK))
	elif _st_onizle <= sv:
		kv.add_child(Tema.etiket("Bu seviye açık.", 20, Tema.YESIL))
	_fiyat_karti(sv)
	_koreo_karti(sv)
	_baslik("Tesisler")
	for ad in ["antrenman", "saglik", "magaza"]:
		var t: Dictionary = Tesis.TESISLER[ad]
		var s_ := Tesis.tesis(ad)
		var tv := _kart()
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); tv.add_child(h)
		h.add_child(Simge.yeni(t.simge, 40, Tema.VURGU2))
		var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(v)
		v.add_child(Tema.etiket("%s  %s" % [t.ad, "●".repeat(s_) + "○".repeat(3 - s_)], 24, Tema.YAZI, false, "Bold"))
		v.add_child(Tema.etiket("Şimdi: " + t.etki[s_], 19, Tema.SOLUK, true))
		if s_ < 3:
			v.add_child(Tema.etiket("Sonraki: " + t.etki[s_ + 1], 19, Tema.YESIL, true))
			var f2: int = t.fiyat[s_ + 1]
			var b := Tema.dugme("Yükselt · %s SL" % _sayi(f2), func():
				if Tesis.yukselt_tesis(ad): _stadyum_sayfasi()
				else: _mesaj("Bakiye yetersiz", "Bu yükseltme için %s SL gerekiyor." % _sayi(f2)), true, 20)
			b.custom_minimum_size = Vector2(210, 52)
			if int(Ayar.profil.sl) < f2: b.modulate = Color(1, 1, 1, 0.5)
			h.add_child(b)
		else:
			h.add_child(Tema.etiket("En üst seviye", 20, Tema.YESIL))
	icerik.add_child(Tema.dugme("‹ Takım", func(): _st_onizle = 0; sec("takim")))

# Bilet ve mağaza fiyatları: kaydırınca tahmini doluluk, seyirci, satış ve gelir anında güncellenir
func _fiyat_karti(sv: int):
	_baslik("Bilet ve mağaza fiyatları")
	var kv := _kart()
	kv.add_child(Tema.etiket("Fiyatları sen belirlersin. Bilet pahalılaştıkça tribün boşalır (maçta görünür), ucuzda dolar ama az kazandırır. Büyük maçlarda (derbi, final) talep artar. Mağaza ürünleri de fiyata göre az ya da çok satar; mağaza seviyesi çeşidi ve satışı artırır.", 19, Tema.SOLUK, true))
	var ozet := Tema.etiket("", 21, Tema.VURGU, true, "Bold")
	var guncelle := func():
		var dol := Tesis.doluluk(false); var sey := Tesis.seyirci(false)
		var bilet := int(sey * Tesis.fiyat("bilet") / Tesis.SL_KUR)
		var mg := Tesis.magaza_satisi(sey)
		ozet.text = "Normal maçta tahmini: doluluk yüzde %d · %s seyirci · bilet +%d SL · mağaza +%d SL%s  →  toplam +%d SL\nBüyük maçta doluluk yüzde %d" % [int(dol * 100), _sayi(sey), bilet, int(mg[0]), (" (" + ", ".join(mg[1]) + ")") if not (mg[1] as Array).is_empty() else "", bilet + int(mg[0]), int(Tesis.doluluk(true) * 100)]
	var satirlar := [["bilet", "Bilet", Tesis.BILET_ARALIK[0], Tesis.BILET_ARALIK[1], 0]]
	for ad in Tesis.URUNLER:
		var u: Dictionary = Tesis.URUNLER[ad]
		satirlar.append([ad, u.ad, ceili(u.fiyat * 0.3 / 10.0) * 10, int(u.fiyat) * 3, int(u.sv)])
	for x in satirlar:
		var acik: bool = x[0] == "bilet" or int(x[4]) <= Tesis.tesis("magaza")
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); kv.add_child(h)
		var ad_l := Tema.etiket(x[1] if acik else "%s · mağaza %d. seviye" % [x[1], x[4]], 21, Tema.YAZI if acik else Tema.SOLUK, false, "Bold")
		ad_l.custom_minimum_size = Vector2(230, 0); h.add_child(ad_l)
		var k := HSlider.new(); k.min_value = x[2]; k.max_value = x[3]; k.step = 10; k.value = Tesis.fiyat(x[0])
		k.size_flags_horizontal = Control.SIZE_EXPAND_FILL; k.custom_minimum_size = Vector2(0, 44); k.editable = acik
		h.add_child(k)
		var deg := Tema.etiket("%d ₺" % int(k.value), 22, Tema.VURGU, false, "Bold"); deg.custom_minimum_size = Vector2(90, 0); deg.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		h.add_child(deg)
		var anahtar: String = x[0]
		k.value_changed.connect(func(v: float):
			deg.text = "%d ₺" % int(v)
			Tesis.fiyat_yaz(anahtar, int(v)); guncelle.call())
		if not acik: h.modulate = Color(1, 1, 1, 0.5)
	var sifir := Tema.dugme("Varsayılan fiyatlar", func():
		Ayar.profil["fiyatlar"] = {}; Ayar.kaydet(); _stadyum_sayfasi(), false, 18)
	sifir.custom_minimum_size = Vector2(0, 46)
	kv.add_child(ozet); kv.add_child(sifir)
	guncelle.call()

# Tribün koreografisi seçimi: derbi (rakip ilk 4'te), final ve Avrupa eleme iç saha maçlarında maç öncesi
func _koreo_karti(sv: int):
	_baslik("Tribün koreografisi")
	var kv := _kart()
	kv.add_child(Tema.etiket("Derbi (rakip ligde ilk 4'te), final ve Avrupa Kupası eleme maçlarını evinde oynarken taraftarın maç öncesinde ve ilk dakikalarda gösteri yapar. Katılım stadyum seviyesiyle artar (şimdi yüzde %d)." % int(Tesis.koreo_payi(sv) * 100.0), 19, Tema.SOLUK, true))
	var g := GridContainer.new(); g.columns = 3; g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8); kv.add_child(g)
	var secili := str(Ayar.profil.get("koreografi", "otomatik"))
	var liste := [["otomatik", "Otomatik", "Seviyenin izin verdiği en gösterişlisi", 1]]
	for k in Tesis.KOREO: liste.append([k, Tesis.KOREO[k].ad, Tesis.KOREO[k].anlat, int(Tesis.KOREO[k].sv)])
	liste.append(["kapali", "Kapalı", "Koreografi yapılmaz", 1])
	for x in liste:
		var acik: bool = int(x[3]) <= sv
		var b := Tema.dugme(("%s" % x[1]) if acik else ("%s · %d. seviye" % [x[1], x[3]]), func():
			if not acik: _mesaj("Stadyum seviyesi yetmiyor", "%s için stadyumun en az %d. seviye olmalı." % [x[1], x[3]]); return
			Ayar.profil["koreografi"] = x[0]; Ayar.kaydet(); _stadyum_sayfasi(), x[0] == secili, 19)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.custom_minimum_size = Vector2(0, 50); b.tooltip_text = x[2]
		if not acik: b.modulate = Color(1, 1, 1, 0.5)
		g.add_child(b)
	var ks := Tesis.koreo_secimi()
	kv.add_child(Tema.etiket("Büyük maçta yapılacak: " + (Tesis.KOREO[ks].ad + " — " + Tesis.KOREO[ks].anlat if ks != "" else "yok"), 19, Tema.VURGU, true))

# ── Oyuncu kartı (istem §6.3) ──
var _yer_degis := -1
func _kadroda(no: int):
	for o in Kadro.kullanici(): if int(o.no) == no: return o
	return null

# Dokunma (kaydırmayla karışmasın: basıp 14 pikselden az kayarak bırakınca)
func _dokunulur(c: Control, f: Callable):
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	c.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed: c.set_meta("bas", e.position)
			elif c.has_meta("bas") and (e.position - c.get_meta("bas")).length() < 14.0: c.remove_meta("bas"); Ses.tus(); f.call())

func _kadro_dokun(o: Dictionary):
	var k: Array = Kadro.kullanici()
	var i := k.find(o)
	if _yer_degis >= 0 and i >= 0 and i != _yer_degis:
		var a = k[_yer_degis]; k[_yer_degis] = k[i]; k[i] = a
		# kaleci yalnız kaleciyle yer değiştirebilir (ilk sıra kaleci)
		if str(k[0].mevki) != "K": k[i] = k[_yer_degis]; k[_yer_degis] = a; _mesaj("Olmaz", "İlk 11'in ilk oyuncusu kaleci olmalı.")
		else: Ayar.profil.kadro = k; Ayar.kaydet()
		_yer_degis = -1; sec("takim"); return
	_yer_degis = -1
	_oyuncu_karti(o)

func _oyuncu_karti(o: Dictionary):
	_temizle()
	_baslik("%s %s" % [o.ad, o.soyad])
	var k: Array = Kadro.kullanici(); var i := k.find(o)
	var kv := _kart(); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 22); kv.add_child(h)
	var sol := VBoxContainer.new(); sol.add_theme_constant_override("separation", 6); h.add_child(sol)
	var gr := Tema.rozet(str(o.guc), Tema.guc_rengi(int(o.guc)), 54); gr.custom_minimum_size = Vector2(120, 0); sol.add_child(gr)
	sol.add_child(Tema.rozet(str(o.mevki), Tema.mevki_rengi(str(o.mevki)), 22))
	sol.add_child(Tema.etiket("No %d%s" % [int(o.no), "  · Kaptan" if o.get("kaptan", false) else ""], 20, Tema.SOLUK))
	sol.add_child(Tema.etiket("İlk 11" if i >= 0 and i < 11 else "Yedek", 20, Tema.VURGU if i < 11 else Tema.SOLUK))
	var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 40); g.add_theme_constant_override("v_separation", 6)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(g)
	var mac := int(o.get("mac", 0)); var ort := float(o.get("puan_top", 0.0)) / maxf(mac, 1)
	var deger := Kadro.fiyat(o); var alis := int(o.get("alis", 0)); var gel := int(o.get("gelisim", 0))
	var satirlar := [["Hız", str(o.hiz)], ["Şut", str(o.sut)], ["Pas", str(o.pas)], ["Gelişim", ("%+d" % gel) if gel != 0 else "—"],
		["Değer", _sayi(deger) + " SL"], ["Maç", str(mac)], ["Ortalama puan", ("%.1f" % ort) if mac > 0 else "—"],
		["Alış fiyatı", (_sayi(alis) + " SL") if alis > 0 else "Altyapı"], ["Kâr / zarar", (("%+d" % (deger - alis)) + " SL") if alis > 0 else "—"],
		["Durum", Kadro.durum_yazisi(o) if Kadro.durum_yazisi(o) != "" else "Hazır"],
		["Sözleşme", Sozlesme.yazi(o)], ["Maaş", "%d SL / maç" % int(o.get("maas", Sozlesme.maas_hesap(o)))]]
	for sx in satirlar:
		g.add_child(Tema.etiket(sx[0], 21, Tema.SOLUK))
		var l := Tema.etiket(sx[1], 23, Tema.YAZI, false, "Bold")
		if sx[0] == "Kâr / zarar" and alis > 0: l.add_theme_color_override("font_color", Tema.YESIL if deger >= alis else Tema.KIRMIZI)
		g.add_child(l)
	var b := HBoxContainer.new(); b.add_theme_constant_override("separation", 10); icerik.add_child(b)
	var bk := Tema.dugme("Kaptan yap", func():
		for x in k: x["kaptan"] = false
		o["kaptan"] = true; Ayar.profil.kadro = k; Ayar.kaydet(); _oyuncu_karti(o), false, 22)
	bk.disabled = o.get("kaptan", false); bk.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.add_child(bk)
	var by := Tema.dugme("Yer değiştir", func(): _yer_degis = i; sec("takim"), false, 22); by.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.add_child(by)
	var satista: Array = Ayar.profil.get("satista", [])
	var bs := Tema.dugme("Satıştan çek" if satista.has(int(o.no)) else "Satışa çıkar", func():
		if satista.has(int(o.no)): satista.erase(int(o.no)); _teklifleri_temizle(int(o.no))
		else: satista.append(int(o.no))
		Ayar.profil["satista"] = satista; Ayar.kaydet(); _oyuncu_karti(o), false, 22)
	bs.size_flags_horizontal = Control.SIZE_EXPAND_FILL; bs.disabled = str(o.mevki) == "K" and k.filter(func(x): return x.mevki == "K").size() < 2
	b.add_child(bs)
	if satista.has(int(o.no)): _not("Satışta: kulüplerden gelen teklifler Takım sayfasında görünür.")
	# Z14: sözleşme uzatma ve kiralık gönderme
	var kiralik_mi: bool = o.get("kiralik", "") != "" or o.get("gecici", false)
	if kiralik_mi:
		bs.disabled = true
	else:
		var b2 := HBoxContainer.new(); b2.add_theme_constant_override("separation", 10); icerik.add_child(b2)
		for yil in [1, 2, 3]:
			var f := Sozlesme.imza_parasi(o, yil)
			var bu := Tema.dugme("+%d sezon uzat · %s SL" % [yil, _sayi(f)], func():
				if Sozlesme.uzat(o, yil):
					Ayar.profil.kadro = k; Ayar.kaydet()
					_mesaj("Sözleşme uzatıldı", "%s %s sezon %d sonuna kadar takımda. Yeni maaş: %d SL / maç." % [o.ad, o.soyad, int(o.soz), int(o.maas)])
					_oyuncu_karti(o)
				else: _mesaj("Bakiye yetersiz", "İmza parası %s SL." % _sayi(f)), yil == 2, 20)
			bu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if int(Ayar.profil.sl) < f: bu.modulate = Color(1, 1, 1, 0.5)
			b2.add_child(bu)
		var kb := Tema.dugme("Kiralık gönder · +%s SL" % _sayi(Sozlesme.kiraya_bedel(o)), func():
			Tema.onay(self, "Kiralık gönder", "%s %s sezon sonuna kadar başka kulübe kiralansın mı? Yerine altyapıdan geçici bir oyuncu gelir." % [o.ad, o.soyad],
				"Gönder", "Vazgeç", func():
					var n := Sozlesme.kiraya_ver(o)
					if n != "": _mesaj("Kiralık gitti", n)
					sec("takim"), func(): pass), false, 20)
		kb.disabled = str(o.mevki) == "K" or o.get("kaptan", false)
		icerik.add_child(kb)
		_not("Sözleşmesi biten oyuncu yeni sezonda ayrılır. Uzatınca imza parası ödenir ve maaş yüzde 10 artar. Takımın toplam maaşı: %d SL / maç (lig ve kupa maçlarından sonra ödenir)." % Sozlesme.toplam_maas())
	icerik.add_child(Tema.dugme("‹ Takım", func(): sec("takim")))

# ── Transfer satışı ve teklifleri (istem §6.3) ──
const KULUPLER := ["Kartalspor", "Yıldızgücü", "Boğaziçi SK", "Anadolu Gençlik", "Ege Yıldızları", "Karadeniz Gücü", "Başkent FK", "Toroslar SK"]
func _teklif_uret():
	var satista: Array = Ayar.profil.get("satista", [])
	var tek: Array = Ayar.profil.get("teklifler", [])
	var simdi := int(Time.get_unix_time_from_system())
	var degisti := false
	for no in satista:
		var o = _kadroda(int(no))
		if o == null: continue
		if tek.any(func(t): return int(t.no) == int(no)): continue
		var son := int(Ayar.profil.get("son_teklif", {}).get(str(no), 0))
		var sg: bool = Pazarlik.donem().son_gun                  # transferin son günü: daha sık ve daha yüksek son dakika teklifleri
		if simdi - son < (180 if sg else 600): continue     # aynı oyuncuya en çok 10 dakikada bir teklif (son gün 3 dk)
		if randf() < (0.85 if sg else 0.6):
			var tutar := int(Kadro.fiyat(o) * (randf_range(0.95, 1.35) if sg else randf_range(0.8, 1.15)) / 100.0) * 100
			tek.append({"no": int(no), "tutar": maxi(tutar, 100), "kulup": KULUPLER.pick_random()})
			var st: Dictionary = Ayar.profil.get("son_teklif", {}); st[str(no)] = simdi; Ayar.profil["son_teklif"] = st
			degisti = true
	if degisti: Ayar.profil["teklifler"] = tek; Ayar.kaydet()

func _teklif_sil(t: Dictionary):
	var tek: Array = Ayar.profil.get("teklifler", [])
	tek = tek.filter(func(x): return not (int(x.no) == int(t.no) and int(x.tutar) == int(t.tutar)))
	Ayar.profil["teklifler"] = tek; Ayar.kaydet()

func _teklifleri_temizle(no: int):
	Ayar.profil["teklifler"] = (Ayar.profil.get("teklifler", []) as Array).filter(func(x): return int(x.no) != no); Ayar.kaydet()

# Satış: oyuncu ayrılır, yerine aynı mevkiden genç (düşük güçlü) altyapı oyuncusu gelir
func _sat(t: Dictionary):
	var k: Array = Kadro.kullanici()
	for i in k.size():
		if int(k[i].no) != int(t.no): continue
		var giden: Dictionary = k[i]
		var genc: Dictionary = Kadro.olustur(randi())[0].duplicate()
		genc.merge(Kadro.kayitli_ad(k.map(func(x): return "%s %s" % [x.ad, x.soyad])), true)     # ad oyuna kayıtlı havuzdan
		var g := randi_range(46, 58)
		genc.merge({"no": giden.no, "mevki": giden.mevki, "guc": g, "hiz": g + randi_range(-5, 5), "sut": g + randi_range(-5, 5), "pas": g + randi_range(-5, 5), "kaptan": giden.get("kaptan", false)}, true)
		for key in ["mac", "puan_top", "alis", "gelisim", "ceza", "sakat", "sari_birikim"]: genc.erase(key)
		k[i] = genc
		Ayar.profil.sl = int(Ayar.profil.sl) + int(t.tutar)
		var satista: Array = Ayar.profil.get("satista", []); satista.erase(int(t.no)); Ayar.profil["satista"] = satista
		_teklifleri_temizle(int(t.no))
		Ayar.profil.kadro = k; Ayar.kaydet()
		Sunucu.yaz("transferler/%d" % Time.get_unix_time_from_system(), {"kullanici": Ayar.profil.kimlik, "satilan": giden, "tutar": int(t.tutar), "kulup": t.kulup})
		_mesaj("Satış tamam", "%s %s, %s kulübüne %s SL'ye satıldı. Yerine altyapıdan %s %s geldi." % [giden.ad, giden.soyad, t.kulup, _sayi(int(t.tutar)), genc.ad, genc.soyad])
		Haberler.kulup("%s %s, %s'e transfer oldu" % [giden.ad, giden.soyad, t.kulup], "%s, %s %s'i %s SL bedelle %s'e sattı." % [Ayar.profil.takim, giden.ad, giden.soyad, _sayi(int(t.tutar)), t.kulup], "transfer")
		Memnuniyet.transfer(giden, true)
		Finans.yaz("Satış: %s %s" % [giden.ad, giden.soyad], int(t.tutar))
		break
	sec("takim")

# Teklif ver: fiyata yakınlık kabul olasılığını belirler; reddedilen oyuncuya o gün yeniden teklif verilemez
# Pazarlık penceresi (2026-12-20): kulüple en çok 3 tur teklif / karşı teklif, serbest kalma maddesi; anlaşınca menajerle maaş
func _pazarlik_penceresi(o: Dictionary, anahtar: String):
	var cl := CanvasLayer.new(); cl.layer = 80; add_child(cl)
	var ort := ColorRect.new(); ort.color = Color(0, 0, 0, 0.65); cl.add_child(ort); ort.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := Tema.panel(); cl.add_child(p); p.custom_minimum_size = Vector2(900, 520)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER); p.position = (get_viewport().get_visible_rect().size - p.custom_minimum_size) * 0.5
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8); p.add_child(v)
	var tip: Array = Pazarlik.KULUP_TIPI[Pazarlik.kulup_tipi(o)]
	v.add_child(Tema.etiket("%s %s · %s · güç %d" % [o.ad, o.soyad, o.mevki, int(o.guc)], 28, Tema.VURGU, false, "Bold"))
	v.add_child(Tema.etiket("Kulübü: %s · Menajeri: %s · Serbest kalma maddesi: %s SL · Fiyat: %s SL" % [tip[0], Pazarlik.menajer(o), _sayi(Pazarlik.madde(o)), _sayi(Pazarlik.fiyat(o))], 19, Tema.SOLUK, true))
	var gecmis := VBoxContainer.new(); gecmis.add_theme_constant_override("separation", 2); v.add_child(gecmis)
	var kapat := func(): cl.queue_free(); _transfer()
	var ciz_gecmis := func():
		for c in gecmis.get_children(): c.queue_free()
		var d := Pazarlik.durum(anahtar, o)
		if (d.gecmis as Array).is_empty(): gecmis.add_child(Tema.etiket("Kulüp %s SL istiyor. En çok 3 teklif hakkın var." % _sayi(int(d.kulup_iste)), 20, Tema.YAZI, true))
		for x in d.gecmis:
			gecmis.add_child(Tema.etiket("Sen: %s SL  →  Kulüp: %s" % [_sayi(int(x[0])), {"kabul": "kabul etti", "karsi": "%s SL istedi" % _sayi(int(x[2])), "red": "masadan kalktı"}[x[1]]], 20, Tema.YESIL if x[1] == "kabul" else (Tema.KIRMIZI if x[1] == "red" else Tema.YAZI)))
	ciz_gecmis.call()
	var soz := Tema.etiket("", 21, Tema.VURGU, true); v.add_child(soz)
	var oran := [0.85]
	var f := Pazarlik.fiyat(o)
	var lt := Tema.etiket("", 24, Tema.YAZI, false, "Bold"); v.add_child(lt)
	var kd := HSlider.new(); kd.min_value = 0.6; kd.max_value = 1.3; kd.step = 0.01; kd.value = 0.85; kd.custom_minimum_size = Vector2(0, 48); v.add_child(kd)
	var tutar := func() -> int: return int(f * oran[0] / 100.0) * 100
	var guncelle := func(): lt.text = "Teklifin: %s SL (fiyatın yüzde %d'i)" % [_sayi(tutar.call()), roundi(oran[0] * 100.0)]
	kd.value_changed.connect(func(x): oran[0] = x; guncelle.call())
	guncelle.call()
	var bh := HBoxContainer.new(); bh.add_theme_constant_override("separation", 10); v.add_child(bh)
	var menajer_asamasi := func(bedel: int):
		for c in v.get_children(): if c != v.get_child(0): c.queue_free()
		var ist := Pazarlik.menajer_istegi(o)
		var maas := [int(ist[0])]; var imza: int = ist[1]
		var mv := Tema.etiket("", 21, Tema.YAZI, true); v.add_child(mv)
		var yaz_m := func(ek: String): mv.text = "%sKulüple %s SL'ye anlaştın. Menajer %s: \"Oyuncum maç başına %d SL maaş ve %s SL imza parası istiyor.\"" % [ek, _sayi(bedel), Pazarlik.menajer(o), maas[0], _sayi(imza)]
		yaz_m.call("")
		v.add_child(Tema.etiket("Maaşlar şu an %d / %d SL (tavan) · bütçe %s SL" % [Finans.maas_kullanim(), Finans.tavan(), _sayi(Finans.kalan_butce())], 18, Tema.SOLUK, true))
		var mh := HBoxContainer.new(); mh.add_theme_constant_override("separation", 10); v.add_child(mh)
		var denendi := [false]
		var imzala := func():
			var o2 := o.duplicate(); o2["teklif_fiyat"] = bedel; o2["anlasilan_maas"] = maas[0]; o2["imza"] = imza
			if _satin_al(o2, anahtar): cl.queue_free()
		mh.add_child(Tema.dugme("Kabul et ve imzala", imzala, true, 20))
		for ind in [0.1, 0.2]:
			var ib := Tema.dugme("Maaşta yüzde %d indirim iste" % roundi(ind * 100.0), func():
				if denendi[0]: return
				denendi[0] = true
				if Pazarlik.maas_pazarligi(o, ind): maas[0] = int(ceil(maas[0] * (1.0 - ind))); yaz_m.call("Menajer indirimi kabul etti. ")
				else: yaz_m.call("Menajer indirimi reddetti, ilk isteğinde ısrarcı. "), false, 19)
			mh.add_child(ib)
		mh.add_child(Tema.dugme("Vazgeç", kapat, false, 19))
	bh.add_child(Tema.dugme("Teklif ver", func():
		var t: int = tutar.call()
		if t > int(Ayar.profil.sl): soz.text = "Bakiye yetersiz (%s SL gerekiyor)." % _sayi(t); return
		var r := Pazarlik.teklif(anahtar, o, t)
		soz.text = "Kulüp: \"%s\"" % r[2]
		ciz_gecmis.call()
		if r[0] == "kabul": menajer_asamasi.call(t)
		elif r[0] == "red": bh.get_child(0).disabled = true, true, 21))
	var md := Pazarlik.madde(o)
	var mb := Tema.dugme("Maddeyi öde · %s SL" % _sayi(md), func():
		if md > int(Ayar.profil.sl): soz.text = "Serbest kalma maddesi için %s SL gerekiyor." % _sayi(md); return
		menajer_asamasi.call(md), false, 19)
	bh.add_child(mb)
	bh.add_child(Tema.dugme("Kapat", kapat, false, 19))
	if Pazarlik.durum(anahtar, o).durum == "anlasildi": menajer_asamasi.call(int(Pazarlik.durum(anahtar, o).get("anlasilan", f)))

func _satin_al(o: Dictionary, anahtar: String) -> bool:
	var kadro := Kadro.kullanici()
	var en := -1
	for i in kadro.size():
		if kadro[i].mevki == o.mevki and (en < 0 or kadro[i].guc < kadro[en].guc): en = i
	if en < 0:
		for i in range(1, kadro.size()):
			if kadro[i].mevki != "K" and (en < 0 or kadro[i].guc < kadro[en].guc): en = i
	var giden: Dictionary = kadro[en]
	var bedel := int(o.get("teklif_fiyat", Kadro.fiyat(o))); var imza := int(o.get("imza", 0))
	var maas := int(o.get("anlasilan_maas", Sozlesme.maas_hesap(o)))
	var engel := Finans.transfer_uygun(bedel + imza, maas, int(giden.get("maas", Sozlesme.maas_hesap(giden))))
	if engel != "": _mesaj("Transfer yapılamadı", engel); return false
	if int(Ayar.profil.sl) < bedel + imza: _mesaj("Bakiye yetersiz", "Bedel ve imza parası için %s SL gerekiyor." % _sayi(bedel + imza)); return false
	var yeni := o.duplicate(); yeni.no = giden.no; yeni.kaptan = giden.get("kaptan", false)
	yeni["alis"] = bedel; for k_ in ["teklif_fiyat", "ozel", "anlasilan_maas", "imza"]: yeni.erase(k_)
	yeni["soz"] = Lig.sezon() + 2; yeni["maas"] = maas          # Z14: yeni transfere 3 sezonluk sözleşme (maaş menajerle)
	kadro[en] = yeni
	Ayar.profil.sl = int(Ayar.profil.sl) - bedel - imza + Kadro.fiyat(giden) / 2
	Finans.harca(bedel, "Transfer: %s %s" % [yeni.ad, yeni.soyad])
	if imza > 0: Finans.harca(imza, "İmza parası")
	Finans.yaz("Satış: %s %s (yarı değer)" % [giden.ad, giden.soyad], Kadro.fiyat(giden) / 2)
	var alinan: Array = Ayar.profil.get("alinan", []); alinan.append(anahtar); Ayar.profil["alinan"] = alinan
	Ayar.profil.kadro = kadro; Ayar.kaydet()
	Sunucu.yaz("transferler/%d" % Time.get_unix_time_from_system(), {"kullanici": Ayar.profil.kimlik, "alinan": yeni, "giden": giden})
	_mesaj("Transfer tamam", "%s %s takımına katıldı (yerine %s %s ayrıldı)." % [yeni.ad, yeni.soyad, giden.ad, giden.soyad])
	Haberler.kulup("%s'e yeni transfer: %s %s" % [Ayar.profil.takim, yeni.ad, yeni.soyad], "%s, %s mevkisinde oynayan %s %s ile anlaştı. %s %s takımdan ayrıldı." % [Ayar.profil.takim, yeni.get("mevki", ""), yeni.ad, yeni.soyad, giden.ad, giden.soyad], "transfer")
	Memnuniyet.transfer(yeni, false)
	_transfer()
	return true

const RENKLER := ["c8141a", "f07f0f", "f5c518", "1f9e4a", "0e5c2f", "1a3fcc", "0b1f4d", "6fb4ff", "7a1fa0", "ffffff", "1a1a1e", "8a8f98"]
# Renk Arama Motoru: Türkçe ad (ya da #kod) → tonlar
const RENK_ADLARI := {
	"kırmızı": ["c8141a", "e02020", "a50f16", "ff3b30"], "bordo": ["6d0f1f", "7d1128", "5a0b18"], "turuncu": ["f07f0f", "ff8c1a", "e8650c"],
	"sarı": ["f5c518", "ffd60a", "e8b30c"], "altın": ["d4a514", "c9a227", "e0b84a"], "yeşil": ["1f9e4a", "2ebd59", "138a3c"],
	"koyu yeşil": ["0e5c2f", "0b4a26", "145a32"], "açık yeşil": ["7ed957", "8fe36b", "6cc24a"], "turkuaz": ["13b5c4", "1ec8c8", "0fa3a3"],
	"mavi": ["1a3fcc", "1f5fe0", "2463eb"], "açık mavi": ["6fb4ff", "8cc8ff", "4da3ff"], "lacivert": ["0b1f4d", "0a1a3f", "13275e"],
	"mor": ["7a1fa0", "6a1b9a", "8e24aa"], "pembe": ["e84a8a", "ff6fae", "d63a7a"], "beyaz": ["ffffff", "f4f4f4", "fafaf5"],
	"krem": ["f3e9d2", "efe4c8"], "bej": ["d9c7a3", "cbb894"], "siyah": ["1a1a1e", "0d0d0f", "202024"], "gri": ["8a8f98", "6b7079", "a7acb5"],
	"gümüş": ["c0c4cc", "b3b8c2"], "kahverengi": ["6b4226", "7b4b2a", "5a3820"]}
const FORMA_PARCA := ["Forma", "İkinci renk", "Şort", "Tozluk", "Numara/isim"]
var _forma_parca := 0
var _forma_tur := "forma"                         # forma (iç saha) · forma_dep (deplasman)

# ── Takımını kur / düzenle (Y8): ad, kısaltma, stadyum, forma ve şort rengi, arma (biçim, desen, amblem) ──
var _tk_taslak := {}
func _takim_kur():
	_temizle()
	var eski := str(Ayar.profil.get("takim", ""))
	_baslik("Takımını kur" if eski == "" else "Takımım")
	if _tk_taslak.is_empty():
		var b = Ayar.profil.get("takim_bilgi", {})
		var tk := Takimlar.kullanici_takimi()
		var kad := str(Ayar.profil.get("ad", "")).strip_edges()
		var oneri := (kad.substr(0, 1).to_upper() + kad.substr(1).replace("I", "ı").replace("İ", "i").to_lower() + "spor FK") if kad != "" else "Yeni Takım FK"
		_tk_taslak = {"ad": eski if eski != "" else oneri, "kisa": tk.get("kisa", ""), "stadyum": (b as Dictionary).get("stadyum", "") if b is Dictionary else "",
			"forma": (tk.forma as Color).to_html(false) if not tk.is_empty() else "c8141a", "sort": (tk.sort as Color).to_html(false) if not tk.is_empty() else "ffffff",
			"arma": (tk.get("arma", {}) as Dictionary).duplicate() if not tk.is_empty() else {},
			"logo1": (tk.logo1 as Color).to_html(false) if not tk.is_empty() else "c8141a", "logo2": (tk.logo2 as Color).to_html(false) if not tk.is_empty() else "ffffff",
			"logo": str(tk.get("logo", "")) if not tk.is_empty() else ""}
		var ar: Dictionary = _tk_taslak.arma
		for x in [["sekil", Simge.Arma.SEKILLER], ["desen", Simge.Arma.DESENLER], ["amblem", Simge.Arma.AMBLEMLER]]:
			if not ar.has(x[0]): ar[x[0]] = x[1][absi(str(_tk_taslak.ad).hash()) % x[1].size()]
	var t: Dictionary = _tk_taslak
	var sonuc_var := not Lig.sonuclar().is_empty() and eski != ""
	var kv := _kart(); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 26); kv.add_child(h)
	var onizle := Simge.Arma.yeni({"ad": t.ad, "kisa": t.kisa if t.kisa != "" else str(t.ad).substr(0, 3).to_upper(), "logo1": Color(t.logo1), "logo2": Color(t.logo2), "arma": t.arma, "logo": t.logo}, 150)
	var sol := VBoxContainer.new(); sol.add_theme_constant_override("separation", 8); h.add_child(sol)
	sol.add_child(onizle)
	var kit := KitOnizleme.new(); kit.forma = Color(t.forma); kit.sort = Color(t.sort); kit.custom_minimum_size = Vector2(150, 150); sol.add_child(kit)
	var kl := Tema.etiket("Forma", 16, Tema.SOLUK); kl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; sol.add_child(kl)
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 8); h.add_child(v)
	var alan := func(etiket: String, anahtar: String, ipucu: String, kilitli := false) -> LineEdit:
		var r0 := HBoxContainer.new(); r0.add_theme_constant_override("separation", 10); v.add_child(r0)
		var l := Tema.etiket(etiket, 20, Tema.SOLUK); l.custom_minimum_size = Vector2(130, 0); r0.add_child(l)
		var e := LineEdit.new(); e.text = str(t[anahtar]); e.placeholder_text = ipucu; e.custom_minimum_size = Vector2(0, 54)
		e.size_flags_horizontal = Control.SIZE_EXPAND_FILL; e.editable = not kilitli; r0.add_child(e)
		e.text_changed.connect(func(s):                   # önizleme anında güncellenir (sayfa yeniden kurulmaz: klavye kapanmasın)
			t[anahtar] = s
			onizle.kisa = str(t.kisa).to_upper() if str(t.kisa) != "" else str(t.ad).substr(0, 3).to_upper()
			onizle.queue_redraw())
		return e
	var ad_e: LineEdit = alan.call("Takım adı", "ad", "Örn. Yıldızspor FK", sonuc_var)
	ad_e.max_length = 24
	var ks: LineEdit = alan.call("Kısaltma", "kisa", "3 harf (boşsa addan)")
	ks.max_length = 4
	alan.call("Stadyum", "stadyum", "Boşsa: <takım> Stadı")
	if sonuc_var: v.add_child(Tema.etiket("Sezon başladığı için ad bu sezon değiştirilemez (yeni sezonda değişir).", 17, Tema.SOLUK, true))
	# Z19: logo — galeriden yükle ya da armanı tasarla
	_baslik("Logo")
	var lk := _kart()
	var lh := HBoxContainer.new(); lh.add_theme_constant_override("separation", 10); lk.add_child(lh)
	var lb := Tema.dugme("Galeriden logo seç", func(): _logo_sec(), true, 22); lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL; lh.add_child(lb)
	if str(t.logo) != "":
		var lk2 := Tema.dugme("Logoyu kaldır (arma kullan)", func(): t.logo = ""; _takim_kur(), false, 22); lk2.size_flags_horizontal = Control.SIZE_EXPAND_FILL; lh.add_child(lk2)
	lk.add_child(Tema.etiket("Kare olmayan resim ortadan kırpılır (256×256). Logo yoksa aşağıdan armanı tasarlarsın.", 18, Tema.SOLUK, true))
	# renkler: logo renkleri ve forma renkleri ayrı; her biri ayrıntılı renk seçiciyle
	for grup in [["Logo renkleri", [["logo1", "Logo ana renk"], ["logo2", "Logo ikinci renk"]]], ["Forma renkleri", [["forma", "Forma"], ["sort", "Şort"]]]]:
		_baslik(grup[0])
		var gk := _kart()
		for x in grup[1]:
			var rh := HBoxContainer.new(); rh.add_theme_constant_override("separation", 8); gk.add_child(rh)
			var rl := Tema.etiket(x[1], 20, Tema.SOLUK); rl.custom_minimum_size = Vector2(170, 0); rh.add_child(rl)
			for c in RENKLER.slice(0, 9): rh.add_child(_renk_kutu(c, str(t[x[0]]) == c, func(cc): t[x[0]] = cc; _takim_kur()))
			var ozel := Button.new(); ozel.custom_minimum_size = Vector2(150, 48); ozel.text = "#" + str(t[x[0]]).to_upper()
			var ost := Tema.kutu_stil(Color(t[x[0]]), 8, Tema.VURGU)
			for d in ["normal", "hover", "pressed", "focus", "hover_pressed"]: ozel.add_theme_stylebox_override(d, ost)
			ozel.add_theme_color_override("font_color", Color.WHITE if Color(t[x[0]]).get_luminance() < 0.55 else Color(0.05, 0.05, 0.08))
			ozel.pressed.connect(func(): _renk_sec(x[1], str(t[x[0]]), func(cc): t[x[0]] = cc; _takim_kur()))
			rh.add_child(ozel)
		if grup[0] == "Forma renkleri":
			gk.add_child(Tema.etiket("Forma ve şort renkleri maç formanın temelidir; ayrıntılı forma (ikinci renk, tozluk, numara) Takım › Forma'dan.", 17, Tema.SOLUK, true))
	if str(t.logo) == "": _arma_secimleri(t)
	# kaydet
	var hata := Tema.etiket("", 19, Tema.KIRMIZI); icerik.add_child(hata)
	var kd := Tema.dugme("Takımı kaydet", func():
		var ad := str(t.ad).strip_edges()
		if ad.length() < 3: hata.text = "Takım adı en az 3 harf olmalı."; return
		if Takimlar.hazir_ad_mi(ad): hata.text = "Bu ad ligdeki hazır bir takıma ait; başka bir ad seç."; return
		Ayar.profil["takim"] = ad
		Ayar.profil["takim_bilgi"] = {"kisa": str(t.kisa).strip_edges().to_upper(), "forma": t.forma, "sort": t.sort, "arma": t.arma,
			"stadyum": str(t.stadyum).strip_edges(), "logo1": t.logo1, "logo2": t.logo2, "logo": t.logo}
		Ayar.profil.erase("forma"); Ayar.profil.erase("forma_dep")      # maç forması takım renklerinden yeniden
		Ayar.kaydet(); _tk_taslak = {}
		_mesaj("Takımın hazır", "%s ligde 17 takımla mücadele edecek. Kadronu Takım sekmesinden yönetebilirsin." % ad); sec("ana"), true, 26)
	icerik.add_child(kd)
	if eski != "": icerik.add_child(Tema.dugme("‹ Takım", func(): _tk_taslak = {}; sec("takim")))

func _arma_secimleri(t: Dictionary):
	for x in [["sekil", "Arma biçimi", Simge.Arma.SEKILLER, ["Kalkan", "Yuvarlak", "Sivri", "Altıgen"]],
			["desen", "Arma deseni", Simge.Arma.DESENLER, ["Çapraz", "Dikey", "Yatay", "Şevron", "Dörtlü", "Düz"]],
			["amblem", "Amblem", Simge.Arma.AMBLEMLER, ["Yıldız", "Top", "Taç", "Dalga", "Kule"]]]:
		_baslik(x[1])
		var ah := HBoxContainer.new(); ah.add_theme_constant_override("separation", 10); icerik.add_child(ah)
		for i in x[2].size():
			var deger: String = x[2][i]
			var ornek: Dictionary = (t.arma as Dictionary).duplicate(); ornek[x[0]] = deger
			var kutu := VBoxContainer.new(); kutu.add_theme_constant_override("separation", 2); ah.add_child(kutu)
			var b := Button.new(); b.custom_minimum_size = Vector2(88, 96); b.flat = true
			var st := Tema.kutu_stil(Color(1, 1, 1, 0.04), 10, Tema.VURGU if str(t.arma[x[0]]) == deger else Color(1, 1, 1, 0.1))
			if str(t.arma[x[0]]) == deger: st.border_width_bottom = 4
			for d in ["normal", "hover", "pressed", "focus", "hover_pressed"]: b.add_theme_stylebox_override(d, st)
			var a := Simge.Arma.yeni({"ad": t.ad, "kisa": "", "logo1": Color(t.logo1), "logo2": Color(t.logo2), "arma": ornek}, 64)
			a.position = Vector2(12, 6); b.add_child(a)
			b.pressed.connect(func(): t.arma[x[0]] = deger; Ses.tus(); _takim_kur())
			kutu.add_child(b)
			var l := Tema.etiket(x[3][i], 16, Tema.SOLUK); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; kutu.add_child(l)

# Z19: ayrıntılı renk seçici (yönetim panelinin tema oluşturucusundaki gibi): renk alanı (doygunluk/parlaklık) +
# ton çubuğu, RGB / HSV / OKHSL kaydırıcıları, HEX girişi, hazır renkler ve son kullanılanlar; önceki ↔ yeni karşılaştırma.
var _son_renkler: Array = []
func _renk_sec(baslik: String, hex: String, f: Callable):
	var cl := CanvasLayer.new(); cl.layer = 80; add_child(cl)
	var ort := ColorRect.new(); ort.color = Color(0, 0, 0, 0.6); cl.add_child(ort); ort.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := Tema.panel(); cl.add_child(p)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8); p.add_child(v)
	v.add_child(Tema.etiket(baslik, 26, Tema.VURGU, false, "Bold"))
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 16); v.add_child(h)
	var cp := ColorPicker.new()
	cp.color = Color(hex); cp.edit_alpha = false; cp.picker_shape = ColorPicker.SHAPE_HSV_RECTANGLE
	cp.color_mode = ColorPicker.MODE_RGB; cp.sampler_visible = false; cp.presets_visible = false; cp.can_add_swatches = false
	cp.custom_minimum_size = Vector2(560, 0)
	if "edit_intensity" in cp: cp.set("edit_intensity", false)          # HDR yoğunluk çubuğu gerekmez
	var sol := VBoxContainer.new(); sol.add_theme_constant_override("separation", 6); h.add_child(sol)
	sol.add_child(cp)
	# hazır renkler ve son kullanılanlar (Türkçe, dokununca seçiciye geçer)
	for satir in [["Hazır renkler", RENKLER], ["Son kullanılanlar", _son_renkler]]:
		if (satir[1] as Array).is_empty(): continue
		sol.add_child(Tema.etiket(satir[0], 17, Tema.SOLUK))
		var sh := HBoxContainer.new(); sh.add_theme_constant_override("separation", 6); sol.add_child(sh)
		for c in satir[1]:
			var b := Button.new(); b.custom_minimum_size = Vector2(40, 36)
			var st := Tema.kutu_stil(Color(c), 6, Color(1, 1, 1, 0.2))
			for d in ["normal", "hover", "pressed", "focus", "hover_pressed"]: b.add_theme_stylebox_override(d, st)
			b.pressed.connect(func(): cp.color = Color(c); cp.color_changed.emit(Color(c)))
			sh.add_child(b)
	var sag := VBoxContainer.new(); sag.add_theme_constant_override("separation", 10); h.add_child(sag)
	sag.add_child(Tema.etiket("Önceki", 18, Tema.SOLUK))
	var r0 := ColorRect.new(); r0.color = Color(hex); r0.custom_minimum_size = Vector2(170, 70); sag.add_child(r0)
	sag.add_child(Tema.etiket("Yeni", 18, Tema.SOLUK))
	var r1 := ColorRect.new(); r1.color = Color(hex); r1.custom_minimum_size = Vector2(170, 70); sag.add_child(r1)
	var hx := Tema.etiket("#" + hex.to_upper(), 24, Tema.YAZI, false, "Bold"); sag.add_child(hx)
	cp.color_changed.connect(func(c): r1.color = c; hx.text = "#" + c.to_html(false).to_upper())
	var bos := Control.new(); bos.size_flags_vertical = Control.SIZE_EXPAND_FILL; sag.add_child(bos)
	var tm := Tema.dugme("Tamam", func():
		var yeni := cp.color.to_html(false)
		_son_renkler.erase(yeni); _son_renkler.push_front(yeni); _son_renkler = _son_renkler.slice(0, 8)
		cl.queue_free(); f.call(yeni), true, 24)
	tm.custom_minimum_size = Vector2(170, 60); sag.add_child(tm)
	var vz := Tema.dugme("Vazgeç", func(): cl.queue_free(), false, 22); vz.custom_minimum_size = Vector2(170, 54); sag.add_child(vz)
	p.reset_size()
	await get_tree().process_frame
	if is_instance_valid(p): p.position = (get_viewport().get_visible_rect().size - p.size) * 0.5

# Z19: galeriden logo (Android'de sistemin resim seçicisi); ortadan kare kırpılır, 256 px PNG olarak saklanır
const LOGO_YOLU := "user://takim_logo.png"
func _logo_sec():
	if DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE):
		var filtre := PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; Resimler"])
		DisplayServer.file_dialog_show("Logo seç", OS.get_system_dir(OS.SYSTEM_DIR_PICTURES), "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, filtre,
			func(tamam: bool, yollar: PackedStringArray, _fi: int): if tamam and not yollar.is_empty(): _logo_yukle(yollar[0]))
	else:
		var fd := FileDialog.new(); fd.file_mode = FileDialog.FILE_MODE_OPEN_FILE; fd.access = FileDialog.ACCESS_FILESYSTEM
		fd.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; Resimler"]); fd.use_native_dialog = false
		fd.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
		add_child(fd); fd.popup_centered_ratio(0.8)
		fd.file_selected.connect(func(y): _logo_yukle(y); fd.queue_free())
		fd.canceled.connect(func(): fd.queue_free())

func _logo_yukle(yol: String):
	var b := FileAccess.get_file_as_bytes(yol)
	var im := Image.new(); var h := ERR_FILE_UNRECOGNIZED
	if b.size() > 8 and b[0] == 0x89 and b[1] == 0x50: h = im.load_png_from_buffer(b)
	elif b.size() > 3 and b[0] == 0xFF and b[1] == 0xD8: h = im.load_jpg_from_buffer(b)
	elif b.size() > 12 and b.slice(8, 12).get_string_from_ascii() == "WEBP": h = im.load_webp_from_buffer(b)
	if h != OK: _mesaj("Logo", "Resim açılamadı. PNG, JPG ya da WEBP seç."); return
	var k := mini(im.get_width(), im.get_height())
	im = im.get_region(Rect2i((im.get_width() - k) / 2, (im.get_height() - k) / 2, k, k))
	im.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	if im.get_format() != Image.FORMAT_RGBA8: im.convert(Image.FORMAT_RGBA8)
	im.save_png(LOGO_YOLU)
	_tk_taslak["logo"] = LOGO_YOLU
	_takim_kur()

func _forma_varsayilan(tur: String) -> Array:
	var tk := Takimlar.bul(str(Ayar.profil.get("takim", "")))
	if tk.is_empty(): return ["c8141a", "ffffff", "ffffff", "c8141a", "ffffff"]
	var f: Color = tk.forma; var so: Color = tk.sort
	var yazi := "ffffff" if f.get_luminance() < 0.6 else "111111"
	if tur == "forma_dep": return [so.to_html(false), f.to_html(false), f.to_html(false), so.to_html(false), f.to_html(false)]
	return [f.to_html(false), so.to_html(false), so.to_html(false), f.to_html(false), yazi]

func _forma_duzenle():
	_temizle()
	_baslik("Forma düzenle")
	var f: Array = Ayar.profil.get(_forma_tur, _forma_varsayilan(_forma_tur)).duplicate()
	var kaydet := func(): Ayar.profil[_forma_tur] = f; Ayar.kaydet()
	# iç saha / deplasman
	var sek := HBoxContainer.new(); sek.add_theme_constant_override("separation", 10); icerik.add_child(sek)
	for t in [["forma", "İç saha"], ["forma_dep", "Deplasman"]]:
		var b := Tema.dugme(t[1], func(): _forma_tur = t[0]; _forma_duzenle(), _forma_tur == t[0], 22); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sek.add_child(b)
	# önizleme (forma simgesi parçaların renkleriyle) + parça seçimi
	var kv := _kart(); var oh := HBoxContainer.new(); oh.add_theme_constant_override("separation", 24); kv.add_child(oh)
	var ust := Simge.yeni("forma", 120, Color(f[0])); ust.kalinlik = 9.0; oh.add_child(ust)
	var pv := VBoxContainer.new(); pv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; oh.add_child(pv)
	var ph := HBoxContainer.new(); ph.add_theme_constant_override("separation", 8); pv.add_child(ph)
	for i in 5:
		var b := Button.new(); b.text = FORMA_PARCA[i]; b.custom_minimum_size = Vector2(0, 58); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var st := Tema.kutu_stil(Color(f[i]), 10, Tema.VURGU if i == _forma_parca else Color(1, 1, 1, 0.2))
		if i == _forma_parca: st.border_width_bottom = 5
		for d in ["normal", "hover", "pressed", "focus", "hover_pressed"]: b.add_theme_stylebox_override(d, st)
		var yz := Color.WHITE if Color(f[i]).get_luminance() < 0.6 else Color(0.05, 0.05, 0.06)
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: b.add_theme_color_override(c, yz)
		b.add_theme_font_size_override("font_size", 18)
		b.pressed.connect(func(): _forma_parca = i; _forma_duzenle())
		ph.add_child(b)
	pv.add_child(Tema.etiket("Seçili parça: %s · renk #%s" % [FORMA_PARCA[_forma_parca], f[_forma_parca]], 18, Tema.SOLUK))
	var uygula := func(c: String): f[_forma_parca] = c; kaydet.call(); _forma_duzenle()
	# hazır renkler
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); icerik.add_child(h)
	for c in RENKLER: h.add_child(_renk_kutu(c, f[_forma_parca] == c, uygula))
	# Renk Arama Motoru
	var av := _kart(); av.add_child(Tema.ust_yazi("Renk Arama Motoru", Tema.VURGU))
	var ah := HBoxContainer.new(); ah.add_theme_constant_override("separation", 10); av.add_child(ah)
	var ara := LineEdit.new(); ara.placeholder_text = "Renk adı (ör. bordo, lacivert) ya da #kod"; ara.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ara.custom_minimum_size = Vector2(0, 56); ah.add_child(ara)
	var sonuc := HBoxContainer.new(); sonuc.add_theme_constant_override("separation", 8); av.add_child(sonuc)
	var ara_f := func(t: String):
		for c in sonuc.get_children(): c.queue_free()
		t = t.strip_edges().to_lower()
		if t == "": return
		var bul := []
		var kod := t.trim_prefix("#")
		if (kod.length() == 6 or kod.length() == 3) and Color.html_is_valid(kod): bul.append(Color.html(kod).to_html(false))
		for ad in RENK_ADLARI:
			if ad.begins_with(t) or ad.contains(t) or t.contains(ad): bul += RENK_ADLARI[ad]
		if bul.is_empty(): sonuc.add_child(Tema.etiket("Bulunamadı", 18, Tema.SOLUK))
		for c in bul.slice(0, 12): sonuc.add_child(_renk_kutu(c, false, uygula))
	ara.text_changed.connect(ara_f)
	# lig renkleri ve tasarım kayıtları
	var g := HBoxContainer.new(); g.add_theme_constant_override("separation", 10); icerik.add_child(g)
	var lb := Tema.dugme("Lig renklerine dön", func(): Ayar.profil.erase(_forma_tur); Ayar.kaydet(); _forma_duzenle(), false, 22)
	lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL; g.add_child(lb)
	var kayitlar: Array = Ayar.profil.get("forma_kayit", [null, null, null])
	var kh := HBoxContainer.new(); kh.add_theme_constant_override("separation", 10); icerik.add_child(kh)
	for i in 3:
		var x = kayitlar[i] if i < kayitlar.size() else null
		var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; kh.add_child(v)
		v.add_child(Tema.etiket("Tasarım %d%s" % [i + 1, "" if x else " (boş)"], 18, Tema.SOLUK))
		var bh := HBoxContainer.new(); bh.add_theme_constant_override("separation", 6); v.add_child(bh)
		var bk := Tema.dugme("Kaydet", func():
			while kayitlar.size() < 3: kayitlar.append(null)
			kayitlar[i] = f.duplicate(); Ayar.profil["forma_kayit"] = kayitlar; Ayar.kaydet(); _forma_duzenle(), false, 20)
		bk.size_flags_horizontal = Control.SIZE_EXPAND_FILL; bh.add_child(bk)
		var by := Tema.dugme("Yükle", func(): Ayar.profil[_forma_tur] = (x as Array).duplicate(); Ayar.kaydet(); _forma_duzenle(), x != null, 20)
		by.size_flags_horizontal = Control.SIZE_EXPAND_FILL; by.disabled = x == null; bh.add_child(by)
	_not("İç saha forması kendi stadındaki maçlarda, deplasman forması rakip stadında giyilir. Renkler yalnız senin ekranında değil, maçta da kullanılır.")
	icerik.add_child(Tema.dugme("‹ Takım", func(): sec("takim")))

func _renk_kutu(c: String, secili: bool, f: Callable) -> Button:
	var b := Button.new(); b.custom_minimum_size = Vector2(56, 48)
	var st := Tema.kutu_stil(Color(c), 8, Tema.VURGU if secili else Color(1, 1, 1, 0.15))
	for d in ["normal", "hover", "pressed", "focus", "hover_pressed"]: b.add_theme_stylebox_override(d, st)
	b.pressed.connect(func(): f.call(c))
	return b

func _uzmanlar():
	_temizle()
	_baslik("Duran top uzmanları")
	_not("Sağ/sol, hücum yönüne bakan oyuncuya göredir. Uzman sahada değilse yedek uzman kullanır; ikisi de yoksa sahadaki en iyi şutçu (kornerde en iyi pasör) gelir.")
	var kadro := Kadro.kullanici()
	var uz: Dictionary = Ayar.profil.get("uzman", {})
	var adlar := ["Otomatik"]; var nolar := [-1]
	for o in kadro: adlar.append("%d  %s %s  (şut %d · pas %d)" % [o.no, o.ad, o.soyad, o.sut, o.pas]); nolar.append(o.no)
	var kv := _kart(); kv.add_theme_constant_override("separation", 6)
	for tur in [["penalti", "Penaltı"], ["serbest_sag", "Serbest vuruş · sağ"], ["serbest_sol", "Serbest vuruş · sol"], ["korner_sag", "Korner · sağ"], ["korner_sol", "Korner · sol"]]:
		kv.add_child(Tema.ust_yazi(tur[1], Tema.VURGU))
		for i in 2:
			var k: String = tur[0] + ("" if i == 0 else "_2")
			var eski := int(uz.get(k, uz.get(tur[0].get_slice("_", 0), -1) if i == 0 else -1))
			kv.add_child(Tema.secenek("Uzman" if i == 0 else "Yedek uzman", adlar, nolar.find(eski), func(j):
				uz[k] = nolar[j]; Ayar.profil["uzman"] = uz; Ayar.kaydet()))
	icerik.add_child(Tema.dugme("‹ Takım", func(): sec("takim")))

# Sponsorlar (istem §6.3): 1 forma + 2 stadyum sponsoru; hedef ilerlemesi, prim; teklifler Admin Paneli'nden (cekirdek/sponsorluk.gd)
static func sponsor_teklifleri() -> Array: return Sponsorluk.teklifler()

func _sponsor_satiri(ebeveyn: Control, x: Dictionary, aktif_mi: bool):
	var k := Tema.kart(); ebeveyn.add_child(k)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); k.add_child(h)
	var logo := Sponsorluk.logo_doku(x)
	if logo:
		var tr := TextureRect.new(); tr.texture = logo; tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(84, 84); h.add_child(tr)
	else:
		var serit := ColorRect.new(); serit.color = Color.html(x.renk) if Color.html_is_valid(str(x.renk)) else Tema.VURGU; serit.custom_minimum_size = Vector2(8, 0); h.add_child(serit)
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 2); h.add_child(v)
	v.add_child(Tema.etiket("%s  · %s%s" % [x.ad, "Forma" if x.get("tur", "forma") == "forma" else "Stadyum", "  · sana özel" if x.get("ozel", false) else ""], 26, Tema.YAZI, false, "Bold"))
	if aktif_mi: v.add_child(Tema.etiket("%d SL/maç · kalan %d maç · LED: %s" % [int(x.ucret), int(x.kalan), x.led], 19, Tema.SOLUK, true))
	else: v.add_child(Tema.etiket("%d SL/maç · %d maç · toplam %s SL · LED: %s" % [int(x.ucret), int(x.sure), _sayi(int(x.ucret) * int(x.sure)), x.led], 19, Tema.VURGU, true))
	if int(x.get("hedef_sayi", 0)) > 0 and str(x.get("hedef", "")) != "":
		var hd := "Hedef: %d %s › %s SL prim" % [int(x.hedef_sayi), Sponsorluk.HEDEF_ADI.get(str(x.hedef), str(x.hedef)), _sayi(int(x.get("prim", 0)))]
		v.add_child(Tema.etiket(hd + ("  · tuttu" if x.get("tamam", false) else ""), 19, Tema.YESIL if x.get("tamam", false) else Tema.YAZI))
		if aktif_mi:
			var pb := ProgressBar.new(); pb.max_value = int(x.hedef_sayi); pb.value = int(x.get("ilerleme", 0)); pb.custom_minimum_size = Vector2(0, 14)
			pb.show_percentage = false
			pb.add_theme_stylebox_override("background", Tema.kutu_stil(Color(1, 1, 1, 0.1), 6)); pb.add_theme_stylebox_override("fill", Tema.kutu_stil(Tema.YESIL, 6))
			v.add_child(pb)
			v.add_child(Tema.etiket("%d / %d" % [int(x.get("ilerleme", 0)), int(x.hedef_sayi)], 16, Tema.SOLUK))
	var b: Button
	if aktif_mi:
		b = Tema.dugme("Sözleşmeyi bitir", func():
			Tema.onay(self, "Sözleşmeyi bitir", "%s sözleşmesi bitirilsin mi? Kalan ödemeler ve prim alınmaz." % x.ad, "Bitir", "Vazgeç", func(): Sponsorluk.bitir(str(x.ad)); _sponsorlar()), false, 20)
	else:
		b = Tema.dugme("Kabul et", func():
			var hata := Sponsorluk.kabul(x)
			if hata != "": _mesaj("Yer yok", hata)
			_sponsorlar(), true, 20)
	b.custom_minimum_size = Vector2(190, 56); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(b)

func _sponsorlar():
	_temizle()
	_baslik("Sponsorlar")
	var a := Sponsorluk.aktif()
	_not("Aynı anda 1 forma sponsoru (logosu formanın göğsünde) ve 2 stadyum sponsoru (LED panolarda) taşıyabilirsin.")
	icerik.add_child(Tema.ust_yazi("Forma sponsoru", Tema.VURGU))
	if a.forma.is_empty(): _not("Boş")
	else: _sponsor_satiri(icerik, a.forma, true)
	icerik.add_child(Tema.ust_yazi("Stadyum sponsorları (%d/2)" % (a.stadyum as Array).size(), Tema.VURGU))
	if (a.stadyum as Array).is_empty(): _not("Boş")
	for x in a.stadyum: _sponsor_satiri(icerik, x, true)
	var tk := Sponsorluk.teklifler()
	_baslik("Teklifler")
	if tk.is_empty(): _not("Şu an teklif yok. Yeni teklifler geldiğinde zil simgesinde görünür.")
	for t in tk: _sponsor_satiri(icerik, t, false)
	icerik.add_child(Tema.dugme("‹ Takım", func(): sec("takim")))
	_logo_bekle()

var _logo_indiriliyor := false
func _logo_bekle() -> void:
	if _logo_indiriliyor: return
	var eksik := (Sponsorluk.hepsi() + Sponsorluk.teklifler()).any(func(x): return str(x.get("logo", "")) != "" and not FileAccess.file_exists(Sponsorluk.logo_yolu(str(x.logo))))
	if not eksik: return
	_logo_indiriliyor = true
	await Sponsorluk.logolari_indir(self)
	_logo_indiriliyor = false
	if is_inside_tree() and (ui.find_child("SayfaBasligi", true, false) as Label).text == "Sponsorlar": _sponsorlar()

# ───────── ANTRENMAN ─────────
func _antrenman():
	_not("Boş stadyumda tek başına çalış. Her modda en iyi süre ve puan tutulur; sonuçlar lig tablosuna yazılmaz.")
	var T := Tema
	var modlar := [
		["Kontrol eğitimi", "kontrol", "oyna", T.YESIL, "Adım adım öğren"], ["Serbest antrenman", "serbest_antrenman", "top", T.YESIL, "Topla serbest çalış"],
		["Şut", "sut_hareketli", "top", T.KIRMIZI, "Gelen pasa vur"], ["Şut isabeti", "sut", "top", T.KIRMIZI, "10 şut"],
		["Serbest vuruş", "serbest_vurus", "kalkan", T.VURGU, "Zıplayan baraj"], ["Korner", "korner", "duduk", T.VURGU, "10 korner"],
		["Penaltı vuruşu", "penalti", "duduk", T.MAVI, "Kaleciyi geç"], ["Penaltı kurtarma", "penalti_kurtarma", "kalkan", T.MAVI, "Kaleci sensin"],
		["Kafa vuruşu", "kafa", "top", T.VURGU2, "10 orta"], ["Savunma", "savunma", "kalkan", T.VURGU2, "Forveti durdur"],
		["Pas isabeti", "pas", "transfer", T.VURGU2, "60 saniye"], ["Top sürme slalomu", "surme", "koni", Color(1.0, 0.55, 0.2), "8 koni"],
		["Kapı avı", "kapi_avi", "koni", Color(1.0, 0.55, 0.2), "8 kapı"], ["Hızlı top sürme", "hizli_surme", "koni", Color(1.0, 0.55, 0.2), "45 metre"],
		["Topu koru", "topu_koru", "kalkan", Color(1.0, 0.55, 0.2), "20 saniye"], ["Serbest maç", "#serbest", "oyna", T.KIRMIZI, "Rakibi sen seç"],
		["Rastgele maç", "#rastgele", "oyna", T.KIRMIZI, "Rakip, hava, saat rastgele"]]
	var rekor: Dictionary = {}
	if FileAccess.file_exists("user://antrenman.json"):
		var j = JSON.parse_string(FileAccess.get_file_as_string("user://antrenman.json"))
		if j is Dictionary: rekor = j
	var g: HBoxContainer = null
	for i in modlar.size():
		if i % 3 == 0:
			g = HBoxContainer.new(); g.add_theme_constant_override("separation", 14); icerik.add_child(g)
		var m: Array = modlar[i]
		var en := Antrenman.deger_yazi(m[1], rekor.get(m[1]))
		var f: Callable
		if m[1] == "#serbest": f = _serbest_mac_sec
		elif m[1] == "#rastgele": f = _rastgele_mac
		else: f = func(): mac_baslat("antrenman", {"mod": m[1]})
		var b := _kutucuk(g, m[2], m[3], m[0], ("En iyi: " + en) if en != "" else m[4], f)
		b.custom_minimum_size.y = 128
	while g and g.get_child_count() < 3:
		var bos := Control.new(); bos.size_flags_horizontal = Control.SIZE_EXPAND_FILL; g.add_child(bos)

func _serbest_mac_sec():
	_temizle()
	_baslik("Serbest maç · rakip seç")
	var l: Array = Takimlar.liste().filter(func(x): return x.ad != Ayar.profil.takim)
	var g: HBoxContainer = null
	for i in l.size():
		if i % 3 == 0:
			g = HBoxContainer.new(); g.add_theme_constant_override("separation", 12); icerik.add_child(g)
		var t: Dictionary = l[i]
		var b := Tema.dugme(str(t.ad), func(): mac_baslat("serbest", {"rakip_adi": str(t.ad)}), false, 24)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.custom_minimum_size.y = 70; g.add_child(b)
	while g and g.get_child_count() < 3:
		var bos := Control.new(); bos.size_flags_horizontal = Control.SIZE_EXPAND_FILL; g.add_child(bos)
	icerik.add_child(Tema.dugme("‹ Antrenman", func(): sec("antrenman")))

func _rastgele_mac():
	var sa: Array = ["gunduz", "ikindi", "aksam", "gece"]
	mac_baslat("serbest", {"rakip_adi": _rastgele_rakip(Ayar.profil.takim), "hava": "rastgele", "saat": sa[randi() % sa.size()], "ruzgar": "rastgele", "rastgele": true})

# Dokunmatik düğme yerleşimi: düğmeleri sürükle, seçili düğmenin boyunu ayarla; Kaydet / Varsayılan / Vazgeç
func _yerlesim_duzenle():
	var eski: Dictionary = Ayar.dugme_yerlesim.duplicate(true)
	var cl := CanvasLayer.new(); cl.layer = 20; add_child(cl)
	var arka := ColorRect.new(); arka.color = Color(0.02, 0.04, 0.08, 0.82); cl.add_child(arka); arka.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dk := Dokunmatik.new(); dk.duzen_modu = true; dk.duzen_secili = "sut"; cl.add_child(dk)
	var p := Tema.panel(); cl.add_child(p); p.position = Vector2(40, 120); p.custom_minimum_size = Vector2(520, 0)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 12); p.add_child(v)
	v.add_child(Tema.etiket("Düğme yerleşimi", 30, Tema.VURGU, false, "Bold"))
	v.add_child(Tema.etiket("Düğmeleri parmağınla sürükle. Seçili düğmenin (beyaz halka) boyunu aşağıdan ayarla.", 20, Tema.SOLUK, true))
	var ol := Tema.kaydirici("Boy", 1.0, 0.7, 1.4, func(x): dk.duzen_olcek(dk.duzen_secili, x))
	v.add_child(ol)
	var sl: HSlider = ol.get_child(1)
	var son := [""]
	var t := Timer.new(); t.wait_time = 0.15; t.autostart = true; cl.add_child(t)
	t.timeout.connect(func():            # seçim değişince kaydırıcı o düğmenin boyunu gösterir
		if son[0] != dk.duzen_secili:
			son[0] = dk.duzen_secili
			var d: Array = Dokunmatik.DUGMELER.filter(func(x): return x[0] == dk.duzen_secili)[0]
			sl.set_value_no_signal(float(dk._yer(d)[1])))
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); v.add_child(h)
	h.add_child(Tema.dugme("Varsayılan", func(): Ayar.dugme_yerlesim = {}; son[0] = ""; dk.queue_redraw(), false, 20))
	h.add_child(Tema.dugme("Vazgeç", func(): Ayar.dugme_yerlesim = eski; cl.queue_free(), false, 20))
	h.add_child(Tema.dugme("Kaydet", func(): Ayar.kaydet(); cl.queue_free(); _mesaj("Kaydedildi", "Düğmeler yeni yerlerinde."), true, 20))

# ───────── AYARLAR ─────────
var _ayar_kart: VBoxContainer
func _bolum(ad: String):
	_baslik(ad); _ayar_kart = _kart(); _ayar_kart.add_theme_constant_override("separation", 4)
func _ek(c: Control): _ayar_kart.add_child(c)

func _ayarlar():
	_bolum("Görüntü")
	var kal := ["otomatik", "dusuk", "orta", "yuksek"]
	_ek(Tema.secenek("Grafik kalitesi", ["Otomatik", "Düşük performans", "Orta", "Yüksek"], kal.find(Ayar.kalite),
		func(i): Ayar.kalite = kal[i]; Ayar.kaydet()))
	_ek(Tema.kaydirici("Çözünürlük ölçeği", Ayar.cozunurluk, 0.6, 1.0, func(v): Ayar.cozunurluk = v; Ayar.kaydet()))
	_ek(Tema.anahtar("Radar (mini saha)", Ayar.radar, func(v): Ayar.radar = v; Ayar.kaydet()))
	_ek(Tema.anahtar("Gol tekrarları", Ayar.tekrarlar, func(v): Ayar.tekrarlar = v; Ayar.kaydet()))
	_bolum("Oyun")
	var zr := ["kolay", "orta", "zor", "efsane"]
	_ek(Tema.secenek("Zorluk", ["Kolay", "Orta", "Zor", "Efsane"], zr.find(Ayar.zorluk), func(i): Ayar.zorluk = zr[i]; Ayar.kaydet()))
	_ek(Tema.anahtar("Dinamik zorluk", Ayar.dinamik_zorluk, func(v): Ayar.dinamik_zorluk = v; Ayar.kaydet()))
	var ky := ["otomatik", "yari", "manuel"]
	_ek(Tema.secenek("Kontrol yardımı", ["Otomatik", "Yarı otomatik", "Manuel"], ky.find(Ayar.kontrol_yardimi), func(i): Ayar.kontrol_yardimi = ky[i]; Ayar.kaydet()))
	var km := ["yayin", "genis", "yakin", "dikey"]
	_ek(Tema.secenek("Kamera", ["Yayın", "Geniş", "Yakın", "Dikey"], km.find(Ayar.kamera), func(i): Ayar.kamera = km[i]; Ayar.kaydet()))
	_ek(Tema.kaydirici("Kamera yüksekliği", Ayar.kamera_yukseklik, -1.0, 1.0, func(v): Ayar.kamera_yukseklik = v; Ayar.kaydet()))
	_ek(Tema.kaydirici("Kamera yakınlığı", Ayar.kamera_yakinlik, -1.0, 1.0, func(v): Ayar.kamera_yakinlik = v; Ayar.kaydet()))
	_not("Hava, saat ve rüzgâr her maçtan önce Maç ayarları ekranında seçilir.")
	_ek(Tema.anahtar("Çubuğu sonuna itince koş", Ayar.kos_cubukla, func(v): Ayar.kos_cubukla = v; Ayar.kaydet()))
	_ek(Tema.dugme("Düğme yerleşimini düzenle", _yerlesim_duzenle, false, 22))
	_ek(Tema.etiket("Oyun kolu: sol çubuk hareket · A pas · X şut · B/Y orta · RB/RT koş · Start duraklat", 18, Tema.SOLUK, true))
	_ek(Tema.anahtar("Kupa maçında berabere biterse penaltı", Ayar.beraberlikte_penalti, func(v): Ayar.beraberlikte_penalti = v; Ayar.kaydet()))
	_bolum("Ses")
	for s in [["tum", "Bütün sesler"], ["efekt", "Efektler ve taraftar"], ["spiker", "Spiker"], ["yorumcu", "Yorumcu"], ["anons", "Stat anonsu"], ["tus", "Tuş sesi"], ["muzik", "Menü müziği"]]:
		_ek(Tema.anahtar(s[1], Ayar.ses.get(s[0], true), func(v): Ayar.ses[s[0]] = v; Ayar.kaydet()))
	# Ses Kaydı sayfasından gelen kayıtların durumu
	var ks := Anlatim.kayit_sayisi()
	var bilgi := Tema.etiket("Kayıtlı sesler: spiker %d · yorumcu %d · stat anonsu %d · taraftar %d" % [ks.spiker, ks.yorumcu, ks.anons, ks.taraftar], 20, Tema.SOLUK, true)
	_ek(bilgi)
	_ek(Tema.dugme("Sesleri güncelle", func():
		bilgi.text = "Güncelleniyor…"
		await Anlatim.dizin_yukle()
		var k2 := Anlatim.kayit_sayisi()
		bilgi.text = "Kayıtlı sesler: spiker %d · yorumcu %d · stat anonsu %d · taraftar %d" % [k2.spiker, k2.yorumcu, k2.anons, k2.taraftar], false, 22))
	_ek(Tema.kaydirici("Müzik düzeyi", Ayar.muzik_duzey, 0.0, 1.0, func(v): Ayar.muzik_duzey = v; Ayar.kaydet()))
	_ek(Tema.kaydirici("Spiker konuşma sıklığı", Ayar.spiker_siklik, 0.0, 1.0, func(v): Ayar.spiker_siklik = v; Ayar.kaydet()))
	_bolum("Bildirimler")
	for s in [["lig", "Lig maçları"], ["transfer", "Transfer teklifleri"], ["arkadas", "Arkadaş davetleri"], ["sponsor", "Sponsorlar"], ["duyuru", "Duyurular"]]:
		_ek(Tema.anahtar(s[1], Ayar.bildirim.get(s[0], true), func(v): Ayar.bildirim[s[0]] = v; Ayar.kaydet()))
	_ek(Tema.anahtar("Sessiz saatler (23:00–08:00)", Ayar.sessiz_saat, func(v): Ayar.sessiz_saat = v; Ayar.kaydet()))
	_bolum("Topluluk")
	_ek(Tema.dugme("Sıralama", _siralama))
	_ek(Tema.dugme("Geri bildirim gönder", _geri_bildirim))
	_bolum("Hakkında")
	_ek(Tema.etiket("Yüklü sürüm: %s%s · Cihaz: %s" % [Ayar.SURUM, " · TEST" if Ayar.TEST else "", OS.get_model_name()], 21, Tema.SOLUK, true))
	_ek(Tema.etiket("Yazı tipi: Barlow Condensed (SIL Open Font License)", 17, Tema.SOLUK, true))

func _siralama():
	_temizle(); _baslik("Sıralama (lig puanı)")
	_not("Lig maçlarında galibiyet 3, beraberlik 1 puan. Yükleniyor…")
	var l: Array = await Ortak.skor_tablosu("tum", int(Ortak.ayar("siralamaSayi", 50)))
	icerik.get_child(icerik.get_child_count() - 1).queue_free()
	if l.is_empty(): _not("Henüz kimse yok. İlk sen ol!")
	for i in l.size():
		var x: Dictionary = l[i]
		icerik.add_child(Tema.etiket("%d.  %s%s  —  %d" % [i + 1, x.ad, " (sen)" if x.ben else "", x.puan], 24, Tema.VURGU if x.ben else Tema.YAZI))
	icerik.add_child(Tema.dugme("‹ Ayarlar", func(): sec("ayarlar")))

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
	icerik.add_child(Tema.dugme("‹ Ayarlar", func(): sec("ayarlar")))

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
