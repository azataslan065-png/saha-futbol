# Tekrar geçişi (Y2): yayındaki gibi eğik şeritler ekranı soldan sağa süpürür; ekran tamamen kapalıyken ortada
# SAHA amblemi (özgün çizim: top deseni + yazı) belirir, arkasındaki görüntü değişir, şeritler sağdan çıkar.
#  await kapat()  → ekran kapanır (bu sırada sahne değiştirilir)  ·  await ac() → ekran açılır
# Ayrıca tekrar sürerken sol üstte "TEKRAR" rozeti (ağır çekimde "AĞIR ÇEKİM") yanıp söner.
class_name TekrarGecis
extends CanvasLayer

const SURE := 0.3                    # kapanış ve açılış süresi
const GECIKME := 0.08                # şeritler arası
const RENKLER := [Color(0.92, 0.27, 0.27), Color(1.0, 0.78, 0.16), Color(1, 1, 1), Color(0.035, 0.055, 0.09)]
var _f := 0.0                         # 0 açık · 1 kapalı · 2 yeniden açık
var _yazi := "TEKRAR"
var _cizim: Control
var _rozet: Control
var rozet_yazi := ""                  # "" gizli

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

func _process(_dt):
	if rozet_yazi != "": _rozet.queue_redraw()

func kapat(yazi := "TEKRAR") -> void:
	_yazi = yazi
	var tw := create_tween(); tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_method(_ayarla, 0.0, 1.0, SURE + GECIKME * 3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.1)
	await tw.finished

func ac() -> void:
	var tw := create_tween(); tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_method(_ayarla, 1.0, 2.0, SURE + GECIKME * 3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	_ayarla(0.0)

func _ayarla(f: float):
	_f = f; _cizim.queue_redraw()

func _ciz():
	if _f <= 0.0 or _f >= 2.0: return
	var w := _cizim.size.x; var h := _cizim.size.y
	var s := h * 0.36                                  # eğim (≈20°)
	var l := w + 2.0 * s
	var n := RENKLER.size()
	var toplam := 1.0 + GECIKME * 3 / SURE
	for i in n:
		# kapanırken alttan üste, açılırken üstteki (koyu) önce çıkar
		var p: float
		if _f <= 1.0: p = clampf(_f * toplam - i * GECIKME / SURE, 0.0, 1.0)
		else: p = 1.0 + clampf((_f - 1.0) * toplam - (n - 1 - i) * GECIKME / SURE, 0.0, 1.0)
		if p <= 0.0 or p >= 2.0: continue
		var a := (p - 1.0) * l; var b := p * l
		var c: Color = RENKLER[i]
		_cizim.draw_colored_polygon(PackedVector2Array([Vector2(a, 0), Vector2(b, 0), Vector2(b - s, h), Vector2(a - s, h)]), c)
	# amblem: koyu şerit merkezi örttüğü sürece
	var koyu_p: float = clampf(_f * toplam - (n - 1) * GECIKME / SURE, 0.0, 1.0) if _f <= 1.0 else 1.0 + clampf((_f - 1.0) * toplam, 0.0, 1.0)
	var orta_x := w * 0.5
	var a2 := (koyu_p - 1.0) * l; var b2 := koyu_p * l
	if orta_x > a2 - s * 0.5 + 120.0 and orta_x < b2 - s * 0.5 - 120.0:
		var olcek := clampf(1.0 - absf(koyu_p - 1.0) * 1.5, 0.6, 1.0)
		_amblem(Vector2(orta_x, h * 0.5), h * 0.13 * olcek)

func _amblem(m: Vector2, r: float):
	var c := _cizim
	# top: beyaz daire, ortada koyu beşgen, beşgen köşelerinden kenara dikişler ve kenarda yarım beşgenler
	c.draw_circle(m, r * 1.08, RENKLER[1])
	c.draw_circle(m, r, Color(1, 1, 1))
	var koyu := Color(0.06, 0.08, 0.12)
	var bes := PackedVector2Array()
	for i in 5: bes.append(m + Vector2.from_angle(-PI / 2 + i * TAU / 5) * r * 0.36)
	c.draw_colored_polygon(bes, koyu)
	for i in 5:
		var aci := -PI / 2 + i * TAU / 5
		var u := m + Vector2.from_angle(aci) * r * 0.36
		var d := m + Vector2.from_angle(aci) * r * 0.72
		c.draw_line(u, d, koyu, maxf(r * 0.05, 1.5), true)
		var kp := PackedVector2Array()                   # kenardaki parça (dairenin içinde kalan beşgen kesiti)
		for j in 5:
			var aj := aci + PI / 5 * (j - 2) * 0.42
			var rj := r * (0.72 if j == 0 or j == 4 else (0.86 if j == 1 or j == 3 else 0.99))
			kp.append(m + Vector2.from_angle(aj) * rj)
		kp.append(m + Vector2.from_angle(aci) * r * 0.99)
		c.draw_colored_polygon(_dis_bukey(kp, m), koyu)
	# yazı
	var f := Tema.yazi("Bold")
	var boy := int(r * 0.62)
	var yazi := "SAHA"
	var gen := f.get_string_size(yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
	c.draw_string(f, m + Vector2(-r * 1.3 - gen, boy * 0.35), yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, Color(1, 1, 1))
	c.draw_string(f, m + Vector2(r * 1.3, boy * 0.35), _yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, RENKLER[1])

# çokgeni merkeze göre açısal sıraya koyar (dışbükey çizim için)
func _dis_bukey(p: PackedVector2Array, m: Vector2) -> PackedVector2Array:
	var l := Array(p)
	l.sort_custom(func(x, y): return (x - m).angle() < (y - m).angle())
	return PackedVector2Array(l)

func _rozet_ciz():
	if rozet_yazi == "": return
	var c := _rozet
	var f := Tema.yazi("Bold")
	var kenar: Vector4 = Tema.guvenli_kenar()
	var p := Vector2(24 + kenar.x, 96 + kenar.y)
	var gen := f.get_string_size(rozet_yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	var kutu := Rect2(p, Vector2(gen + 58, 40))
	c.draw_rect(kutu, Color(0.035, 0.055, 0.09, 0.82))
	c.draw_colored_polygon(PackedVector2Array([kutu.position, kutu.position + Vector2(8, 0), kutu.position + Vector2(8, 40), kutu.position + Vector2(0, 40)]), RENKLER[0])
	var yanip := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)
	c.draw_circle(p + Vector2(26, 20), 7, Color(RENKLER[0], 0.35 + 0.65 * yanip))
	c.draw_string(f, p + Vector2(42, 28), rozet_yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 1, 1))
