# Duraklatma ve devre arası menüsü (istem §7.5): Devam et · Oyuncu değişikliği (toplu) · Taktikler (diziliş,
# takım ağırlığı, başlangıç baskısı; 3 kayıtlı ön ayar) · Kadro · Kamera · Üst menüye dön. Oyun durur (paused).
extends Control

var ana: Node3D
var _govde: VBoxContainer
var _baslik: Label
var _sec_cikan: Futbolcu = null
var devre_arasi := false

signal kapandi

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var arka := ColorRect.new(); arka.color = Color(0.02, 0.04, 0.07, 0.78)
	add_child(arka); arka.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var kutu := PanelContainer.new()
	kutu.custom_minimum_size = Vector2(760, 470)
	var st := StyleBoxFlat.new(); st.bg_color = Color(0.07, 0.1, 0.15, 0.96); st.corner_radius_top_left = 18
	st.corner_radius_top_right = 18; st.corner_radius_bottom_left = 18; st.corner_radius_bottom_right = 18
	st.border_color = Color(0.95, 0.75, 0.15); st.border_width_top = 3
	st.content_margin_left = 24; st.content_margin_right = 24; st.content_margin_top = 18; st.content_margin_bottom = 18
	kutu.add_theme_stylebox_override("panel", st)
	add_child(kutu)
	kutu.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	kutu.grow_horizontal = Control.GROW_DIRECTION_BOTH; kutu.grow_vertical = Control.GROW_DIRECTION_BOTH
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 12); kutu.add_child(v)
	_baslik = Label.new(); _baslik.add_theme_font_size_override("font_size", 34)
	_baslik.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(_baslik)
	_govde = VBoxContainer.new(); _govde.add_theme_constant_override("separation", 10)
	_govde.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(_govde)
	visible = false

func ac(devre := false):
	devre_arasi = devre
	visible = true
	get_tree().paused = true
	if ana.dokunmatik: ana.dokunmatik.visible = false
	_ana_menu()

func kapat():
	visible = false
	get_tree().paused = false
	if ana.dokunmatik: ana.dokunmatik.visible = true
	kapandi.emit()

func _temizle():
	for c in _govde.get_children(): c.queue_free()

func _dugme(yazi: String, f: Callable, ana_dugme := false) -> Button:
	var b := Button.new(); b.text = yazi
	b.custom_minimum_size = Vector2(0, 58)
	b.add_theme_font_size_override("font_size", 26)
	var st := StyleBoxFlat.new(); st.bg_color = Color(0.95, 0.72, 0.12) if ana_dugme else Color(0.16, 0.21, 0.29)
	st.corner_radius_top_left = 12; st.corner_radius_top_right = 12; st.corner_radius_bottom_left = 12; st.corner_radius_bottom_right = 12
	b.add_theme_stylebox_override("normal", st)
	var st2 := st.duplicate(); st2.bg_color = st.bg_color.lightened(0.2); b.add_theme_stylebox_override("pressed", st2)
	b.add_theme_stylebox_override("hover", st)
	b.add_theme_color_override("font_color", Color(0.05, 0.05, 0.05) if ana_dugme else Color(1, 1, 1))
	b.pressed.connect(f)
	return b

func _ana_menu():
	_temizle()
	_baslik.text = "DEVRE ARASI" if devre_arasi else "DURAKLATILDI"
	var m = ana.mac
	var bilgi := Label.new(); bilgi.add_theme_font_size_override("font_size", 22)
	bilgi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bilgi.text = "EV %d - %d DEP   ·   Şut %d-%d   ·   Topa sahip olma %%%d" % [m.skor[1], m.skor[-1], m.ist[1]["sut"], m.ist[-1]["sut"],
		int(100.0 * m.ist[1]["hakimiyet"] / maxf(m.ist[1]["hakimiyet"] + m.ist[-1]["hakimiyet"], 1.0))]
	_govde.add_child(bilgi)
	var izgara := GridContainer.new(); izgara.columns = 2
	izgara.add_theme_constant_override("h_separation", 12); izgara.add_theme_constant_override("v_separation", 12)
	_govde.add_child(izgara)
	for d in [["Oyuncu değişikliği", _degisiklik_menu], ["Taktikler", _taktik_menu], ["Kadro", _kadro_menu], ["Kamera", _kamera_menu]]:
		var b := _dugme(d[0], d[1]); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; izgara.add_child(b)
	_govde.add_child(_dugme("2. YARIYA BAŞLA" if devre_arasi else "DEVAM ET", kapat, true))
	_govde.add_child(_dugme("Üst menüye dön", func(): get_tree().paused = false; ana.ust_menu()))

func _geri() -> Button: return _dugme("← Geri", _ana_menu)

