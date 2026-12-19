# Taraftar modeli (Z10): eklemli alçak çokgenli insan — gövde, baş, saç, iki parçalı kollar (el dahil), uyluk, baldır;
# aksesuar olarak iki el arasında tutulan atkı ve sağ elde sopalı bayrak. Oturur pozda modellenir (basamak üstü y=0,
# yüz -z yönünde). Gölgelendirici (taraftar.gdshader) parça kimliğine göre eklemleri döndürür: oturma ↔ ayakta,
# kollar (dinlenme, alkış, havaya kaldırma, eller başta), atkı iki elin arasında, bayrak sağ elde dalgalanır.
# UV.x = parça kimliği (0 gövde · 1 baş · 2 saç · 3 sol üst kol · 4 sol ön kol · 5 sağ üst kol · 6 sağ ön kol ·
#        7 uyluk · 8 baldır · 9 atkı · 10 bayrak sopası · 11 bayrak bezi) / 16
# UV2: atkı için (u: soldan sağa 0..1, v: 0 üst kenar 1 alt kenar); bayrak için yerel kumaş koordinatı
class_name TaraftarMesh
extends RefCounted

const OMUZ_Y := 1.0
const KALCA := Vector3(0, 0.45, -0.02)

static func olustur(basit := false) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# gövde (aşağıdan yukarı hafif genişleyen)
	_kutu(st, 0, Vector3(0, 0.45, 0.0), Vector3(0, 1.02, 0.0), Vector2(0.3, 0.2), Vector2(0.38, 0.22))
	# baş ve saç
	_kutu(st, 1, Vector3(0, 1.04, 0.0), Vector3(0, 1.3, -0.01), Vector2(0.19, 0.21), Vector2(0.2, 0.22))
	if not basit: _kutu(st, 2, Vector3(0, 1.24, 0.015), Vector3(0, 1.33, 0.0), Vector2(0.21, 0.23), Vector2(0.18, 0.2))
	for s in [-1.0, 1.0]:
		var omuz := Vector3(s * 0.23, OMUZ_Y, 0.0)
		var dirsek := Vector3(s * 0.25, 0.72, -0.06)
		var el := Vector3(s * 0.15, 0.56, -0.3)
		_kutu(st, 3 if s < 0 else 5, omuz, dirsek, Vector2(0.1, 0.11), Vector2(0.09, 0.1))
		_kutu(st, 4 if s < 0 else 6, dirsek, el, Vector2(0.085, 0.09), Vector2(0.09, 0.07))
		# uyluk (kalçadan dize, öne yatay) ve baldır (dizden ayağa, dikey)
		var kalca := Vector3(s * 0.1, 0.45, -0.02)
		var diz := Vector3(s * 0.11, 0.47, -0.42)
		var ayak := Vector3(s * 0.11, 0.03, -0.46)
		_kutu(st, 7, kalca, diz, Vector2(0.15, 0.15), Vector2(0.12, 0.12))
		_kutu(st, 8, diz, ayak, Vector2(0.11, 0.11), Vector2(0.1, 0.16))
	if not basit:
		# atkı: 10 dilim şerit (konumu gölgelendiricide iki elden hesaplanır)
		for i in 10:
			var u0 := i / 10.0; var u1 := (i + 1) / 10.0
			for q in [[u0, 0.0], [u1, 0.0], [u1, 1.0], [u0, 0.0], [u1, 1.0], [u0, 1.0]]:
				st.set_uv(Vector2(9.5 / 16.0, 0)); st.set_uv2(Vector2(q[0], q[1])); st.set_normal(Vector3(0, 0, -1)); st.add_vertex(Vector3.ZERO)
		# bayrak: sopa (sağ el yerelinde dikey) ve bez (sopanın üst yarısından yana)
		_kutu(st, 10, Vector3(0, -0.15, 0), Vector3(0, 1.05, 0), Vector2(0.025, 0.025), Vector2(0.025, 0.025))
		for i in 6:
			var u0 := i / 6.0; var u1 := (i + 1) / 6.0
			for q in [[u0, 0.0], [u1, 0.0], [u1, 1.0], [u0, 0.0], [u1, 1.0], [u0, 1.0]]:
				st.set_uv(Vector2(11.5 / 16.0, 0)); st.set_uv2(Vector2(q[0], q[1])); st.set_normal(Vector3(0, 0, -1))
				st.add_vertex(Vector3(q[0] * 0.75, 1.02 - q[1] * 0.48, 0))
	return st.commit()

# iki nokta arasında, kesiti a'dan b'ye değişen kutu (8 köşe, 12 üçgen); normaller düz
static func _kutu(st: SurfaceTool, parca: int, a: Vector3, b: Vector3, kesit_a: Vector2, kesit_b: Vector2):
	var ekseni := (b - a).normalized()
	var yan := Vector3.RIGHT if absf(ekseni.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
	var u := ekseni.cross(yan).normalized(); var v := ekseni.cross(u).normalized()
	var k := []
	for uc in [[a, kesit_a], [b, kesit_b]]:
		var m: Vector3 = uc[0]; var s: Vector2 = uc[1] * 0.5
		k.append(m - u * s.x - v * s.y); k.append(m + u * s.x - v * s.y); k.append(m + u * s.x + v * s.y); k.append(m - u * s.x + v * s.y)
	var yuzler := [[0, 1, 2, 3], [7, 6, 5, 4], [0, 4, 5, 1], [1, 5, 6, 2], [2, 6, 7, 3], [3, 7, 4, 0]]
	var merkez := (a + b) * 0.5
	for y in yuzler:
		var p0: Vector3 = k[y[0]]; var p1: Vector3 = k[y[1]]; var p2: Vector3 = k[y[2]]; var p3: Vector3 = k[y[3]]
		var n := (p1 - p0).cross(p2 - p0).normalized()
		if n.dot((p0 + p2) * 0.5 - merkez) < 0.0:      # dışa baksın
			n = -n; var t = p1; p1 = p3; p3 = t
		for p in [p0, p1, p2, p0, p2, p3]:
			st.set_uv(Vector2((parca + 0.5) / 16.0, 0)); st.set_uv2(Vector2.ZERO); st.set_normal(n); st.add_vertex(p)
