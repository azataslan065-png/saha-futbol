# Vektör simgeler (emoji/sistem yazı tipine bağımlı değil): menü gezinmesi, kutucuklar, maç içi düğmeler.
# tur: ev, kupa, arkadas, forma, koni, ayar, top, zil, para, oyna, transfer, sponsor, siralama, mesaj, duduk, geri, kalkan, onay, kutlama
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
# Y10: SAHA'ya özgü çizim dili — iki tonlu (dolgu %30 + kontur/ana şekil), yuvarlatılmış uçlar, futbol temalı mecazlar.
#  ev: stadyum kasesi + ışık direği · kupa: yıldız oyuklu kupa · arkadas: iki oyuncu omuz omuza · forma: şeritli forma
#  koni: şeritli antrenman konisi + top · ayar: dişli, ortasında top beşgeni · top: özgün dikiş deseni · zil: dalgalı zil
#  para: SL madeni para · oyna: yuvarlak köşeli üçgen + hız çizgileri · transfer: forma üstünde dönen oklar
#  sponsor: direkte flama · siralama: 1-2-3 kürsü · mesaj: noktalı balon · duduk: hakem düdüğü + ip · geri: kuyruklu ok
#  kalkan: şeritli kalkan · onay: daire içinde tik · kutlama: konfeti patlaması
static func ciz(c: CanvasItem, t: String, r: Rect2, k: Color, w: float):
	var m := r.get_center(); var s := minf(r.size.x, r.size.y) * 0.5
	var P := func(x: float, y: float) -> Vector2: return m + Vector2(x, y) * s
	var L := func(noktalar: Array) -> PackedVector2Array:
		var p := PackedVector2Array()
		for n in noktalar: p.append(m + Vector2(n[0], n[1]) * s)
		return p
	var d := Color(k, 0.3)                         # ikinci ton
	var cizgi := func(p: PackedVector2Array, kapali := false, kal := 1.0):
		var q := p.duplicate()
		if kapali: q.append(p[0])
		c.draw_polyline(q, k, w * kal, true)
		for v in q: c.draw_circle(v, w * kal * 0.5, k)             # yuvarlak eklemler
	match t:
		"ev":                                     # stadyum: kase (tribün kemerleri), saha çizgisi, ışık direği
			var kase: PackedVector2Array = L.call([[-0.85, -0.05], [-0.6, 0.62], [0.6, 0.62], [0.85, -0.05], [0.45, 0.12], [-0.45, 0.12]])
			c.draw_colored_polygon(kase, d)
			cizgi.call(kase, true)
			c.draw_arc(P.call(0, 0.12), s * 0.45, PI, TAU, 18, k, w * 0.8, true)
			cizgi.call(L.call([[-0.62, -0.1], [-0.62, -0.72]]))
			c.draw_colored_polygon(L.call([[-0.8, -0.85], [-0.44, -0.85], [-0.48, -0.66], [-0.76, -0.66]]), k)
			c.draw_line(P.call(-0.3, 0.38), P.call(0.3, 0.38), k, w * 0.7, true)
		"kupa":
			var govde: PackedVector2Array = L.call([[-0.5, -0.72], [0.5, -0.72], [0.44, -0.2], [0.22, 0.12], [-0.22, 0.12], [-0.44, -0.2]])
			c.draw_colored_polygon(govde, k)
			var yil := PackedVector2Array()                  # yıldız oyuğu
			for i in 10: yil.append(P.call(0, -0.32) + Vector2.from_angle(-PI / 2 + i * TAU / 10) * s * (0.2 if i % 2 == 0 else 0.09))
			c.draw_colored_polygon(yil, Color(0, 0, 0, 0.45))
			c.draw_arc(P.call(-0.5, -0.45), s * 0.22, PI * 0.45, PI * 1.55, 12, k, w * 0.9, true)
			c.draw_arc(P.call(0.5, -0.45), s * 0.22, -PI * 0.55, PI * 0.55, 12, k, w * 0.9, true)
			c.draw_rect(Rect2(P.call(-0.08, 0.12), Vector2(0.16, 0.32) * s), k)
			c.draw_colored_polygon(L.call([[-0.42, 0.44], [0.42, 0.44], [0.5, 0.74], [-0.5, 0.74]]), d)
			cizgi.call(L.call([[-0.42, 0.44], [0.42, 0.44], [0.5, 0.74], [-0.5, 0.74]]), true, 0.8)
		"arkadas":                                # iki oyuncu: arkadaki ikinci tonda, öndeki dolu; omuzlar forma yakalı
			c.draw_circle(P.call(0.32, -0.42), s * 0.22, d)
			c.draw_colored_polygon(L.call([[-0.05, 0.72], [0.02, 0.05], [0.32, -0.08], [0.62, 0.05], [0.8, 0.72]]), d)
			c.draw_circle(P.call(-0.22, -0.3), s * 0.25, k)
			c.draw_colored_polygon(L.call([[-0.78, 0.78], [-0.68, 0.16], [-0.22, 0.0], [0.24, 0.16], [0.34, 0.78]]), k)
			c.draw_colored_polygon(L.call([[-0.36, 0.02], [-0.22, 0.2], [-0.08, 0.02]]), Color(0, 0, 0, 0.4))
		"forma":
			var f: PackedVector2Array = L.call([[-0.28, -0.72], [-0.8, -0.44], [-0.6, -0.02], [-0.44, -0.12], [-0.44, 0.74], [0.44, 0.74],
				[0.44, -0.12], [0.6, -0.02], [0.8, -0.44], [0.28, -0.72], [0.0, -0.5]])
			c.draw_colored_polygon(f, d)
			for p in Geometry2D.intersect_polygons(f, L.call([[-0.14, -0.9], [0.14, -0.9], [0.14, 0.9], [-0.14, 0.9]])): c.draw_colored_polygon(p, k)
			cizgi.call(f, true)
		"koni":
			var kn: PackedVector2Array = L.call([[-0.1, -0.78], [0.1, -0.78], [0.46, 0.5], [-0.46, 0.5]])
			c.draw_colored_polygon(kn, k)
			for p in Geometry2D.intersect_polygons(kn, L.call([[-1, -0.25], [1, -0.25], [1, -0.05], [-1, -0.05]])): c.draw_colored_polygon(p, Color(0, 0, 0, 0.45))
			for p in Geometry2D.intersect_polygons(kn, L.call([[-1, 0.18], [1, 0.18], [1, 0.34], [-1, 0.34]])): c.draw_colored_polygon(p, Color(0, 0, 0, 0.45))
			c.draw_colored_polygon(L.call([[-0.78, 0.5], [0.78, 0.5], [0.7, 0.68], [-0.7, 0.68]]), d)
			c.draw_circle(P.call(0.66, 0.2), s * 0.17, k)
		"ayar":
			var dis := PackedVector2Array()
			for i in 48:
				var a := TAU * i / 48.0
				var rr := 0.78 if (i % 6) in [0, 1, 2] else 0.6
				dis.append(m + Vector2.from_angle(a) * s * rr)
			c.draw_colored_polygon(dis, k)
			c.draw_circle(m, s * 0.34, Color(0, 0, 0, 0.55))
			var b5 := PackedVector2Array()
			for i in 5: b5.append(m + Vector2.from_angle(-PI / 2 + TAU * i / 5.0) * s * 0.2)
			c.draw_colored_polygon(b5, k)
		"top":                                    # SAHA topu: ortada beşgen, kenarda kavisli dikiş panelleri
			c.draw_circle(m, s * 0.78, d)
			c.draw_arc(m, s * 0.78, 0, TAU, 40, k, w, true)
			var b := PackedVector2Array()
			for i in 5: b.append(m + Vector2.from_angle(-PI * 0.5 + TAU * i / 5.0) * s * 0.3)
			c.draw_colored_polygon(b, k)
			for i in 5:
				var a := -PI * 0.5 + TAU * i / 5.0
				var u := m + Vector2.from_angle(a) * s * 0.3
				var ucu := m + Vector2.from_angle(a) * s * 0.62
				c.draw_line(u, ucu, k, w * 0.8, true)
				c.draw_arc(ucu, s * 0.17, a - PI * 0.55, a + PI * 0.55, 8, k, w * 0.8, true)
		"zil":
			var z: PackedVector2Array = L.call([[-0.5, 0.42], [-0.44, -0.18], [-0.2, -0.56], [0.2, -0.56], [0.44, -0.18], [0.5, 0.42], [0.7, 0.56], [-0.7, 0.56]])
			c.draw_colored_polygon(z, k)
			c.draw_circle(P.call(0, -0.66), s * 0.1, k)
			c.draw_circle(P.call(0, 0.7), s * 0.14, k)
			c.draw_arc(P.call(0, -0.1), s * 0.95, -PI * 0.38, -PI * 0.12, 8, d, w, true)
			c.draw_arc(P.call(0, -0.1), s * 0.95, -PI * 0.88, -PI * 0.62, 8, d, w, true)
		"para":                                   # SL parası: tırtıklı kenar, iç halka, SL harfleri
			var cerc := PackedVector2Array()
			for i in 36: cerc.append(m + Vector2.from_angle(TAU * i / 36.0) * s * (0.8 if i % 2 == 0 else 0.74))
			c.draw_colored_polygon(cerc, k)
			c.draw_arc(m, s * 0.56, 0, TAU, 28, Color(0, 0, 0, 0.35), w * 0.7, true)
			var fn := Tema.yazi("Bold"); var fs := int(s * 0.62)
			var g := fn.get_string_size("SL", HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
			c.draw_string(fn, m + Vector2(-g.x * 0.5, fs * 0.34), "SL", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.62))
		"oyna":
			var ucg: PackedVector2Array = L.call([[-0.3, -0.6], [0.66, 0.0], [-0.3, 0.6]])
			c.draw_colored_polygon(ucg, k)
			cizgi.call(ucg, true, 1.4)                     # yuvarlak köşeler
			c.draw_line(P.call(-0.92, -0.3), P.call(-0.6, -0.3), d, w, true)
			c.draw_line(P.call(-0.92, 0.3), P.call(-0.6, 0.3), d, w, true)
		"transfer":                               # forma, etrafında iki yarım dönüş oku
			c.draw_colored_polygon(L.call([[-0.2, -0.36], [-0.44, -0.22], [-0.34, -0.02], [-0.24, -0.08], [-0.24, 0.38], [0.24, 0.38], [0.24, -0.08], [0.34, -0.02], [0.44, -0.22], [0.2, -0.36], [0, -0.26]]), d)
			c.draw_arc(m, s * 0.72, -PI * 0.95, -PI * 0.2, 16, k, w, true)
			c.draw_arc(m, s * 0.72, PI * 0.05, PI * 0.8, 16, k, w, true)
			var u1 := m + Vector2.from_angle(-PI * 0.2) * s * 0.72
			c.draw_colored_polygon(PackedVector2Array([u1 + Vector2(-0.22, -0.06) * s, u1 + Vector2(0.14, 0.02) * s, u1 + Vector2(-0.04, 0.26) * s]), k)
			var u2 := m + Vector2.from_angle(PI * 0.8) * s * 0.72
			c.draw_colored_polygon(PackedVector2Array([u2 + Vector2(0.22, 0.06) * s, u2 + Vector2(-0.14, -0.02) * s, u2 + Vector2(0.04, -0.26) * s]), k)
		"sponsor":                                # direkte dalgalı flama
			cizgi.call(L.call([[-0.62, -0.8], [-0.62, 0.8]]))
			var fl := PackedVector2Array()
			for i in 13:
				var x := -0.62 + 1.4 * i / 12.0
				fl.append(P.call(x, -0.72 + sin(i / 12.0 * TAU) * 0.08))
			for i in 13:
				var x := 0.78 - 1.4 * i / 12.0
				fl.append(P.call(x, 0.02 + sin((12 - i) / 12.0 * TAU) * 0.08))
			c.draw_colored_polygon(fl, d)
			var ust := fl.slice(0, 13); cizgi.call(ust)
			var alt := fl.slice(13); cizgi.call(alt)
			c.draw_line(fl[12], fl[13], k, w, true)
			c.draw_circle(P.call(0.1, -0.35), s * 0.15, k)
		"siralama":                               # kürsü 2-1-3
			for x in [[-0.78, -0.05, "2"], [-0.26, -0.45, "1"], [0.26, 0.15, "3"]]:
				var rr := Rect2(P.call(x[0], x[1]), Vector2(0.52, 0.75 - x[1]) * s)
				c.draw_rect(rr, k if x[2] == "1" else d)
				var fn := Tema.yazi("Bold"); var fs := int(s * 0.42)
				var g := fn.get_string_size(x[2], HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
				c.draw_string(fn, rr.position + Vector2((rr.size.x - g.x) * 0.5, fs * 0.95), x[2], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.6) if x[2] == "1" else k)
			c.draw_line(P.call(-0.86, 0.75), P.call(0.86, 0.75), k, w, true)
		"mesaj":
			var bl: PackedVector2Array = L.call([[-0.78, -0.6], [0.78, -0.6], [0.78, 0.32], [-0.06, 0.32], [-0.46, 0.7], [-0.38, 0.32], [-0.78, 0.32]])
			c.draw_colored_polygon(bl, d)
			cizgi.call(bl, true)
			for x in [-0.36, 0.0, 0.36]: c.draw_circle(P.call(x, -0.14), s * 0.1, k)
		"duduk":
			c.draw_circle(P.call(-0.18, 0.2), s * 0.42, k)
			c.draw_colored_polygon(L.call([[-0.1, -0.22], [0.8, -0.22], [0.8, 0.1], [0.12, 0.1]]), k)
			c.draw_circle(P.call(-0.18, 0.2), s * 0.15, Color(0, 0, 0, 0.5))
			c.draw_arc(P.call(-0.55, -0.35), s * 0.4, PI * 0.1, PI * 1.2, 12, d, w, true)       # ip
			c.draw_rect(Rect2(P.call(0.3, -0.22), Vector2(0.14, 0.12) * s), Color(0, 0, 0, 0.45))   # ağız deliği
		"geri":
			cizgi.call(L.call([[0.7, 0.0], [-0.55, 0.0]]), false, 1.1)
			cizgi.call(L.call([[-0.1, -0.5], [-0.62, 0.0], [-0.1, 0.5]]), false, 1.1)
		"kalkan":
			var kk: PackedVector2Array = L.call([[0, -0.8], [0.68, -0.55], [0.6, 0.15], [0, 0.8], [-0.6, 0.15], [-0.68, -0.55]])
			c.draw_colored_polygon(kk, d)
			for p in Geometry2D.intersect_polygons(kk, L.call([[-1, -0.05], [0, 0.45], [1, -0.05], [1, 0.25], [0, 0.75], [-1, 0.25]])): c.draw_colored_polygon(p, k)
			cizgi.call(kk, true)
		"kalp":                                   # beğeni: dolu kalp
			var kp := PackedVector2Array()
			for j in 40:
				var a := j / 40.0 * TAU
				kp.append(m + Vector2(16.0 * pow(sin(a), 3), -(13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a))) * s / 17.0)
			c.draw_colored_polygon(kp, k)
		"onay":
			c.draw_circle(m, s * 0.8, d)
			cizgi.call(L.call([[-0.38, 0.02], [-0.1, 0.32], [0.42, -0.28]]), false, 1.3)
		"kutlama":                                # konfeti: koni + saçılan parçalar
			c.draw_colored_polygon(L.call([[-0.78, 0.78], [-0.18, -0.1], [0.12, 0.2]]), k)
			for x in [[0.25, -0.55, 0.0], [0.6, -0.15, 1.0], [-0.1, -0.7, 2.0], [0.55, 0.45, 0.5], [0.0, -0.3, 1.5]]:
				var u: Vector2 = P.call(x[0], x[1])
				c.draw_rect(Rect2(u - Vector2(0.07, 0.07) * s, Vector2(0.14, 0.14) * s), k if int(x[2]) % 2 == 0 else d)
			c.draw_arc(P.call(-0.2, 0.15), s * 0.7, -PI * 0.42, -PI * 0.08, 8, d, w, true)
		_:
			c.draw_arc(m, s * 0.7, 0, TAU, 24, k, w, true)

