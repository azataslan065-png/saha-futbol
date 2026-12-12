# Maç akışı (ilk sürüm): top sahipliği ve sürme, pas, şut, oyuncu değişimi, basit takım yapay zekâsı, kaleci,
# gol / taht dışı / yeniden başlama, süre (1'–45', 46'–90'). Kurallar, faul, ofsayt, duran toplar sonraki adımlarda.
class_name Mac
extends Node

const SURE_DAKIKA_SN := 4.0          # 1 oyun dakikası (gerçek süreyi ileride admin belirler)

var ana: Node3D
var top: Top
var takim := {1: [], -1: []}         # 1: ev (sol kale x=-52,5'i savunur, +x'e hücum), -1: deplasman
var kontrol: Futbolcu
var surucu: Futbolcu = null          # topu süren oyuncu (dokunuş modeli)
var skor := {1: 0, -1: 0}
var sure := 0.0
var durum := "baslama"               # baslama · oyun · gol · disari · bitti
var durum_sure := 1.5
var baslayan := 1
var _son_dokunus := 0.0
var _son_dokunan: Futbolcu = null
var _bekleyen_vurus := {}            # oyuncu → [kalan süre, hız, falso]
var _karar := {}                     # yapay zekâ karar zamanlayıcıları

func kur(a: Node3D, ev: Array, dep: Array, t: Top):
	ana = a; takim[1] = ev; takim[-1] = dep; top = t
	for o in ev + dep:
		o.set_meta("takim", 1 if ev.has(o) else -1)
		o.adim_atti.connect(func(sol): _adim(o, sol))
	kontrol = ev[9]
	baslama_vurusu(1)

func _takim(o) -> int: return o.get_meta("takim")
func _kaleci(o) -> bool: return takim[_takim(o)][0] == o

func baslama_vurusu(t: int):
	baslayan = t
	for tt in [1, -1]:
		for i in takim[tt].size():
			var o: Futbolcu = takim[tt][i]
			var yer: Vector3 = ana.DIZILIS[i] * Vector3(tt, 1, tt)
			yer.x = clampf(yer.x, -52.0, -1.0) if tt == 1 else clampf(yer.x, 1.0, 52.0)
			o.position = yer; o.hiz = Vector3.ZERO
			o.rotation.y = PI / 2 if tt == 1 else -PI / 2
	var b: Futbolcu = takim[t][10]
	b.position = Vector3(-0.6 * t, 0, 0.3)
	top.position = Vector3(0, Top.R, 0); top.vur(Vector3.ZERO)
	surucu = null
	if t == 1: kontrol = b
	durum = "baslama"; durum_sure = 1.2

func adim(dt: float, giris):
	match durum:
		"baslama":
			durum_sure -= dt
			if durum_sure <= 0.0: durum = "oyun"
		"gol", "disari":
			durum_sure -= dt
			if durum_sure <= 0.0:
				if durum == "gol": baslama_vurusu(-_gol_atan)
				else: _yeniden_baslat()
		"oyun":
			sure += dt
			if sure >= 90.0 * SURE_DAKIKA_SN: durum = "bitti"; giris.bilgi("MAÇ SONU", 99.0)
	_bekleyen_vuruslar(dt)
	_kullanici(dt, giris)
	_yapay_zeka(dt)
	_sahiplik(dt)
	_kurallar()
	giris.toplu = surucu == kontrol
	var dk := int(sure / SURE_DAKIKA_SN) + 1
	giris.skor_yazi = "EV  %d - %d  DEP   %d'" % [skor[1], skor[-1], mini(dk, 90)]

# ───────────── kullanıcı ─────────────
func _kullanici(dt: float, g):
	if kontrol == null: return
	var y: Vector2 = g.yon
	var istek := Vector3(y.x, 0, y.y)
	var maks := 7.9 if g.basili["kos"] else 5.6
	if durum == "baslama" and kontrol != surucu: istek = Vector3.ZERO
	var hedef := istek.normalized() * maks * minf(istek.length() * 1.15, 1.0) if istek.length() > 0.08 else Vector3.ZERO
	if kontrol.eylem_suresi > 0.0: hedef *= 0.35
	var toplu := surucu == kontrol
	if not toplu and g.basili["pas"]:     # BASKI: topa doğru otomatik yaklaşma
		var d := top.position + top.hiz * 0.3 - kontrol.position; d.y = 0
		hedef = d.normalized() * maks
	kontrol.sur(hedef, dt)
	if toplu:
		if g.birak.has("pas"): _pas(kontrol, istek if istek.length() > 0.2 else kontrol.global_transform.basis.z, false)
		elif g.birak.has("orta"): _pas(kontrol, istek if istek.length() > 0.2 else kontrol.global_transform.basis.z, true)
		elif g.birak.has("sut"): _sut(kontrol, clampf(g.birak["sut"] / 0.9, 0.15, 1.0), istek)
	else:
		if g.bas.has("orta"): _oyuncu_degistir()
		if g.bas.has("sut"): _kay(kontrol)
	g.kare_bitti()

