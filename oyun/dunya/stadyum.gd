# Stadyum (istem §2): çatılı dört tribün (eğimli basamaklar, koltuk sıraları), GPU'da çoğaltılan hareketli taraftarlar
# (MultiMesh; ayakta durma, zıplama, gol anında kollar havada; ev sahibi renkleri ağırlıklı), LED reklam panoları (kayan),
# yedek kulübeleri ve teknik alan, kamera ve fotoğrafçılar, dört ışık kulesi, saha çevresinde koşu bandı.
# Taraftar sayısı kaliteye göre: yüksek 9000 · orta 6000 · düşük 2400 (düşük performans modu: hareket de azalır).
extends Node3D

const X := 52.5
const Z := 34.0
const PAY := 6.0               # çizgiden tribüne pist + kenar payı
const SIRA := 22               # basamak sayısı
const BASAMAK_D := 0.85        # basamak derinliği
const BASAMAK_H := 0.42        # basamak yüksekliği

var taraftar_mat: ShaderMaterial
var led_mat: ShaderMaterial
var isik_kafalari: Array[MeshInstance3D] = []
var kule_yerleri: Array[Vector3] = []

func kur(ev_renk: Color, dep_renk: Color):
	var beton := _mat(Color(0.42, 0.43, 0.46), 0.92)
	var koyu := _mat(Color(0.16, 0.17, 0.19), 0.85)
	_pist()
	# dört tribün: [merkez, uzunluk, dönüş (sahaya bakış)]
	var yanlar := [
		[Vector3(0, 0, -(Z + PAY)), 2.0 * X + 14.0, 0.0],
		[Vector3(0, 0, Z + PAY + 1.5), 2.0 * X + 14.0, PI],
		[Vector3(-(X + PAY), 0, 0), 2.0 * Z + 8.0, PI / 2],
		[Vector3(X + PAY, 0, 0), 2.0 * Z + 8.0, -PI / 2],
	]
	var koltuk_yer := []; var kisi_yer := []
	for y in yanlar:
		var t := Transform3D(Basis(Vector3.UP, y[2]), y[0])
		var L: float = y[1]
		_basamaklar(t, L, beton)
		# arka duvar ve çatı (çatı, sahaya gölge verir)
		var arka_z := -(SIRA * BASAMAK_D + 1.5)
		var ust := SIRA * BASAMAK_H + 1.5
		_kutu(t * Transform3D(Basis(), Vector3(0, ust * 0.5 + 1.0, arka_z)), Vector3(L + 4.0, ust + 2.0, 1.0), koyu)
		var cati := _kutu(t * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-7)), Vector3(0, ust + 4.2, arka_z * 0.55)), Vector3(L + 4.0, 0.5, -arka_z * 1.15), _mat(Color(0.32, 0.34, 0.38), 0.75))
		# çatı gölgesi gerçek zamanlı hesaplanmaz (istem: önceden pişirilir) → çim gölgelendiricisinde güneş açısından
		cati.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for k in range(-int(L / 2.0) + 6, int(L / 2.0) - 4, 18):   # çatı direkleri (arka sırada, görüşü kapatmaz)
			_kutu(t * Transform3D(Basis(), Vector3(k, (ust + 4.2) * 0.5, arka_z + 0.6)), Vector3(0.5, ust + 4.2, 0.5), koyu)
		# LED pano: saha kenarında, sahaya dönük
		_led(t * Transform3D(Basis(), Vector3(0, 0.5, 3.6)), L - 16.0)
		# koltuk ve taraftar yerleri
		for r in SIRA:
			var dz := -(r * BASAMAK_D + BASAMAK_D * 0.5)
			var yy := r * BASAMAK_H + BASAMAK_H
			var n := int((L - 6.0) / 0.55)
			for c in n:
				var lx := -L * 0.5 + 3.0 + c * 0.55
				var tr := t * Transform3D(Basis(), Vector3(lx, yy, dz))
				koltuk_yer.append(tr)
				kisi_yer.append([tr, r, y[2]])
	_koltuklar(koltuk_yer, ev_renk)
	_taraftarlar(kisi_yer, ev_renk, dep_renk)
	_kulubeler()
	_kameralar()
	_isik_kuleleri(beton)
	# çevre zemini (tribün altı, stadyum dışı)
	var dis := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(320, 260); dis.mesh = pm
	dis.position.y = -0.05; dis.material_override = _mat(Color(0.2, 0.21, 0.23), 1.0)
	dis.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dis)

