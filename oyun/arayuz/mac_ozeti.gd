# Otomatik maç özeti (2026-12-20). Maç bitince "Maç özeti" ile oynatılır; maçın tekrar kayıtlarından kurgulanır:
#  1. Açılış kartı: turnuva, stadyum, iki takımın arması ve adı, "MAÇ ÖZETİ" (kayarak gelen yayın grafiği).
#  2. Anlar kronolojik sırayla: bütün goller + en önemli kırmızı kartlar, tartışmalı pozisyonlar, direkten dönen toplar ve
#     büyük kurtarışlar (en çok 10 an). Her an amblem geçişiyle açılır; goller önce yayın açısından gerçek hızda, sonra
#     kale arkasından ağır çekim; kurtarış ve direk ikinci açıdan ağır çekim. Altta yayın tarzı bant: dakika, olayın adı,
#     oyuncu ve takım; üstte o anki skor. Kayıtlı spiker cümlesi varsa (Ses Kaydı) olaya uygun anons çalınır, golde tribün coşar.
#  3. İlk yarıdan ikinciye geçerken "İKİNCİ YARI" ara kartı.
#  4. Kapanış kartı: skor, golcüler (dakikalarıyla), maçın adamı ve puanı, temel istatistikler; "Yeniden izle" / "Kapat".
# Her an "Sonraki", bütün özet "Özeti geç" ile atlanabilir.
class_name MacOzeti
extends CanvasLayer

signal bitti
var ana: Node3D
var _kok: Control
var _bant: Control
var _skor: Label
var _iptal := false
const ETIKET := {"gol": ["GOL!", Color(1.0, 0.78, 0.16)], "kurtaris": ["KURTARIŞ", Color(0.4, 0.8, 1.0)], "direk": ["DİREKTEN DÖNDÜ", Color(0.95, 0.95, 0.95)],
	"kirmizi": ["KIRMIZI KART", Color(0.95, 0.2, 0.2)], "tartismali": ["TARTIŞMALI POZİSYON", Color(1.0, 0.55, 0.2)]}
const KAMERA := {"gol": [["yayin", 1.0], ["kale", 0.5]], "kurtaris": [["yayin", 1.0], ["kale", 0.6]], "direk": [["yayin", 1.0], ["yan", 0.6]],
	"kirmizi": [["yayin", 0.8]], "tartismali": [["yayin", 1.0], ["yan", 0.5]]}
const SPIKER := {"gol": "gol", "kurtaris": "kurtaris", "direk": "direk", "kirmizi": "kirmizi"}

func _ready():
	layer = 19                                  # geçiş amblemi (20) bandı da örter
	process_mode = Node.PROCESS_MODE_ALWAYS
	_kok = Control.new(); _kok.set_anchors_preset(Control.PRESET_FULL_RECT); _kok.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_kok)

# en önemli anlar (goller hep), kronolojik
static func secim(ozet: Array) -> Array:
	var gol := ozet.filter(func(k): return k.tur == "gol")
	var diger := ozet.filter(func(k): return k.tur != "gol")
	diger.sort_custom(func(a, b): return Tekrar.ONEM[a.tur] > Tekrar.ONEM[b.tur])
	var l: Array = gol + diger.slice(0, maxi(0, 10 - gol.size()))
	l.sort_custom(func(a, b): return int(a.dakika) < int(b.dakika))
	return l

