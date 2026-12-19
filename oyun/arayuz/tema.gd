# SAHA FUTBOL arayüz teması (yeniden tasarım, 13 Ara). Yayın grafiği havası: koyu gece mavisi zemin, cam kartlar,
# altın vurgu, dar kalın yazı (Barlow Condensed, OFL). Tema pencerenin kökünde kurulur (Ayar._ready → kur()), böylece
# giriş, menü, duraklatma, maç sonu ve açılır kutuların hepsi aynı yazı tipini ve düğme/anahtar/seçim görünümünü alır.
class_name Tema
extends RefCounted

const ZEMIN := Color(0.035, 0.055, 0.09)
const PANEL := Color(0.06, 0.09, 0.14, 0.94)
const KART := Color(0.09, 0.13, 0.2, 0.92)
const KUTU := Color(0.15, 0.2, 0.29)
const CIZGI := Color(1, 1, 1, 0.08)
const VURGU := Color(1.0, 0.78, 0.16)
const VURGU2 := Color(0.12, 0.85, 0.62)        # ikincil (çevrim içi, başarı)
const YAZI := Color(0.95, 0.96, 0.98)
const SOLUK := Color(0.62, 0.68, 0.78)
const YESIL := Color(0.2, 0.78, 0.42)
const KIRMIZI := Color(0.92, 0.27, 0.27)
const MAVI := Color(0.27, 0.55, 1.0)

static var _yazi := {}
# Güvenli alan (çentik, ekran köşeleri, sistem çubukları): ekranın kullanılamayan kenar payları, görünüm (1280×592
# tabanlı) birimiyle: x sol, y üst, z sağ, w alt. Masaüstünde/çentiksiz cihazda hepsi 0. Yatayda telefon ters
# çevrilince çentik öbür yana geçer: çağıranlar bunu ~1 sn'de bir yeniden okur.
static func guvenli_kenar() -> Vector4:
	var ga := DisplayServer.get_display_safe_area()
	var ekran := DisplayServer.screen_get_size()
	var kok := Engine.get_main_loop() as SceneTree
	if ga.size.x <= 0 or ga.size.y <= 0 or ekran.x <= 0 or kok == null: return Vector4.ZERO
	var vp: Vector2 = kok.root.get_visible_rect().size
	var o := vp.x / float(ekran.x)
	var k := Vector4(ga.position.x, ga.position.y, ekran.x - ga.end.x, ekran.y - ga.end.y) * o
	return Vector4(clampf(k.x, 0.0, 90.0), clampf(k.y, 0.0, 60.0), clampf(k.z, 0.0, 90.0), clampf(k.w, 0.0, 60.0))

static func yazi(agirlik := "SemiBold") -> Font:
	if not _yazi.has(agirlik):
		var f = load("res://varliklar/yazi/BarlowCondensed-%s.ttf" % agirlik)
		_yazi[agirlik] = f if f else ThemeDB.fallback_font
	return _yazi[agirlik]

