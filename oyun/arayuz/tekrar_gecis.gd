# Tekrar geçişi (Y2, yeniden): yayın tarzı amblem geçişi — oyun teması (koyu lacivert + SAHA sarısı) ve "A" amblemi.
#  Kapanış (~0,9 sn): yanlardan yuvarlak uçlu lacivert çubuklar ve çapraz kıymıklar kayar; ortada sarı "A" amblemi
#   dönerek büyür, kolları ve ortadaki çubuğu ekranı keser; lacivert bantlar kalınlaşır, ekran sarıyla tamamen dolar.
#  Açılış (~0,4 sn): sarı perde sağa doğru çekilir, yeni görüntü soldan açılır.
# Yalnız tekrarın başında ve sonunda oynar; tekrar içindeki açı değişimlerinde kullanılmaz ve hiçbir yazı göstermez.
#  await kapat() → ekran tamamen kapalı (bu sırada sahne değiştirilir) · await ac() → ekran açılır
class_name TekrarGecis
extends CanvasLayer

const KAPANIS := 0.9
const ACILIS := 0.4
const LACI := Color(0.035, 0.055, 0.12)
const SARI := Color(1.0, 0.78, 0.16)
var _f := 0.0                         # 0 açık · 1 tam kapalı · 1..2 açılış
var _cizim: Control
var _rozet: Control
# tekrar sürerken sol üstte küçük "TEKRAR" etiketi ("" gizli). Değişince hemen yeniden çizilir (önceden boşaltılınca
# yeniden çizilmediği için son çizilen etiket maç sonuna kadar ekranda kalıyordu)
var rozet_yazi := "":
	set(v):
		rozet_yazi = v
		if _rozet: _rozet.queue_redraw()

func _ready():
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cizim = Control.new(); _cizim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cizim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cizim.draw.connect(_ciz)
	add_child(_cizim)
	_rozet = Control.new(); _rozet.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rozet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rozet.draw.connect(_rozet_ciz)
	add_child(_rozet)

# sağ üstte geçiş tuşu (tekrarı geç)
var _gec: Button
func gec_goster(goster: bool, f := Callable()):
	if _gec == null:
		_gec = Tema.dugme("GEÇ  ›", func(): pass, false, 22)
		_gec.custom_minimum_size = Vector2(140, 56)
		add_child(_gec)
		_gec.pressed.connect(func(): Ses.tus(); if _gec.has_meta("f"): (_gec.get_meta("f") as Callable).call())
	if f.is_valid(): _gec.set_meta("f", f)
	var k: Vector4 = Tema.guvenli_kenar()
	_gec.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
	_gec.position = Vector2(_cizim.size.x - 140 - 24 - k.z, 24 + k.y)
	_gec.visible = goster

func _process(_dt):
	if rozet_yazi != "": _rozet.queue_redraw()

func kapat() -> void:
	var tw := create_tween(); tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_method(_ayarla, 0.0, 1.0, KAPANIS)
	tw.tween_interval(0.08)
	await tw.finished