func oynat(a: Node3D) -> void:
	ana = a; _iptal = false
	var klipler := secim(ana.tekrar.ozet)
	var dk_gorunur: bool = ana.dokunmatik != null and ana.dokunmatik.visible
	if ana.dokunmatik: ana.dokunmatik.visible = false
	_gec_dugmesi()
	await _acilis_karti()
	var ilk_yari := true
	for i in klipler.size():
		if _iptal: break
		var k: Dictionary = klipler[i]
		if ilk_yari and int(k.dakika) > 45 and i > 0:
			ilk_yari = false; await _ara_kart("İKİNCİ YARI")
		elif int(k.dakika) > 45: ilk_yari = false
		if _iptal: break
		_bant_goster(k, i + 1, klipler.size())
		if SPIKER.has(k.tur): _anons.call_deferred(SPIKER[k.tur])
		if k.tur == "gol": Ses.ugultu(0.95)
		await ana.tekrar.oynat(k.kareler, KAMERA[k.tur], "", "MAÇ ÖZETİ · %d'" % int(k.dakika))
		_bant_gizle()
		if ana.dokunmatik: ana.dokunmatik.visible = false        # tekrar bitince oyun arayüzü geri gelir; özet sürerken gizli
	if klipler.is_empty() and not _iptal: await _ara_kart("BU MAÇTA ÖNE ÇIKAN AN OLMADI")
	Ses.ugultu(0.0)
	_bant_gizle()
	if ana.dokunmatik: ana.dokunmatik.visible = false
	if is_instance_valid(_gec): _gec.get_parent().queue_free()
	await _kapanis_karti()
	if ana.dokunmatik: ana.dokunmatik.visible = dk_gorunur

func _anons(etiket: String):
	await get_tree().create_timer(0.8).timeout
	if Engine.get_main_loop().root.has_node("Anlatim"): Engine.get_main_loop().root.get_node("Anlatim").soyle(etiket)

var _gec: Button
func _gec_dugmesi():
	if is_instance_valid(_gec): _gec.get_parent().queue_free()
	var b := Tema.dugme("Özeti geç", func(): _iptal = true; ana.tekrar.atla(), false, 18)
	b.set_anchors_preset(Control.PRESET_TOP_RIGHT); b.position = Vector2(-200, 76); b.custom_minimum_size = Vector2(170, 48)
	var u := CanvasLayer.new(); u.layer = 22; add_child(u); u.add_child(b); _gec = b
	b.anchor_left = 1.0; b.anchor_right = 1.0; b.anchor_top = 1.0; b.anchor_bottom = 1.0
	b.offset_left = -190; b.offset_right = -20; b.offset_top = -70; b.offset_bottom = -22

# ── kartlar ──
func _perde(renk := Color(0.02, 0.03, 0.07, 0.94)) -> ColorRect:
	var r := ColorRect.new(); r.color = renk; r.set_anchors_preset(Control.PRESET_FULL_RECT); r.mouse_filter = Control.MOUSE_FILTER_STOP
	var u := CanvasLayer.new(); u.layer = 21; add_child(u); u.add_child(r)
	return r

func _arma(t: int, boy: float) -> Control:
	return Simge.Arma.yeni({"forma": ana.takim_rengi(t), "sort": Color.WHITE, "kisa": ana.kisa_ad(t)}, boy)

func _turnuva_adi() -> String:
	var tur := str(Ayar.mac.get("tur", ""))
	if bool(Ayar.mac.get("hazirlik", false)): return str(Ayar.mac.get("turnuva_adi", "Hazırlık turnuvası"))
	return {"lig": Lig.lig_adi(), "kupa": Kupa.AD, "avrupa": Avrupa.AD, "serbest": "Hazırlık maçı"}.get(tur, "Maç")