# ───────── pist ve kenar ─────────
func _pist():
	var m := MeshInstance3D.new(); m.name = "KosuBandi"
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ic := Vector2(X + 3.0, Z + 3.0); var dis := Vector2(X + PAY - 0.2, Z + PAY - 0.2)
	# çerçeve: dış dikdörtgen - iç dikdörtgen (4 şerit)
	for q in [[Vector2(-dis.x, -dis.y), Vector2(dis.x, -ic.y)], [Vector2(-dis.x, ic.y), Vector2(dis.x, dis.y)],
			[Vector2(-dis.x, -ic.y), Vector2(-ic.x, ic.y)], [Vector2(ic.x, -ic.y), Vector2(dis.x, ic.y)]]:
		var a: Vector2 = q[0]; var b: Vector2 = q[1]
		for p in [Vector2(a.x, a.y), Vector2(b.x, a.y), Vector2(a.x, b.y), Vector2(b.x, a.y), Vector2(b.x, b.y), Vector2(a.x, b.y)]:
			st.set_normal(Vector3.UP); st.set_uv(p); st.add_vertex(Vector3(p.x, 0.012, p.y))
	m.mesh = st.commit()
	var sh := Shader.new()
	sh.code = """shader_type spatial;
varying vec2 p;
void vertex(){ p = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz; }
void fragment(){
	vec2 a = abs(p);
	float d = max(a.x - 55.5, a.y - 37.0);           // iç kenardan uzaklık
	float serit = 1.0 - smoothstep(0.03, 0.05 + fwidth(d), abs(fract(d / 1.22) - 0.5) * 1.22 - 0.55);
	vec3 c = vec3(0.55, 0.16, 0.12) * (0.92 + 0.08 * fract(sin(dot(floor(p * 9.0), vec2(12.9, 78.2))) * 43758.5));
	ALBEDO = mix(c, vec3(0.9), serit * step(0.0, d) * 0.85);
	ROUGHNESS = 0.9;
}"""
	var mt := ShaderMaterial.new(); mt.shader = sh
	m.material_override = mt; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)

func _basamaklar(t: Transform3D, L: float, mat: Material):
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in SIRA:
		var z0 := -r * BASAMAK_D; var z1 := z0 - BASAMAK_D
		var y0 := r * BASAMAK_H; var y1 := y0 + BASAMAK_H
		_dortgen(st, Vector3(-L / 2, y0, z0), Vector3(L / 2, y0, z0), Vector3(L / 2, y1, z0), Vector3(-L / 2, y1, z0), Vector3.BACK)   # dik yüz
		_dortgen(st, Vector3(-L / 2, y1, z0), Vector3(L / 2, y1, z0), Vector3(L / 2, y1, z1), Vector3(-L / 2, y1, z1), Vector3.UP)    # basamak
	# ön duvar (saha kenarı)
	_dortgen(st, Vector3(-L / 2, 0, 2.5), Vector3(L / 2, 0, 2.5), Vector3(L / 2, 1.2, 2.5), Vector3(-L / 2, 1.2, 2.5), Vector3.BACK)
	_dortgen(st, Vector3(-L / 2, 1.2, 2.5), Vector3(L / 2, 1.2, 2.5), Vector3(L / 2, 1.2, 0), Vector3(-L / 2, 1.2, 0), Vector3.UP)
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = mat; m.transform = t
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)

