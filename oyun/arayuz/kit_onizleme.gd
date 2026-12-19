# Forma referansı (Z19): takım kurarken formanın önden çizimi — forma (gövde ve kollar), yaka ve kol bandı ikinci
# renkte, şort, tozluklar. Renkler değişince yeniden çizilir.
class_name KitOnizleme
extends Control

var forma := Color(0.8, 0.1, 0.1):
	set(v): forma = v; queue_redraw()
var sort := Color.WHITE:
	set(v): sort = v; queue_redraw()
var ikinci := Color(-1, 0, 0)          # boşsa şort rengi
var tozluk := Color(-1, 0, 0)          # boşsa forma rengi

func _ready(): mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw():
	var w := size.x; var h := size.y
	var s := minf(w, h) / 100.0
	var o := Vector2((w - 100.0 * s) * 0.5, (h - 100.0 * s) * 0.5)
	var P := func(x: float, y: float) -> Vector2: return o + Vector2(x, y) * s
	var ik: Color = sort if ikinci.r < 0.0 else ikinci
	var tz: Color = forma if tozluk.r < 0.0 else tozluk
	var kenar := Color(0, 0, 0, 0.35)
	# forma: gövde + kollar
	var govde := PackedVector2Array([P.call(30, 8), P.call(42, 5), P.call(58, 5), P.call(70, 8), P.call(88, 22), P.call(80, 34),
		P.call(72, 29), P.call(72, 58), P.call(28, 58), P.call(28, 29), P.call(20, 34), P.call(12, 22)])
	draw_colored_polygon(govde, forma)
	var g2 := govde.duplicate(); g2.append(govde[0]); draw_polyline(g2, kenar, 1.5 * s, true)
	# kol bantları ve yaka
	draw_line(P.call(81, 33), P.call(88.5, 22.5), ik, 3.0 * s, true)
	draw_line(P.call(19, 33), P.call(11.5, 22.5), ik, 3.0 * s, true)
	draw_polyline(PackedVector2Array([P.call(42, 5), P.call(50, 12), P.call(58, 5)]), ik, 3.0 * s, true)
	# şort
	var sr := PackedVector2Array([P.call(29, 59), P.call(71, 59), P.call(74, 80), P.call(53, 80), P.call(50, 70), P.call(47, 80), P.call(26, 80)])
	draw_colored_polygon(sr, sort)
	var s2 := sr.duplicate(); s2.append(sr[0]); draw_polyline(s2, kenar, 1.5 * s, true)
	# tozluklar
	for x in [33.0, 59.0]:
		var tzp := PackedVector2Array([P.call(x, 82), P.call(x + 8, 82), P.call(x + 8, 96), P.call(x, 96)])
		draw_colored_polygon(tzp, tz)
		draw_line(P.call(x, 84), P.call(x + 8, 84), ik, 1.8 * s)
