# Antrenman modları (istem §6.4): boş stadyumda (taraftarsız), süre işlemez, faul/ofsayt yok. Sonuçlar lig tablosuna yazılmaz.
#  kontrol          · Kontrol eğitimi: yürü, koş, pas, çalım, şut, aşırtma, duran top (adım adım, toplam süre)
#  serbest_antrenman· Serbest: topla serbest çalış
#  sut_hareketli    · Şut: kanattan gelen pasa vur (10 deneme)
#  sut              · Şut isabeti: ceza sahası çevresinden 10 şut
#  serbest_vurus    · Serbest vuruş: zıplayan baraj + kaleci (10 deneme)
#  korner           · Korner: ortala, arkadaşın kafayla / sen vur (10 korner)
#  penalti          · Penaltı vuruşu (10)
#  penalti_kurtarma · Penaltı kurtarma: kaleciyi sen yönetirsin (10)
#  kafa             · Kafa vuruşu: 10 orta
#  savunma          · Savunma: gelen forvetten topu al / gol yeme (10 atak)
#  pas              · Pas isabeti: 60 sn
#  surme            · Top sürme slalomu (8 koni, süre)
#  kapi_avi         · Kapı avı: 8 kapıdan topla geç (süre)
#  hizli_surme      · Hızlı top sürme: 45 m (süre)
#  topu_koru        · Topu koru: iki rakibe karşı 20 sn
# En iyi derece cihazda tutulur (user://antrenman.json).
class_name Antrenman
extends Node

const DENEME := 10
const AD := {"kontrol": "KONTROL EĞİTİMİ", "serbest_antrenman": "SERBEST", "sut_hareketli": "ŞUT", "sut": "ŞUT İSABETİ",
	"serbest_vurus": "SERBEST VURUŞ", "korner": "KORNER", "penalti": "PENALTI", "penalti_kurtarma": "PENALTI KURTARMA",
	"kafa": "KAFA VURUŞU", "savunma": "SAVUNMA", "pas": "PAS İSABETİ", "surme": "TOP SÜRME", "kapi_avi": "KAPI AVI",
	"hizli_surme": "HIZLI TOP SÜRME", "topu_koru": "TOPU KORU"}
const DENEMELI := ["sut_hareketli", "sut", "serbest_vurus", "korner", "penalti", "penalti_kurtarma", "kafa", "savunma"]
const SURELI_DUSUK := ["kontrol", "surme", "kapi_avi", "hizli_surme"]       # puan = süre ×10, düşük iyi
const SURELI_YUKSEK := ["topu_koru"]                                       # puan = süre ×10, yüksek iyi
const KONTROL_ADIM := [
	["yuru", "Çubukla oyuncunu yürüt (10 m)"], ["kos", "KOŞ'a basılı tutup depar at"],
	["pas", "PAS'a dokun: arkadaşına pas ver"], ["calim", "Topla koşarken çubuğu bir anda ters çevir: çalım"],
	["sut", "ŞUT'a basılı tut, bırak: kaleye vur"], ["asirt", "KOŞ basılıyken ŞUT: aşırtma"],
	["duran", "Serbest vuruş: ŞUT ya da ORTA ile kullan"]]

var ana: Node3D
var mac: Mac
var mod := "serbest_antrenman"
var deneme := 0
var puan := 0
var sure := 0.0
var bitti := false
var _bekle := -1.0                   # >0: sonraki denemeye geçiş
var _vurus_sonra := -1.0             # denemede top vurulduktan sonra geçen süre
var _deneme_t := 0.0                 # deneme başından beri
var _sut0 := 0                       # deneme başındaki şut sayısı
var _isaret := ""                    # denemenin ara durumu (kafa oldu, kurtardı…)
var _koniler: Array = []
var _koni_i := 0
var _kapilar: Array = []             # [merkez, eksen(u), normal(n), [direk1, direk2]]
var _kapi_i := 0
var _onceki_poz := Vector3.ZERO
var _adim := 0                       # kontrol eğitimi adımı
var _adim_deger := 0.0
var _adim_bas := 0
var _calim_oldu := false
var _onceki_tus := {}
var _dalis := 0.0                    # penaltı kurtarma: dalış süresi (>0 dalıyor)
var _dalis_yon := 0.0
var _dalindi := false
var _onceki_top := Vector3.ZERO
var _korner_yan := 1.0
var _cizgiler: Array = []