func _koltuklar(yerler: Array, renk: Color):
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true
	var b := BoxMesh.new(); b.size = Vector3(0.46, 0.38, 0.4); mm.mesh = b
	mm.instance_count = yerler.size()
	for i in yerler.size():
		mm.set_instance_transform(i, yerler[i] * Transform3D(Basis(), Vector3(0, 0.19, -0.12)))
		mm.set_instance_color(i, renk.darkened(0.25) if (i / 40) % 7 != 0 else Color(0.92, 0.92, 0.92))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm
	var mt := StandardMaterial3D.new(); mt.vertex_color_use_as_albedo = true; mt.roughness = 0.7
	mi.material_override = mt; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

# Taraftar: alçak çokgenli insan (gövde, baş, iki kol tek mesh). Animasyon gölgelendiricide: kişiye özel faz
# (INSTANCE_CUSTOM.r), coşku (uniform) ile zıplama; gol anında (uniform gol) kollar havaya kalkar.
func _taraftarlar(yerler: Array, ev: Color, dep: Color):
	var adet: int = {"yuksek": 9000, "orta": 6000, "dusuk": 2400}.get(Ayar.kalite, 6000)
	yerler.shuffle()
	yerler = yerler.slice(0, mini(adet, yerler.size()))
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true; mm.use_custom_data = true
	mm.mesh = _insan_mesh()
	mm.instance_count = yerler.size()
	for i in yerler.size():
		var tr: Transform3D = yerler[i][0]
		tr = tr.rotated_local(Vector3.UP, PI + randf_range(-0.25, 0.25))
		tr.basis = tr.basis.scaled(Vector3.ONE * randf_range(0.92, 1.08))
		mm.set_instance_transform(i, tr)
		var r := randf()
		var c: Color = ev if r < 0.62 else (dep if r < 0.8 else Color.from_hsv(randf(), 0.25, randf_range(0.25, 0.9)))
		mm.set_instance_color(i, c.darkened(randf_range(0.0, 0.3)))
		mm.set_instance_custom_data(i, Color(randf(), randf(), 1.0 if r < 0.62 else 0.0, 0))
	var mi := MultiMeshInstance3D.new(); mi.name = "Taraftar"; mi.multimesh = mm
	taraftar_mat = ShaderMaterial.new(); taraftar_mat.shader = load("res://dunya/taraftar.gdshader")
	mi.material_override = taraftar_mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func cosku(deger: float, gol_ev: float, gol_dep: float):
	if taraftar_mat:
		taraftar_mat.set_shader_parameter("cosku", deger)
		taraftar_mat.set_shader_parameter("gol_ev", gol_ev)
		taraftar_mat.set_shader_parameter("gol_dep", gol_dep)

func _insan_mesh() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# UV.x: 1 = kol (gol anında kalkar), UV.y: 1 = ten (baş)
	_kutu_st(st, Vector3(0, 0.55, 0), Vector3(0.36, 0.62, 0.24), Color(0, 0, 0))      # gövde
	_kutu_st(st, Vector3(0, 0.15, 0.05), Vector3(0.3, 0.3, 0.3), Color(0, 0, 0))      # bacak (oturma / ayakta)
	_kutu_st(st, Vector3(0, 1.0, 0), Vector3(0.2, 0.24, 0.22), Color(0, 1, 0))        # baş
	for s in [-1.0, 1.0]:
		_kutu_st(st, Vector3(s * 0.24, 0.62, 0), Vector3(0.1, 0.5, 0.12), Color(1, 0, 0))   # kol
	st.generate_normals()
	return st.commit()

func _kutu_st(st: SurfaceTool, c: Vector3, s: Vector3, renk: Color):
	var h := s * 0.5
	var yuzler := [[Vector3.UP, Vector3.RIGHT, Vector3.BACK], [Vector3.DOWN, Vector3.RIGHT, Vector3.FORWARD],
		[Vector3.RIGHT, Vector3.FORWARD, Vector3.UP], [Vector3.LEFT, Vector3.BACK, Vector3.UP],
		[Vector3.BACK, Vector3.RIGHT, Vector3.UP], [Vector3.FORWARD, Vector3.LEFT, Vector3.UP]]
	for y in yuzler:
		var n: Vector3 = y[0]; var u: Vector3 = y[1]; var v: Vector3 = y[2]
		var o := c + n * h
		var uu := u * h; var vv := v * h
		for p in [o - uu - vv, o + uu - vv, o + uu + vv, o - uu - vv, o + uu + vv, o - uu + vv]:
			st.set_color(Color.WHITE); st.set_uv(Vector2(renk.r, renk.g)); st.add_vertex(p)