func ac() -> void:
	var tw := create_tween(); tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_method(_ayarla, 1.0, 2.0, ACILIS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	_ayarla(0.0)

func _ayarla(f: float):
	_f = f; _cizim.queue_redraw()

static func _ara(f: float, a: float, b: float) -> float:          # f'nin [a,b] içindeki yumuşak ilerlemesi
	var x := clampf((f - a) / (b - a), 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)

func _ciz():
	if _f <= 0.0 or _f >= 2.0: return
	var w := _cizim.size.x; var h := _cizim.size.y
	var c := _cizim
	if _f > 1.0:                                       # açılış: sarı perde sağa çekilir
		var x := lerpf(0.0, w + 20.0, _f - 1.0)
		c.draw_rect(Rect2(x, 0, w - x + 20.0, h), SARI)
		c.draw_rect(Rect2(x - 6.0, 0, 6.0, h), LACI)   # perdenin ince lacivert kenarı
		return
	var f := _f
	# 1) yanlardan kayan yuvarlak uçlu lacivert çubuklar (farklı yükseklik, kalınlık ve gecikme)
	var cubuklar := [[0.58, 0.075, 0.00, -1], [0.22, 0.05, 0.06, 1], [0.78, 0.045, 0.10, 1], [0.36, 0.03, 0.14, -1], [0.66, 0.025, 0.18, 1], [0.12, 0.02, 0.2, -1]]
	for cb in cubuklar:
		var p := _ara(f, cb[2], cb[2] + 0.4)
		if p <= 0.0: continue
		var kal: float = h * cb[1] * (1.0 + _ara(f, 0.55, 0.85) * 3.0)
		var y: float = h * cb[0]
		var uz := w * 0.75 * p
		var x0: float = -w * 0.1 if cb[3] < 0 else w * 1.1 - uz
		_kapsul(Rect2(x0, y - kal * 0.5, uz + w * 0.1, kal), LACI)
	# 2) sağ üstten ve alttan çapraz lacivert kıymıklar (V biçimi)
	var k := _ara(f, 0.12, 0.5)
	if k > 0.0:
		var m := Vector2(w * 0.62, h * 0.5)
		for yon in [-1.0, 1.0]:
			var bas := m + Vector2(w * 0.5, yon * h * 0.9) * (1.0 - k)
			var q := PackedVector2Array([bas + Vector2(-h * 0.1, 0), bas + Vector2(h * 0.12, 0), bas + Vector2(w * 0.32, yon * h * 0.7), bas + Vector2(w * 0.32 - h * 0.22, yon * h * 0.7)])
			c.draw_colored_polygon(q, LACI)
	# 3) "A" amblemi: dönerek büyür
	var b := _ara(f, 0.1, 0.78)
	if b > 0.0:
		var r := lerpf(h * 0.04, h * 1.25, b * b)
		var aci := lerpf(-0.9, 0.0, _ara(f, 0.1, 0.55))
		_a_amblem(Vector2(w * 0.5, h * 0.5), r, aci)
	# 4) lacivert ve sarı bantlarla tam kapanış
	var l := _ara(f, 0.62, 0.85)
	if l > 0.0:
		var yy := h * 0.5 * l
		c.draw_rect(Rect2(0, 0, w, yy), LACI); c.draw_rect(Rect2(0, h - yy, w, yy), LACI)
	var s := _ara(f, 0.74, 1.0)
	if s > 0.0:
		var yy2 := h * 0.5 * s
		c.draw_rect(Rect2(0, h * 0.5 - yy2, w, yy2 * 2.0), SARI)

# yuvarlak uçlu dikdörtgen
func _kapsul(r: Rect2, renk: Color):
	_kapsul_c(_cizim, r, renk)

static func _kapsul_c(c: CanvasItem, r: Rect2, renk: Color):
	var yr := r.size.y * 0.5
	c.draw_rect(Rect2(r.position.x + yr, r.position.y, maxf(r.size.x - 2.0 * yr, 0.0), r.size.y), renk)
	c.draw_circle(Vector2(r.position.x + yr, r.position.y + yr), yr, renk)
	c.draw_circle(Vector2(r.end.x - yr, r.position.y + yr), yr, renk)

# SAHA "A" amblemi: kalın iki kol (üstte birleşir), ortada taşan yatay çubuk, bacakların arasında top
func _a_amblem(m: Vector2, r: float, aci: float):
	var c := _cizim
	var don := func(v: Vector2) -> Vector2: return m + v.rotated(aci) * r
	var cizp := func(noktalar: Array, renk: Color):
		var p := PackedVector2Array()
		for n in noktalar: p.append(don.call(Vector2(n[0], n[1])))
		c.draw_colored_polygon(p, renk)
	# bacakların arasında top (çerçeve halkası yok: halkalı A başka bir simgeye benzemesin)
	var tm: Vector2 = don.call(Vector2(0.0, 0.55))
	c.draw_circle(tm, r * 0.22, SARI)
	var b5 := PackedVector2Array()
	for i in 5: b5.append(tm + Vector2.from_angle(aci - PI / 2 + i * TAU / 5) * r * 0.09)
	c.draw_colored_polygon(b5, LACI)
	cizp.call([[-0.08, -0.95], [0.08, -0.95], [-0.42, 0.78], [-0.72, 0.78]], SARI)
	cizp.call([[-0.08, -0.95], [0.08, -0.95], [0.72, 0.78], [0.42, 0.78]], SARI)
	cizp.call([[-0.14, -0.95], [0.14, -0.95], [0.1, -0.8], [-0.1, -0.8]], SARI)
	var u1: Vector2 = don.call(Vector2(-1.25, 0.18)); var u2: Vector2 = don.call(Vector2(1.25, 0.18))
	var kal := r * 0.3
	c.draw_line(u1, u2, SARI, kal, true)
	c.draw_circle(u1, kal * 0.5, SARI); c.draw_circle(u2, kal * 0.5, SARI)
	c.draw_line(don.call(Vector2(-1.1, 0.04)), don.call(Vector2(1.1, 0.04)), LACI, maxf(r * 0.04, 1.0), true)

func _rozet_ciz():
	if rozet_yazi == "": return
	var c := _rozet
	var f := Tema.yazi("Bold")
	var kenar: Vector4 = Tema.guvenli_kenar()
	var p := Vector2(24 + kenar.x, 24 + kenar.y)
	var gen := f.get_string_size(rozet_yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	_kapsul_c(c, Rect2(p, Vector2(gen + 64, 40)), Color(LACI, 0.9))
	var m := p + Vector2(24, 20)                       # küçük "A" işareti
	c.draw_colored_polygon(PackedVector2Array([m + Vector2(-1, -11), m + Vector2(1, -11), m + Vector2(-5, 9), m + Vector2(-9, 9)]), SARI)
	c.draw_colored_polygon(PackedVector2Array([m + Vector2(-1, -11), m + Vector2(1, -11), m + Vector2(9, 9), m + Vector2(5, 9)]), SARI)
	c.draw_line(m + Vector2(-10, 3), m + Vector2(10, 3), SARI, 3.0, true)
	c.draw_string(f, p + Vector2(46, 28), rozet_yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 1, 1))