func K() -> float: return float(mac.hy(1))                 # kullanıcının hücum yönü (x işareti)
func _kx() -> float: return K() * Ayar.SAHA_X                # hücum edilen kale çizgisi

func kur(a: Node3D, m: String):
	ana = a; mac = ana.mac; mod = m
	mac.antrenman = true
	var ev: Array = mac.takim[1]; var dep: Array = mac.takim[-1]
	# kimler kalır (kullanıcı hep 9 numara; savunmada 4)
	var kalan_ev := [9]; var kalan_dep := [0]
	match mod:
		"pas": kalan_ev = [5, 6, 7, 8, 9]; kalan_dep = []
		"serbest_antrenman": kalan_ev = [0, 9]
		"kontrol": kalan_ev = [5, 9]
		"sut_hareketli": kalan_ev = [7, 9]
		"serbest_vurus": kalan_dep = [0, 1, 2, 3, 4]
		"korner": kalan_ev = [6, 7, 8, 9]; kalan_dep = [0, 2, 3, 4]
		"penalti_kurtarma": kalan_ev = [0]; kalan_dep = [9]
		"savunma": kalan_ev = [0, 4]; kalan_dep = [9]
		"surme", "kapi_avi", "hizli_surme": kalan_dep = []
		"topu_koru": kalan_dep = [6, 7]
	for i in ev.size(): if not kalan_ev.has(i): mac._oyundan_cik(ev[i])
	for i in dep.size(): if not kalan_dep.has(i): mac._oyundan_cik(dep[i])
	mac.kontrol = ev[9] if kalan_ev.has(9) else ev[4]
	if mod == "penalti_kurtarma":
		mac.kontrol = null; mac.kaleci_elle = ev[0]
		ana.dokunmatik.etiket_ezme = {"sut": "DAL", "pas": "DAL", "orta": "DAL", "kos": "DAL"}
	if mod == "kontrol": mac.olay.connect(func(tur, _v): if tur == "calim": _calim_oldu = true)
	if ana.stadyum and ana.stadyum.has_method("bos"): ana.stadyum.bos()
	match mod:
		"surme": _koni_kur()
		"kapi_avi": _kapi_kur()
		"hizli_surme":
			_cizgi(-25.0, Color(1, 1, 1)); _cizgi(20.0, Color(1, 0.85, 0.1))
	_sonraki()
	if mod == "kontrol": ana.dokunmatik.bilgi(KONTROL_ADIM[0][1], 4.0)

func _kul() -> Futbolcu: return mac.takim[1][9]
func _savunmaci() -> Futbolcu: return mac.takim[1][4]

# topu oyuncunun önüne koyup ona verir
func _topu_ver(o: Futbolcu, p: Vector3, bak: Vector3):
	o.position = p; o.hiz = Vector3.ZERO; o.rotation.y = atan2(bak.x, bak.z)
	mac.durum = "oyun"; mac.surucu = null
	mac.top.position = p + bak.normalized() * 0.7 + Vector3(0, Top.R, 0); mac.top.vur(Vector3.ZERO)
	mac._al(o)