# ───────── kök tema ─────────
static func kur(kok: Window):
	var t := Theme.new()
	t.default_font = yazi("SemiBold"); t.default_font_size = 24
	t.set_color("font_color", "Label", YAZI)
	# düğme (ikincil): koyu cam, ince çizgi
	var d := kutu_stil(KUTU, 12, CIZGI); d.content_margin_left = 20; d.content_margin_right = 20
	var d2 := d.duplicate(); d2.bg_color = KUTU.lightened(0.12)
	var d3 := d.duplicate(); d3.bg_color = KUTU.darkened(0.2)
	for s in [["normal", d], ["hover", d], ["focus", d], ["pressed", d2], ["disabled", d3], ["hover_pressed", d2]]:
		t.set_stylebox(s[0], "Button", s[1]); t.set_stylebox(s[0], "OptionButton", s[1])
	t.set_color("font_color", "Button", YAZI); t.set_color("font_disabled_color", "Button", Color(SOLUK, 0.6))
	t.set_color("font_pressed_color", "Button", YAZI); t.set_color("font_hover_color", "Button", YAZI)
	t.set_color("font_focus_color", "Button", YAZI)
	t.set_font("font", "Button", yazi("Bold"))
	# anahtar (CheckButton): kendi çizdiğimiz hap biçimli simgeler
	var bos := StyleBoxEmpty.new()
	for s in ["normal", "hover", "pressed", "focus", "hover_pressed"]: t.set_stylebox(s, "CheckButton", bos)
	t.set_icon("checked", "CheckButton", _anahtar_simge(true)); t.set_icon("unchecked", "CheckButton", _anahtar_simge(false))
	t.set_icon("checked_disabled", "CheckButton", _anahtar_simge(true)); t.set_icon("unchecked_disabled", "CheckButton", _anahtar_simge(false))
	t.set_font("font", "CheckButton", yazi("SemiBold"))
	t.set_color("font_color", "CheckButton", YAZI); t.set_color("font_pressed_color", "CheckButton", YAZI)
	t.set_color("font_hover_color", "CheckButton", YAZI); t.set_color("font_hover_pressed_color", "CheckButton", YAZI)
	t.set_color("font_focus_color", "CheckButton", YAZI)
	# açılır liste
	var pm := kutu_stil(Color(0.08, 0.11, 0.17, 0.98), 12, Color(VURGU, 0.5)); pm.content_margin_top = 8; pm.content_margin_bottom = 8
	t.set_stylebox("panel", "PopupMenu", pm)
	var ph := kutu_stil(Color(VURGU, 0.22), 8); t.set_stylebox("hover", "PopupMenu", ph)
	t.set_font_size("font_size", "PopupMenu", 28); t.set_constant("v_separation", "PopupMenu", 18)
	t.set_color("font_color", "PopupMenu", YAZI); t.set_color("font_hover_color", "PopupMenu", VURGU)
	# kaydırıcı
	var ray := kutu_stil(Color(1, 1, 1, 0.12), 6); ray.content_margin_top = 4; ray.content_margin_bottom = 4
	var dolu := kutu_stil(VURGU, 6); dolu.content_margin_top = 4; dolu.content_margin_bottom = 4
	t.set_stylebox("slider", "HSlider", ray); t.set_stylebox("grabber_area", "HSlider", dolu); t.set_stylebox("grabber_area_highlight", "HSlider", dolu)
	var tut := _daire_simge(30, Color.WHITE, VURGU)
	t.set_icon("grabber", "HSlider", tut); t.set_icon("grabber_highlight", "HSlider", tut)
	# yazı kutuları
	var le := kutu_stil(Color(0.02, 0.035, 0.06, 0.9), 12, Color(1, 1, 1, 0.14)); le.content_margin_left = 18
	var lf := le.duplicate(); lf.border_color = VURGU
	for k in ["LineEdit", "TextEdit"]:
		t.set_stylebox("normal", k, le); t.set_stylebox("focus", k, lf); t.set_font_size("font_size", k, 26)
		t.set_color("font_color", k, YAZI); t.set_color("font_placeholder_color", k, Color(SOLUK, 0.7))
		t.set_color("caret_color", k, VURGU)
	# kaydırma çubuğu: ince
	var sc := kutu_stil(Color(1, 1, 1, 0.18), 4); sc.content_margin_left = 3; sc.content_margin_right = 3
	t.set_stylebox("grabber", "VScrollBar", sc); t.set_stylebox("grabber_highlight", "VScrollBar", sc); t.set_stylebox("grabber_pressed", "VScrollBar", sc)
	var sb := StyleBoxFlat.new(); sb.bg_color = Color(0, 0, 0, 0); sb.content_margin_left = 3; sb.content_margin_right = 3
	t.set_stylebox("scroll", "VScrollBar", sb)
	# liste (oyuncu değişikliği, kadro)
	var il := kutu_stil(Color(0.02, 0.035, 0.06, 0.85), 12, Color(1, 1, 1, 0.08))
	t.set_stylebox("panel", "ItemList", il); t.set_stylebox("focus", "ItemList", StyleBoxEmpty.new())
	var isec := kutu_stil(Color(VURGU, 0.25), 8, Color(VURGU, 0.8))
	t.set_stylebox("selected", "ItemList", isec); t.set_stylebox("selected_focus", "ItemList", isec)
	t.set_stylebox("hovered", "ItemList", kutu_stil(Color(1, 1, 1, 0.06), 8))
	t.set_color("font_color", "ItemList", YAZI); t.set_color("font_selected_color", "ItemList", VURGU)
	t.set_constant("v_separation", "ItemList", 10); t.set_font_size("font_size", "ItemList", 24)
	t.set_stylebox("panel", "PanelContainer", kutu_stil(PANEL, 18, Color(1, 1, 1, 0.06)))
	t.set_stylebox("panel", "TooltipPanel", kutu_stil(PANEL, 8))
	kok.theme = t
	# CanvasLayer altındaki denetimler pencere temasını devralmadığından tema motorun varsayılan temasına da birleştirilir
	ThemeDB.get_default_theme().merge_with(t)
	ThemeDB.fallback_font = yazi("SemiBold"); ThemeDB.fallback_font_size = 24
	ThemeDB.get_default_theme().default_font = yazi("SemiBold")

