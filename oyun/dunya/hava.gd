# Hava (yeniden, ayrıntılı): 9 hava türü, saat, rüzgâr seçimi; gök (bulut kaplaması, koyuluk), sis, yağış
# (yoğunluk, rüzgârla eğim, sıçrama), fırtınada şimşek ve gök gürültüsü, zemin (ıslaklık, maç boyunca biriken kar ve
# karda oyuncu / top izleri). Oyun etkisi: ıslakta top kayar ve oyuncu yavaş durur; karda top ağır, zıplama az; sert
# rüzgâr topu sürükler; sisli havada uzak görüş azalır. Parçacıklar kamerayı izleyen bir kutuda üretilir (ucuz).
extends Node3D

# bulut: kaplama · koyu: bulut koyuluğu · sis: yoğunluk · yagis: "" / yagmur / kar · yogun: yağış çarpanı
# islak: zemin ıslaklığı · kar: [başlangıç, maç sonu] · ruzgar: [en az, en çok] m/sn · simsek: fırtına
const HAVALAR := {
	"acik":      {"ad": "Açık, güneşli", "bulut": 0.08, "koyu": 0.0, "sis": 0.0, "yagis": "", "yogun": 0.0, "islak": 0.0, "kar": [0.0, 0.0], "ruzgar": [0.0, 3.0]},
	"parcali":   {"ad": "Parçalı bulutlu", "bulut": 0.45, "koyu": 0.05, "sis": 0.0, "yagis": "", "yogun": 0.0, "islak": 0.0, "kar": [0.0, 0.0], "ruzgar": [1.0, 4.0]},
	"kapali":    {"ad": "Kapalı", "bulut": 0.92, "koyu": 0.25, "sis": 0.0, "yagis": "", "yogun": 0.0, "islak": 0.1, "kar": [0.0, 0.0], "ruzgar": [1.0, 5.0]},
	"sisli":     {"ad": "Sisli", "bulut": 0.85, "koyu": 0.15, "sis": 0.0075, "yagis": "", "yogun": 0.0, "islak": 0.25, "kar": [0.0, 0.0], "ruzgar": [0.0, 1.5]},
	"ciseleme":  {"ad": "Çiseleyen yağmur", "bulut": 0.9, "koyu": 0.3, "sis": 0.0015, "yagis": "yagmur", "yogun": 0.35, "islak": 0.5, "kar": [0.0, 0.0], "ruzgar": [0.5, 3.0]},
	"yagmur":    {"ad": "Sağanak yağmur", "bulut": 1.0, "koyu": 0.5, "sis": 0.0025, "yagis": "yagmur", "yogun": 1.0, "islak": 0.85, "kar": [0.0, 0.0], "ruzgar": [2.0, 6.0]},
	"firtina":   {"ad": "Fırtına (şimşekli)", "bulut": 1.0, "koyu": 0.75, "sis": 0.003, "yagis": "yagmur", "yogun": 1.6, "islak": 1.0, "kar": [0.0, 0.0], "ruzgar": [6.0, 11.0], "simsek": true},
	"hafif_kar": {"ad": "Hafif kar", "bulut": 0.9, "koyu": 0.2, "sis": 0.0015, "yagis": "kar", "yogun": 0.4, "islak": 0.0, "kar": [0.25, 0.6], "ruzgar": [0.0, 2.5]},
	"kar":       {"ad": "Yoğun kar", "bulut": 1.0, "koyu": 0.3, "sis": 0.0045, "yagis": "kar", "yogun": 1.0, "islak": 0.0, "kar": [0.55, 0.95], "ruzgar": [1.0, 4.0]},
}
const ESKI := {"gunesli": "acik", "bulutlu": "kapali"}          # eski kayıtlar
const RUZGARLAR := {"rastgele": [], "yok": [0.0, 0.3], "hafif": [1.0, 3.0], "orta": [3.0, 6.0], "sert": [6.0, 10.0]}

static func tur_coz(t: String) -> String:
	t = ESKI.get(t, t)
	if t == "" or t == "rastgele" or not HAVALAR.has(t):
		var l := ["acik", "acik", "parcali", "parcali", "kapali", "sisli", "ciseleme", "yagmur", "firtina", "hafif_kar", "kar"]
		return l[randi() % l.size()]
	return t