# ───────── oyuncu değişikliği (toplu: birden çok değişiklik art arda yapılır, en çok 5) ─────────
func _degisiklik_menu():
	_temizle(); _baslik.text = "OYUNCU DEĞİŞİKLİĞİ  (%d/5)" % ana.mac.degisiklik[1]
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 16); h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_govde.add_child(h)
	var sol := ItemList.new(); sol.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sol.add_theme_font_size_override("font_size", 22)
	var sag := ItemList.new(); sag.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sag.add_theme_font_size_override("font_size", 22)
	h.add_child(sol); h.add_child(sag)
	var sahadakiler: Array = ana.mac.takim[1].filter(func(o): return o.get_meta("oyunda"))
	for o in sahadakiler:
		var b: Dictionary = o.bilgi
		sol.add_item("%2d  %s  %s  %s" % [b.get("no", 0), b.get("mevki", ""), b.get("soyad", ""), "🟨" if o.get_meta("sari") > 0 else ""])
	var yedek := _yedekler()
	for k in yedek: sag.add_item("%2d  %s  %s  (%d)" % [k.no, k.mevki, k.soyad, k.guc])
	var sec := [-1, -1]
	sol.item_selected.connect(func(i): sec[0] = i)
	sag.item_selected.connect(func(i): sec[1] = i)
	var alt := HBoxContainer.new(); _govde.add_child(alt)
	var yap := _dugme("Değiştir", func():
		if sec[0] >= 0 and sec[1] >= 0 and ana.mac.degistir(1, sahadakiler[sec[0]], yedek[sec[1]]):
			_kullanilan.append(yedek[sec[1]].no); _kullanilan.append(-1)
			_degisiklik_menu(), true)
	yap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	alt.add_child(yap); var g := _geri(); g.size_flags_horizontal = Control.SIZE_EXPAND_FILL; alt.add_child(g)

var _kullanilan: Array = []
func _yedekler() -> Array:
	var kadro: Array = ana.mac.ist[1]["kadro"]
	var sahada: Array = ana.mac.takim[1].map(func(o): return o.bilgi.get("no", -1))
	return kadro.slice(11).filter(func(k): return not sahada.has(k.no) and not _kullanilan.has(k.no))

# ───────── taktikler ─────────
func _taktik_menu():
	_temizle(); _baslik.text = "TAKTİKLER"
	var m = ana.mac
	_secenek("Diziliş", Dizilis.LISTE.keys(), Dizilis.LISTE.keys().find(ana.dizilis_adi), func(i):
		ana.dizilis_adi = Dizilis.LISTE.keys()[i]; ana.DIZILIS = Dizilis.LISTE[ana.dizilis_adi])
	_secenek("Takım ağırlığı", ["Savunma", "Dengeli", "Hücum"], int(m.agirlik[1]) + 1, func(i): m.agirlik[1] = float(i - 1))
	_secenek("Başlangıç baskısı", ["Düşük", "Orta", "Yüksek"], [0.6, 1.0, 1.4].find(m.baski[1]), func(i): m.baski[1] = [0.6, 1.0, 1.4][i])
	var h := HBoxContainer.new(); _govde.add_child(h)
	for i in 3:
		var b := _dugme("Ön ayar %d" % (i + 1), func(): ana.taktik_on_ayar(i)); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(b)
	_govde.add_child(_geri())

func _secenek(ad: String, liste: Array, secili: int, f: Callable):
	var h := HBoxContainer.new(); _govde.add_child(h)
	var l := Label.new(); l.text = ad; l.add_theme_font_size_override("font_size", 24); l.custom_minimum_size = Vector2(260, 0); h.add_child(l)
	var o := OptionButton.new(); o.add_theme_font_size_override("font_size", 24); o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	o.custom_minimum_size = Vector2(0, 52)
	for x in liste: o.add_item(str(x))
	o.select(maxi(secili, 0)); o.item_selected.connect(f); h.add_child(o)

func _kadro_menu():
	_temizle(); _baslik.text = "KADRO"
	var l := ItemList.new(); l.size_flags_vertical = Control.SIZE_EXPAND_FILL; l.add_theme_font_size_override("font_size", 22)
	l.max_columns = 2; l.same_column_width = true
	for o in ana.mac.takim[1]:
		var b: Dictionary = o.bilgi
		var d := "" if o.get_meta("oyunda") else "  🟥"
		l.add_item("%2d %s %s  güç %d%s%s" % [b.no, b.mevki, b.soyad, b.guc, "  ©" if b.get("kaptan", false) else "", d])
	_govde.add_child(l); _govde.add_child(_geri())

func _kamera_menu():
	_temizle(); _baslik.text = "KAMERA"
	_secenek("Kamera", ["Yayın", "Geniş", "Yakın", "Oyuncu arkası"], ["yayin", "genis", "yakin", "arka"].find(ana.kamera_turu), func(i):
		ana.kamera_turu = ["yayin", "genis", "yakin", "arka"][i])
	_govde.add_child(_geri())