func _sonraki():
	_vurus_sonra = -1.0; _bekle = -1.0; _deneme_t = 0.0; _isaret = ""
	_sut0 = mac.ist[1].sut
	mac.kaleci_elde = null
	var o := _kul()
	var kx := _kx(); var k := K()
	match mod:
		"sut":
			var p := Vector3(kx - k * randf_range(17.0, 30.0), 0, randf_range(-16.0, 16.0))
			_topu_ver(o, p - Vector3(k * 0.7, 0, 0), Vector3(k, 0, 0))
			mac.takim[-1][0].position = Vector3(kx - k * 0.8, 0, 0)
		"sut_hareketli":
			var p := Vector3(kx - k * randf_range(18.0, 23.0), 0, randf_range(-7.0, 7.0))
			o.position = p; o.hiz = Vector3.ZERO; o.rotation.y = atan2(k, 0.0)
			var pasci: Futbolcu = mac.takim[1][7]
			var yan := 1.0 if randf() < 0.5 else -1.0
			var pp := Vector3(kx - k * randf_range(26.0, 34.0), 0, yan * randf_range(14.0, 22.0))
			_topu_ver(pasci, pp, p - pp)
			mac.kontrol = o
			mac._pas(pasci, p - pp, "yer")
			mac.takim[-1][0].position = Vector3(kx - k * 0.8, 0, 0)
		"serbest_vurus":
			var p := Vector3(kx - k * randf_range(19.0, 30.0), 0, randf_range(-14.0, 14.0))
			mac._duran_baslat("serbest", 1, p)
		"penalti":
			mac._duran_baslat("penalti", 1, Vector3(kx - k * 11.0, 0, 0))
		"penalti_kurtarma":
			_dalis = 0.0; _dalindi = false; _dalis_yon = 0.0
			mac._duran_baslat("penalti", -1, Vector3(-kx + k * 11.0, 0, 0))
			mac.kontrol = null
			var kl: Futbolcu = mac.takim[1][0]
			kl.position = Vector3(-kx + k * 0.5, 0, 0); kl.rotation.y = atan2(k, 0.0); kl.hiz = Vector3.ZERO
			_onceki_top = mac.top.position
			ana.dokunmatik.bilgi("Çubukla yön seç, herhangi bir tuşa bas: DAL", 1.8)
		"korner":
			_korner_yan = -_korner_yan
			mac._duran_baslat("korner", 1, Vector3(kx - k * 0.4, 0, _korner_yan * (Ayar.SAHA_Z - 0.4)))
		"kafa":
			var p := Vector3(kx - k * randf_range(7.0, 11.0), 0, randf_range(-5.0, 5.0))
			var yan := 1.0 if randf() < 0.5 else -1.0
			var c := Vector3(kx - k * randf_range(12.0, 18.0), Top.R, yan * randf_range(24.0, 28.0))
			o.position = p; o.hiz = Vector3.ZERO
			var bk := c - p; o.rotation.y = atan2(bk.x, bk.z)
			mac.durum = "oyun"; mac.surucu = null; mac._son_dokunan = null
			mac.top.position = c
			mac.top.vur(_firlat(c, p + Vector3(0, 1.72, 0), randf_range(1.15, 1.4)))
			mac.takim[-1][0].position = Vector3(kx - k * 0.8, 0, 0)
			ana.dokunmatik.bilgi("ORTA GELİYOR · Çubukla köşe seç", 1.2)
		"savunma":
			var d: Futbolcu = mac.takim[-1][9]
			var z := randf_range(-15.0, 15.0)
			_topu_ver(d, Vector3(-kx + k * randf_range(34.0, 42.0), 0, z), Vector3(-k, 0, 0))
			var sv := _savunmaci()
			sv.position = Vector3(-kx + k * randf_range(20.0, 24.0), 0, z * 0.5 + randf_range(-4.0, 4.0)); sv.hiz = Vector3.ZERO
			sv.rotation.y = atan2(k, 0.0)
			mac.kontrol = sv
			mac.takim[1][0].position = Vector3(-kx + k * 0.8, 0, 0)
		"surme":
			_koni_i = 0; sure = 0.0
			_topu_ver(o, Vector3(-30.0, 0, 0), Vector3(1, 0, 0))
			_koni_renk()
		"kapi_avi":
			_kapi_i = 0; sure = 0.0
			_topu_ver(o, Vector3(-32.0, 0, 0), Vector3(1, 0, 0))
			_onceki_poz = o.position; _kapi_renk()
		"hizli_surme":
			sure = 0.0; _isaret = "bekle"
			_topu_ver(o, Vector3(-27.5, 0, 0), Vector3(1, 0, 0))
		"topu_koru":
			sure = 0.0
			_topu_ver(o, Vector3(0, 0, 0), Vector3(1, 0, 0))
			mac.takim[-1][6].position = Vector3(8.0, 0, 5.0); mac.takim[-1][7].position = Vector3(8.0, 0, -5.0)
		"kontrol":
			_kontrol_kur()
		"pas":
			_topu_ver(o, Vector3(-2.0, 0, 0), Vector3(1, 0, 0)); sure = 0.0
		_:
			mac.durum = "oyun"; mac.surucu = null
			o.position = Vector3(-2.0, 0, 0); o.hiz = Vector3.ZERO
			mac.top.position = Vector3(0, Top.R, 0); mac.top.vur(Vector3.ZERO)