func _acilis_karti() -> void:
	var p := _perde()
	var v := VBoxContainer.new(); v.set_anchors_preset(Control.PRESET_CENTER); v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14); p.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var u := Tema.etiket("MAÇ ÖZETİ", 30, Tema.VURGU, false, "Bold"); u.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(u)
	var t := Tema.etiket(_turnuva_adi().to_upper() + "  ·  " + ana.stadyum_adi(), 20, Tema.SOLUK); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(t)
	var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation", 34); v.add_child(h)
	h.add_child(_arma(1, 110))
	var ad1 := Tema.etiket(ana.takim_adi(1), 40, Tema.YAZI, false, "Bold"); h.add_child(ad1)
	h.add_child(Tema.etiket("–", 44, Tema.SOLUK, false, "Bold"))
	var ad2 := Tema.etiket(ana.takim_adi(-1), 40, Tema.YAZI, false, "Bold"); h.add_child(ad2)
	h.add_child(_arma(-1, 110))
	# kayarak gelme: takımlar iki yandan ortaya
	u.modulate.a = 0.0
	var tw := create_tween(); tw.tween_property(u, "modulate:a", 1.0, 0.4)
	await get_tree().create_timer(2.8).timeout
	var tw2 := create_tween(); tw2.tween_property(p, "modulate:a", 0.0, 0.35)
	await tw2.finished
	p.get_parent().queue_free()

func _ara_kart(yazi: String) -> void:
	var p := _perde(Color(0.02, 0.03, 0.07, 0.88))
	var l := Tema.etiket(yazi, 40, Tema.VURGU, true, "Bold"); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); p.add_child(l)
	await get_tree().create_timer(1.5).timeout
	p.get_parent().queue_free()

func _kapanis_karti() -> void:
	var m = ana.mac
	var p := _perde()
	var sc := ScrollContainer.new(); sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; p.add_child(sc)
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 12); sc.add_child(v)
	v.add_child(Control.new())
	var u := Tema.etiket("MAÇ SONUCU · " + _turnuva_adi().to_upper(), 24, Tema.VURGU, false, "Bold"); u.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(u)
	var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation", 30); v.add_child(h)
	h.add_child(_arma(1, 90)); h.add_child(Tema.etiket(ana.kisa_ad(1), 38, Tema.YAZI, false, "Bold"))
	h.add_child(Tema.etiket("%d – %d" % [m.skor[1], m.skor[-1]], 64, Tema.VURGU, false, "Bold"))
	h.add_child(Tema.etiket(ana.kisa_ad(-1), 38, Tema.YAZI, false, "Bold")); h.add_child(_arma(-1, 90))
	if m.penalti.size() == 2:
		var pn := Tema.etiket("Penaltılar %d – %d" % [m.penalti[0], m.penalti[1]], 24, Tema.YAZI); pn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(pn)
	var gk := HBoxContainer.new(); gk.add_theme_constant_override("separation", 60); gk.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(gk)
	for t in [1, -1]:
		var s := VBoxContainer.new(); s.custom_minimum_size.x = 360; gk.add_child(s)
		for e in m.olaylar:
			if e[1] == "gol" and e[2] == t:
				var l := Tema.etiket("%d'  %s" % [e[0], e[3]], 22); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if t == 1 else HORIZONTAL_ALIGNMENT_LEFT; s.add_child(l)
	var en = null; var ep := -1.0
	for t in [1, -1]:
		for o in m.takim[t]:
			if o.bilgi and m.oyuncu_puani(o) > ep: ep = m.oyuncu_puani(o); en = [t, o]
	if en != null:
		var ma := Tema.etiket("Maçın adamı: %s %s (%s) · %.1f" % [en[1].bilgi.get("ad", ""), en[1].bilgi.get("soyad", ""), ana.kisa_ad(en[0]), ep], 24, Tema.VURGU, false, "Bold")
		ma.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(ma)
	var top_h: int = maxi(1, m.ist[1].hakimiyet + m.ist[-1].hakimiyet)
	var ist := Tema.etiket("Topla oynama yüzde %d – %d  ·  Şut %d – %d  ·  İsabetli %d – %d  ·  Korner %d – %d" % [roundi(100.0 * m.ist[1].hakimiyet / top_h), roundi(100.0 * m.ist[-1].hakimiyet / top_h),
		m.ist[1].sut, m.ist[-1].sut, m.ist[1].isabetli, m.ist[-1].isabetli, m.ist[1].korner, m.ist[-1].korner], 21, Tema.SOLUK, true)
	ist.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(ist)
	var bh := HBoxContainer.new(); bh.alignment = BoxContainer.ALIGNMENT_CENTER; bh.add_theme_constant_override("separation", 16); v.add_child(bh)
	var sonuc := [""]
	var yb := Tema.dugme("Yeniden izle", func(): sonuc[0] = "tekrar", false, 22); yb.custom_minimum_size = Vector2(240, 56); bh.add_child(yb)
	var kb := Tema.dugme("Kapat", func(): sonuc[0] = "kapat", true, 22); kb.custom_minimum_size = Vector2(240, 56); bh.add_child(kb)
	while sonuc[0] == "": await get_tree().process_frame
	p.get_parent().queue_free()
	if sonuc[0] == "tekrar":
		for c in get_children(): if c is CanvasLayer: c.queue_free()
		await oynat(ana)
	else: bitti.emit()