static func _anahtar_simge(acik: bool) -> ImageTexture:
	# 76×40 hap; 2× çizilip küçültülür (kenar yumuşatma)
	var w := 152; var h := 80
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8); img.fill(Color(0, 0, 0, 0))
	var zemin := VURGU if acik else Color(1, 1, 1, 0.16)
	var r := h * 0.5
	for y in h:
		for x in w:
			var cx := clampf(x, r, w - r)
			var dd := Vector2(x - cx, y - r).length()
			if dd <= r: img.set_pixel(x, y, zemin)
	var tx := (w - r) if acik else r
	for y in h:
		for x in w:
			var dd := Vector2(x - tx, y - r).length()
			if dd <= r - 8: img.set_pixel(x, y, Color(0.08, 0.1, 0.14) if acik else Color(0.85, 0.88, 0.92))
	img.resize(76, 40, Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(img)

static func _daire_simge(cap: int, ic: Color, kenar: Color) -> ImageTexture:
	var n := cap * 2
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8); img.fill(Color(0, 0, 0, 0))
	var r := n * 0.5
	for y in n:
		for x in n:
			var dd := Vector2(x + 0.5 - r, y + 0.5 - r).length()
			if dd <= r: img.set_pixel(x, y, kenar if dd > r - 6 else ic)
	img.resize(cap, cap, Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(img)

# ───────── yapı taşları ─────────
static func kutu_stil(renk: Color, yaricap := 14, kenar := Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = renk
	s.corner_radius_top_left = yaricap; s.corner_radius_top_right = yaricap
	s.corner_radius_bottom_left = yaricap; s.corner_radius_bottom_right = yaricap
	if kenar.a > 0.0:
		s.border_color = kenar; s.border_width_top = 2; s.border_width_bottom = 2; s.border_width_left = 2; s.border_width_right = 2
	s.content_margin_left = 16; s.content_margin_right = 16; s.content_margin_top = 10; s.content_margin_bottom = 10
	s.anti_aliasing = true
	return s

static func dugme(yazi_: String, f: Callable, ana_dugme := false, boy := 26) -> Button:
	var b := Button.new(); b.text = yazi_
	b.custom_minimum_size = Vector2(0, 60)
	b.add_theme_font_size_override("font_size", boy)
	if ana_dugme: birincil(b)
	b.pressed.connect(f)
	b.pressed.connect(func(): Ses.tus())
	return b

# altın birincil düğme (koyu yazı, hafif gölge)
static func birincil(b: Button, renk := VURGU):
	var st := kutu_stil(renk, 12)
	st.shadow_color = Color(renk, 0.35); st.shadow_size = 10; st.shadow_offset = Vector2(0, 3)
	var st2 := st.duplicate(); st2.bg_color = renk.lightened(0.15)
	for d in ["normal", "hover", "focus"]: b.add_theme_stylebox_override(d, st)
	b.add_theme_stylebox_override("pressed", st2); b.add_theme_stylebox_override("hover_pressed", st2)
	var koyu := Color(0.05, 0.06, 0.08)
	for k in ["font_color", "font_pressed_color", "font_hover_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, koyu)

static func etiket(yazi_: String, boy := 24, renk := YAZI, sar := false, agirlik := "") -> Label:
	var l := Label.new(); l.text = yazi_
	l.add_theme_font_size_override("font_size", boy); l.add_theme_color_override("font_color", renk)
	if agirlik != "": l.add_theme_font_override("font", yazi(agirlik))
	if sar:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.custom_minimum_size.x = 200
	return l

# büyük harfli, harf aralıklı küçük başlık (kart üst yazısı)
static func ust_yazi(yazi_: String, renk := SOLUK) -> Label:
	var l := etiket(yazi_.to_upper(), 18, renk, false, "Bold")
	return l

static func panel() -> PanelContainer:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", kutu_stil(PANEL, 18, Color(VURGU, 0.45)))
	return p

# cam kart: yarı saydam koyu zemin, ince kenar, iç boşluk
static func kart(renk := KART, kenar := CIZGI) -> PanelContainer:
	var p := PanelContainer.new()
	var s := kutu_stil(renk, 16, kenar); s.content_margin_left = 22; s.content_margin_right = 22
	s.content_margin_top = 16; s.content_margin_bottom = 16
	p.add_theme_stylebox_override("panel", s)
	return p

# yuvarlak rozet (ör. güç değeri, mevki)
static func rozet(yazi_: String, renk: Color, boy := 20, koyu_yazi := true) -> PanelContainer:
	var p := PanelContainer.new()
	var s := kutu_stil(renk, 8); s.content_margin_left = 10; s.content_margin_right = 10; s.content_margin_top = 2; s.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", s)
	var l := etiket(yazi_, boy, Color(0.05, 0.06, 0.08) if koyu_yazi else YAZI, false, "Bold")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p

static func guc_rengi(g: int) -> Color:
	if g >= 85: return Color(0.2, 0.85, 0.95)
	if g >= 75: return Color(0.35, 0.85, 0.4)
	if g >= 65: return VURGU
	if g >= 55: return Color(1.0, 0.55, 0.2)
	return Color(0.9, 0.35, 0.3)

static func mevki_rengi(m: String) -> Color:
	if m == "K": return Color(0.98, 0.75, 0.15)
	if m in ["STP", "SĞB", "SLB"]: return Color(0.3, 0.6, 1.0)
	if m in ["MO"]: return Color(0.3, 0.8, 0.45)
	return Color(0.95, 0.35, 0.35)

static func anahtar(yazi_: String, deger: bool, f: Callable) -> CheckButton:
	var c := CheckButton.new(); c.text = yazi_; c.button_pressed = deger
	c.add_theme_font_size_override("font_size", 24); c.toggled.connect(f)
	c.custom_minimum_size = Vector2(0, 56)
	return c

static func _satir_etiket(ad: String) -> Label:
	var l := etiket(ad, 24); l.custom_minimum_size = Vector2(300, 0); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

static func secenek(ad: String, liste: Array, secili: int, f: Callable) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_child(_satir_etiket(ad))
	var o := OptionButton.new(); o.add_theme_font_size_override("font_size", 24)
	o.custom_minimum_size = Vector2(320, 56); o.fit_to_longest_item = false; o.clip_text = true    # uzun seçenek sayfayı genişletmesin
	for x in liste: o.add_item(str(x))
	o.select(maxi(secili, 0)); o.item_selected.connect(f); h.add_child(o)
	return h

static func kaydirici(ad: String, deger: float, en_az: float, en_cok: float, f: Callable) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_child(_satir_etiket(ad))
	var k := HSlider.new(); k.min_value = en_az; k.max_value = en_cok; k.step = (en_cok - en_az) / 20.0; k.value = deger
	k.custom_minimum_size = Vector2(320, 48); k.value_changed.connect(f)
	h.add_child(k)
	return h

# ince ayırıcı çizgi
static func ayirici() -> ColorRect:
	var r := ColorRect.new(); r.color = CIZGI; r.custom_minimum_size = Vector2(0, 2)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

# İki seçenekli onay kutusu (oyun durmuşken de çalışır). Sahneye tam ekran karartma + kart olarak eklenir.
static func onay(ebeveyn: Node, baslik: String, metin: String, evet: String, hayir: String, f_evet: Callable, f_hayir: Callable = Callable()) -> Control:
	var cl := CanvasLayer.new(); cl.layer = 90; cl.process_mode = Node.PROCESS_MODE_ALWAYS; ebeveyn.add_child(cl)
	var ort := ColorRect.new(); ort.color = Color(0, 0, 0, 0.6); cl.add_child(ort); ort.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var m := CenterContainer.new(); ort.add_child(m); m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var k := panel(); k.custom_minimum_size = Vector2(620, 0); m.add_child(k)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 16); k.add_child(v)
	v.add_child(etiket(baslik, 32, VURGU, false, "Bold"))
	v.add_child(etiket(metin, 22, YAZI, true))
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); v.add_child(h)
	var kapat := func(): cl.queue_free()
	var b2 := dugme(hayir, func(): kapat.call(); if f_hayir.is_valid(): f_hayir.call(), false, 24); b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(b2)
	var b1 := dugme(evet, func(): kapat.call(); f_evet.call(), true, 24); b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(b1)
	return ort