# hava direnciyle hedefe T sürede varan atış hızı (atış yöntemi: birkaç düzeltme turu)
func _firlat(bas: Vector3, hedef: Vector3, T: float) -> Vector3:
	var v := (hedef - bas) / T; v.y += 0.5 * Top.G * T
	for _i in 8:
		var p := bas; var w := v; var h := 1.0 / 60.0; var t := 0.0
		while t < T:
			var a := Vector3(0, -Top.G, 0) - Top.HAVA * w.length() * w
			w += a * h; p += w * h; t += h
		v += (hedef - p) / T
	return v

# ── kontrol eğitimi ──
func _kontrol_kur():
	var o := _kul(); var kx := _kx(); var k := K()
	_adim_deger = 0.0; _calim_oldu = false; _deneme_t = 0.0; _vurus_sonra = -1.0
	_adim_bas = mac.ist[1].pas_isabet
	var ar: Futbolcu = mac.takim[1][5]
	match KONTROL_ADIM[_adim][0]:
		"sut", "asirt":
			_topu_ver(o, Vector3(kx - k * 20.0, 0, randf_range(-5.0, 5.0)), Vector3(k, 0, 0))
		"duran":
			mac._duran_baslat("serbest", 1, Vector3(kx - k * 24.0, 0, 6.0))
		_:
			_topu_ver(o, Vector3(-k * 8.0, 0, 0), Vector3(k, 0, 0))
	ar.position = Vector3(k * 6.0, 0, 9.0); ar.hiz = Vector3.ZERO
	mac.takim[-1][0].position = Vector3(kx - k * 0.8, 0, 0)
	_onceki_poz = o.position
	_sut0 = mac.ist[1].sut

func _kontrol_adim(dt: float):
	var o := _kul()
	var tamam := false
	match KONTROL_ADIM[_adim][0]:
		"yuru":
			var d := o.position - _onceki_poz; d.y = 0; _adim_deger += d.length(); _onceki_poz = o.position
			tamam = _adim_deger >= 10.0
		"kos":
			_adim_deger = _adim_deger + dt if o.hiz.length() > 6.8 else maxf(_adim_deger - dt, 0.0)
			tamam = _adim_deger >= 0.8
		"pas": tamam = mac.ist[1].pas_isabet > _adim_bas
		"calim": tamam = _calim_oldu
		"sut": tamam = mac.ist[1].sut > _sut0
		"asirt": tamam = mac.ist[1].sut > _sut0 and mac.son_sut_tur == "asirt"
		"duran": tamam = mac.durum == "oyun" and _deneme_t > 0.3
	if KONTROL_ADIM[_adim][0] == "asirt" and mac.ist[1].sut > _sut0 and not tamam:
		_sut0 = mac.ist[1].sut; ana.dokunmatik.bilgi("Aşırtma için ŞUT'a basarken KOŞ basılı olsun", 2.0)
	if not tamam: return
	_adim += 1
	if _adim >= KONTROL_ADIM.size():
		puan = roundi(sure * 10.0); _bitir(); return
	ana.dokunmatik.bilgi("TAMAM · " + KONTROL_ADIM[_adim][1], 3.0)
	_beklet(1.4)

