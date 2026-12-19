# Top: kendi fizik entegrasyonu, sabit 60 Hz (istem §7.3). Ø 22 cm, 0,43 kg.
#   Yerçekimi · hava direnci (|v|·v) · Magnus (falso → kavis) · rüzgâr · zıplama (çimde ~0,5) · yuvarlanma sürtünmesi
#   Direk / üst direk (silindir) çarpışması · ağ (kale.gd → top_etkisi) · zemin durumu (kuru / ıslak / kar)
# Dönüş hem görsel hem fiziksel: yerde yuvarlanırken açısal hız = v / r; havada falso korunur, yavaşça söner.
class_name Top
extends Node3D

const R := 0.11
const KUTLE := 0.43
const G := 9.81
const HAVA := 0.0125            # a = -k |v| v   (≈ ½ρCdA/m)
const MAGNUS := 0.003          # a = k (ω × v)
const DIREK_R := 0.06

# zemin durumları: [sekme, yuvarlanma yavaşlaması m/s², kayma sürtünmesi]
const ZEMIN := {"kuru": [0.52, 1.2, 0.55], "islak": [0.45, 0.65, 0.3], "kar": [0.25, 3.2, 0.8]}

var hiz := Vector3.ZERO
var donus := Vector3.ZERO       # açısal hız (rad/s)
var ruzgar := Vector3.ZERO      # m/s (yatay)
var zemin := "kuru"
var kaleler := {}               # +1 / -1 → kale düğümü (ağ etkisi için)
var sahip: Node3D = null        # topu süren oyuncu (sürme modeli topu ayrıca yönetir)
var _gorsel: MeshInstance3D

signal direge_carpti(guc: float)
signal aga_girdi(yon: int)
signal yere_vurdu(guc: float)

func _ready():
	_gorsel = MeshInstance3D.new()
	var s := SphereMesh.new(); s.radius = R; s.height = R * 2.0; s.radial_segments = 32; s.rings = 16
	_gorsel.mesh = s
	var m := ShaderMaterial.new(); m.shader = load("res://dunya/top.gdshader")
	_gorsel.material_override = m
	add_child(_gorsel)
	add_child(TemasGolgesi.yeni(0.16, 0.45, true))      # her zaman görünen temas gölgesi (istem §2)
	position.y = R

func vur(v: Vector3, falso := Vector3.ZERO):
	# vuruş sesi: yüksekteki top kafa, sert vuruş şut, gerisi pas; güç hızla, uzaklık kameraya göre (Y11)
	if v.length() > 6.0 and is_inside_tree() and get_node_or_null("/root/Ses"):
		var ad := "vurus_kafa" if position.y > 1.25 else ("vurus_sut" if v.length() > 21.0 else "vurus_pas")
		get_node("/root/Ses").cal_konum(ad, clampf(v.length() / 28.0, 0.3, 1.0), position)
	hiz = v
	donus = falso
	sahip = null

func _physics_process(dt: float):
	if sahip != null: return
	adim(dt)

func adim(dt: float):
	var z: Array = ZEMIN[zemin]
	var p := position
	var v := hiz
	var havada := p.y > R + 0.005 or v.y > 0.05
	if havada:
		var bagil := v - ruzgar
		var a := Vector3(0, -G, 0) - HAVA * bagil.length() * bagil + MAGNUS * donus.cross(bagil)
		v += a * dt
		donus *= exp(-0.25 * dt)
	p += v * dt
	# zemin
	if p.y < R:
		p.y = R
		if v.y < -0.6:
			emit_signal("yere_vurdu", -v.y)
			v.y = -v.y * z[0]
			# çarpmada yatay hız ve dönüş etkileşir (kayan top döner)
			var yuvarlanma := Vector3(donus.z, 0, -donus.x) * R
			v.x = lerpf(v.x, (v.x + yuvarlanma.x) * 0.5, z[2])
			v.z = lerpf(v.z, (v.z + yuvarlanma.z) * 0.5, z[2])
		else:
			v.y = 0.0
			var yatay := Vector2(v.x, v.z)
			var hz := yatay.length()
			if hz > 0.0:
				var yeni := maxf(hz - z[1] * dt - 0.015 * hz * hz * dt, 0.0)
				yatay *= yeni / hz
				v.x = yatay.x; v.z = yatay.y
			# yerde: dönüş yuvarlanmaya oturur (görsel ve fiziksel tutarlı)
			var hedef := Vector3(v.z, 0, -v.x) / R
			donus = donus.lerp(hedef, clampf(10.0 * dt, 0.0, 1.0))
	# direkler ve üst direk
	for yon in [1, -1]:
		var kx: float = yon * Ayar.SAHA_X
		for sz in [-1.0, 1.0]:
			v = _silindir(p, v, Vector3(kx, 0, sz * Ayar.KALE_YARI), Vector3.UP, Ayar.KALE_YUK)
		v = _silindir(p, v, Vector3(kx, Ayar.KALE_YUK, -Ayar.KALE_YARI), Vector3.BACK, Ayar.KALE_YARI * 2.0)
		if kaleler.has(yon):
			var once := v
			v = kaleler[yon].top_etkisi(p, v, R)
			if once != v:
				p = kaleler[yon].son_konum
				if absf(p.x) > Ayar.SAHA_X + R: emit_signal("aga_girdi", yon)
	# silindir çarpışması konumu düzeltir (_duzeltme)
	p += _duzeltme; _duzeltme = Vector3.ZERO
	hiz = v
	position = p
	_gorsel.rotate(donus.normalized() if donus.length() > 1e-4 else Vector3.UP, donus.length() * dt)

var _duzeltme := Vector3.ZERO

# Sonlu silindir (taban a, yön e, uzunluk L) ile esnek çarpışma; direk sekmesi gerçekçi (~0,75) ve dönüş eklenir.
func _silindir(p: Vector3, v: Vector3, a: Vector3, e: Vector3, L: float) -> Vector3:
	var t := clampf((p - a).dot(e), 0.0, L)
	var en_yakin := a + e * t
	var d := p - en_yakin
	var r := R + DIREK_R
	if d.length_squared() >= r * r or d.length_squared() < 1e-8: return v
	var n := d.normalized()
	_duzeltme += n * (r - d.length())
	var vn := v.dot(n)
	if vn >= 0.0: return v
	emit_signal("direge_carpti", -vn)
	var teget := v - n * vn
	donus += n.cross(teget) / R * 0.3
	return teget * 0.85 - n * vn * 0.75

# Yerde ne kadar gideceği / t saniye sonra nerede olacağı (yapay zekâ ve pas hesabı için, basit tahmin)
func tahmin(t: float) -> Vector3:
	var p := position; var v := hiz; var w := donus
	var adim_s := 1.0 / 30.0
	var g := 0.0
	while g < t:
		if p.y > R + 0.01 or v.y > 0.05:                   # adim() ile aynı: yerçekimi, hava direnci, rüzgâr, falso (Magnus)
			var bagil := v - ruzgar
			v += (Vector3(0, -G, 0) - HAVA * bagil.length() * bagil + MAGNUS * w.cross(bagil)) * adim_s
			w *= exp(-0.25 * adim_s)
		else:
			v.y = 0.0
			var h := Vector2(v.x, v.z).length()
			if h > 0.0:
				var k := maxf(h - ZEMIN[zemin][1] * adim_s, 0.0) / h
				v.x *= k; v.z *= k
		p += v * adim_s
		if p.y < R: p.y = R; v.y = -v.y * ZEMIN[zemin][0] if v.y < -0.6 else 0.0
		g += adim_s
	return p