# ── alt bant ve skor ──
func _bant_goster(k: Dictionary, no: int, toplam: int):
	_bant_gizle()
	var et: Array = ETIKET[k.tur]
	var t := int(k.takim)
	_bant = PanelContainer.new()
	var st := StyleBoxFlat.new(); st.bg_color = Color(0.03, 0.05, 0.11, 0.92); st.border_width_left = 10; st.border_color = ana.takim_rengi(t) if t != 0 else et[1]
	st.content_margin_left = 22; st.content_margin_right = 26; st.content_margin_top = 8; st.content_margin_bottom = 10; st.corner_radius_top_right = 12; st.corner_radius_bottom_right = 12
	_bant.add_theme_stylebox_override("panel", st)
	_bant.anchor_top = 1.0; _bant.anchor_bottom = 1.0; _bant.offset_left = 40; _bant.offset_top = -132; _bant.offset_bottom = -40
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 18); _bant.add_child(h)
	h.add_child(Tema.etiket("%d'" % int(k.dakika), 44, et[1], false, "Bold"))
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 0); h.add_child(v)
	v.add_child(Tema.etiket(et[0], 28, et[1], false, "Bold"))
	var kim := str(k.yazi)
	v.add_child(Tema.etiket(("%s · %s" % [kim, ana.takim_adi(t)]) if kim != "" and t != 0 else (ana.takim_adi(t) if t != 0 else ""), 21, Tema.YAZI))
	h.add_child(Tema.etiket("%d/%d" % [no, toplam], 16, Tema.SOLUK))
	_kok.add_child(_bant)
	_bant.modulate.a = 0.0; _bant.position.x -= 60
	var tw := create_tween(); tw.set_parallel(true)
	tw.tween_property(_bant, "modulate:a", 1.0, 0.35).set_delay(0.9)
	tw.tween_property(_bant, "position:x", _bant.position.x + 60, 0.35).set_delay(0.9)
	var sk: Array = k.get("skor", [])
	if sk.size() == 2:
		_skor = Tema.etiket("%s  %d – %d  %s" % [ana.kisa_ad(1), sk[0], sk[1], ana.kisa_ad(-1)], 24, Tema.YAZI, false, "Bold")
		var sp := PanelContainer.new(); var s2 := StyleBoxFlat.new(); s2.bg_color = Color(0.03, 0.05, 0.11, 0.88); s2.content_margin_left = 18; s2.content_margin_right = 18; s2.content_margin_top = 4; s2.content_margin_bottom = 6
		s2.corner_radius_bottom_left = 10; s2.corner_radius_bottom_right = 10; sp.add_theme_stylebox_override("panel", s2)
		sp.anchor_left = 0.5; sp.anchor_right = 0.5; sp.offset_left = -150; sp.offset_right = 150; sp.offset_top = 0
		_skor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; sp.add_child(_skor); _kok.add_child(sp); _skor_panel = sp

var _skor_panel: Control
func _bant_gizle():
	if is_instance_valid(_bant): _bant.queue_free()
	if is_instance_valid(_skor_panel): _skor_panel.queue_free()