# ───────── LED panolar (kayan reklam; içerik ileride admin panelinden) ─────────
func _led(t: Transform3D, L: float):
	if led_mat == null:
		led_mat = ShaderMaterial.new(); led_mat.shader = load("res://dunya/led.gdshader")
		led_mat.set_shader_parameter("yazi", _yazi_dokusu(["SAHA FUTBOL", "SPONSOR ALANI", "REKLAM", "İYİ MAÇLAR"]))
	var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(L, 0.9, 0.2); m.mesh = b
	m.transform = t; m.material_override = led_mat
	m.set_instance_shader_parameter("uzunluk", L)
	add_child(m)

func _yazi_dokusu(yazilar: Array) -> ImageTexture:
	# SubViewport olmadan: yazılar küçük bir görüntüye Font ile çizilir (bir kez)
	var w := 2048; var h := 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8); img.fill(Color(0.02, 0.05, 0.12))
	var f := ThemeDB.fallback_font
	var x := 20.0
	var renkler := [Color(1, 0.85, 0.1), Color(1, 1, 1), Color(0.3, 0.8, 1.0), Color(1, 0.4, 0.3)]
	var i := 0
	# Font'u görüntüye çizmek için TextLine + RenderingServer gerekir; sade yaklaşım: büyük harf blok yazı
	for y in yazilar:
		var c: Color = renkler[i % renkler.size()]
		x = _blok_yazi(img, y, x, c) + 80.0
		i += 1
	return ImageTexture.create_from_image(img)

# 5x7 blok harflerle yazı (LED panolarda piksel görünümü zaten istenen bir şey)
const HARF := {
	"A": ["01110","10001","10001","11111","10001","10001","10001"], "B": ["11110","10001","11110","10001","10001","10001","11110"],
	"C": ["01111","10000","10000","10000","10000","10000","01111"], "D": ["11110","10001","10001","10001","10001","10001","11110"],
	"E": ["11111","10000","11110","10000","10000","10000","11111"], "F": ["11111","10000","11110","10000","10000","10000","10000"],
	"G": ["01111","10000","10000","10011","10001","10001","01111"], "H": ["10001","10001","11111","10001","10001","10001","10001"],
	"I": ["11111","00100","00100","00100","00100","00100","11111"], "İ": ["00100","00000","11111","00100","00100","00100","11111"],
	"K": ["10001","10010","11100","10010","10001","10001","10001"], "L": ["10000","10000","10000","10000","10000","10000","11111"],
	"M": ["10001","11011","10101","10001","10001","10001","10001"], "N": ["10001","11001","10101","10011","10001","10001","10001"],
	"O": ["01110","10001","10001","10001","10001","10001","01110"], "P": ["11110","10001","10001","11110","10000","10000","10000"],
	"R": ["11110","10001","10001","11110","10100","10010","10001"], "S": ["01111","10000","01110","00001","00001","00001","11110"],
	"T": ["11111","00100","00100","00100","00100","00100","00100"], "U": ["10001","10001","10001","10001","10001","10001","01110"],
	"Y": ["10001","01010","00100","00100","00100","00100","00100"], "Z": ["11111","00010","00100","01000","10000","10000","11111"],
	"Ç": ["01111","10000","10000","10000","10000","01111","00100"], "Ş": ["01111","10000","01110","00001","11110","00100","01000"],
	"Ü": ["01010","00000","10001","10001","10001","10001","01110"], "Ö": ["01010","00000","01110","10001","10001","10001","01110"],
	"Ğ": ["01110","00000","01111","10000","10011","10001","01111"], " ": ["00000","00000","00000","00000","00000","00000","00000"],
}
func _blok_yazi(img: Image, s: String, x: float, c: Color) -> float:
	var px := 7
	for ch in s:
		var d: Array = HARF.get(ch, HARF[" "])
		for r in 7:
			for k in 5:
				if d[r][k] == "1":
					img.fill_rect(Rect2i(int(x) + k * px, 6 + r * px + 1, px - 1, px - 1), c)
		x += 6 * px
	return x

