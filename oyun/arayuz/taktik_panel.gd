# Maç içi anlık taktik paneli (2026-12-19): oyun durmadan üstte açılır; pres, defans hattı, genişlik, tempo, ağırlık.
# Değişiklik hemen uygulanır (Mac.baski / cizgi / genislik / tempo / agirlik). 8 sn dokunulmazsa kendiliğinden kapanır.
# Panelin alanındaki dokunuşlar oyuna (çubuk / düğmeler) gitmez.
class_name TaktikPanel
extends CanvasLayer

var ana: Node3D
var kok: PanelContainer
var _bos_t := 0.0

func kur(a: Node3D):
	ana = a; layer = 6
	kok = PanelContainer.new(); add_child(kok)
	kok.add_theme_stylebox_override("panel", Tema.kutu_stil(Color(0.03, 0.05, 0.1, 0.88), 14, Color(1, 1, 1, 0.12)))
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 2); kok.add_child(v)
	var ust := HBoxContainer.new(); v.add_child(ust)
	var b := Tema.etiket("ANLIK TAKTİK", 20, Tema.VURGU, false, "Bold"); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ust.add_child(b)
	var kp := Tema.dugme("✕", func(): ac(false), false, 18); kp.custom_minimum_size = Vector2(44, 36); ust.add_child(kp)
	var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 18); v.add_child(g)
	var m = ana.mac
	_kaydirici(g, "Pres", ["Düşük", "Orta", "Yüksek"], 0.6, 1.4, m.baski[1], func(x): m.baski[1] = x)
	_kaydirici(g, "Defans hattı", ["Geride", "Orta", "Önde"], -8.0, 8.0, m.cizgi[1], func(x): m.cizgi[1] = x)
	_kaydirici(g, "Genişlik", ["Dar", "Normal", "Geniş"], 0.8, 1.25, m.genislik[1], func(x): m.genislik[1] = x)
	_kaydirici(g, "Tempo", ["Sakin", "Normal", "Hızlı"], 0.75, 1.3, m.tempo[1], func(x): m.tempo[1] = x)
	_kaydirici(g, "Ağırlık", ["Savunma", "Dengeli", "Hücum"], -1.0, 1.0, m.agirlik[1], func(x): m.agirlik[1] = x)
	kok.visible = false

func _kaydirici(g: GridContainer, ad: String, uclar: Array, en_az: float, en_cok: float, deger: float, f: Callable):
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 0); g.add_child(v)
	var h := HBoxContainer.new(); v.add_child(h)
	var l := Tema.etiket(ad, 17, Tema.YAZI, false, "Bold"); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l)
	var dl := Tema.etiket("", 17, Tema.VURGU, false, "Bold"); h.add_child(dl)
	var k := HSlider.new(); k.min_value = en_az; k.max_value = en_cok; k.step = (en_cok - en_az) / 20.0; k.value = deger
	k.custom_minimum_size = Vector2(250, 34); v.add_child(k)
	var yaz := func(x: float):
		var o := (x - en_az) / (en_cok - en_az)
		dl.text = uclar[0] if o < 0.34 else (uclar[2] if o > 0.66 else uclar[1])
	yaz.call(deger)
	k.value_changed.connect(func(x): yaz.call(x); f.call(x); _bos_t = 0.0)

func ac(acik: bool):
	kok.visible = acik; _bos_t = 0.0
	if acik:
		kok.reset_size()
		var boy := get_viewport().get_visible_rect().size
		kok.position = Vector2((boy.x - kok.size.x) * 0.5, 96 + Tema.guvenli_kenar().y)
	if ana.dokunmatik: ana.dokunmatik.engel_alanlari = [Rect2(kok.position, kok.size)] if acik else []

func _process(dt: float):
	if not kok.visible: return
	_bos_t += dt
	if _bos_t > 8.0 or not ana.dokunmatik or not ana.dokunmatik.visible: ac(false)
	elif ana.dokunmatik: ana.dokunmatik.engel_alanlari = [Rect2(kok.position, kok.size)]