# ── çıkış / deneme ──
func top_cikti(gol: bool):
	if bitti or _bekle > 0.0: return
	var p := mac.top.position
	var yedin: bool = signf(p.x) == -K() and absf(p.z) < Ayar.KALE_YARI and p.y < Ayar.KALE_YUK
	match mod:
		"sut", "serbest_vurus", "penalti", "sut_hareketli", "korner":
			if gol: puan += 1
			_deneme_bitti()
		"kafa":
			if gol and _isaret == "kafa": puan += 1
			elif gol: ana.dokunmatik.bilgi("Gol sayılmaz: kafayla vurmalısın", 1.4)
			_deneme_bitti()
		"penalti_kurtarma":
			if yedin and _isaret != "kurtardi": ana.dokunmatik.bilgi("GOL", 1.0)
			elif _isaret == "kurtardi": pass
			else: ana.dokunmatik.bilgi("Dışarı", 1.0)
			_deneme_bitti()
		"savunma":
			if yedin: ana.dokunmatik.bilgi("GOL YEDİN", 1.2)
			else: puan += 1; ana.dokunmatik.bilgi("Tehlike geçti", 1.0)
			_deneme_bitti()
		"topu_koru":
			_bitir_sureli()
		"hizli_surme":
			ana.dokunmatik.bilgi("Top dışarı çıktı · yeniden", 1.2); _beklet(1.0)
		_:
			_beklet(0.8)

# top dışarıdayken tekrar tekrar çağrılmasın: kısa "bekle" duran topu
func _beklet(s: float):
	_bekle = s
	mac.durum = "duran"; mac.surucu = null
	mac.duran = {"tur": "bekle", "takim": 1, "nokta": mac.top.position, "vurucu": null, "sure": 0.0}

func _deneme_bitti():
	deneme += 1
	if deneme >= DENEME: _bitir(); return
	_beklet(1.2)

func _basildi(ad: String) -> bool:
	var g = ana.dokunmatik
	var b: bool = g.basili.get(ad, false)
	var once: bool = _onceki_tus.get(ad, false)
	_onceki_tus[ad] = b
	return b and not once