# ───────── kulübeler, teknik alan, kameralar ─────────
func _kulubeler():
	var cam := StandardMaterial3D.new(); cam.albedo_color = Color(0.7, 0.85, 0.95, 0.35)
	cam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; cam.roughness = 0.1
	var govde := _mat(Color(0.12, 0.13, 0.15), 0.6)
	for sx in [-1.0, 1.0]:
		var c := Vector3(sx * 12.0, 0, Z + 4.2)
		_kutu(Transform3D(Basis(), c + Vector3(0, 0.25, 0.6)), Vector3(9.0, 0.5, 1.6), govde)                 # oturma
		var tavan := _kutu(Transform3D(Basis(), c + Vector3(0, 2.1, 0.3)), Vector3(9.4, 0.08, 2.4), cam)
		tavan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_kutu(Transform3D(Basis(), c + Vector3(0, 1.05, 1.5)), Vector3(9.4, 2.1, 0.1), cam).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# teknik alan çizgisi (beyaz kesik çerçeve)
		_kutu(Transform3D(Basis(), c + Vector3(0, 0.015, -1.3)), Vector3(10.0, 0.01, 0.08), _mat(Color(0.95, 0.95, 0.95), 0.8), false)

func _kameralar():
	var siyah := _mat(Color(0.08, 0.08, 0.09), 0.4)
	for p in [Vector3(-X - 3.5, 0, 9.0), Vector3(-X - 3.5, 0, -9.0), Vector3(X + 3.5, 0, 9.0), Vector3(X + 3.5, 0, -9.0),
			Vector3(-25, 0, Z + 3.2), Vector3(25, 0, Z + 3.2)]:
		_kutu(Transform3D(Basis(), p + Vector3(0, 0.6, 0)), Vector3(0.08, 1.2, 0.08), siyah)                  # sehpa
		_kutu(Transform3D(Basis(), p + Vector3(0, 1.3, 0)), Vector3(0.35, 0.3, 0.55), siyah)                  # kamera
		# fotoğrafçı (oturan, alçak)
		_kutu(Transform3D(Basis(), p + Vector3(0.8 * signf(-p.x if absf(p.x) > X else 1.0), 0.45, 0.6)), Vector3(0.4, 0.9, 0.4), _mat(Color(0.15, 0.2, 0.3), 0.8))

# ───────── ışık kuleleri ─────────
func _isik_kuleleri(mat: Material):
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var p := Vector3(sx * (X + 22.0), 0, sz * (Z + 20.0))
			_kutu(Transform3D(Basis(), p + Vector3(0, 21, 0)), Vector3(1.0, 42, 1.0), mat)
			var bas := _kutu(Transform3D(Basis(Vector3.UP, atan2(-p.x, -p.z)), p + Vector3(0, 43, 0)), Vector3(7, 4, 0.6), _mat(Color(1, 0.98, 0.9), 0.3))
			isik_kafalari.append(bas)
			kule_yerleri.append(p + Vector3(0, 43, 0))

func gece(acik: bool):
	for k in isik_kafalari:
		var m: StandardMaterial3D = k.material_override
		m.emission_enabled = acik; m.emission = Color(1, 0.97, 0.88); m.emission_energy_multiplier = 6.0

# ───────── yardımcılar ─────────
func _mat(c: Color, p: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = p; return m

func _kutu(t: Transform3D, s: Vector3, m: Material, golge := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = s; mi.mesh = b
	mi.transform = t; mi.material_override = m
	if not golge: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi); return mi

func _dortgen(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3):
	for p in [a, b, c, a, c, d]:
		st.set_normal(n); st.add_vertex(p)