# anlatım (spiker kayıtları dört ana hava için): yeni türler en yakın kayda
static func anlatim_turu(t: String) -> String:
	return {"acik": "gunesli", "parcali": "gunesli", "kapali": "bulutlu", "sisli": "bulutlu", "ciseleme": "yagmur", "yagmur": "yagmur",
		"firtina": "yagmur", "hafif_kar": "kar", "kar": "kar"}.get(t, "gunesli")

# ───── Maç içinde yavaş yavaş değişen hava (2026-12-19) ─────
# Hava bir anda değişmez, aşama aşama geçer: açıkken önce bulutlar gelir, gök kapanır, sonra çisenti başlar, giderek
# sağanağa (ve fırtınaya) döner; yağmurluysa tersi (yağış hafifler, kesilir, bulutlar dağılır). Kar ve sis için de
# aynı: kapalı gökten hafif kar, yoğun kara; sis yavaşça kalkar. Her aşama birkaç oyun dakikasında, bütün değerler
# (bulut, koyuluk, sis, yağış yoğunluğu, ıslaklık, rüzgâr) yumuşakça geçer. Seçim: Maç ayarları → Hava değişimi.
const ZINCIR := ["acik", "parcali", "kapali", "ciseleme", "yagmur", "firtina"]
const KAR_ZINCIR := ["parcali", "kapali", "hafif_kar", "kar"]
var plan: Array = []              # [{tur, bas (dk), sure (dk)}]
var _p := {}                      # şu anki sürekli değerler
var _p0 := {}                     # planın başındaki değerler
var _kar_birikim := 0.0
var _yagmur_en := 0.0; var _kar_en := 0.0
var _kar_parcacik: GPUParticles3D
var _hava_t := 0.0
var _top: Top
var _son_dk := -1.0

static func _degerler(t: String) -> Dictionary:
	var h: Dictionary = HAVALAR[t]
	return {"bulut": h.bulut, "koyu": h.koyu, "sis": h.sis, "islak": h.islak,
		"yagmur": h.yogun if h.yagis == "yagmur" else 0.0, "kar": h.yogun if h.yagis == "kar" else 0.0,
		"ruzgar": (float(h.ruzgar[0]) + float(h.ruzgar[1])) * 0.5}

func _plan_kur(secim: String):
	plan = []
	if Ayar.mac.get("hava_plan") is Array:            # hazır plan (test / yönetim)
		for a in Ayar.mac.hava_plan: if HAVALAR.has(str(a.get("tur", ""))): plan.append({"tur": str(a.tur), "bas": float(a.bas), "sure": float(a.sure)})
		return
	if secim == "sabit" or (secim != "degisken" and randf() > 0.4): return
	var yol: Array = []
	if tur == "sisli":
		yol = ["kapali", "parcali"] if randf() < 0.6 else ["kapali", "ciseleme"]
	elif tur in ["hafif_kar", "kar"] or (tur == "kapali" and randf() < 0.3):
		var i := KAR_ZINCIR.find(tur)
		var yon := 1 if i <= 1 else (-1 if i == 3 else (1 if randf() < 0.5 else -1))
		var j := i + yon
		while j >= 0 and j < KAR_ZINCIR.size() and yol.size() < 3:
			yol.append(KAR_ZINCIR[j]); j += yon
	else:
		var i := ZINCIR.find(tur)
		var yon := 1 if i <= 1 else (-1 if i >= 4 else (1 if randf() < 0.5 else -1))
		var adim := randi_range(2, 4)
		var j := i + yon
		while j >= 0 and j < ZINCIR.size() and yol.size() < adim:
			if ZINCIR[j] == "firtina" and randf() < 0.6: break      # fırtınaya her zaman varmasın
			yol.append(ZINCIR[j]); j += yon
	var dk := randf_range(8.0, 40.0)
	for t in yol:
		var sure := randf_range(5.0, 9.0)
		if dk + sure > 92.0: break
		plan.append({"tur": t, "bas": dk, "sure": sure})
		dk += sure + randf_range(2.0, 7.0)

var tur := "acik"
var ayar := {}
var ruzgar := Vector3.ZERO
var _parcacik: GPUParticles3D
var _sicrama: GPUParticles3D
var kamera: Camera3D
var _isik
var _zemin: ShaderMaterial
var _ana: Node
var _simsek_t := 0.0
var _simsek_sira := []
# kar izleri: saha (128 × 80 m) üstünde 256 × 160 görüntü; oyuncular ve top koyu iz bırakır
var _iz_img: Image
var _iz_tex: ImageTexture
var _iz_t := 0.0
var _kar_t := 0.0