func _oyuncu_degistir():
	var en: Futbolcu = null; var em := 1e9
	for o in takim[1]:
		if o == kontrol or _kaleci(o): continue
		var d: float = o.position.distance_to(top.position)
		if d < em: em = d; en = o
	if en: kontrol = en

# ───────────── top sahipliği ve sürme (istem §4, §7.3) ─────────────
# Top saf fiziğe bırakılmaz: sürücü topa yalnız ayağı yere bastığında (adım olayı) dokunur; dokunuş aralığı hıza
# bağlı (yürürken ~1,0 sn, koşarken ~0,5 sn, deparda ~0,7 sn ve top daha uzağa).
func _sahiplik(dt: float):
	_son_dokunus += dt
	if surucu != null:
		var d := Vector2(top.position.x - surucu.position.x, top.position.z - surucu.position.z).length()
		if d > 3.2 or top.position.y > 1.0: surucu = null
	if surucu == null and top.position.y < 0.6:
		var en: Futbolcu = null; var em := 0.85
		for o in takim[1] + takim[-1]:
			if o.eylem_suresi > 0.15: continue
			var d := Vector2(top.position.x - o.position.x, top.position.z - o.position.z).length()
			if d < em: em = d; en = o
		if en and (en != _son_dokunan or _son_dokunus > 0.35):
			surucu = en; _son_dokunan = en; _son_dokunus = 1.0
			if _takim(en) == 1 and not _kaleci(en): kontrol = en
			# ilk dokunuş: top ayağa yapışır ya da sekip kaçar (gelen top hızlıysa)
			var gelen := top.hiz.length()
			top.vur(en.hiz * 0.9 + (en.global_transform.basis.z * 0.6 if gelen > 12.0 else Vector3.ZERO))
	# rakip yakındaysa top kaptırılabilir (basit): sürücüye çok yakın rakip + şans
	if surucu != null:
		for o in takim[-_takim(surucu)]:
			if o.position.distance_to(top.position) < 0.55 and randf() < 0.04:
				surucu = o; _son_dokunan = o; top.vur(o.hiz * 0.8)
				if _takim(o) == 1: kontrol = o
				break

func _adim(o: Futbolcu, _sol: bool):
	if o != surucu or durum == "gol": return
	var v := o.hiz.length()
	var aralik := 1.0 if v < 2.5 else (0.5 if v < 6.5 else 0.7)
	if _son_dokunus < aralik * 0.85: return
	var ileri := o.hiz.normalized() if v > 0.3 else o.global_transform.basis.z
	var onunde := (top.position - o.position).dot(ileri)
	if onunde > 1.6: return                      # top zaten önde: yetişince dokun
	# dokunuş: topu, oyuncu bir sonraki dokunuşa kadar önüne yetişecek şekilde it
	var mesafe := 0.6 if v < 2.5 else (1.3 if v < 6.5 else 2.6)
	var gerek := v + (mesafe - onunde) / maxf(aralik, 0.3) + 1.2 * aralik
	top.position = Vector3(top.position.x, Top.R, top.position.z)
	top.vur(ileri * gerek)
	_son_dokunus = 0.0

# ───────────── pas, orta, şut, kayma ─────────────
func _pas(o: Futbolcu, yon: Vector3, havadan: bool):
	yon.y = 0; yon = yon.normalized()
	var en: Futbolcu = null; var ep := -1e9
	for a in takim[_takim(o)]:
		if a == o: continue
		var d: Vector3 = a.position - o.position; d.y = 0
		var uz: float = d.length()
		var puan: float = d.normalized().dot(yon) * 3.0 - uz * 0.04 - _yol_kapali(o.position, a.position, _takim(o)) * 2.5
		if havadan: puan += clampf(uz / 30.0, 0.0, 1.0)
		if puan > ep: ep = puan; en = a
	var hedef := (en.position + en.hiz * 0.6) if en else o.position + yon * 15.0
	var d := hedef - o.position; d.y = 0
	var uz := d.length()
	var v: Vector3
	if havadan:
		var sure_h := clampf(uz / 18.0, 0.7, 2.2)
		v = d / sure_h; v.y = 0.5 * Top.G * sure_h
	else:
		v = d.normalized() * clampf(sqrt(2.0 * 1.8 * uz) + 2.5, 7.0, 24.0)     # alıcının koşusu önden karşılanır
	o.eylem("pas", 1.3)
	_bekleyen_vurus[o] = [0.22, v, Vector3.ZERO]
	surucu = null