# Takım arması (Y10, özgün): biçim (kalkan / yuvarlak / sivri / altıgen), desen (çapraz şerit / dikey şeritler / yatay
# yarım / şevron / dörtlü / düz), amblem (yıldız / top / taç / dalga / kule) ve alt kurdelede kısaltma. Takımın "arma"
# alanı yoksa hepsi takım adından türetilir (her takım farklı ama hep aynı arma). Renkler: forma (zemin) + şort (desen).
class Arma extends Control:
	const SEKILLER := ["kalkan", "yuvarlak", "sivri", "altigen"]
	const DESENLER := ["capraz", "dikey", "yatay", "sevron", "dortlu", "duz"]
	const AMBLEMLER := ["yildiz", "top", "tac", "dalga", "kule"]
	var forma := Color(0.8, 0.1, 0.1)
	var sort := Color.WHITE
	var kisa := ""
	var sekil := "kalkan"; var desen := "capraz"; var amblem := "yildiz"
	var logo: Texture2D = null                 # Z19: galeriden yüklenen takım logosu (varsa arma yerine)
	static var _logolar := {}
	static func logo_doku(yol: String) -> Texture2D:
		if yol == "" or not FileAccess.file_exists(yol): return null
		var anahtar := yol + str(FileAccess.get_modified_time(yol))
		if not _logolar.has(anahtar):
			var im := Image.load_from_file(yol)
			_logolar[anahtar] = ImageTexture.create_from_image(im) if im else null
		return _logolar[anahtar]
	static func yeni(tk: Dictionary, boy: float) -> Arma:
		var a := Arma.new(); a.custom_minimum_size = Vector2(boy, boy * 1.12); a.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# logo renkleri forma renklerinden ayrı (Z19): logo1/logo2 yoksa forma/şort
		a.forma = tk.get("logo1", tk.get("forma", Color(0.5, 0.5, 0.55))); a.sort = tk.get("logo2", tk.get("sort", Color.WHITE)); a.kisa = str(tk.get("kisa", "?"))
		a.logo = logo_doku(str(tk.get("logo", "")))
		var h := absi(str(tk.get("ad", a.kisa)).hash())
		var ar = tk.get("arma", {})
		if not (ar is Dictionary): ar = {}
		a.sekil = str(ar.get("sekil", SEKILLER[h % SEKILLER.size()]))
		a.desen = str(ar.get("desen", DESENLER[(h / 7) % DESENLER.size()]))
		a.amblem = str(ar.get("amblem", AMBLEMLER[(h / 53) % AMBLEMLER.size()]))
		return a

	func _bicim(w: float, h: float) -> PackedVector2Array:
		var p := PackedVector2Array()
		match sekil:
			"yuvarlak":
				for i in 40: p.append(Vector2(w * 0.5, h * 0.46) + Vector2.from_angle(TAU * i / 40.0) * Vector2(w * 0.48, h * 0.44))
			"sivri":
				p = PackedVector2Array([Vector2(w * 0.08, 0), Vector2(w * 0.92, 0), Vector2(w * 0.92, h * 0.45), Vector2(w * 0.5, h), Vector2(w * 0.08, h * 0.45)])
			"altigen":
				for i in 6: p.append(Vector2(w * 0.5, h * 0.47) + Vector2.from_angle(-PI / 2 + TAU * i / 6.0) * Vector2(w * 0.5, h * 0.48))
			_:
				p = PackedVector2Array([Vector2(w * 0.5, 0), Vector2(w, h * 0.1), Vector2(w * 0.95, h * 0.56), Vector2(w * 0.5, h),
					Vector2(w * 0.05, h * 0.56), Vector2(0, h * 0.1)])
		return p

	func _desen(w: float, h: float) -> Array:
		match desen:
			"capraz": return [PackedVector2Array([Vector2(0, h * 0.62), Vector2(w, h * 0.18), Vector2(w, h * 0.4), Vector2(0, h * 0.84)])]
			"dikey":
				var l := []
				for i in [1, 3]: l.append(PackedVector2Array([Vector2(w * i / 5.0, 0), Vector2(w * (i + 1) / 5.0, 0), Vector2(w * (i + 1) / 5.0, h), Vector2(w * i / 5.0, h)]))
				return l
			"yatay": return [PackedVector2Array([Vector2(0, h * 0.5), Vector2(w, h * 0.5), Vector2(w, h), Vector2(0, h)])]
			"sevron": return [PackedVector2Array([Vector2(0, h * 0.42), Vector2(w * 0.5, h * 0.72), Vector2(w, h * 0.42), Vector2(w, h * 0.6), Vector2(w * 0.5, h * 0.9), Vector2(0, h * 0.6)])]
			"dortlu": return [PackedVector2Array([Vector2(w * 0.5, 0), Vector2(w, 0), Vector2(w, h * 0.48), Vector2(w * 0.5, h * 0.48)]),
				PackedVector2Array([Vector2(0, h * 0.48), Vector2(w * 0.5, h * 0.48), Vector2(w * 0.5, h), Vector2(0, h)])]
		return []

	func _draw():
		var w := size.x; var h := size.y * 0.86
		if logo:                                   # yüklenen logo: oranı korunarak ortada
			var ls := logo.get_size(); var k := minf(w / ls.x, size.y / ls.y)
			draw_texture_rect(logo, Rect2((Vector2(w, size.y) - ls * k) * 0.5, ls * k), false)
			return
		var b := _bicim(w, h)
		draw_colored_polygon(b, forma)
		for d in _desen(w, h):
			for p in Geometry2D.intersect_polygons(b, d): draw_colored_polygon(p, sort)
		var kapali := b.duplicate(); kapali.append(b[0])
		var cerceve := maxf(2.0, w * 0.045)
		draw_polyline(kapali, Color(1, 1, 1, 0.9), cerceve, true)
		var ic := PackedVector2Array()
		var orta := Vector2(w * 0.5, h * 0.48)
		for v in b: ic.append(orta + (v - orta) * 0.86)
		ic.append(ic[0]); draw_polyline(ic, Color(0, 0, 0, 0.28), cerceve * 0.5, true)
		_amblem(Vector2(w * 0.5, h * 0.42), w * 0.2)
		# kurdele + kısaltma
		var ky := size.y * 0.8; var kh := size.y * 0.18
		var kurdele := PackedVector2Array([Vector2(w * 0.04, ky), Vector2(w * 0.96, ky), Vector2(w * 0.88, ky + kh * 0.5), Vector2(w * 0.96, ky + kh),
			Vector2(w * 0.04, ky + kh), Vector2(w * 0.12, ky + kh * 0.5)])
		draw_colored_polygon(kurdele, Color(0.06, 0.08, 0.12))
		var kk := kurdele.duplicate(); kk.append(kurdele[0]); draw_polyline(kk, Color(1, 1, 1, 0.85), maxf(1.5, w * 0.025), true)
		var f := Tema.yazi("Bold"); var fs := int(kh * 0.82)
		var g := f.get_string_size(kisa, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		draw_string(f, Vector2((w - g.x) * 0.5, ky + kh * 0.5 + fs * 0.36), kisa, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)

	func _amblem(m: Vector2, r: float):
		var ak := Color.WHITE if forma.get_luminance() < 0.62 or desen in ["dikey", "dortlu"] else Color(0.06, 0.07, 0.1)
		var golge := Color(0, 0, 0, 0.35)
		var ciz := func(p: PackedVector2Array):
			var g2 := PackedVector2Array()
			for v in p: g2.append(v + Vector2(r * 0.06, r * 0.08))
			draw_colored_polygon(g2, golge); draw_colored_polygon(p, ak)
		match amblem:
			"yildiz":
				var p := PackedVector2Array()
				for i in 10: p.append(m + Vector2.from_angle(-PI / 2 + i * TAU / 10) * r * (1.0 if i % 2 == 0 else 0.42))
				ciz.call(p)
			"top":
				draw_circle(m + Vector2(r * 0.06, r * 0.08), r * 0.95, golge)
				draw_circle(m, r * 0.95, ak)
				var koyu := forma.darkened(0.45) if ak == Color.WHITE else Color.WHITE
				var p := PackedVector2Array()
				for i in 5: p.append(m + Vector2.from_angle(-PI / 2 + i * TAU / 5) * r * 0.38)
				draw_colored_polygon(p, koyu)
				for i in 5:
					var a := -PI / 2 + i * TAU / 5
					draw_line(m + Vector2.from_angle(a) * r * 0.38, m + Vector2.from_angle(a) * r * 0.92, koyu, maxf(1.0, r * 0.1), true)
			"tac":
				ciz.call(PackedVector2Array([m + Vector2(-1, 0.55) * r, m + Vector2(-1.05, -0.45) * r, m + Vector2(-0.5, 0.05) * r, m + Vector2(0, -0.75) * r,
					m + Vector2(0.5, 0.05) * r, m + Vector2(1.05, -0.45) * r, m + Vector2(1, 0.55) * r]))
			"dalga":
				for j in 3:
					var p := PackedVector2Array()
					for i in 17: p.append(m + Vector2(-1 + i / 8.0, -0.55 + j * 0.5 + sin(i / 16.0 * TAU * 1.5) * 0.14) * r)
					for i in 17: p.append(m + Vector2(1 - i / 8.0, -0.33 + j * 0.5 + sin((16 - i) / 16.0 * TAU * 1.5) * 0.14) * r)
					ciz.call(p)
			"kule":
				ciz.call(PackedVector2Array([m + Vector2(-0.75, 0.75) * r, m + Vector2(-0.75, -0.45) * r, m + Vector2(-0.75, -0.8) * r, m + Vector2(-0.45, -0.8) * r,
					m + Vector2(-0.45, -0.55) * r, m + Vector2(-0.15, -0.55) * r, m + Vector2(-0.15, -0.8) * r, m + Vector2(0.15, -0.8) * r, m + Vector2(0.15, -0.55) * r,
					m + Vector2(0.45, -0.55) * r, m + Vector2(0.45, -0.8) * r, m + Vector2(0.75, -0.8) * r, m + Vector2(0.75, 0.75) * r, m + Vector2(0.22, 0.75) * r,
					m + Vector2(0.22, 0.25) * r, m + Vector2(-0.22, 0.25) * r, m + Vector2(-0.22, 0.75) * r]))