func kur(t: String, zemin_mat: ShaderMaterial, isik, top: Top, kam: Camera3D, ruzgar_secim := "rastgele", degisim := "sabit"):
	tur = tur_coz(t); ayar = HAVALAR[tur]; kamera = kam; _isik = isik; _zemin = zemin_mat
	_ana = get_parent(); _top = top
	_plan_kur(degisim)
	var ar: Array = RUZGARLAR.get(ruzgar_secim, [])
	if ar.is_empty(): ar = ayar.ruzgar
	var aci := randf() * TAU
	ruzgar = Vector3(cos(aci), 0, sin(aci)) * randf_range(ar[0], ar[1])
	if top: top.ruzgar = ruzgar
	var kar0: float = ayar.kar[0]
	zemin_mat.set_shader_parameter("islak", ayar.islak)
	zemin_mat.set_shader_parameter("kar", kar0)
	var zemin := "islak" if ayar.islak >= 0.45 else ("kar" if kar0 >= 0.25 else "kuru")
	if top: top.zemin = zemin
	Futbolcu.zemin = zemin
	isik.hava_uygula(ayar.bulut, ayar.koyu, ayar.sis, Vector2(ruzgar.x, ruzgar.z).normalized() * (0.4 + ruzgar.length() * 0.15) if ruzgar.length() > 0.1 else Vector2(0.3, 0.1))
	var kalite_c := 1.0 if Ayar.kalite != "dusuk" else 0.35
	# yağış sistemleri: planda en yoğun yağış için kurulur, anlık yoğunluk amount_ratio ile
	_p = _degerler(tur); _p0 = _p.duplicate()
	_yagmur_en = float(_p.yagmur); _kar_en = float(_p.kar)
	for a in plan:
		var d := _degerler(a.tur); _yagmur_en = maxf(_yagmur_en, d.yagmur); _kar_en = maxf(_kar_en, d.kar)
	if _yagmur_en > 0.0: _yagis(int(5500 * _yagmur_en * kalite_c), "yagmur", _yagmur_en)
	if _kar_en > 0.0: _yagis(int(4200 * _kar_en * kalite_c), "kar", _kar_en)
	_oran_uygula()
	_kar_birikim = kar0
	if kar0 > 0.0 or _kar_en > 0.0:
		_iz_img = Image.create(256, 160, false, Image.FORMAT_L8); _iz_img.fill(Color(0, 0, 0))
		_iz_tex = ImageTexture.create_from_image(_iz_img)
		zemin_mat.set_shader_parameter("iz", _iz_tex)
	if ayar.get("simsek", false): _simsek_t = randf_range(4.0, 9.0)

func _yagis(adet: int, tip := "", yogun := -1.0):
	var yagmur: bool = (ayar.yagis == "yagmur") if tip == "" else tip == "yagmur"
	var yg: float = ayar.yogun if yogun < 0.0 else yogun
	var p := GPUParticles3D.new(); p.name = "Yagis"
	p.amount = maxi(adet, 50); p.lifetime = 1.2 if yagmur else 5.0
	p.visibility_aabb = AABB(Vector3(-40, -30, -40), Vector3(80, 60, 80))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(35, 1, 30)
	m.direction = Vector3(ruzgar.x * 0.06, -1, ruzgar.z * 0.06)
	m.spread = 3.0 if yagmur else 25.0
	m.initial_velocity_min = (20.0 if yg < 0.5 else 22.0) if yagmur else 1.0
	m.initial_velocity_max = (23.0 if yg < 0.5 else 27.0) if yagmur else 2.0
	m.gravity = Vector3(ruzgar.x * 0.7, -9.8 if yagmur else -0.6, ruzgar.z * 0.7)
	if not yagmur: m.turbulence_enabled = true; m.turbulence_noise_strength = 1.5 + ruzgar.length() * 0.2
	m.scale_min = 0.7; m.scale_max = 1.3
	p.process_material = m
	var q := QuadMesh.new()
	q.size = (Vector2(0.012, 0.45) if yg < 0.5 else Vector2(0.016, 0.75)) if yagmur else Vector2(0.06, 0.06)
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.albedo_color = Color(0.8, 0.85, 0.95, 0.28 if yg < 0.5 else 0.38) if yagmur else Color(1, 1, 1, 0.9)
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y if yagmur else BaseMaterial3D.BILLBOARD_ENABLED
	q.material = mt
	p.draw_pass_1 = q
	add_child(p)
	if yagmur: _parcacik = p
	else: _kar_parcacik = p
	if yagmur:
		# su sıçraması: zeminde kısa ömürlü küçük damlalar
		var s := GPUParticles3D.new(); s.amount = maxi(adet / 4, 20); s.lifetime = 0.25
		s.visibility_aabb = AABB(Vector3(-40, -2, -40), Vector3(80, 4, 80))
		var sm := ParticleProcessMaterial.new()
		sm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; sm.emission_box_extents = Vector3(35, 0, 30)
		sm.direction = Vector3.UP; sm.spread = 60.0; sm.initial_velocity_min = 0.6; sm.initial_velocity_max = 1.2
		sm.gravity = Vector3(0, -6, 0); sm.scale_min = 0.5; sm.scale_max = 1.0
		s.process_material = sm
		var sq := QuadMesh.new(); sq.size = Vector2(0.04, 0.04); sq.material = mt
		s.draw_pass_1 = sq
		add_child(s); _sicrama = s