func adim(dt: float):
	if bitti: return
	var basis := {}
	for t in ["sut", "pas", "orta", "kos"]: basis[t] = _basildi(t)
	if _bekle > 0.0:
		_bekle -= dt
		if _bekle <= 0.0:
			if mod == "kontrol": _kontrol_kur()
			else: _sonraki()
		_yazi(); return
	_deneme_t += dt
	var o := _kul()
	match mod:
		"sut", "serbest_vurus", "penalti":
			if mac.durum == "oyun" and (mac.top.hiz.length() > 8.0 or _vurus_sonra >= 0.0) and mac.surucu != o:
				if _vurus_sonra < 0.0: _vurus_sonra = 0.0
				_vurus_sonra += dt
				# kaleci tuttu ya da top durdu → deneme biter
				if mac.kaleci_elde or _vurus_sonra > 5.0 or (mac.top.hiz.length() < 0.5 and _vurus_sonra > 1.0): _deneme_bitti()
		"sut_hareketli", "korner", "kafa":
			if mac.ist[1].sut > _sut0 and _vurus_sonra < 0.0:
				_vurus_sonra = 0.0
				if mac.son_sut_tur == "kafa": _isaret = "kafa"
			if _vurus_sonra >= 0.0: _vurus_sonra += dt
			var bitti_mi: bool = mac.kaleci_elde != null or (_vurus_sonra > 1.0 and mac.top.hiz.length() < 0.5) or _vurus_sonra > 5.0
			if mod == "korner" and mac.durum == "oyun" and mac.surucu and mac._takim(mac.surucu) == -1: bitti_mi = true
			if mod == "kafa" and _vurus_sonra < 0.0 and _deneme_t > 1.6 and mac.top.position.y < 0.3: bitti_mi = true   # kafa olmadı
			if _deneme_t > (14.0 if mod == "korner" else 9.0): bitti_mi = true
			if bitti_mi: _deneme_bitti()
		"penalti_kurtarma":
			_kaleci(dt, basis)
		"savunma":
			if mac.surucu and mac._takim(mac.surucu) == 1:
				puan += 1; ana.dokunmatik.bilgi("TOPU ALDIN", 1.0); _deneme_bitti()
			elif _deneme_t > 14.0:
				puan += 1; ana.dokunmatik.bilgi("Atak söndü", 1.0); _deneme_bitti()
		"pas":
			sure += dt
			puan = mac.ist[1].pas_isabet
			if sure >= 60.0: _bitir()
		"surme":
			if _koni_i < _koniler.size():
				sure += dt
				var kn: Node3D = _koniler[_koni_i]
				# koninin doğru yanından geçince (sırayla üst/alt) sıradaki koni
				if o.position.x > kn.position.x:
					var dogru := signf(o.position.z - kn.position.z) == (1.0 if _koni_i % 2 == 0 else -1.0)
					if not dogru: sure += 2.0; ana.dokunmatik.bilgi("+2 sn", 0.8)
					_koni_i += 1; _koni_renk()
					if _koni_i >= _koniler.size(): puan = roundi(sure * 10.0); _bitir()
		"kapi_avi":
			sure += dt
			var kp: Array = _kapilar[_kapi_i]
			var c: Vector3 = kp[0]; var u: Vector3 = kp[1]; var n: Vector3 = kp[2]
			var a0 := (_onceki_poz - c).dot(n); var a1 := (o.position - c).dot(n)
			if signf(a0) != signf(a1) and absf((o.position - c).dot(u)) < 1.25:
				var tp := mac.top.position - o.position; tp.y = 0
				if mac.surucu == o or tp.length() < 2.5:
					_kapi_i += 1
					if _kapi_i >= _kapilar.size(): puan = roundi(sure * 10.0); _bitir(); return
					_kapi_renk()
				else: ana.dokunmatik.bilgi("Kapıdan topla geç", 1.0)
			_onceki_poz = o.position
		"hizli_surme":
			var tp := mac.top.position - o.position; tp.y = 0
			if _isaret == "bekle":
				if o.position.x > -25.0: _isaret = ""; sure = 0.0
			else:
				sure += dt
				if o.position.x >= 20.0 and (mac.surucu == o or tp.length() < 3.0):
					puan = roundi(sure * 10.0); _bitir(); return
			_vurus_sonra = (maxf(_vurus_sonra, 0.0) + dt) if (mac.surucu != o and tp.length() > 4.0) else -1.0
			if _vurus_sonra > 1.0: ana.dokunmatik.bilgi("Top kaçtı · yeniden", 1.2); _beklet(1.0)
		"topu_koru":
			if mac.surucu and mac._takim(mac.surucu) == -1: _bitir_sureli(); return
			sure += dt
			if sure >= 20.0: sure = 20.0; _bitir_sureli(); return
		"kontrol":
			sure += dt
			_kontrol_adim(dt)
	_yazi()

func _bitir_sureli():
	puan = roundi(sure * 10.0); _bitir()