func _sut(o: Futbolcu, guc: float, istek: Vector3):
	var kale := Vector3(_takim(o) * Ayar.SAHA_X, 0, 0)
	var nisan_z := clampf(istek.z * 3.2, -3.2, 3.2) if istek.length() > 0.2 else randf_range(-2.5, 2.5)
	var hedef := kale + Vector3(0, 0, nisan_z)
	var d := hedef - o.position; d.y = 0
	var hiz := 16.0 + 14.0 * guc
	var v := d.normalized() * hiz
	v.y = hiz * (0.05 + 0.16 * guc) + d.length() * 0.06
	var falso := Vector3(0, -istek.x * 40.0 * _takim(o), 0) if absf(istek.x) > 0.3 else Vector3.ZERO
	o.eylem("sut", 1.2)
	_bekleyen_vurus[o] = [0.3, v, falso]
	surucu = null

func _kay(o: Futbolcu):
	if o.eylem_suresi > 0.0: return
	o.eylem("kay_1", 1.3)
	o.hiz = o.global_transform.basis.z * maxf(o.hiz.length(), 5.0)

func _bekleyen_vuruslar(dt: float):
	for o in _bekleyen_vurus.keys():
		var b: Array = _bekleyen_vurus[o]
		b[0] -= dt
		if b[0] <= 0.0:
			if o.position.distance_to(top.position) < 1.6:
				top.position.y = maxf(top.position.y, Top.R)
				top.vur(b[1], b[2]); _son_dokunan = o; _son_dokunus = 0.0
			_bekleyen_vurus.erase(o)

func _yol_kapali(a: Vector3, b: Vector3, t: int) -> float:
	var k := 0.0
	var ab := b - a; var l := ab.length()
	for r in takim[-t]:
		var s := clampf((r.position - a).dot(ab) / (l * l), 0.0, 1.0)
		var d: float = (a + ab * s).distance_to(r.position)
		if d < 2.0: k += 1.0 - d / 2.0
	return k

# ───────────── yapay zekâ (ilk sürüm) ─────────────
# Takım şekli topun konumuna göre bütün olarak kayar; topa en çabuk ulaşacak oyuncu basar, ikinci oyuncu kaleye
# giden yolu kapatır; topa sahip yapay zekâ oyuncusu kaleye doğru sürer, baskı altındaysa pas verir, yakınsa şut çeker.
func _yapay_zeka(dt: float):
	for t in [1, -1]:
		var bas1: Futbolcu = null; var bas2: Futbolcu = null
		var sirali: Array = takim[t].filter(func(o): return not _kaleci(o) and o != kontrol)
		sirali.sort_custom(func(a, b): return a.position.distance_to(top.position) < b.position.distance_to(top.position))
		var topa_sahip_rakip: bool = surucu != null and _takim(surucu) != t
		if sirali.size() > 0 and (surucu == null or topa_sahip_rakip): bas1 = sirali[0]
		if sirali.size() > 1 and topa_sahip_rakip: bas2 = sirali[1]
		for i in takim[t].size():
			var o: Futbolcu = takim[t][i]
			if o == kontrol: continue
			if _kaleci(o): _kaleci_ai(o, t, dt); continue
			if o == surucu: _topla_ai(o, t, dt); continue
			var hedef: Vector3
			var hiz := 5.0
			if o == bas1:
				hedef = top.position + top.hiz * 0.35          # sürücünün gideceği yer
				hiz = 7.3
			elif o == bas2:
				var kale := Vector3(-t * Ayar.SAHA_X, 0, 0)
				hedef = top.position + (kale - top.position).normalized() * 4.0
				hiz = 6.5
			else:
				hedef = _bolge(i, t)
			var d := hedef - o.position; d.y = 0
			var istek := d.normalized() * minf(d.length() * 1.5, hiz) if d.length() > 0.4 else Vector3.ZERO
			if durum == "baslama": istek = Vector3.ZERO
			o.sur(istek, dt)
			if istek == Vector3.ZERO:
				var b := top.position - o.position
				o.rotation.y = lerp_angle(o.rotation.y, atan2(b.x, b.z), clampf(4.0 * dt, 0.0, 1.0))

func _bolge(i: int, t: int) -> Vector3:
	var taban: Vector3 = ana.DIZILIS[i] * Vector3(t, 1, t)
	var kay := clampf(top.position.x * 0.55, -28.0, 28.0)
	var hucum := surucu != null and _takim(surucu) == t
	var ileri := (8.0 if hucum else -4.0) * t
	var p := Vector3(taban.x + kay + ileri, 0, taban.z * (1.15 if hucum else 0.85) + top.position.z * 0.25)
	p.x = clampf(p.x, -50.0, 50.0); p.z = clampf(p.z, -32.0, 32.0)
	return p