func _process(dt):
	if kamera == null: return
	var c := kamera.global_position
	var hedef := Vector3(c.x * 0.6, 22.0, c.z * 0.3 - 10.0)
	if _parcacik: _parcacik.global_position = hedef
	if _kar_parcacik: _kar_parcacik.global_position = hedef
	if _sicrama: _sicrama.global_position = Vector3(hedef.x, 0.02, hedef.z)
	if not plan.is_empty():
		_hava_t -= dt
		if _hava_t <= 0.0: _hava_t = 0.25; _gecis()
	if ayar.get("simsek", false) or (tur == "firtina"): _simsek(dt)
	if _iz_img: _kar(dt)

# maç dakikası (kesirli): plan bu zamana göre ilerler
func _dk() -> float:
	var m = _ana.get("mac") if _ana else null
	if m == null or m.SURE_DAKIKA_SN <= 0.0: return 0.0
	return m.sure / m.SURE_DAKIKA_SN + m.devre_tabani(m.devre)

func _gecis():
	var dk := _dk()
	var onceki := _p0; var hedef := _p0; var oran := 0.0
	var aktif_tur := ""
	for a in plan:
		if dk < float(a.bas): break
		onceki = hedef; hedef = _degerler(a.tur)
		oran = clampf((dk - float(a.bas)) / float(a.sure), 0.0, 1.0)
		if oran >= 0.5: aktif_tur = a.tur
		elif aktif_tur == "": aktif_tur = tur
	if aktif_tur == "": return                         # ilk aşama henüz başlamadı
	var yeni := {}
	var e := oran * oran * (3.0 - 2.0 * oran)          # yumuşak geçiş
	for k in hedef: yeni[k] = lerpf(float(onceki[k]), float(hedef[k]), e)
	# yağış bulutlardan sonra gelsin, bulutlar yağış kesildikten sonra dağılsın: yağış geçişi aşamanın ikinci yarısında
	# başlar (artarken) ya da ilk yarısında biter (azalırken)
	for k in ["yagmur", "kar"]:
		var a0 := float(onceki[k]); var a1 := float(hedef[k])
		var r := clampf((oran - 0.35) / 0.65, 0.0, 1.0) if a1 > a0 else clampf(oran / 0.65, 0.0, 1.0)
		yeni[k] = lerpf(a0, a1, r * r * (3.0 - 2.0 * r))
	for k in ["bulut", "koyu"]:
		if float(hedef[k]) < float(onceki[k]):
			var r2 := clampf((oran - 0.3) / 0.7, 0.0, 1.0)
			yeni[k] = lerpf(float(onceki[k]), float(hedef[k]), r2 * r2 * (3.0 - 2.0 * r2))
	var degisti := false
	for k in yeni: if absf(float(yeni[k]) - float(_p.get(k, 0.0))) > 0.002: degisti = true
	if not degisti: return
	_p = yeni
	if aktif_tur != tur:
		tur = aktif_tur; ayar = HAVALAR[tur]
		if _simsek_t <= 0.0 and tur == "firtina": _simsek_t = randf_range(3.0, 8.0)
	# rüzgâr gücü aşamaya göre
	if ruzgar.length() > 0.05: ruzgar = ruzgar.normalized() * lerpf(ruzgar.length(), float(_p.ruzgar), 0.02)
	if _top: _top.ruzgar = ruzgar
	_isik.hava_uygula(_p.bulut, _p.koyu, _p.sis, Vector2(ruzgar.x, ruzgar.z).normalized() * (0.4 + ruzgar.length() * 0.15) if ruzgar.length() > 0.1 else Vector2(0.3, 0.1))
	_zemin.set_shader_parameter("islak", _p.islak)
	_oran_uygula()
	var zm := "islak" if float(_p.islak) >= 0.45 else ("kar" if _kar_birikim >= 0.25 else "kuru")
	if _top: _top.zemin = zm
	Futbolcu.zemin = zm