# ── penaltı kurtarma: kaleci kullanıcıda. Herhangi bir tuş = dalış (çubuk yönüne; çubuk boşsa ortada kalır) ──
func _kaleci(dt: float, basis: Dictionary):
	var kl: Futbolcu = mac.takim[1][0]
	var g = ana.dokunmatik
	var k := K()
	if not _dalindi and (basis.sut or basis.pas or basis.orta or basis.kos):
		_dalindi = true; _dalis = 0.45
		# çubuk ekrana göre: kameranın sağ / ileri yönüyle dünyaya çevrilir
		var sag: Vector3 = ana.kamera.global_transform.basis.x; sag.y = 0
		var ileri: Vector3 = -ana.kamera.global_transform.basis.z; ileri.y = 0
		var w: Vector3 = sag.normalized() * g.yon.x - ileri.normalized() * g.yon.y
		_dalis_yon = signf(w.z) if absf(w.z) > 0.3 else 0.0
		if _dalis_yon == 0.0: kl.eylem("kl_tut_1", 1.6)
		else: kl.eylem("kl_dal_1" if _dalis_yon * k < 0.0 else "kl_dal_2", 1.4)
	if _dalis > 0.0:
		_dalis -= dt
		kl.hiz = Vector3(0, 0, _dalis_yon * 7.0)
		kl.sur(kl.hiz, dt)
		kl.position.z = clampf(kl.position.z, -3.6, 3.6)
	else:
		kl.sur(Vector3.ZERO, dt)
	# top kalecinin hizasını geçti mi (iki kare arasında) → uzanabildiyse kurtarış
	var tp := mac.top.position
	if _isaret == "" and mac.durum == "oyun" and signf(_onceki_top.x - kl.position.x) != signf(tp.x - kl.position.x):
		var ulas := 1.35 if _dalindi and _dalis_yon != 0.0 and signf(tp.z - kl.position.z) == _dalis_yon else 0.95
		if absf(tp.z - kl.position.z) < ulas and tp.y < 2.45:
			_isaret = "kurtardi"; puan += 1
			mac.top.position = Vector3(kl.position.x + k * 0.3, tp.y, tp.z)
			mac.top.vur(Vector3(k * randf_range(3.0, 6.0), randf_range(1.5, 3.0), signf(tp.z - kl.position.z + 0.01) * randf_range(3.0, 6.0)))
			mac._son_dokunan = kl
			ana.dokunmatik.bilgi("KURTARDIN!", 1.2)
	if mac.kaleci_elde == kl and _isaret == "":
		_isaret = "kurtardi"; puan += 1; ana.dokunmatik.bilgi("KURTARDIN!", 1.2)
	_onceki_top = tp
	if mac.durum == "oyun":
		_vurus_sonra = maxf(_vurus_sonra, 0.0) + dt
		if (_isaret == "kurtardi" and _vurus_sonra > 1.6) or _vurus_sonra > 4.0 or (_vurus_sonra > 1.0 and mac.top.hiz.length() < 0.5):
			if _isaret != "kurtardi": ana.dokunmatik.bilgi("Kaçtı", 0.8)
			_deneme_bitti()

func _yazi():
	if not ana.dokunmatik: return
	var y := ""
	if mod in DENEMELI:
		var ne := "KURTARIŞ" if mod == "penalti_kurtarma" else ("BAŞARI" if mod == "savunma" else "GOL")
		y = "%s  %d / %d  ·  %s %d" % [AD[mod], mini(deneme + 1, DENEME), DENEME, ne, puan]
	else:
		match mod:
			"pas": y = "PAS  %d sn  ·  İSABETLİ %d" % [maxi(0, 60 - int(sure)), puan]
			"surme": y = "KONİ  %d / %d  ·  %.1f sn" % [_koni_i, _koniler.size(), sure]
			"kapi_avi": y = "KAPI  %d / %d  ·  %.1f sn" % [_kapi_i, _kapilar.size(), sure]
			"hizli_surme": y = "45 m  ·  %.1f sn" % sure if _isaret != "bekle" else "45 m  ·  çizgiyi geçince süre başlar"
			"topu_koru": y = "TOPU KORU  %.1f / 20 sn" % sure
			"kontrol": y = "EĞİTİM %d/%d  ·  %s" % [mini(_adim + 1, KONTROL_ADIM.size()), KONTROL_ADIM.size(), KONTROL_ADIM[mini(_adim, KONTROL_ADIM.size() - 1)][1]]
			_: y = "SERBEST ANTRENMAN  ·  GOL %d" % mac.skor[1]
	ana.dokunmatik.skor_yazi = y
	ana.dokunmatik.skorbord = {}

static func deger_yazi(m: String, d) -> String:
	if d == null: return ""
	if m in SURELI_DUSUK or m in SURELI_YUKSEK: return "%.1f sn" % (float(d) / 10.0)
	return str(int(d))

