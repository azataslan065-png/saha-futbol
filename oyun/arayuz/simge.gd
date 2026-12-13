# Vektör simgeler (emoji/sistem yazı tipine bağımlı değil): menü gezinmesi, kutucuklar, maç içi düğmeler.
# tur: ev, kupa, arkadas, forma, koni, ayar, top, zil, para, oyna, transfer, sponsor, siralama, mesaj, duduk, saat, hava
class_name Simge
extends Control

var tur := "top"
var renk := Color.WHITE
var kalinlik := 3.0

static func yeni(t: String, boy: float, r := Color.WHITE) -> Simge:
	var s := Simge.new(); s.tur = t; s.renk = r
	s.custom_minimum_size = Vector2(boy, boy); s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return s

func _draw(): Simge.ciz(self, tur, Rect2(Vector2.ZERO, size), renk, kalinlik * size.x / 40.0)

# Başka bir Control'ün _draw'ı içinden de çağrılabilir (dokunmatik düğmeler)
static func ciz(c: CanvasItem, t: String, r: Rect2, k: Color, w: float):
	var m := r.get_center(); var s := minf(r.size.x, r.size.y) * 0.5
	var P := func(x: float, y: float) -> Vector2: return m + Vector2(x, y) * s
	match t:
		"ev":
			c.draw_polyline(PackedVector2Array([P.call(-0.75, -0.05), P.call(0, -0.75), P.call(0.75, -0.05)]), k, w, true)
			c.draw_polyline(PackedVector2Array([P.call(-0.55, -0.2), P.call(-0.55, 0.7), P.call(0.55, 0.7), P.call(0.55, -0.2)]), k, w, true)
			c.draw_rect(Rect2(P.call(-0.16, 0.25), Vector2(0.32, 0.45) * s), k)
		"kupa":
			c.draw_arc(P.call(0, -0.25), s * 0.5, 0, PI, 24, k, w, true)
			c.draw_line(P.call(-0.5, -0.25), P.call(0.5, -0.25), k, w, true)
			c.draw_arc(P.call(-0.55, -0.1), s * 0.2, PI * 0.5, PI * 1.5, 12, k, w * 0.8, true)
			c.draw_arc(P.call(0.55, -0.1), s * 0.2, -PI * 0.5, PI * 0.5, 12, k, w * 0.8, true)
			c.draw_line(P.call(0, 0.25), P.call(0, 0.55), k, w, true)
			c.draw_rect(Rect2(P.call(-0.35, 0.55), Vector2(0.7, 0.18) * s), k)
		"arkadas":
			c.draw_arc(P.call(-0.3, -0.35), s * 0.24, 0, TAU, 20, k, w, true)
			c.draw_arc(P.call(-0.3, 0.55), s * 0.48, PI, TAU, 20, k, w, true)
			c.draw_arc(P.call(0.38, -0.25), s * 0.2, 0, TAU, 20, Color(k, 0.75), w, true)
			c.draw_arc(P.call(0.38, 0.55), s * 0.38, PI * 1.15, TAU, 20, Color(k, 0.75), w, true)
		"forma":
			c.draw_polyline(PackedVector2Array([P.call(-0.3, -0.7), P.call(-0.75, -0.45), P.call(-0.55, -0.05), P.call(-0.42, -0.15),
				P.call(-0.42, 0.72), P.call(0.42, 0.72), P.call(0.42, -0.15), P.call(0.55, -0.05), P.call(0.75, -0.45), P.call(0.3, -0.7)]), k, w, true)
			c.draw_arc(P.call(0, -0.72), s * 0.3, 0, PI, 12, k, w, true)
		"koni":
			c.draw_colored_polygon(PackedVector2Array([P.call(0, -0.75), P.call(0.42, 0.55), P.call(-0.42, 0.55)]), Color(k, 0.25))
			c.draw_polyline(PackedVector2Array([P.call(0, -0.75), P.call(0.42, 0.55), P.call(-0.42, 0.55), P.call(0, -0.75)]), k, w, true)
			c.draw_line(P.call(-0.7, 0.62), P.call(0.7, 0.62), k, w, true)
			c.draw_line(P.call(-0.2, -0.1), P.call(0.2, -0.1), k, w, true)
		"ayar":
			for i in 8:
				var a := TAU * i / 8.0
				c.draw_line(m + Vector2.from_angle(a) * s * 0.5, m + Vector2.from_angle(a) * s * 0.78, k, w * 1.5, true)
			c.draw_arc(m, s * 0.52, 0, TAU, 28, k, w, true)
			c.draw_arc(m, s * 0.2, 0, TAU, 16, k, w, true)
		"top":
			c.draw_arc(m, s * 0.75, 0, TAU, 32, k, w, true)
			var pent := PackedVector2Array()
			for i in 5: pent.append(m + Vector2.from_angle(-PI * 0.5 + TAU * i / 5.0) * s * 0.28)
			c.draw_colored_polygon(pent, k)
			for i in 5:
				var a := -PI * 0.5 + TAU * i / 5.0
				c.draw_line(m + Vector2.from_angle(a) * s * 0.28, m + Vector2.from_angle(a) * s * 0.74, k, w * 0.8, true)
		"zil":
			c.draw_arc(P.call(0, -0.1), s * 0.45, PI, TAU, 20, k, w, true)
			c.draw_polyline(PackedVector2Array([P.call(-0.45, -0.1), P.call(-0.5, 0.4), P.call(-0.7, 0.5), P.call(0.7, 0.5), P.call(0.5, 0.4), P.call(0.45, -0.1)]), k, w, true)
			c.draw_arc(P.call(0, 0.62), s * 0.14, 0, PI, 10, k, w, true)
		"para":
			c.draw_circle(m, s * 0.78, k)
			c.draw_arc(m, s * 0.56, 0, TAU, 28, Color(0, 0, 0, 0.35), w * 0.8, true)
			var f := Tema.yazi("Bold"); var fs := int(s * 0.9)
			var g := f.get_string_size("S", HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
			c.draw_string(f, m + Vector2(-g.x * 0.5, fs * 0.36), "S", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.6))
		"oyna":
			c.draw_colored_polygon(PackedVector2Array([P.call(-0.4, -0.65), P.call(0.65, 0), P.call(-0.4, 0.65)]), k)
		"transfer":
			c.draw_line(P.call(-0.7, -0.3), P.call(0.6, -0.3), k, w, true)
			c.draw_polyline(PackedVector2Array([P.call(0.3, -0.6), P.call(0.65, -0.3), P.call(0.3, 0.0)]), k, w, true)
			c.draw_line(P.call(0.7, 0.35), P.call(-0.6, 0.35), k, w, true)
			c.draw_polyline(PackedVector2Array([P.call(-0.3, 0.05), P.call(-0.65, 0.35), P.call(-0.3, 0.65)]), k, w, true)
		"sponsor":
			c.draw_polyline(PackedVector2Array([P.call(-0.7, -0.1), P.call(-0.2, -0.1), P.call(0.6, -0.6), P.call(0.6, 0.6), P.call(-0.2, 0.1), P.call(-0.7, 0.1), P.call(-0.7, -0.1)]), k, w, true)
			c.draw_line(P.call(-0.45, 0.1), P.call(-0.3, 0.65), k, w, true)
		"siralama":
			c.draw_rect(Rect2(P.call(-0.75, 0.0), Vector2(0.4, 0.7) * s), k)
			c.draw_rect(Rect2(P.call(-0.2, -0.55), Vector2(0.4, 1.25) * s), k)
			c.draw_rect(Rect2(P.call(0.35, -0.2), Vector2(0.4, 0.9) * s), k)
		"mesaj":
			c.draw_polyline(PackedVector2Array([P.call(-0.75, -0.55), P.call(0.75, -0.55), P.call(0.75, 0.35), P.call(-0.1, 0.35), P.call(-0.45, 0.7), P.call(-0.45, 0.35), P.call(-0.75, 0.35), P.call(-0.75, -0.55)]), k, w, true)
		"duduk":
			c.draw_arc(P.call(-0.2, 0.15), s * 0.42, 0, TAU, 24, k, w, true)
			c.draw_polyline(PackedVector2Array([P.call(0.05, -0.2), P.call(0.75, -0.2), P.call(0.75, 0.1), P.call(0.18, 0.1)]), k, w, true)
		"geri":
			c.draw_polyline(PackedVector2Array([P.call(0.3, -0.6), P.call(-0.3, 0), P.call(0.3, 0.6)]), k, w * 1.3, true)
		"kalkan":
			c.draw_polyline(PackedVector2Array([P.call(0, -0.75), P.call(0.65, -0.5), P.call(0.55, 0.2), P.call(0, 0.75), P.call(-0.55, 0.2), P.call(-0.65, -0.5), P.call(0, -0.75)]), k, w, true)
		_:
			c.draw_arc(m, s * 0.7, 0, TAU, 24, k, w, true)