func _oran_uygula():
	if _parcacik:
		var r := clampf(float(_p.get("yagmur", 0.0)) / maxf(_yagmur_en, 0.01), 0.0, 1.0)
		_parcacik.amount_ratio = r; _parcacik.emitting = r > 0.01
		if _sicrama: _sicrama.amount_ratio = r; _sicrama.emitting = r > 0.05
	if _kar_parcacik:
		var r2 := clampf(float(_p.get("kar", 0.0)) / maxf(_kar_en, 0.01), 0.0, 1.0)
		_kar_parcacik.amount_ratio = r2; _kar_parcacik.emitting = r2 > 0.01

# fırtına: 8–20 sn arayla bir ya da iki parlama; gök gürültüsü uzaklığa göre 0,4–2,5 sn sonra
func _simsek(dt: float):
	_simsek_t -= dt
	if _simsek_t <= 0.0:
		_simsek_t = randf_range(8.0, 20.0)
		var t0 := 0.0
		_simsek_sira = [[t0, 0.9], [t0 + 0.07, 0.0], [t0 + 0.16, 0.6 if randf() < 0.7 else 0.0], [t0 + 0.24, 0.0]]
		var gecik := randf_range(0.4, 2.5)
		get_tree().create_timer(gecik, false).timeout.connect(func(): Ses.cal("gok_gurultusu", clampf(1.2 - gecik * 0.3, 0.35, 1.0)))
		_simsek_sira = _simsek_sira.map(func(x): return [Time.get_ticks_msec() / 1000.0 + x[0], x[1]])
	var simdi := Time.get_ticks_msec() / 1000.0
	while _simsek_sira.size() > 0 and simdi >= float(_simsek_sira[0][0]):
		_isik.simsek(float(_simsek_sira[0][1]))
		_simsek_sira.pop_front()

# kar: maç ilerledikçe birikir; oyuncular ve top 0,2 sn'de bir iz bırakır (iz yavaşça yeniden karla örtülür)
func _kar(dt: float):
	_kar_t += dt
	_iz_t -= dt
	if _iz_t > 0.0: return
	_iz_t = 0.2
	var m = _ana.get("mac")
	# kar birikimi: yağarken (yoğunluğa göre) artar, durunca yavaşça erir
	var dk := _dk()
	if _son_dk >= 0.0 and dk > _son_dk:
		var ddk := dk - _son_dk
		var yk := float(_p.get("kar", 0.0))
		if yk > 0.01: _kar_birikim = minf(_kar_birikim + ddk * yk * 0.0065, 0.95)
		else: _kar_birikim = maxf(_kar_birikim - ddk * 0.004, 0.0)
	_son_dk = dk
	_zemin.set_shader_parameter("kar", _kar_birikim)
	var noktalar := []
	if m:
		for t in [1, -1]: for o in m.takim[t]: if is_instance_valid(o) and o.visible: noktalar.append([o.position, 0.55])
		if m.top: noktalar.append([m.top.position, 0.3 if m.top.position.y < 0.3 else 0.0])
	for n in noktalar:
		var p: Vector3 = n[0]; var r: float = n[1]
		if r <= 0.0: continue
		var px := int((p.x + 64.0) / 128.0 * 256.0); var pz := int((p.z + 40.0) / 80.0 * 160.0)
		var rp := maxi(1, int(r * 2.0))
		for dx in range(-rp, rp + 1):
			for dz in range(-rp, rp + 1):
				var x := px + dx; var z := pz + dz
				if x < 0 or z < 0 or x >= 256 or z >= 160 or dx * dx + dz * dz > rp * rp: continue
				var v := _iz_img.get_pixel(x, z).r
				_iz_img.set_pixel(x, z, Color(minf(v + 0.35, 1.0), 0, 0))
	# yağan kar izleri yavaşça örter (her 0,2 sn %1)
	if int(_kar_t * 5.0) % 25 == 0 and float(_p.get("kar", 0.0)) > 0.0:
		_iz_img.adjust_bcs(0.97, 1.0, 1.0)
	_iz_tex.update(_iz_img)
