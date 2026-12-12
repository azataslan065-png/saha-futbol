# Ortak arayüz yardımcıları: SAHA FUTBOL'un kendi sabit teması (koyu lacivert + altın sarısı vurgu), okunaklı büyük
# dokunmatik düğmeler. Bütün menüler bunu kullanır.
class_name Tema
extends RefCounted

const ZEMIN := Color(0.05, 0.08, 0.12)
const PANEL := Color(0.08, 0.12, 0.18, 0.96)
const KUTU := Color(0.14, 0.19, 0.27)
const VURGU := Color(0.96, 0.73, 0.12)
const YAZI := Color(0.95, 0.96, 0.98)
const SOLUK := Color(0.65, 0.7, 0.78)
const YESIL := Color(0.2, 0.75, 0.4)
const KIRMIZI := Color(0.9, 0.25, 0.25)

static func kutu_stil(renk: Color, yaricap := 14, kenar := Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = renk
	s.corner_radius_top_left = yaricap; s.corner_radius_top_right = yaricap
	s.corner_radius_bottom_left = yaricap; s.corner_radius_bottom_right = yaricap
	if kenar.a > 0.0:
		s.border_color = kenar; s.border_width_top = 2; s.border_width_bottom = 2; s.border_width_left = 2; s.border_width_right = 2
	s.content_margin_left = 16; s.content_margin_right = 16; s.content_margin_top = 10; s.content_margin_bottom = 10
	return s

static func dugme(yazi: String, f: Callable, ana_dugme := false, boy := 26) -> Button:
	var b := Button.new(); b.text = yazi
	b.custom_minimum_size = Vector2(0, 58)
	b.add_theme_font_size_override("font_size", boy)
	var st := kutu_stil(VURGU if ana_dugme else KUTU, 12)
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", st)
	b.add_theme_stylebox_override("focus", st)
	var st2 := st.duplicate(); st2.bg_color = st.bg_color.lightened(0.18)
	b.add_theme_stylebox_override("pressed", st2)
	b.add_theme_color_override("font_color", Color(0.06, 0.06, 0.07) if ana_dugme else YAZI)
	b.add_theme_color_override("font_pressed_color", Color(0.06, 0.06, 0.07) if ana_dugme else YAZI)
	b.pressed.connect(f)
	b.pressed.connect(func(): Ses.tus())
	return b

static func etiket(yazi: String, boy := 24, renk := YAZI, sar := false) -> Label:
	var l := Label.new(); l.text = yazi
	l.add_theme_font_size_override("font_size", boy); l.add_theme_color_override("font_color", renk)
	if sar:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.custom_minimum_size.x = 200
	return l

static func panel() -> PanelContainer:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", kutu_stil(PANEL, 18, Color(VURGU, 0.6)))
	return p

static func anahtar(yazi: String, deger: bool, f: Callable) -> CheckButton:
	var c := CheckButton.new(); c.text = yazi; c.button_pressed = deger
	c.add_theme_font_size_override("font_size", 24); c.toggled.connect(f)
	c.custom_minimum_size = Vector2(0, 52)
	return c

static func secenek(ad: String, liste: Array, secili: int, f: Callable) -> HBoxContainer:
	var h := HBoxContainer.new()
	var l := etiket(ad, 24); l.custom_minimum_size = Vector2(300, 0); h.add_child(l)
	var o := OptionButton.new(); o.add_theme_font_size_override("font_size", 24); o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	o.custom_minimum_size = Vector2(0, 52)
	for x in liste: o.add_item(str(x))
	o.select(maxi(secili, 0)); o.item_selected.connect(f); h.add_child(o)
	return h

static func kaydirici(ad: String, deger: float, en_az: float, en_cok: float, f: Callable) -> HBoxContainer:
	var h := HBoxContainer.new()
	var l := etiket(ad, 24); l.custom_minimum_size = Vector2(300, 0); h.add_child(l)
	var k := HSlider.new(); k.min_value = en_az; k.max_value = en_cok; k.step = (en_cok - en_az) / 20.0; k.value = deger
	k.size_flags_horizontal = Control.SIZE_EXPAND_FILL; k.custom_minimum_size = Vector2(0, 44); k.value_changed.connect(f)
	h.add_child(k)
	return h