func _bitir():
	bitti = true
	var yol := "user://antrenman.json"
	var kayit: Dictionary = {}
	if FileAccess.file_exists(yol):
		var j = JSON.parse_string(FileAccess.get_file_as_string(yol))
		if j is Dictionary: kayit = j
	var dusuk_iyi := mod in SURELI_DUSUK
	var onceki = kayit.get(mod)
	var rekor: bool = onceki == null or (puan < onceki if dusuk_iyi else puan > onceki)
	if rekor: kayit[mod] = puan
	var f := FileAccess.open(yol, FileAccess.WRITE); f.store_string(JSON.stringify(kayit))
	var sonuc := deger_yazi(mod, puan)
	if mod in DENEMELI: sonuc += " / %d" % DENEME
	ana.antrenman_sonu(AD.get(mod, mod), sonuc, deger_yazi(mod, kayit[mod]), rekor)

# ── sahne nesneleri ──
func _koni_kur():
	var m := CylinderMesh.new(); m.top_radius = 0.02; m.bottom_radius = 0.16; m.height = 0.45
	for i in 8:
		var k := MeshInstance3D.new(); k.mesh = m
		var mt := StandardMaterial3D.new(); mt.albedo_color = Color(1, 0.45, 0.05); k.material_override = mt
		k.position = Vector3(-22.0 + i * 6.0, 0.225, 0.0)
		ana.add_child(k); _koniler.append(k)

func _koni_renk():
	for i in _koniler.size():
		var mt: StandardMaterial3D = _koniler[i].material_override
		mt.albedo_color = Color(0.2, 0.9, 0.3) if i == _koni_i else (Color(0.4, 0.4, 0.4) if i < _koni_i else Color(1, 0.45, 0.05))
		mt.emission_enabled = i == _koni_i; mt.emission = Color(0.2, 0.9, 0.3)

# 8 kapı: her biri öncekinden 10–14 m ötede, sahanın içinde; direkler gidiş yönüne dik (2,4 m aralık)
func _kapi_kur():
	var m := CylinderMesh.new(); m.top_radius = 0.05; m.bottom_radius = 0.06; m.height = 1.6
	var p := Vector3(-32.0, 0, 0); var yon := Vector3(1, 0, 0)
	for i in 8:
		var aci := randf_range(-1.0, 1.0)
		var y2 := yon.rotated(Vector3.UP, aci)
		var c := p + y2 * randf_range(10.0, 14.0)
		if absf(c.x) > 42.0 or absf(c.z) > 26.0:              # kenara yaklaştı: merkeze dön
			y2 = (Vector3(randf_range(-10, 10), 0, randf_range(-8, 8)) - p).normalized()
			c = p + y2 * randf_range(10.0, 14.0)
		var n := y2.normalized(); var u := n.cross(Vector3.UP).normalized()
		var direkler := []
		for s in [-1.2, 1.2]:
			var d := MeshInstance3D.new(); d.mesh = m
			var mt := StandardMaterial3D.new(); mt.albedo_color = Color(1, 0.45, 0.05); d.material_override = mt
			d.position = c + u * s + Vector3(0, 0.8, 0)
			ana.add_child(d); direkler.append(d)
		_kapilar.append([c, u, n, direkler])
		p = c; yon = y2

func _kapi_renk():
	for i in _kapilar.size():
		for d in _kapilar[i][3]:
			var mt: StandardMaterial3D = d.material_override
			mt.albedo_color = Color(0.2, 0.9, 0.3) if i == _kapi_i else (Color(0.35, 0.35, 0.35) if i < _kapi_i else Color(1, 0.45, 0.05))
			mt.emission_enabled = i == _kapi_i; mt.emission = Color(0.2, 0.9, 0.3)
			d.visible = i >= _kapi_i

func _cizgi(x: float, renk: Color):
	var b := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.15, 0.02, 14.0); b.mesh = bm
	var mt := StandardMaterial3D.new(); mt.albedo_color = renk; mt.emission_enabled = true; mt.emission = renk * 0.6
	b.material_override = mt; b.position = Vector3(x, 0.015, 0)
	ana.add_child(b); _cizgiler.append(b)