func _topla_ai(o: Futbolcu, t: int, dt: float):
	var k := o.get_instance_id()
	_karar[k] = _karar.get(k, 0.0) - dt
	var kale := Vector3(t * Ayar.SAHA_X, 0, 0)
	var d := kale - o.position; d.y = 0
	var baski := 99.0
	for r in takim[-t]: baski = minf(baski, r.position.distance_to(o.position))
	if _karar[k] <= 0.0:
		_karar[k] = randf_range(0.2, 0.5)
		if d.length() < 22.0 and randf() < 0.6:
			_sut(o, randf_range(0.5, 0.95), Vector3(0, 0, randf_range(-1, 1))); return
		if baski < 2.5 and randf() < 0.55:
			_pas(o, d.normalized().rotated(Vector3.UP, randf_range(-1.2, 1.2)), false); return
	var yon := d.normalized()
	for r in takim[-t]:
		var rd: Vector3 = o.position - r.position; rd.y = 0
		if rd.length() < 4.0: yon += rd.normalized() * (4.0 - rd.length()) * 0.25
	o.sur(yon.normalized() * 5.4, dt)

func _kaleci_ai(o: Futbolcu, t: int, dt: float):
	var kale := Vector3(-t * Ayar.SAHA_X, 0, 0)
	# açıyı kapat: kale ile top arasındaki doğruda, mesafeye göre 1–5 m önde
	var hedef := kale + (top.position - kale).normalized() * clampf(top.position.distance_to(kale) * 0.12, 1.0, 5.0)
	hedef.y = 0
	# şut geliyor mu: top kaleye doğru hızlı → çizgiye varış noktasına plonjon
	var v := top.hiz
	if surucu == null and signf(v.x) == signf(kale.x) and absf(v.x) > 9.0 and o.eylem_suresi <= 0.0:
		var tt := (kale.x - top.position.x) / v.x
		if tt > 0.0 and tt < 1.0:
			var varis := top.position + v * tt
			if absf(varis.z) < Ayar.KALE_YARI + 1.0:
				var yan := varis.z - o.position.z
				if absf(yan) > 1.0:
					o.eylem("kl_dal_1" if yan * t < 0.0 else "kl_dal_2", 1.4)
					o.hiz = Vector3(0, 0, signf(yan) * minf(absf(yan) / 0.45, 7.0))
				else:
					o.eylem("kl_tut_1", 1.6)
				# kurtarış: erişilebilir ve şut çok sert/köşe değilse top tutulur ya da çelinir
				if absf(yan) < 3.2 and randf() < (0.85 if top.hiz.length() < 24.0 else 0.55):
					_bekleyen_vurus[o] = [tt * 0.9, Vector3(-signf(kale.x) * 4.0, 1.5, signf(yan) * 3.0) if top.hiz.length() > 20.0 else Vector3.ZERO, Vector3.ZERO]
	var d := hedef - o.position; d.y = 0
	o.sur(d.normalized() * minf(d.length() * 2.0, 5.0) if d.length() > 0.2 else Vector3.ZERO, dt)
	if d.length() <= 0.2:
		var b := top.position - o.position
		o.rotation.y = lerp_angle(o.rotation.y, atan2(b.x, b.z), clampf(4.0 * dt, 0.0, 1.0))

# ───────────── kurallar (ilk sürüm) ─────────────
var _gol_atan := 1
func _kurallar():
	if durum != "oyun": return
	var p := top.position
	if absf(p.x) > Ayar.SAHA_X + Top.R:
		if absf(p.z) < Ayar.KALE_YARI and p.y < Ayar.KALE_YUK:
			_gol_atan = 1 if p.x > 0 else -1
			skor[_gol_atan] += 1
			durum = "gol"; durum_sure = 3.0; surucu = null
			ana.dokunmatik.bilgi("GOOOL!", 2.5)
			return
		durum = "disari"; durum_sure = 1.5; surucu = null
		var savunan := -int(signf(p.x))          # x>0 kalesini deplasman (-1) savunur
		var korner := _son_dokunan != null and _takim(_son_dokunan) == savunan
		ana.dokunmatik.bilgi("KORNER" if korner else "KALE VURUŞU", 1.4)
	elif absf(p.z) > Ayar.SAHA_Z + Top.R:
		durum = "disari"; durum_sure = 1.2; surucu = null
		ana.dokunmatik.bilgi("TAÇ", 1.2)

# Basit yeniden başlatma (duran toplar sonraki adımda): top saha içine, en yakın oyuncunun önüne
func _yeniden_baslat():
	var p := top.position
	p.x = clampf(p.x, -Ayar.SAHA_X + 1.0, Ayar.SAHA_X - 1.0); p.z = clampf(p.z, -Ayar.SAHA_Z + 0.5, Ayar.SAHA_Z - 0.5)
	top.position = Vector3(p.x, Top.R, p.z); top.vur(Vector3.ZERO)
	durum = "oyun"