# Takım arması: kalkan biçimi, forma rengi zemin, şort rengi çapraz şerit, kısaltma
class Arma extends Control:
	var forma := Color(0.8, 0.1, 0.1)
	var sort := Color.WHITE
	var kisa := ""
	static func yeni(tk: Dictionary, boy: float) -> Arma:
		var a := Arma.new(); a.custom_minimum_size = Vector2(boy, boy * 1.12); a.mouse_filter = Control.MOUSE_FILTER_IGNORE
		a.forma = tk.get("forma", Color(0.5, 0.5, 0.55)); a.sort = tk.get("sort", Color.WHITE); a.kisa = str(tk.get("kisa", "?"))
		return a
	func _draw():
		var w := size.x; var h := size.y
		var kalkan := PackedVector2Array([Vector2(w * 0.5, 0), Vector2(w, h * 0.12), Vector2(w * 0.94, h * 0.58), Vector2(w * 0.5, h),
			Vector2(w * 0.06, h * 0.58), Vector2(0, h * 0.12)])
		draw_colored_polygon(kalkan, forma)
		# çapraz şerit (kalkanın içinde kalan kısmı; şeridi kalkanla kesmek yerine iki ince üçgen değil, dörtgen + kenarlık)
		var serit := Geometry2D.intersect_polygons(kalkan, PackedVector2Array([Vector2(0, h * 0.62), Vector2(w, h * 0.22), Vector2(w, h * 0.42), Vector2(0, h * 0.82)]))
		for p in serit: draw_colored_polygon(p, sort)
		var kapali := kalkan.duplicate(); kapali.append(kalkan[0])
		draw_polyline(kapali, Color(1, 1, 1, 0.85), maxf(2.0, w * 0.045), true)
		var f := Tema.yazi("Bold"); var fs := int(w * 0.3)
		var g := f.get_string_size(kisa, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var yz := Color.WHITE if forma.get_luminance() < 0.6 else Color(0.05, 0.05, 0.06)
		draw_string_outline(f, Vector2((w - g.x) * 0.5, h * 0.36), kisa, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(forma.darkened(0.5), 0.8))
		draw_string(f, Vector2((w - g.x) * 0.5, h * 0.36), kisa, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, yz)
