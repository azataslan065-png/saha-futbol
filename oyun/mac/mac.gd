# Maç akışı (istem §7.4, §7.5): top sahipliği ve sürme, pas / ara pas / orta / şut / kayma, oyuncu değişimi,
# takım yapay zekâsı, kaleci; faul (zamanlama ve açıya göre), sarı / kırmızı / ikinci sarıdan kırmızı, avantaj,
# ofsayt (yardımcı hakem bayrağı), duran toplar (serbest vuruş + baraj, korner, penaltı, taç, kale vuruşu),
# süre 1'–45' ve 46'–90', devreye ayrı uzatma, devre arasında taraf değişimi, istatistikler.
class_name Mac
extends Node

var SURE_DAKIKA_SN := 4.0            # 1 oyun dakikası kaç gerçek saniye (gerçek süreyi ileride admin belirler)

var ana: Node3D
var top: Top
var takim := {1: [], -1: []}         # 1: ev, -1: deplasman
var kontrol: Futbolcu
# Çevrimiçi arkadaş maçı (ev sahibi cihaz): misafirin kontrol ettiği DEP oyuncusu ve uzaktan gelen tuşlar
var kontrol_dep: Futbolcu = null
var uzak_giris = null                 # AgGiris (yon, basili, bas, birak, cift)
var surucu: Futbolcu = null
var skor := {1: 0, -1: 0}
var sure := 0.0                      # oyun süresi (sn), devre içinde
var devre := 1
var uzatma := {1: 0, 2: 0, 3: 0, 4: 0}   # dakika (3–4: kupa uzatma devreleri)
var kupa := false                     # kupa maçı: beraberlikte uzatma (2×15) ve penaltılar
var penalti := []                     # penaltı atışları sonucu [ev, dep] (varsa)
var _olu_sure := 0.0                 # topun oyun dışı kaldığı süre (uzatma hesabı)
var durum := "baslama"               # baslama · oyun · gol · duran · devre_arasi · bitti
var durum_sure := 1.5
var _gol_atan := 1
var _son_dokunan: Futbolcu = null
var _son_dokunus := 0.0
var _bekleyen_vurus := {}            # oyuncu → [kalan, hız, falso, tür]
var _karar := {}
var _ofsayt_aday: Futbolcu = null    # son pasta ofsayt konumundaki alıcı
var _alici: Futbolcu = null          # pası karşılamaya koşan oyuncu
var _alici_sure := 0.0
var _pas_yolda := false
var _ofs_hata := {}
var _pas_gecen := 0.0
var _pas_teshis := {}             # simülasyon teşhisi (boşsa kapalı)
var kaleci_elde: Futbolcu = null      # top kalecinin elinde (rakip alamaz, kaleci elle oynar ya da uzun vurur)
var _avantaj := 0.0                  # >0: avantaj sürüyor (kalan sn)
var _avantaj_faul := {}
var yapay_ev := false                # true: ev takımını da yapay zekâ oynar (simülasyon)
var ist := {1: {}, -1: {}}           # istatistikler
var olaylar: Array = []              # [dakika, tür, takım, oyuncu adı]

# Duran top
var duran := {}                      # {tur, takim, nokta, vurucu, sure}

signal olay(tur: String, veri: Dictionary)
# Anlatım olayları (spiker/yorumcu için; maç kaydına, skorborda girmez): basla, ikinci, uzatma, sut, kafa, kurtaris, kacti,
# korner, kornerOnce, serbest, serbestOnce, penalti, penaltiOnce, tac, kale, kapma, kayma, avantaj
signal anlatim(tur: String, veri: Dictionary)
var _son_sut := {"t": -99.0, "takim": 0}
var _oyun_t := 0.0
# Oyuncu puanı (istem §7.8): olay katkılarının toplamı; maç sonunda 6,0 tabanına eklenir (3–10)
func _puan(o, d: float):
	if o: o.set_meta("puan", float(o.get_meta("puan", 0.0)) + d)

func oyuncu_puani(o: Futbolcu) -> float:
	var t := _takim(o)
	var p := 6.0 + float(o.get_meta("puan", 0.0))
	var yenen: int = skor[-t]
	if _kaleci(o): p += -0.3 * yenen + (0.4 if yenen == 0 else 0.0)
	elif str(o.bilgi.get("mevki", "")) in ["STP", "SĞB", "SLB"]: p += -0.12 * yenen + (0.2 if yenen == 0 else 0.0)
	if skor[t] > skor[-t]: p += 0.3
	elif skor[t] < skor[-t]: p -= 0.2
	return clampf(snappedf(p, 0.1), 3.0, 10.0)

func _anlat(tur: String, o = null, veri := {}):
	if tur == "kurtaris": _puan(o, 0.35)
	elif tur == "sut": _puan(o, 0.1)
	if yapay_ev: return
	veri["oyuncu"] = o; veri["takim"] = _takim(o) if o else 0; veri["dakika"] = dakika()
	anlatim.emit(tur, veri)

func kur(a: Node3D, ev: Array, dep: Array, t: Top):
	ana = a; takim[1] = ev; takim[-1] = dep; top = t
	hakem = HakemKadrosu.bul(str(Ayar.mac.get("hakem", ""))) if Ayar.mac.has("hakem") else {"ad": "", "sertlik": 1.0, "avantaj": 0.75, "hata": 0.0}
	kupa = str(Ayar.mac.get("tur", "")) == "kupa" or (str(Ayar.mac.get("tur", "")) == "avrupa" and bool(Ayar.mac.get("eleme", false))) or bool(Ayar.mac.get("hazirlik", false))      # hazırlık turnuvası da eleme
	for tt in [1, -1]:
		for k in ["pas", "pas_isabet", "sut", "isabetli", "kurtaris", "gol", "faul", "sari", "kirmizi", "ofsayt", "korner", "hakimiyet"]:
			ist[tt][k] = 0
		for o in takim[tt]:
			o.set_meta("takim", tt); o.set_meta("oyunda", true); o.set_meta("sari", 0)
			o.adim_atti.connect(func(sol): _adim(o, sol))
	kontrol = null if yapay_ev else ev[9]
	for tt in [1, -1]:
		var cevrimici_mac: bool = Ayar.mac.has("ag_rol")
		var tk: Dictionary = Takimlar.bul(ana.takim_adi(tt))
		var guc: int = int(tk.get("guc", 72)) - 15 if not tk.is_empty() else 57          # panel gücü 40–99 → kadro ortalaması
		var kadro: Array = Kadro.mac_sirasi(Kadro.kullanici()) if tt == 1 and not yapay_ev and not cevrimici_mac else (Kadro.kullanici() if tt == 1 and ana.takim_adi(1) == str(Ayar.profil.get("takim", "")) else Kadro.takim_kadrosu(ana.takim_adi(tt), guc))
		if tt == 1: kullanici_kadrosu = tt == 1 and not yapay_ev and not cevrimici_mac
		_yedek[tt] = kadro.slice(11).filter(func(x): return Kadro.musait(x))
		ist[tt]["kadro"] = kadro
		for i in takim[tt].size():
			var yr := Color(0.97, 0.97, 0.97) if tt == 1 else Color(1.0, 0.85, 0.1)
			var pf = Ayar.profil.get("forma_dep") if not Ayar.mac.get("ev_sahibi", true) and Ayar.profil.has("forma_dep") else Ayar.profil.get("forma")
			if tt == 1 and not yapay_ev and not cevrimici_mac and pf is Array and pf.size() >= 5: yr = Color(pf[4])
			var kk: Dictionary = kadro[i]
			if tt == 1 and kullanici_kadrosu and (Ayar.profil.has("moral") or Kamp.form_carpani() > 1.0):     # Z13: moral ±%4 · kamp kondisyonu
				var mf := (1.0 + (clampf(float(Ayar.profil.get("moral", 50)), 0.0, 100.0) - 50.0) / 50.0 * 0.04) * Kamp.form_carpani()
				kk = kk.duplicate()
				for oz in ["hiz", "sut", "pas"]: if kk.has(oz): kk[oz] = clampi(roundi(float(kk[oz]) * mf), 30, 99)
			takim[tt][i].kimlik(kk, yr)
			if tt == 1 and kullanici_kadrosu:
				var fs: Dictionary = Sponsorluk.aktif().forma
				if not fs.is_empty():
					if _gogus_dokusu == null: _gogus_dokusu = Sponsorluk.logo_doku(fs)
					if _gogus_dokusu == null: _gogus_dokusu = Futbolcu.yazi_dokusu(str(fs.ad), yr)
					takim[tt][i].gogus(_gogus_dokusu)
	baslama_vurusu(ilk_santra)

# Kullanıcı kadrosunun maç olayları (Kadro.mac_sonu_isle için)
func kadro_olaylari() -> Array:
	var l := []
	for o in takim[1]:
		if not o.bilgi: continue
		l.append({"no": int(o.bilgi.get("no", -1)), "sari": int(o.get_meta("sari", 0)), "kirmizi": o.get_meta("kirmizi", false), "sakat": o.get_meta("sakatlandi", false),
			"puan": oyuncu_puani(o)})
	return l

func _takim(o) -> int: return o.get_meta("takim")
func _kaleci(o) -> bool: return takim[_takim(o)][0] == o
func _oyunda(o) -> bool: return o.get_meta("oyunda")
var ters := false                    # taraflar ters başlar
func hy(t: int) -> int: return t * (1 if (devre % 2 == 1) != ters else -1)   # takımın hücum yönü (x işareti); uzatmanın 1. yarısı 1. devre yönünde
static func devre_tabani(d: int) -> int: return [0, 0, 45, 90, 105][clampi(d, 0, 4)]
static func devre_limiti(d: int) -> int: return [45, 45, 90, 105, 120][clampi(d, 0, 4)]
func _kale(t: int) -> Vector3: return Vector3(hy(t) * Ayar.SAHA_X, 0, 0)      # t'nin hücum ettiği kale
func _kendi_kale(t: int) -> Vector3: return Vector3(-hy(t) * Ayar.SAHA_X, 0, 0)
func _aktif(t: int) -> Array: return takim[t].filter(func(o): return _oyunda(o))
func _dizilis(t: int) -> Array: return ana.DIZILIS if t == 1 else ana.DIZILIS_DEP
var agirlik := {1: 0.0, -1: 0.0}     # takım ağırlığı: -1 savunma · 0 dengeli · +1 hücum
var baski := {1: 1.0, -1: 1.0}       # başlangıç baskısı: 0,6 düşük · 1 orta · 1,4 yüksek
# Maç içi anlık taktik (2026-12-19): oyun durmadan küçük panelden değişir; yapay zekâ da skora ve süreye göre değiştirir
var cizgi := {1: 0.0, -1: 0.0}        # defans hattı: -8 (geride) … +8 (önde) m
var genislik := {1: 1.0, -1: 1.0}     # hücum genişliği: 0,8 dar … 1,25 geniş
var tempo := {1: 1.0, -1: 1.0}        # tempo: 0,75 sakin (top tutma) … 1,3 hızlı (çabuk karar, çok koşu)
var _yz_taktik := {}
var _yz_t := 2.0                   # takım → son yapay zekâ taktik durumu
var degisiklik := {1: 0, -1: 0}
func dakika() -> int: return int(sure / SURE_DAKIKA_SN) + devre_tabani(devre) + 1

# Yapay zekâ taktiği: geride kalan takım 60'tan sonra hücuma kalkar (önde hat, yüksek pres, hızlı tempo), önde olan
# 70'ten sonra kapanır; eksik kalan takım savunmaya çekilir. Değişince kullanıcıya kısa bilgi.
func yz_taktik():
	for t in [1, -1]:
		if t == 1 and not yapay_ev: continue
		var fark: int = skor[t] - skor[-t]; var dk := dakika()
		var d := "dengeli"
		if _kirmizi_say(t) > _kirmizi_say(-t): d = "savunma"
		elif fark < 0 and dk >= 60: d = "hucum"
		elif fark > 0 and dk >= 70: d = "savunma"
		if _yz_taktik.get(t, "") == d: continue
		_yz_taktik[t] = d
		match d:
			"hucum": agirlik[t] = 1.0; baski[t] = 1.3; cizgi[t] = 5.0; genislik[t] = 1.15; tempo[t] = 1.2
			"savunma": agirlik[t] = -1.0; baski[t] = 0.75; cizgi[t] = -5.0; genislik[t] = 0.9; tempo[t] = 0.85
			_: agirlik[t] = 0.0; baski[t] = 1.0; cizgi[t] = 0.0; genislik[t] = 1.0; tempo[t] = 1.0
		if d != "dengeli" or dk > 5: _olay("yz_taktik", null, {"takim": t, "durum": d})

func _yaz(y: String, s := 1.6):
	if ana.dokunmatik: ana.dokunmatik.bilgi(y, s, false)          # olay yazısı ekranda gösterilmez

# Başlama vuruşu dizilişi: oyuncu → yer (tören, devre dönüşü ve başlama vuruşu aynı yerleri kullanır)
func baslama_yerleri(t: int) -> Dictionary:
	var y := {}
	for tt in [1, -1]:
		for i in takim[tt].size():
			var o: Futbolcu = takim[tt][i]
			if not _oyunda(o): continue
			var yer: Vector3 = _dizilis(tt)[i] * Vector3(hy(tt), 1, hy(tt))
			yer.x = clampf(yer.x, -52.0, -1.0) if hy(tt) > 0 else clampf(yer.x, 1.0, 52.0)
			y[o] = yer
	var b: Futbolcu = _aktif(t)[_aktif(t).size() - 1]
	y[b] = Vector3(-0.6 * hy(t), 0, 0.3)
	return y

func baslama_vurusu(t: int):
	var yerler := baslama_yerleri(t)
	for o in yerler:
		o.position = yerler[o]; o.hiz = Vector3.ZERO
		o.rotation.y = PI / 2 if hy(_takim(o)) > 0 else -PI / 2
		o.poz_bitir()
	var b: Futbolcu = _aktif(t)[_aktif(t).size() - 1]
	top.position = Vector3(0, Top.R, 0); top.vur(Vector3.ZERO)
	surucu = null
	if t == 1 and not yapay_ev: kontrol = b
	elif t == -1 and uzak_giris: kontrol_dep = b
	duran = {"tur": "baslama", "takim": t, "nokta": Vector3.ZERO, "vurucu": b, "sure": 0.0}
	durum = "duran"; durum_sure = 0.0

# ═════════════ ana döngü ═════════════
var bekle := false                   # tekrar oynarken maç durur
func adim(dt: float, giris):
	if bekle: return
	_oyun_t += dt
	match durum:
		"gol":
			_olu_sure += dt
			if not _gol.is_empty(): _gol_akis(dt)        # sevinç → tekrar → yerlerine dönüş → santra
			else:
				durum_sure -= dt
				if durum_sure <= 0.0: baslama_vurusu(-_gol_atan)
		"uzatma_arasi":                                     # sahada kısa ara (oyuncular yerinde), sonra uzatmanın ilk yarısı
			durum_sure -= dt; _olu_sure += dt
			if durum_sure <= 0.0:
				devre = 3; sure = 0.0; _olu_sure = 0.0
				baslama_vurusu(ilk_santra)
		"penalti_ara":
			_ps_ara(dt)
		"var":
			_olu_sure += dt
			_var_adim(dt)
		"devre_arasi":
			if not (ana.get("toren") and ana.toren.calisiyor()): durum_sure -= dt   # soyunma odasına gidiş / dönüş sürerken bekler
			if durum_sure <= 0.0:
				devre = 2; sure = 0.0; _olu_sure = 0.0
				baslama_vurusu(-ilk_santra)                # ikinci yarıyı yazı turayı kaybeden takım başlatır
		"duran":
			_olu_sure += dt
			_duran_top(dt, giris)
		"oyun":
			if not _ps.is_empty(): _ps_ucus(dt)
			elif not antrenman:
				sure += dt
				_sure_kontrol()
				_yz_t -= dt
				if _yz_t <= 0.0: _yz_t = 2.0; yz_taktik()
		"bitti":
			pass
	if surucu: ist[_takim(surucu)]["hakimiyet"] += 1
	if kaleci_elde:
		if surucu != kaleci_elde: kaleci_elde = null
		else:
			var kp := kaleci_elde.position
			kp.x = clampf(kp.x, -Ayar.SAHA_X + 1.0, Ayar.SAHA_X - 1.0); kaleci_elde.position = kp
			top.position = kp + kaleci_elde.global_transform.basis.z * 0.35 + Vector3(0, 1.0, 0); top.vur(Vector3.ZERO)
	_avantaj = maxf(_avantaj - dt, 0.0)
	_kafa_istek = maxf(_kafa_istek - dt, 0.0)
	_alici_sure -= dt; _pas_gecen += dt
	if _alici_sure <= 0.0 or surucu != null: _alici = null
	_bekleyen_vuruslar(dt)
	if durum != "bitti":
		if kontrol and durum != "var": _kullanici(dt, giris)
		if uzak_giris and kontrol_dep:                     # misafir oyuncu (aynı kullanıcı mantığı, DEP takımı)
			var k0 := kontrol; kontrol = kontrol_dep
			_kullanici(dt, uzak_giris)
			kontrol_dep = kontrol; kontrol = k0
		_yapay_zeka(dt)
		if durum == "oyun":
			_sahiplik(dt)
			_surme(dt)
			if not antrenman: _faul_kontrol()
			_kurallar()
	if giris:
		giris.toplu = surucu == kontrol or (durum == "duran" and duran.get("vurucu") == kontrol)
		if giris.get("beceri") is Dictionary: giris.beceri = {}
		giris.kafa = false
		if kontrol and not giris.toplu:
			var th := top.position - kontrol.position; th.y = 0
			giris.kafa = (top.position.y > 0.9 or top.tahmin(0.35).y > 0.9) and th.length() < 9.0
		var dk := dakika()
		var limit := devre_limiti(devre)
		var uz: int = uzatma[devre]
		var sure_y := ("%d'" % mini(dk, limit)) + (" +%d" % uz if dk > limit and uz > 0 else "")
		giris.skor_yazi = "%s  %d - %d  %s   %s" % [ana.kisa_ad(1), skor[1], skor[-1], ana.kisa_ad(-1), sure_y]
		var dakf: float = sure / SURE_DAKIKA_SN
		var dk_t: int = int(dakf) + devre_tabani(devre)
		var top_h: float = maxf(1.0, ist[1].get("hakimiyet", 0) + ist[-1].get("hakimiyet", 0))
		var son := ""; var son_tur := ""
		if not _ps.is_empty(): son = "Penaltılar  %d - %d" % [_ps.gol[1], _ps.gol[-1]]; son_tur = "gol"
		for i in range(olaylar.size() - 1, maxi(-1, olaylar.size() - 8), -1):
			var ol: Array = olaylar[i]
			if son != "": break
			if ol[1] in ["gol", "sari", "kirmizi", "ikinci_sari", "gol_iptal"]:
				son = "%s%d'  %s  (%s)" % ["VAR: GOL İPTAL · " if ol[1] == "gol_iptal" else "", ol[0], ol[3], ana.kisa_ad(ol[2])]
				son_tur = "kirmizi" if ol[1] == "ikinci_sari" else ol[1]; break
		giris.skorbord = {"ev": ana.kisa_ad(1), "dep": ana.kisa_ad(-1), "ev_renk": ana.takim_rengi(1), "dep_renk": ana.takim_rengi(-1),
			"skor": [skor[1], skor[-1]], "dk": mini(dk_t, limit + uz), "sn": int(fmod(dakf, 1.0) * 60.0),
			"devre_yazi": ["", "1. YARI", "2. YARI", "UZATMA 1", "UZATMA 2"][clampi(devre, 0, 4)] if _ps.is_empty() else "PENALTILAR", "uzatma": uz if dk > limit else 0,
			"kirmizi": [_kirmizi_say(1), _kirmizi_say(-1)], "son_olay": son, "son_tur": son_tur, "hakimiyet": ist[1].get("hakimiyet", 0) / top_h}
		giris.kare_bitti()
	if uzak_giris:
		uzak_giris.toplu = surucu == kontrol_dep or (durum == "duran" and duran.get("vurucu") == kontrol_dep)
		uzak_giris.kare_bitti()

func _kirmizi_say(t: int) -> int:
	var n := 0
	for ol in olaylar: if ol[2] == t and ol[1] in ["kirmizi", "ikinci_sari"]: n += 1
	return n

func _sure_kontrol():
	var dk := dakika()
	var limit := devre_limiti(devre)
	if dk == limit - 1 and uzatma[devre] == 0 and devre <= 2:
		# hakem devreye ayrı uzatma verir: topun oyun dışı kaldığı sürenin bir kısmı, 1–6 dk
		uzatma[devre] = clampi(int(round(_olu_sure / SURE_DAKIKA_SN * 0.35)), 1, 6)
		_yaz("UZATMA +%d" % uzatma[devre], 2.0); _anlat("uzatma", null, {"dk": uzatma[devre]})
	if devre >= 3 and dk >= limit:                    # uzatma devreleri (uzatma süresi eklenmez)
		if devre == 3:
			_olay("uzatma_devre", null, {}); Ses.cal("duduk_devre", 0.8)
			devre = 4; sure = 0.0; baslama_vurusu(-ilk_santra)
		elif skor[1] == skor[-1]: penalti_atislari_baslat()
		else:
			durum = "bitti"; surucu = null; _olay("mac_sonu", null, {})
		return
	if dk >= limit + uzatma[devre] and uzatma[devre] > 0:
		if devre == 1:
			durum = "devre_arasi"; durum_sure = 3.0; surucu = null
			_yaz("DEVRE ARASI", 3.0); _olay("devre_arasi", null, {})
		elif kupa and skor[1] == skor[-1]:              # kupa: beraberlik → kısa ara, uzatma
			_olay("uzatma_basla", null, {}); Ses.cal("duduk_devre", 0.8)
			durum = "uzatma_arasi"; durum_sure = 4.0; surucu = null
		else:
			durum = "bitti"; surucu = null
			_yaz("MAÇ SONU", 99.0); _olay("mac_sonu", null, {})

func _olay(tur: String, o, veri: Dictionary):
	match tur:
		"gol": _puan(o, -1.0 if veri.get("kendi_kalesine", false) else 1.0)
		"asist": _puan(o, 0.6)
		"sari": _puan(o, -0.3)
		"kirmizi", "ikinci_sari": _puan(o, -1.5)
	var t: int = _takim(o) if o else 0
	olaylar.append([dakika(), tur, t, (o.bilgi.get("soyad", o.name) if o.bilgi else o.name) if o else ""])
	veri["dakika"] = dakika(); veri["takim"] = t; veri["oyuncu"] = o
	olay.emit(tur, veri)

# ═════════════ kullanıcı ═════════════
func _kullanici(dt: float, g):
	if not _oyunda(kontrol): _oyuncu_degistir(); return
	var y: Vector2 = g.yon
	var ham := Vector3(y.x, 0, y.y)
	# çubuk süzgeci: parmağın titremesi oyuncuyu sallamasın (ölü bölge + kısa yumuşatma, ~60 ms)
	var tk: int = _takim(kontrol)
	var fz: Vector3 = _cubuk_f.get(tk, Vector3.ZERO)
	fz = fz.lerp(ham, 1.0 - exp(-dt * 16.0)); _cubuk_f[tk] = fz
	var istek := fz if fz.length() > 0.1 else Vector3.ZERO
	var maks := 7.9 if g.basili["kos"] else 5.6
	# top kendi kalecimizin elinde: kaleci bekler, kullanıcı başlatır — çubuk yönü (yoksa ileri); PAS: elle atış,
	# ORTA / ŞUT: uzun vole. Bu sırada saha oyuncusu yerinde, takım arkadaşları açılır.
	if kaleci_elde and _takim(kaleci_elde) == tk and durum == "oyun":
		var kl := kaleci_elde
		var ky := istek if istek.length() > 0.2 else Vector3(hy(tk), 0, 0)
		ky.x = absf(ky.x) * hy(tk) if absf(ky.x) > 0.05 else ky.x            # kendi kalesine atmaz
		kl.rotation.y = lerp_angle(kl.rotation.y, atan2(ky.x, ky.z), clampf(dt * 8.0, 0.0, 1.0))
		kontrol.sur(Vector3.ZERO, dt)
		if g.birak.has("pas") or g.birak.has("orta") or g.birak.has("sut"):
			kaleci_elde = null; _karar[kl.get_instance_id()] = 99.0
			top.position = kl.position + kl.global_transform.basis.z * 0.8 + Vector3(0, 0.6, 0)
			if g.birak.has("pas"): kl.eylem("kl_firlat", 1.2); _pas(kl, ky, "yer")
			else: kl.eylem("kl_vole", 1.2); _pas(kl, ky, "hava")
		return
	if durum in ["uzatma_arasi", "penalti_ara"] or (not _ps.is_empty() and durum == "oyun"):
		kontrol.sur(Vector3.ZERO, dt); return
	if durum == "gol" and not _gol.is_empty():
		if _gol.asama == "don" and (g.birak.has("pas") or g.birak.has("sut") or g.birak.has("orta")): _gol.t = 99.0   # dönüşü hızlandır
		return
	if durum == "duran" and duran.has("hz"):          # duran top hazırlığı: herkes yerine yürür; bir tuş hazırlığı geçer
		if g.birak.has("pas") or g.birak.has("sut") or g.birak.has("orta"): _hazirlik_bitir()
		return
	if durum == "duran":
		if duran.vurucu == kontrol:
			kontrol.sur(Vector3.ZERO, dt)
			_duran_kullanici(g, istek)
		else:
			kontrol.sur(Vector3.ZERO, dt)
		return
	if istek.length() > 0.92 and not g.basili["kos"] and Ayar.kos_cubukla: maks = 7.9   # çubuk sonuna kadar → koş
	var hedef := istek.normalized() * maks * minf(istek.length() * 1.15, 1.0) if istek.length() > 0.08 else Vector3.ZERO
	if kontrol.eylem_suresi > 0.0 and kontrol.eylem_gecen() < 0.4: hedef *= 0.6      # yalnız vuruş anında yavaşlar
	var gec: Array = _cubuk_gecmis.get(tk, [])
	gec.append([_oyun_t, istek]); _cubuk_gecmis[tk] = gec
	while gec.size() > 0 and _oyun_t - float(gec[0][0]) > 0.25: gec.pop_front()
	var toplu := surucu == kontrol
	if not toplu and g.basili["pas"]:     # BASKI: topa doğru otomatik yaklaşma
		var d := top.position + top.hiz * 0.3 - kontrol.position; d.y = 0
		hedef = d.normalized() * maks
	if toplu:
		surme_istek[kontrol] = hedef
		# topla koşarken oyuncu topu kendi fiziğine bırakır; top gidiş yönünde değilse (geride/yanda kaldıysa)
		# oyuncu topa doğru kıvrılır → kontrol oyuncuda kalır
		hedef = _topa_yonel(kontrol, hedef)
	kontrol.sur(hedef * _sakat_carpani(kontrol), dt)
	_calim_bekleme -= dt
	if toplu:
		var yon := istek if istek.length() > 0.2 else kontrol.global_transform.basis.z
		# Yetenek hareketleri (istem §7.2):
		#  · çubuğu topla koşarken bir anda 100°+ çevirmek → ani yön değiştirme (kesme çalımı)
		#  · KOŞ'a çift dokunuş → topu ileri itip depar
		#  · ORTA'ya çift dokunuş → topu havaya kaldırma (kayan rakibin üstünden)
		# ani dönüş: şimdiki çubuk yönü ile son 0,25 sn içindeki bir yön arasında 100°+ (çubuk merkezden geçse de olur;
		# önceden yalnız art arda iki kareye bakılıyordu, süzgeç yüzünden neredeyse hiç tetiklenmiyordu)
		var ani := false
		if istek.length() > 0.6 and kontrol.hiz.length() > 2.0 and _calim_bekleme <= 0.0:
			for h in _cubuk_gecmis.get(tk, []):
				var hv: Vector3 = h[1]
				if hv.length() > 0.6 and absf(Vector2(istek.x, istek.z).angle_to(Vector2(hv.x, hv.z))) > deg_to_rad(100):
					ani = true; break
		if ani:
			_cubuk_gecmis[tk] = []
			_calim(kontrol, istek.normalized(), "kes")
		elif g.get("beceri") is Dictionary and not (g.beceri as Dictionary).is_empty() and _calim_bekleme <= 0.0:
			var bc: Dictionary = g.beceri
			var by: Vector2 = bc.yon
			var bt := str(bc.tur)
			var bdy: Vector3 = Vector3(by.x, 0, by.y) if by.length() > 0.1 else yon.normalized()
			if bt == "tek":                             # tek parmak kaydırma: oyuncunun yönüne göre hareket
				var bak := kontrol.global_transform.basis.z; bak.y = 0
				var ac := rad_to_deg(Vector2(bak.x, bak.z).angle_to(Vector2(bdy.x, bdy.z)))
				bt = "rabona" if absf(ac) < 50.0 else ("topuk" if absf(ac) > 130.0 else "makas")
			_calim(kontrol, bdy, bt)
		elif g.bas.has("kos") and g.cift.get("kos", false) and _calim_bekleme <= 0.0:
			_calim(kontrol, yon.normalized(), "it")
		elif g.bas.has("orta") and g.cift.get("orta", false) and _calim_bekleme <= 0.0:
			_calim(kontrol, yon.normalized(), "kaldir")
		# İkinci basış: PAS'a çift dokunuş → ara pas (koşu yoluna), ORTA'ya basılı tutup çift → yerden orta
		elif g.birak.has("pas"): _pas(kontrol, yon, "ara" if (g.birak["pas"] > 0.35 or g.cift.get("pas", false)) else "yer")
		elif g.birak.has("orta"): _pas(kontrol, yon, "yer" if g.birak["orta"] < 0.12 and absf(kontrol.position.z) > 20.0 else "hava")
		elif g.birak.has("sut"):
			if g.basili["kos"]: _sut(kontrol, 0.5, istek, "asirt")           # şut + koşu → aşırtma
			else: _sut(kontrol, clampf(g.birak["sut"] / 0.9, 0.15, 1.0), istek, "plase" if g.cift.get("sut", false) else "normal")
	else:
		_cubuk_gecmis[tk] = []
		if g.bas.has("orta"): _oyuncu_degistir()
		if g.bas.has("sut"):
			var th := top.position - kontrol.position; th.y = 0
			if (top.position.y > 0.9 or top.tahmin(0.35).y > 0.9) and th.length() < 9.0: _kafa_istek = 1.0
			else: _kay(kontrol)
	_onceki_cubuk = istek

var _onceki_cubuk := Vector3.ZERO
var _cubuk_f := {}
var _cubuk_gecmis := {}         # takım → [[zaman, çubuk]] son 0,25 sn
var _calim_bekleme := 0.0
var _sersem := {}
var _gogus_dokusu: Texture2D = null
var kaleci_elle: Futbolcu = null     # antrenman (penaltı kurtarma): bu kaleciyi yapay zekâ değil antrenman yönetir
var son_sut_tur := ""                # son şutun türü (normal/plase/asirt/penalti/kafa) — antrenman adımları için
var _kafa_istek := 0.0               # >0: kullanıcı havadaki topa ŞUT'a bastı → gelen topa kaleye kafa
var _baraj_list: Array = []          # serbest vuruşta barajdakiler (şut çekilince zıplarlar)
var _tac_atan: Futbolcu = null       # taçı atan; başka oyuncu dokunana kadar dolu (taçtan doğrudan gol olmaz)
var kullanici_kadrosu := false       # ev takımı kullanıcının kayıtlı kadrosu (cezalar maç sonunda işlenir)
var _yedek := {}                      # takım → kalan yedek kayıtları                     # çalım yiyen oyuncu → kalan süre (müdahale edemez, yavaşlar)

# Çalım: "kes" ani yön değiştirme · "it" topu ileri itip depar · "kaldir" topu havaya kaldırma
func _calim(o: Futbolcu, yon: Vector3, tur: String):
	_calim_bekleme = 0.9
	yon.y = 0; yon = yon.normalized()
	match tur:
		"kes":
			o.eylem("gecis", 1.6)
			o.hiz = o.hiz.length() * 0.75 * yon
			top.position = o.position + yon * 0.7 + Vector3(0, Top.R, 0)
			top.vur(yon * (o.hiz.length() + 1.5))
		"it":
			top.position = o.position + yon * 0.6 + Vector3(0, Top.R, 0)
			top.vur(yon * 11.0)
			o.set_meta("depar", 1.2)
		"kaldir":
			o.eylem("top_kaldir", 1.4)
			top.position = o.position + yon * 0.5 + Vector3(0, 0.3, 0)
			top.vur(yon * 4.5 + Vector3(0, 4.2, 0))
		"makas", "topuk", "rabona", "zidane":
			if not _beceri_yap(o, yon, tur): return
	_son_dokunus = 0.0
	# çalım yönünde 3 m içindeki rakipler kısa süre dengesini kaybeder (kayamaz, topu çalamaz)
	for r in _aktif(-_takim(o)):
		var rd: Vector3 = r.position - o.position; rd.y = 0
		var esik: float = {"it": 0.4, "makas": 0.85, "zidane": 0.95, "topuk": 0.5, "rabona": 0.3}.get(tur, 0.75)
		if rd.length() < (3.0 if tur != "zidane" else 2.6) and randf() < esik * (0.6 + 0.4 * o.bilgi.get("hiz", 60) / 99.0):
			_sersem[r] = 0.8
	_olay("calim", o, {"tur": tur})

# Çalım hareketleri (2026-12-19) ve oyuncunun yetenek yıldızı (1–5, hız ve pastan): makas ★2, topuk ★2, rabona ★3,
# Zidane dönüşü ★4. Yıldızı yetmeyen oyuncu çoğu zaman beceremez: top ayağından açılır, rakip şaşırmaz.
const BECERI_YILDIZ := {"makas": 2, "topuk": 2, "rabona": 3, "zidane": 4}
static func yetenek(b: Dictionary) -> int:
	if b.has("yetenek"): return clampi(int(b.yetenek), 1, 5)
	var x := (float(b.get("hiz", 60)) + float(b.get("pas", 60))) * 0.5
	return 5 if x >= 80 else (4 if x >= 72 else (3 if x >= 64 else (2 if x >= 56 else 1)))

func _beceri_yap(o: Futbolcu, yon: Vector3, tur: String) -> bool:
	var bak := o.global_transform.basis.z; bak.y = 0; bak = bak.normalized()
	var yild := yetenek(o.bilgi)
	if yild < int(BECERI_YILDIZ[tur]) and randf() < 0.6:     # beceremedi
		o.eylem("makas" if tur != "zidane" else "don_180", 1.2)
		top.position = o.position + bak * 0.6 + Vector3(0, Top.R, 0)
		top.vur((bak + Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6))).normalized() * 7.5)
		_son_dokunus = 0.0; _olay("calim", o, {"tur": tur, "basarisiz": true})
		return false
	match tur:
		"makas":                                    # ayak topun üstünden geçer, top diğer yana kaydırılır
			o.eylem("makas", 1.25)
			var yan := yon - bak * yon.dot(bak); if yan.length() < 0.2: yan = bak.cross(Vector3.UP)
			yan = yan.normalized()
			top.position = o.position + bak * 0.55 + Vector3(0, Top.R, 0)
			top.vur((yan * 0.8 + bak * 0.6).normalized() * (o.hiz.length() + 3.0))
			o.hiz = (yan * 0.6 + bak * 0.8).normalized() * maxf(o.hiz.length(), 3.0)
		"topuk":                                    # topukla geriye pas: arkadaki en yakın takım arkadaşına
			o.eylem("pas", 1.4)
			var hedef: Futbolcu = null; var en := 22.0
			for a in _aktif(_takim(o)):
				if a == o: continue
				var r: Vector3 = a.position - o.position; r.y = 0
				if r.dot(bak) < -1.0 and r.length() < en: en = r.length(); hedef = a
			var gy: Vector3 = (hedef.position - o.position).normalized() if hedef else -bak
			gy.y = 0
			top.position = o.position - bak * 0.3 + Vector3(0, Top.R, 0)
			top.vur(gy.normalized() * clampf(en * 0.9 + 4.0, 7.0, 15.0))
			_son_dokunan = o; surucu = null
			if hedef: _alici = hedef
			ist[_takim(o)]["pas"] += 1
		"rabona":                                   # bacak arkasından vuruş: kaleye yakınsa şut, değilse ortaya orta
			o.eylem("kosarak_sut", 1.2)
			var t := _takim(o)
			if o.position.distance_to(_kale(t)) < 26.0: _sut(o, randf_range(0.7, 0.9), Vector3(0, 0, randf_range(-0.7, 0.7)))
			else: _pas(o, (_kale(t) + Vector3(-hy(t) * 11.0, 0, 0) - o.position).normalized(), "hava")
			return true
		"zidane":                                   # topu tabanla çevirerek 360° dönüş, top ayakta kalır
			o.eylem("don_180", 1.6)
			top.position = o.position + bak * 0.45 + Vector3(0, Top.R, 0)
			top.vur(bak * (o.hiz.length() * 0.5 + 2.0))
			o.hiz = bak * maxf(o.hiz.length() * 0.5, 1.5)
	return true

# Zorluk (Ayarlar): yalnız rakip (DEP) yapay zekâsına uygulanır. Dinamik zorlukta skor farkına göre ±%8 kayar.
func zorluk(t: int) -> float:
	if t != -1 or yapay_ev: return 1.0
	var z: float = {"kolay": 0.82, "orta": 1.0, "zor": 1.12, "efsane": 1.24}.get(Ayar.zorluk, 1.0)
	if Ayar.dinamik_zorluk: z += clampf((skor[1] - skor[-1]) * 0.04, -0.08, 0.08)
	return z

func _sakat_carpani(o: Futbolcu) -> float:
	return 0.55 if o.has_meta("sakat") and o.get_meta("sakat") else 1.0

func _oyuncu_degistir():
	var en: Futbolcu = null; var em := 1e9
	for o in _aktif(_takim(kontrol) if kontrol else 1):
		if o == kontrol or _kaleci(o): continue
		var d: float = o.position.distance_to(top.position)
		if d < em: em = d; en = o
	if en: kontrol = en

# ═════════════ top sahipliği ve sürme ═════════════
func _sahiplik(dt: float):
	_son_dokunus += dt
	for r in _sersem.keys():
		_sersem[r] -= dt
		if _sersem[r] <= 0.0: _sersem.erase(r)
	if surucu != null:
		var d := Vector2(top.position.x - surucu.position.x, top.position.z - surucu.position.z).length()
		if surucu != kaleci_elde and (d > 4.5 or top.position.y > 1.0): surucu = null
		elif surucu != kaleci_elde and d > 1.3:
			# top sürücüden açıldıysa ve bir rakip topa daha yakınsa (1 m içinde) top onundur
			for r in _aktif(-_takim(surucu)):
				if _sersem.get(r, 0.0) > 0.0 or r.eylem_suresi > 0.15: continue
				var dr := Vector2(top.position.x - r.position.x, top.position.z - r.position.z).length()
				if dr < 1.0 and dr < d: _al(r); return
	# vuruş hazırlığı (pas/şut animasyonunun topa değme anı ~0,2 sn) sürerken top vuranındır; önceden rakip
	# bu arada topu ayaktan alıyordu (kesilen pasların %80'i vuruştan önce, pasçının dibinde oluyordu)
	if surucu == null and _son_dokunan != null and _bekleyen_vurus.has(_son_dokunan): return
	if surucu == null and top.position.y < 1.9:
		var en: Futbolcu = null; var em := 1.15 if top.position.y < 0.5 else 0.9
		# Hızlı giden topu kesmek zor: rakip için alma yarıçapı topun hızıyla küçülür ve her karede yalnız bir
		# olasılıkla tutar (önceden pasçıya basan oyuncu topu hemen ayağından alıyordu; pasların yarısı kesiliyordu).
		var th := Vector2(top.hiz.x, top.hiz.z).length()
		for o in _aktif(1) + _aktif(-1):
			if o.eylem_suresi > 0.15 and not _kaleci(o): continue
			if _kaleci(o) and float(o.get_meta("kacir_t", -1.0)) > _oyun_t: continue    # kurtarış zarı tutmadı: bu şuta yetişemez
			var d := Vector2(top.position.x - o.position.x, top.position.z - o.position.z).length()
			var rakip: bool = _pas_yolda and _son_dokunan != null and _takim(o) != _takim(_son_dokunan) and not _kaleci(o)
			var yaricap := em
			if rakip and th > 4.0:
				yaricap = lerpf(em, 0.5, clampf((th - 4.0) / 8.0, 0.0, 1.0))
				if randf() > 0.15: continue
			if d < yaricap: em = d; en = o
		if en and (en != _son_dokunan or _son_dokunus > 0.35):
			_al(en)
	if surucu != null and surucu != kaleci_elde:
		var t := _takim(surucu)
		for o in _aktif(-t):
			if _sersem.get(o, 0.0) > 0.0: continue
			if o.position.distance_to(top.position) < 0.85 and randf() < 0.03 * zorluk(_takim(o)) * (1.6 if surucu.hiz.length() > 6.5 else 1.0):
				if randf() < 0.3 * sertlik_carpani and not antrenman:       # topa değil adama → faul
					_faul(o, surucu, false); return
				_al(o); break

func _al(o: Futbolcu):
	var onceki := _son_dokunan
	var _yolda_idi := _pas_yolda; _pas_yolda = false
	surucu = o; _son_dokunan = o; _son_dokunus = 1.0
	if onceki and onceki != o and durum == "oyun":
		if _takim(onceki) == _takim(o): _puan(onceki, 0.05 if _yolda_idi else 0.0)      # isabetli pas
		else:
			_puan(onceki, -0.08)                                                    # top kaybı / isabetsiz pas
			if not _yolda_idi: _puan(o, 0.15)                                       # top kapma
	if onceki != o and durum == "oyun": _anlat("dokunus", o)
	if onceki and _takim(onceki) != _takim(o) and durum == "oyun" and not _kaleci(o) and not _yolda_idi:
		_anlat("kayma" if float(o.get_meta("kayiyor", 0.0)) > 0.0 else "kapma", o)
	if _ofsayt_aday == o and onceki and _takim(onceki) == _takim(o):
		_ofsayt_aday = null
		_ofsayt(o); return
	_ofsayt_aday = null
	var geri_pas: bool = onceki != null and onceki != o and _takim(onceki) == _takim(o) and (_yolda_idi or _tac_atan == onceki)
	if o != _tac_atan: _tac_atan = null
	if onceki and _takim(onceki) == _takim(o) and onceki != o: ist[_takim(o)]["pas_isabet"] += 1
	if _pas_teshis.size() > 0 and onceki and onceki != o:
		var neden := "isabet" if _takim(onceki) == _takim(o) else ("kesildi_yakin" if o.position.distance_to(onceki.position) < 12.0 else "kesildi_uzak")
		if not _yolda_idi: neden = "surme_" + ("kayip" if _takim(onceki) != _takim(o) else "ayni")
		elif neden.begins_with("kesildi"):
			var th2 := Vector2(top.hiz.x, top.hiz.z).length()
			neden = "kes_hiz%d_mes%d_sure%d" % [int(th2 / 5.0) * 5, int(o.position.distance_to(onceki.position) / 4.0) * 4, int(_pas_gecen * 2.0)]
		if neden != "isabet" and _alici and o.position.distance_to(_alici.position) < 3.0: neden += "_alici_yaninda"
		_pas_teshis[neden] = _pas_teshis.get(neden, 0) + 1
	if _takim(o) == 1 and not _kaleci(o) and not yapay_ev: kontrol = o
	elif _takim(o) == -1 and uzak_giris and not _kaleci(o): kontrol_dep = o
	# ilk dokunuş (istem §7.3): gelen topun hızı ve yüksekliğine göre karşılama
	var gelen := top.hiz.length(); var yuk := top.position.y
	# kaleci ceza sahasında elle tutar; takım arkadaşının bilerek attığı pası / taçı elle alamaz (geri pas kuralı) → ayakla oynar
	if _kaleci(o) and absf(top.position.x) > Ayar.SAHA_X - 16.5 and absf(top.position.z) < 20.16 and _kendi_yari(o) and not geri_pas:
		top.vur(Vector3.ZERO); o.eylem("kl_tut_2", 1.4)       # kaleci elle tutar
		Ses.cal_konum("tutus", clampf(0.35 + gelen * 0.03, 0.35, 1.0), top.position)
		kaleci_elde = o
		ist[_takim(o)]["kurtaris"] += 1 if gelen > 10.0 else 0
		if gelen > 10.0 and _oyun_t - _son_sut.t < 3.0: _anlat("kurtaris", o)
		return
	if yuk > 1.3: _kafa(o); return
	if yuk > 0.7: o.eylem("durdur_2", 1.5)                    # göğüs / uyluk
	var kacir: bool = gelen > 15.0 and randf() < 0.25 * (1.3 - o.bilgi.get("pas", 60) / 99.0)
	# Karşılama: top oyuncunun hızına eşitlenmez (önceden "yapışıyordu"); gelen hızın bir kısmı kalır (beceriye göre
	# 0,08–0,22), top oyuncunun önüne, gidiş yönüne ~0,6–1,2 m düşecek şekilde yumuşatılır. Sonrası _surme dokunuşları.
	var vv := Vector3(o.hiz.x, 0, o.hiz.z)
	var gelen_v := Vector3(top.hiz.x, 0, top.hiz.z)
	var yon0: Vector3 = surme_istek.get(o, vv)
	yon0.y = 0
	var ileri0: Vector3 = yon0.normalized() if yon0.length() > 0.3 else (vv.normalized() if vv.length() > 0.4 else o.global_transform.basis.z)
	var yastik: float = lerpf(0.22, 0.08, clampf(float(o.bilgi.get("pas", 60)) / 99.0, 0.0, 1.0))
	var ilk := vv + ileri0 * lerpf(0.9, 1.8, smoothstep(1.0, 7.0, vv.length())) + gelen_v * yastik
	if kacir: ilk += o.global_transform.basis.z.rotated(Vector3.UP, randf_range(-0.8, 0.8)) * 2.5
	top.hiz = Vector3(ilk.x, minf(top.hiz.y, 0.0) * 0.2, ilk.z); top.donus = Vector3.ZERO
	_dokunus_t = 0.0; _surme_yon = ileri0

# Kafa vuruşu: kaleye 20 m içinde kullanıcı ŞUT'a bastıysa (ya da kafa antrenmanında) kaleye, çubuğun gösterdiği
# köşeye; yapay zekâ çoğunlukla kaleye vurur. Diğer durumlarda top baktığı yöne indirilir (uzaklaştırma / indirme).
func _kafa(o: Futbolcu):
	var t := _takim(o); var kale := _kale(t)
	var dk := kale - o.position; dk.y = 0
	var kullanici: bool = (o == kontrol and not yapay_ev) or (o == kontrol_dep and uzak_giris != null)
	var kafa_modu: bool = antrenman and ana.get("antrenman") != null and ana.antrenman.mod in ["kafa", "korner"]
	var hedefe: bool = dk.length() < 20.0 and ((kullanici and (_kafa_istek > 0.0 or kafa_modu)) or (not kullanici and randf() < 0.75))
	o.eylem("kafa", 1.3)
	surucu = null; _kafa_istek = 0.0
	if not hedefe:
		top.vur(o.global_transform.basis.z * 4.0 + Vector3(0, 1.5, 0)); return
	_anlat("kafa", o)
	var cb: Vector3 = _cubuk_f.get(t, Vector3.ZERO)
	var nz := clampf(cb.z * 3.2, -3.0, 3.0) if kullanici and cb.length() > 0.3 else randf_range(-2.8, 2.8)
	var hd := kale + Vector3(0, 0, nz) - top.position; hd.y = 0
	var hz: float = 12.0 + 6.0 * float(o.bilgi.get("sut", 60)) / 99.0
	var tt := maxf(hd.length() / hz, 0.2)
	var v := hd.normalized() * hz
	v.y = (0.9 - top.position.y + 0.5 * Top.G * tt * tt) / tt + randf_range(-1.2, 1.0)
	v = v.rotated(Vector3.UP, randf_range(-0.07, 0.07) * (1.4 - float(o.bilgi.get("sut", 60)) / 99.0))
	top.vur(v)
	ist[t]["sut"] += 1
	if _isabetli(v, o): ist[t]["isabetli"] += 1
	_son_sut = {"t": _oyun_t, "takim": t}; son_sut_tur = "kafa"
	if OS.get_cmdline_user_args().has("--sut-iz"): print("KAFA p=%s v=%s isabet=%s" % [top.position.snapped(Vector3.ONE*0.1), v.snapped(Vector3.ONE*0.1), _isabetli(v, o)])

func _kendi_yari(o) -> bool: return signf(o.position.x) == -hy(_takim(o))

# Top sürme (dokunuş modeli, 3. sürüm). Önceki sürümde top her karede oyuncunun önündeki noktaya yayla çekiliyordu:
# top fiziği fiilen kapalıydı, top oyuncuya "yapışık" ve ayak değmeden sabit mesafede gidiyordu. Şimdi top hep kendi
# fiziğiyle (yuvarlanma sürtünmesi, sekme) serbest yuvarlanır; oyuncu yalnız DOKUNUŞ anında topa hız verir:
#  · dokunuş, salınan ayağın ucu topa değdiğinde olur (AyakKilidi'nin parmak konumu); ayak yetişmezse oyuncu topun
#    üstüne basmak üzereyken (gövdenin 0,45 m önü) yedek dokunuş yapılır
#  · dokunuş hızı, topun bir sonraki dokunuşa kadar oyuncunun L m önünde olacağı şekilde hesaplanır:
#    u = v + (L − önde)/T + ½·a·T  (a: zeminin yuvarlanma yavaşlaması). Yürürken L≈0,7 m, deparda ≈2 m (uzun itiş)
#  · yön: oyuncunun istenen yönü; yandaki kaçıklık bir sonraki dokunuşa kadar kapanır; beceriye ve hıza bağlı küçük hata
#  · çubuk 35°+ dönünce top 1,1 m içindeyse hemen yön dokunuşu, çubuk bırakılınca taban ile durdurma
# Sahiplik (kontrol) oyuncuda kalır: top 3,2 m'yi geçmedikçe ve rakip almadıkça sürücü odur.
var _dokunus_t := 0.0
var _surme_yon := Vector3.ZERO
var surme_istek := {}            # oyuncu → istenen hareket (kullanıcı çubuğu / YZ hedefi)
var dokunus_say := 0             # test/teşhis

func _surme(dt: float):
	_dokunus_t += dt
	for t in [1, -1]:
		for o in takim[t]: o.topla = o == surucu and kaleci_elde != o
	if surucu == null or surucu == kaleci_elde or durum != "oyun" or top.position.y > 0.4: return
	if _bekleyen_vurus.has(surucu) or surucu.eylem_suresi > 0.2: return
	var o := surucu
	var vv := Vector3(o.hiz.x, 0, o.hiz.z); var v := vv.length()
	var ist: Vector3 = surme_istek.get(o, vv)
	ist.y = 0
	var duruyor := ist.length() < 0.3 and v < 1.2
	var ileri := ist.normalized() if ist.length() > 0.3 else (vv.normalized() if v > 0.4 else o.global_transform.basis.z)
	var rel := top.position - o.position; rel.y = 0
	var on := rel.dot(ileri)
	var yan := rel.dot(ileri.cross(Vector3.UP))
	var th := Vector3(top.hiz.x, 0, top.hiz.z)
	if rel.length() > 1.25 or _dokunus_t < 0.2: return          # ayak yetişmez / az önce dokundu
	# ayak ucu topa değiyor mu (yalnız salınan ayak: evre 0)
	var ayak := false
	if o.kilit and o.kilit.acik:
		for bc in o.kilit.bacaklar:
			if bc.evre != 0: continue
			var dp := Vector2(bc.son_parmak.x - top.position.x, bc.son_parmak.z - top.position.z)
			if dp.length() < Top.R + 0.14: ayak = true
	var gececek := on < 0.45 and absf(yan) < 0.75                 # oyuncu topa basmak üzere
	var don := _surme_yon != Vector3.ZERO and ileri.angle_to(_surme_yon) > deg_to_rad(35) and rel.length() < 1.1
	var durdur := ist.length() < 0.3 and th.length() > 1.0 and rel.length() < 1.2
	var uzak := th.dot(ileri) - v > 0.8 and on > 0.4            # top zaten önden kaçıyor: dokunma
	if not (ayak or gececek or don or durdur) or (uzak and not don and not durdur): return
	var yeni: Vector3
	if durdur:
		yeni = vv * 0.2                                          # taban ile durdurma (oyuncu da frenliyor)
	else:
		# Dokunuş hedefi: oyuncunun T sn sonraki (dinamiğiyle simüle edilen) konumunun L m önü. Düz koşuda
		# T = √(2(L−on)/a) seçilince top o anda oyuncuyla aynı hızdadır (tepe noktası) ve sonra oyuncu ona yetişir.
		var s := smoothstep(1.5, 8.0, v)
		var L := lerpf(0.8, 1.25, s)                             # depar dokunuşu kısaltıldı: top kontrolden çıkmasın
		var istek_v: Vector3 = ist if ist.length() > 0.3 else vv
		var a: float = Top.ZEMIN[top.zemin][1] + 0.015 * v * v
		var T := clampf(sqrt(2.0 * maxf(L - on, 0.15) / a), 0.35, 1.1)
		var tah: Array = o.tahmin(istek_v, T)
		var gelecek_yon: Vector3 = tah[1].normalized() if tah[1].length() > 0.5 else ileri
		var Q: Vector3 = tah[0] + gelecek_yon * L
		var D := Q - top.position; D.y = 0
		var u := maxf(D.length() / T + 0.5 * a * T, 0.6)
		# top oyuncudan en çok 3,5 m/sn hızlı itilir: tahmin oyuncunun hızlanacağını varsayar; hızlanmazsa (dönüş, rakip,
		# fikir değişimi) top önden kaçıyordu (ör. oyuncu 3,4 m/sn, top 10 m/sn)
		u = minf(u, maxf(v, 1.0) + lerpf(3.0, 1.8, s))           # depar hızında fark küçük: top önden kaçmaz
		var beceri: float = clampf(float(o.bilgi.get("hiz", 60)) / 99.0, 0.3, 1.0)
		var sapma := randfn(0.0, (0.03 + 0.07 * s) * (1.25 - beceri))
		yeni = (D.normalized() * u).rotated(Vector3.UP, sapma) * randf_range(0.96, 1.04)
	top.hiz = Vector3(yeni.x, 0.0, yeni.z)
	if top.position.y < Top.R + 0.01: top.hiz.y = 0.0
	_dokunus_t = 0.0; _surme_yon = ileri; _son_dokunus = 0.0; dokunus_say += 1
	if o == kontrol or v > 3.0: Ses.cal_konum("dokunus", clampf(0.25 + yeni.length() * 0.04, 0.25, 0.6), top.position)

# Top ayağa yakın değilse ve istenen yön topa doğru değilse oyuncu önce topa (topun 0,25 sn sonraki yerine) gider:
# PES'teki gibi top uzaktayken yön değiştirilemez, oyuncu topa ulaşıp sonra döner. Böylece kontrol oyuncuda kalır.
func _topa_yonel(o: Futbolcu, hedef: Vector3) -> Vector3:
	if hedef.length() < 0.3:
		# çubuk bırakıldı: top hâlâ yuvarlanıyorsa oyuncu ona yetişecek hızla gidip tabanla durdurur
		var r0 := top.position + Vector3(top.hiz.x, 0, top.hiz.z) * 0.2 - o.position; r0.y = 0
		var th0 := Vector2(top.hiz.x, top.hiz.z).length()
		if r0.length() < 0.6: return hedef
		return r0.normalized() * minf(maxf(th0 + 1.0, r0.length() * 2.0), 8.0)
	var r := top.position + Vector3(top.hiz.x, 0, top.hiz.z) * 0.25 - o.position; r.y = 0
	if r.length() < 0.9: return hedef
	# top açıldı ve uzaklaşıyor: yavaş çubukta da oyuncu topa yetişecek hızla gider (yoksa top yürüyen oyuncudan kaçıyordu)
	var kacis := Vector2(top.hiz.x, top.hiz.z).dot(Vector2(r.x, r.z).normalized())
	if r.length() > 1.6 and kacis > hedef.length() - 0.5:
		hedef = hedef.normalized() * minf(maxf(hedef.length(), kacis + 1.0), 8.0)
	var aci := r.angle_to(hedef)
	if aci < deg_to_rad(20): return hedef
	var w := clampf((r.length() - 0.9) / 0.7, 0.0, 1.0) * clampf((aci - deg_to_rad(20)) / deg_to_rad(40), 0.0, 1.0)
	var yon := (hedef.normalized() * (1.0 - w) + r.normalized() * w).normalized()
	return yon * hedef.length()

func _adim(_o: Futbolcu, _sol: bool):
	pass                                              # dokunuşlar _surme'de (ayak ucu temasına bağlı)

# ═════════════ pas, orta, şut, kayma ═════════════
# tur: "yer" yerden · "ara" ara pas (koşu yoluna) · "hava" orta / uzun pas
func _pas(o: Futbolcu, yon: Vector3, tur: String):
	yon.y = 0; yon = yon.normalized()
	var t := _takim(o)
	var en: Futbolcu = null; var ep := -1e9
	var manuel: bool = o == kontrol and not yapay_ev and Ayar.kontrol_yardimi == "manuel"
	for a in ([] if manuel else _aktif(t)):
		if a == o: continue
		var d: Vector3 = a.position - o.position; d.y = 0
		var uz: float = d.length()
		var ilerleme: float = (a.position.x - o.position.x) * hy(t) / 30.0
		var puan: float = d.normalized().dot(yon) * 3.0 - uz * 0.035 - _yol_kapali(o.position, a.position, t) * 2.5 + ilerleme
		if tur == "hava": puan += clampf(uz / 30.0, 0.0, 1.0)
		if puan > ep: ep = puan; en = a
	var hedef := (en.position + en.hiz * (1.4 if tur == "ara" else 0.6)) if en else o.position + yon * 15.0
	if tur == "ara" and en: hedef += Vector3(hy(t) * 4.0, 0, 0)
	var d := hedef - o.position; d.y = 0
	var uz := d.length()
	var v: Vector3
	if tur == "hava":
		var sure_h := clampf(uz / 18.0, 0.7, 2.2)
		v = d / sure_h; v.y = 0.5 * Top.G * sure_h
	else:
		v = d.normalized() * clampf(sqrt(2.0 * 1.8 * uz) + 2.5, 7.0, 21.0)
	# beceri hata payı (robotik değil)
	var pas_d: float = (0.07 - 0.06 * o.bilgi.get("pas", 60) / 99.0) / zorluk(_takim(o))
	v = v.rotated(Vector3.UP, randf_range(-pas_d, pas_d))
	o.eylem("pas", 1.3)
	_baraj_list = []
	_bekleyen_vurus[o] = [0.22, v, Vector3.ZERO, "pas"]
	ist[t]["pas"] += 1
	_son_pas = [o, _oyun_t]                          # Z15: asist için son pası atan
	# ofsayt: pas anında alıcı, sondan ikinci savunmacının ve topun gerisinde değilse
	_ofsayt_aday = en if en and _ofsayt_konumu(en) else null
	if _pas_teshis.size() > 0 and en: _pas_teshis["alici_mevki_%d" % (en.get_index() % 11)] = _pas_teshis.get("alici_mevki_%d" % (en.get_index() % 11), 0) + 1; _pas_teshis["ofsayt_aday"] = _pas_teshis.get("ofsayt_aday", 0) + (1 if _ofsayt_aday else 0)
	ana.pas_hedefi = en
	_alici = en; _alici_sure = 3.0
	_pas_yolda = true; _pas_gecen = 0.0
	surucu = null

func _ofsayt_farki(a: Futbolcu) -> float:
	var t := _takim(a); var y := hy(t)
	var savunma: Array = _aktif(-t).map(func(r): return r.position.x * y)
	savunma.sort(); savunma.reverse()
	var cizgi: float = maxf(savunma[1] if savunma.size() > 1 else 0.0, top.position.x * y)
	return a.position.x * y - cizgi

func _ofsayt_konumu(a: Futbolcu) -> bool:
	if antrenman: return false
	var t := _takim(a); var y := hy(t)
	var s := a.position.x * y
	if s <= 0.0: return false                         # kendi yarı sahası
	var savunma: Array = _aktif(-t).map(func(r): return r.position.x * y)
	savunma.sort(); savunma.reverse()
	var cizgi: float = maxf(savunma[1] if savunma.size() > 1 else 0.0, top.position.x * y)
	return s > cizgi + 0.25

# tur: "normal" · "plase" (çift dokunuş, isabetli ve yumuşak) · "asirt" (aşırtma) · "penalti"
func _sut(o: Futbolcu, guc: float, istek: Vector3, tur := "normal"):
	var t := _takim(o)
	var kale := _kale(t)
	var nisan_z := clampf(istek.z * 3.2, -3.3, 3.3) if istek.length() > 0.2 else randf_range(-2.8, 2.8)
	if o == kontrol and not yapay_ev and Ayar.kontrol_yardimi == "otomatik":
		nisan_z = -signf(o.position.z if o.position.z != 0.0 else 1.0) * 2.7      # uzak köşe
	var hedef := kale + Vector3(0, 0, nisan_z)
	var d := hedef - o.position; d.y = 0
	var uz := d.length()
	var hiz := 16.0 + 14.0 * guc
	if tur == "plase": hiz = 15.0 + 6.0 * guc
	var v := d.normalized() * hiz
	v.y = hiz * (0.04 + 0.15 * guc) + uz * 0.05
	if tur == "asirt":
		var sure_h := clampf(uz / 16.0, 0.8, 1.6); v = d / sure_h; v.y = 0.5 * Top.G * sure_h * 1.05
	# isabet: güç arttıkça sapma artar; plase daha isabetli
	var sapma: float = (0.02 + guc * 0.06) * (0.5 if tur == "plase" else 1.0) * (1.45 - 0.8 * o.bilgi.get("sut", 60) / 99.0)
	v = v.rotated(Vector3.UP, randf_range(-sapma, sapma))
	v.y *= randf_range(0.85, 1.15)
	var falso := Vector3(0, -istek.x * 40.0 * hy(t), 0) if absf(istek.x) > 0.3 else Vector3.ZERO
	o.eylem("sut" if tur != "penalti" else "penalti", 1.2)
	_bekleyen_vurus[o] = [0.3, v, falso, "sut"]
	ist[t]["sut"] += 1
	surucu = null
	_son_sut = {"t": _oyun_t, "takim": t}
	son_sut_tur = tur
	for b in _baraj_list:
		if is_instance_valid(b) and _oyunda(b): ana.get_tree().create_timer(0.2).timeout.connect(b.zipla)
	_baraj_list = []
	_anlat("penaltiOnce" if tur == "penalti" else "sut", o, {"uzaklik": uz})

func _kay(o: Futbolcu):
	if o.eylem_suresi > 0.0: return
	o.eylem(["kay_1", "kay_2", "kay_3"][randi() % 3], 1.3)
	o.set_meta("kayiyor", 0.7)
	var hiz_k := 1.25 if top.zemin == "islak" else 1.0               # yağmurda daha uzağa kayar
	o.hiz = o.global_transform.basis.z * maxf(o.hiz.length(), 5.0) * hiz_k

func _bekleyen_vuruslar(dt: float):
	for o in _bekleyen_vurus.keys():
		var b: Array = _bekleyen_vurus[o]
		b[0] -= dt
		if b[3] == "tac" and b[0] > 0.0:          # taç: bırakış anına kadar top atanın ellerinde, baş üstünde (önceden düşüyordu)
			top.position = Vector3(o.position.x, 2.05, signf(o.position.z) * minf(absf(o.position.z), Ayar.SAHA_Z - 0.2)); top.vur(Vector3.ZERO)
		if b[0] <= 0.0:
			var tm := Vector2(top.position.x - o.position.x, top.position.z - o.position.z).length()
			if b[3] in ["pas", "sut"] and tm >= 1.8 and tm < 2.6 and top.position.y < 0.6:
				# top ayaktan biraz uzaklaşmış: vuruş anında ayağın önüne alınır (vuruş boşa gitmesin)
				top.position = o.position + o.global_transform.basis.z * 0.7 + Vector3(0, Top.R, 0); tm = 0.7
			elif b[3] == "pas" and tm >= 1.8:
				ist[_takim(o)]["pas"] -= 1; _pas_yolda = false; _alici = null      # vuruş olmadı: pas sayılmaz
			if tm < 1.8:
				top.position.y = maxf(top.position.y, Top.R)
				var v: Vector3 = b[1]
				# Şut bloğu: şut yolunun ilk 9 m'sinde savunmacı varsa top ona çarpıp sapabilir (çoğu korner olur)
				var _bloklayan: Futbolcu = null
				if b[3] == "sut":
					for r in _aktif(-_takim(o)):
						if _kaleci(r): continue
						var rv: Vector3 = r.position - top.position; rv.y = 0
						var ileri: float = rv.dot(Vector3(v.x, 0, v.z).normalized())
						if ileri > 0.6 and ileri < 9.0 and (rv - Vector3(v.x, 0, v.z).normalized() * ileri).length() < 0.9 and randf() < 0.45:
							v = Vector3(v.x * 0.55, absf(v.y) + 2.0, v.z + randf_range(-1.0, 1.0) * 9.0)
							_bloklayan = r
							break
				top.vur(v, b[2]); _son_dokunan = _bloklayan if _bloklayan else o; _son_dokunus = 0.0
				if b[3] == "sut" and _bloklayan == null and _isabetli(v, o): ist[_takim(o)]["isabetli"] += 1
				if b[3] == "sut" and OS.get_cmdline_user_args().has("--sut-iz"): print("ŞUT p=%s v=%s blok=%s isabet=%s" % [top.position.snapped(Vector3.ONE*0.1), v.snapped(Vector3.ONE*0.1), _bloklayan != null, _isabetli(v, o)])
			_bekleyen_vurus.erase(o)

func _isabetli(v: Vector3, o) -> bool:
	var kale := _kale(_takim(o))
	if absf(v.x) < 0.1: return false
	var tt := (kale.x - top.position.x) / v.x
	if tt <= 0.0: return false
	var p := top.position + v * tt
	p.y -= 0.5 * Top.G * tt * tt                           # yerçekimi (önceden yok sayılıyordu: kafa/aşırtma "isabetsiz" sayılıyordu)
	return absf(p.z) < Ayar.KALE_YARI and p.y < Ayar.KALE_YUK + 0.5

# En iyi pas seçeneği: [oyuncu, puan] (yoksa []). Puan ~0..2.
func _en_iyi_pas(o: Futbolcu, t: int) -> Array:
	var en: Futbolcu = null; var ep := -1e9
	for a in _aktif(t):
		if a == o or _kaleci(a): continue
		var uz: float = a.position.distance_to(o.position)
		if uz < 5.0 or uz > 45.0: continue
		var bos := 99.0
		for r in _aktif(-t): bos = minf(bos, r.position.distance_to(a.position))
		var ilerleme: float = (a.position.x - o.position.x) * hy(t)
		var puan: float = clampf(bos / 6.0, 0.0, 1.0) * 0.9 + clampf(ilerleme / 20.0, -0.6, 0.8) \
			- _yol_kapali(o.position, a.position, t) * 1.4 - maxf(uz - 25.0, 0.0) * 0.02
		if _ofsayt_konumu(a): puan -= 0.2       # pasçı her zaman göremez
		if puan > ep: ep = puan; en = a
	return [en, ep] if en else []

# Belirli bir arkadaşa pas (yön onun konumuna)
func _pas_kime(o: Futbolcu, a: Futbolcu, tur: String):
	var hedef_yon := a.position + a.hiz * 0.6 - o.position
	_pas(o, hedef_yon, tur)

func _yol_kapali(a: Vector3, b: Vector3, t: int) -> float:
	var k := 0.0
	var ab := b - a; var l := maxf(ab.length(), 0.1)
	for r in _aktif(-t):
		var s := clampf((r.position - a).dot(ab) / (l * l), 0.0, 1.0)
		var d: float = (a + ab * s).distance_to(r.position)
		if d < 2.0: k += 1.0 - d / 2.0
	return k

# ═════════════ faul, kart, avantaj, ofsayt ═════════════
func _faul_kontrol():
	# kayarak müdahale: topa önce değen temiz; önce adama ya da arkadan → faul
	for t in [1, -1]:
		for o in _aktif(t):
			if not o.has_meta("kayiyor") or o.get_meta("kayiyor") <= 0.0: continue
			o.set_meta("kayiyor", o.get_meta("kayiyor") - 1.0 / 60.0)
			var top_yakin: bool = o.position.distance_to(top.position) < 1.0
			for r in _aktif(-t):
				if r.position.distance_to(o.position) < 0.9:
					o.set_meta("kayiyor", 0.0)
					if top_yakin and randf() < 0.82:
						top.vur(o.global_transform.basis.z * 6.0); surucu = null; _son_dokunan = o
					else:
						var arkadan: bool = o.global_transform.basis.z.dot(r.global_transform.basis.z) > 0.5
						_faul(o, r, arkadan)
					return
			if top_yakin and surucu and _takim(surucu) != t:
				top.vur(o.global_transform.basis.z * 6.0); surucu = null; _son_dokunan = o; o.set_meta("kayiyor", 0.0)

func _faul(faulcu: Futbolcu, magdur: Futbolcu, arkadan: bool):
	var t := _takim(magdur)
	ist[_takim(faulcu)]["faul"] += 1
	magdur.eylem("faul_dus", 1.0)
	_olay("faul", faulcu, {})
	if Ortak.ayar("sakatlik_acik", true) != false and randf() < (0.12 if arkadan else 0.04) and not magdur.has_meta("sakat") and not _kaleci(magdur): _sakatlik(magdur)
	var nokta := magdur.position
	var ceza := absf(nokta.x) > Ayar.SAHA_X - 16.5 and absf(nokta.z) < 20.16 and signf(nokta.x) == hy(t)
	var spot := Vector3(hy(t) * (Ayar.SAHA_X - 11.0), 0, 0)
	# Hakem hatası (2026-12-20): ceza sahasındaki faulü görmeyebilir; VAR bazen düzeltir, bazen kaçar → tartışmalı karar
	if ceza and randf() < float(hakem.get("hata", 0.0)) and not (var_uygun() and randf() < 0.5):
		tartisma += 1
		_olay("tartismali", magdur, {"tur": "penalti_verilmedi"})
		return
	# VAR (Z12): penaltı kararlarının bir kısmı saha kenarı monitöründe incelenir; iptal edilirse kart da verilmez
	if ceza and var_uygun() and randf() < 0.3:
		var iptal := randf() < 0.35
		if not iptal: _faul_karti(faulcu, arkadan, true)
		var pdevam := func():
			if iptal: _var_top_kaleciye(-t)
			else: _duran_baslat("penalti", t, spot)
		_var_basla({"tur": "penalti", "oyuncu": magdur, "iptal": iptal, "monitor": true, "nokta": spot, "takim": t, "devam": pdevam})
		return
	# kart: arkadan sert müdahale sarı (bazen kırmızı); son adamken net pozisyonu engelleme kırmızı
	var kart := _faul_karti(faulcu, arkadan, false)
	var devam := func():
		if ceza: _duran_baslat("penalti", t, spot)
		else: _duran_baslat("serbest", t, Vector3(nokta.x, 0, nokta.z))
	if kart == "kirmizi" and var_uygun() and randf() < 0.3:      # VAR: doğrudan kırmızı kart incelemesi (monitör)
		var iptal2 := randf() < 0.4
		_var_basla({"tur": "kirmizi", "oyuncu": faulcu, "iptal": iptal2, "monitor": true, "takim": t,
			"devam": func(): _kart(faulcu, "sari" if iptal2 else "kirmizi"); devam.call()})
		return
	if kart != "": _kart(faulcu, kart)
	# avantaj: fauldan sonra top hâlâ fauldan zarar gören takımdaysa ve rakip yarı sahadaysa oyun sürer
	if surucu and _takim(surucu) == t and surucu != magdur and signf(top.position.x) == hy(t) and randf() < float(hakem.get("avantaj", 0.75)) + 0.25:
		_avantaj = 2.0; _yaz("AVANTAJ", 1.4); _anlat("avantaj", magdur); return
	devam.call()

# Faul kartı kararı: "" · "sari" · "kirmizi" (hemen_ver: kartı hemen gösterir)
func _faul_karti(faulcu: Futbolcu, arkadan: bool, hemen_ver: bool) -> String:
	var son_adam := _son_adam(faulcu)
	var hk: float = {"yumusak": 0.6, "sert": 1.5}.get(str(Ortak.ayar("hakem", "normal")), 1.0) * float(hakem.get("sertlik", 1.0))     # Admin Paneli → hakem sertliği × hakem kişiliği
	var k := ""
	if (arkadan and randf() < 0.3 * hk) or (son_adam and randf() < 0.45 * hk) or randf() < 0.1 * hk:
		k = "kirmizi" if (son_adam and randf() < 0.25) or randf() < 0.03 else "sari"
	if hemen_ver and k != "": _kart(faulcu, k)
	return k

# Sakatlık: oyuncu topallar (hızı %55); yapay zekâ takımı hemen değiştirir, kullanıcıya duyurulur.
func _sakatlik(o: Futbolcu):
	o.set_meta("sakat", true); o.set_meta("sakatlandi", true)
	var t := _takim(o)
	_yaz("SAKATLIK: %s" % o.bilgi.get("soyad", ""), 2.5)
	_olay("sakatlik", o, {})
	if t == -1 or yapay_ev:
		var yedekler: Array = o.get_parent().get_meta("yedek_%d" % t, []) if o.get_parent().has_meta("yedek_%d" % t) else []
		if yedekler.size() > 0 and degistir(t, o, yedekler.pop_front()):
			o.set_meta("sakat", false)
			o.get_parent().set_meta("yedek_%d" % t, yedekler)

func _son_adam(o) -> bool:
	var t := _takim(o)
	for a in _aktif(t):
		if a != o and not _kaleci(a) and a.position.x * -hy(t) > o.position.x * -hy(t): return false
	return true

func _kart(o: Futbolcu, tur: String):
	var t := _takim(o)
	if tur == "sari":
		o.set_meta("sari", o.get_meta("sari") + 1)
		ist[t]["sari"] += 1
		if o.get_meta("sari") >= 2:
			o.set_meta("kirmizi", true)
			_yaz("İKİNCİ SARIDAN KIRMIZI", 2.2); _olay("ikinci_sari", o, {}); _oyundan_cik(o); ist[t]["kirmizi"] += 1
			return
		_yaz("SARI KART", 1.8); _olay("sari", o, {})
	else:
		ist[t]["kirmizi"] += 1; o.set_meta("kirmizi", true)
		_yaz("KIRMIZI KART", 2.2); _olay("kirmizi", o, {}); _oyundan_cik(o)

func _oyundan_cik(o: Futbolcu):
	o.set_meta("oyunda", false)
	o.visible = false; o.position = Vector3(0, -50, 60)
	if o == kontrol: _oyuncu_degistir()
	if o == kontrol_dep:
		var k0 := kontrol; kontrol = kontrol_dep; _oyuncu_degistir(); kontrol_dep = kontrol; kontrol = k0
	if o == surucu: surucu = null

# Yan hakem 40 cm'den dar ofsaytı yarı yarıya kaçırır; o atakta gol olursa VAR inceler ve iptal eder (istem §7.6).
var _kacan_ofsayt := {}               # {oyuncu, takim, zaman}
var _son_pas: Array = []               # [pasçı, zaman] (Z15 asist)
func _ofsayt(o: Futbolcu):
	var t := _takim(o)
	if Ayar.var_acik and Ortak.ayar("var_acik", true) != false and _ofsayt_farki(o) < 0.4 and randf() < 0.5:
		_kacan_ofsayt = {"oyuncu": o, "takim": t, "zaman": sure, "cizgi": (o.position.x * hy(t) - _ofsayt_farki(o)) * hy(t), "nokta": o.position}
		return
	ist[t]["ofsayt"] += 1
	_yaz("OFSAYT", 1.8); _olay("ofsayt", o, {"nokta": o.position})
	_duran_baslat("serbest", -t, Vector3(o.position.x, 0, o.position.z))

# ═════════════ VAR (Z12) ═════════════
# Akış: hakem kulaklığa dokunur (VAR kontrolü) → ofsayt: VAR tekrarı (ofsayt çizgisiyle) → karar;
# monitör incelemesi (penaltı, kırmızı kart): hakem ekran işareti yapar → saha kenarındaki monitöre yürür → izler
# (saha kenarı tekrarı) → döner → yeniden ekran işareti → kararı işaretle gösterir → oyun karara göre sürer.
# Yapay zekâ maçlarında (simülasyon) karar beklemeden uygulanır.
const VAR_MONITOR := Vector3(-4.5, 0, 35.4)       # stadyum.gd _var_monitoru ile aynı (SAHA_Z + 1,4)
var _var := {}
func var_uygun() -> bool:
	return Ayar.var_acik and Ortak.ayar("var_acik", true) != false and not antrenman and _ps.is_empty() and ana.get("ag") == null and durum == "oyun"

func _var_basla(v: Dictionary):
	durum = "var"; surucu = null; _avantaj = 0.0; kaleci_elde = null
	v["asama"] = "kulak"; v["t"] = 0.0
	_var = v
	_olay("var", v.get("oyuncu"), {"tur": v.tur})
	var h = _var_hakem()
	if yapay_ev or h == null:                                   # simülasyon: hemen karar
		_var_bitir(); return
	if ana.hakemler: ana.hakemler.serbest = false
	h.kol_poz("kulak", 2.6)

func _var_hakem() -> Futbolcu:
	return ana.hakemler.orta if ana.get("hakemler") and ana.hakemler else null

func var_konu() -> String:
	return {"ofsayt_gol": "GOL · OFSAYT", "penalti": "PENALTI", "kirmizi": "KIRMIZI KART"}.get(str(_var.get("tur", "")), "")

func var_karar_yazi() -> String:
	var i: bool = _var.get("iptal", false)
	match str(_var.get("tur", "")):
		"ofsayt_gol": return "GOL İPTAL · OFSAYT"
		"penalti": return "PENALTI İPTAL" if i else "PENALTI"
		"kirmizi": return "KIRMIZI İPTAL · SARI KART" if i else "KIRMIZI KART"
	return ""

func _var_adim(dt: float):
	var h := _var_hakem()
	if h == null: _var_bitir(); return
	_var.t += dt
	var t: float = _var.t
	var odak: Vector3 = top.position
	match str(_var.asama):
		"kulak":                                             # VAR odasıyla konuşma
			h.sur(Vector3.ZERO, dt)
			if t > 2.8:
				if _var.monitor:
					_var.asama = "tv1"; _var.t = 0.0; h.kol_poz("tv", 1.9)
				else:
					_var.asama = "tekrar"; _var.t = 0.0; _olay("var_tekrar", null, {"cizgi": _var.get("cizgi", 999.0)})
		"tv1":                                               # saha kenarı incelemesi işareti
			h.sur(Vector3.ZERO, dt)
			if t > 2.0: _var.asama = "yuru"; _var.t = 0.0
		"yuru":                                              # monitöre yürür (koşar adım)
			var hedef := VAR_MONITOR + Vector3(0, 0, -1.1)
			if _yuru(h, hedef, 0.0, dt, 6.0) or t > 12.0:
				h.position = Vector3(hedef.x, h.position.y, hedef.z)
				_var.asama = "izle"; _var.t = 0.0
		"izle":                                              # monitörde izler; sonra tekrar gösterilir
			_yuru(h, VAR_MONITOR + Vector3(0, 0, -1.1), 0.0, dt, 1.0)
			if t > 2.2 and not _var.has("tekrar_istendi"):
				_var["tekrar_istendi"] = true; _olay("var_tekrar", null, {"monitor": true})
		"don":                                               # sahaya birkaç adım
			var hedef2 := VAR_MONITOR + Vector3(1.5, 0, -6.0)
			if _yuru(h, hedef2, PI, dt, 3.0) or t > 5.0:
				_var.asama = "tv2"; _var.t = 0.0; h.kol_poz("tv", 1.9)
		"tv2":
			h.sur(Vector3.ZERO, dt)
			if t > 2.0: _var_karar_isareti(h)
		"tekrar":
			h.sur(Vector3.ZERO, dt)
		"karar":
			h.sur(Vector3.ZERO, dt)
			if t > 2.6: _var_bitir()
	if _var.is_empty(): return
	if str(_var.asama) in ["kulak", "tv1", "tv2", "tekrar"]:
		var b := odak - h.position; b.y = 0
		if b.length() > 0.5: h.rotation.y = lerp_angle(h.rotation.y, atan2(b.x, b.z), clampf(dt * 3.0, 0.0, 1.0))

# ana: tekrar bitti
func var_tekrar_bitti():
	if _var.is_empty(): return
	if _var.monitor: _var.asama = "don"; _var.t = 0.0
	else: _var_karar_isareti(_var_hakem())

func _var_karar_isareti(h: Futbolcu):
	_var.asama = "karar"; _var.t = 0.0
	_olay("var_karar", _var.get("oyuncu"), {"yazi": var_karar_yazi(), "iptal": _var.get("iptal", false)})
	if h == null: return
	match str(_var.tur):
		"ofsayt_gol": h.kol_poz("isaret", 2.6, Vector3(0, 1, 0))                 # endirekt serbest vuruş: kol yukarı
		"penalti":
			if _var.iptal: h.kol_poz("isaret", 2.6, Vector3(0, 0.9, 0.0) + h.global_transform.basis.z * 0.3)
			else:
				var y: Vector3 = (_var.nokta - h.position); y.y = 0
				h.kol_poz("isaret", 2.6, y.normalized() + Vector3(0, -0.35, 0))   # penaltı noktası
		"kirmizi": h.eylem("kl_yonlendir_2", 1.2)

func _var_bitir():
	var v := _var
	_var = {}
	if ana.get("hakemler") and ana.hakemler: ana.hakemler.serbest = true
	durum = "oyun"
	if v.has("devam"): (v.devam as Callable).call()

# VAR penaltıyı iptal etti: top savunan takımın kalecisine verilir (hakem topu, IFAB 8.2)
func _var_top_kaleciye(sav: int):
	var k: Futbolcu = null
	for o in _aktif(sav): if _kaleci(o): k = o
	if k == null: _duran_baslat("kale", sav, Vector3(hy(-sav) * (Ayar.SAHA_X - 5.5), 0, 0)); return
	surucu = k; _son_dokunan = k; kaleci_elde = k
	top.position = k.position + Vector3(0, 1.0, 0); top.vur(Vector3.ZERO)
	durum = "oyun"

# Oyuncu değişikliği (istem §7.5): sahadaki oyuncunun yerine yedek girer; en çok 5 değişiklik.
func degistir(t: int, cikan: Futbolcu, giren_kayit: Dictionary) -> bool:
	if degisiklik[t] >= 5 or not _oyunda(cikan): return false
	degisiklik[t] += 1
	var eski: Dictionary = cikan.bilgi
	cikan.kimlik(giren_kayit, Color(0.97, 0.97, 0.97) if t == 1 else Color(1.0, 0.85, 0.1))
	cikan.set_meta("sari", 0)
	cikan.set_meta("sakat", false)
	_yaz("DEĞİŞİKLİK  %s ‹› %s" % [eski.get("no", ""), giren_kayit.get("no", "")], 2.2)
	_olay("degisiklik", cikan, {"cikan": eski, "giren": giren_kayit})
	return true

# ═════════════ kurallar: gol ve top dışarı ═════════════
var hakem := {"ad": "", "sertlik": 1.0, "avantaj": 0.75, "hata": 0.0}     # hakem kişiliği (HakemKadrosu)
var tartisma := 0                   # tartışmalı karar sayısı
var sertlik_carpani := 1.0           # derbi (2026-12-20): adama yapılan müdahale olasılığı ×1,45
var antrenman := false               # antrenman: süre işlemez, faul/ofsayt yok, top dışarı çıkınca ana.antrenman karar verir
func _kurallar():
	var p := top.position
	if antrenman:
		if absf(p.x) > Ayar.SAHA_X + Top.R or absf(p.z) > Ayar.SAHA_Z + Top.R:
			var gol: bool = absf(p.x) > Ayar.SAHA_X + Top.R and absf(p.z) < Ayar.KALE_YARI and p.y < Ayar.KALE_YUK and signf(p.x) == hy(1)
			if gol: skor[1] += 1; _yaz("GOL!", 1.2); Ses.cal("ag", 1.0)
			surucu = null
			ana.antrenman.top_cikti(gol)
		return
	if not _ps.is_empty() and absf(p.z) > Ayar.SAHA_Z + Top.R: _ps_sonuc(false); return    # penaltı auta gitti
	if absf(p.x) > Ayar.SAHA_X + Top.R:
		if not _ps.is_empty():                           # penaltı atışı: kaleye girdi mi
			_ps_sonuc(absf(p.z) < Ayar.KALE_YARI and p.y < Ayar.KALE_YUK); return
		if absf(p.z) < Ayar.KALE_YARI and p.y < Ayar.KALE_YUK and _tac_atan == null:     # taçtan doğrudan gol olmaz → aşağıda kale vuruşu / korner
			_gol_atan = 1 if signf(p.x) == hy(1) else -1
			# VAR: atak kaçırılmış bir ofsayttan geldiyse (son 12 sn) gol iptal
			if not _kacan_ofsayt.is_empty() and _kacan_ofsayt.takim == _gol_atan and sure - float(_kacan_ofsayt.zaman) < 12.0:
				var ko := _kacan_ofsayt
				_kacan_ofsayt = {}
				var ofs: Futbolcu = ko.oyuncu
				var fn: Vector3 = ko.nokta
				var odevam := func():
					ist[_takim(ofs)]["ofsayt"] += 1
					_olay("gol_iptal", ofs, {})
					_duran_baslat("serbest", -_takim(ofs), Vector3(fn.x, 0, fn.z))
				durum = "oyun"
				_var_basla({"tur": "ofsayt_gol", "oyuncu": ofs, "iptal": true, "monitor": false, "cizgi": ko.cizgi, "takim": _gol_atan, "devam": odevam})
				return
			_kacan_ofsayt = {}
			skor[_gol_atan] += 1; ist[_gol_atan]["gol"] += 1
			durum = "gol"; durum_sure = 99.0; surucu = null
			_yaz("GOOOL!", 2.8)
			var atan: Futbolcu = _son_dokunan if _son_dokunan and _takim(_son_dokunan) == _gol_atan else null
			_olay("gol", atan, {"kendi_kalesine": _son_dokunan != null and _takim(_son_dokunan) != _gol_atan})
			if atan and not _son_pas.is_empty() and is_instance_valid(_son_pas[0]) and _son_pas[0] != atan and _takim(_son_pas[0]) == _gol_atan and _oyun_t - float(_son_pas[1]) < 10.0:
				_olay("asist", _son_pas[0], {})
			_son_pas = []
			if OS.get_cmdline_user_args().has("--gol-iz"): print("GOL t=%d son=%s (%s) kaleci=%s hiz=%s y=%.2f" % [_gol_atan, _son_dokunan.name if _son_dokunan else "-", _takim(_son_dokunan) if _son_dokunan else 0, _kaleci(_son_dokunan) if _son_dokunan else false, top.hiz.snapped(Vector3.ONE*0.1), p.y])
			_gol_akis_baslat(atan)
			return
		var savunan := 1 if signf(p.x) == -hy(1) else -1     # bu kaleyi savunan takım
		if _son_dokunan and _takim(_son_dokunan) == savunan:
			ist[-savunan]["korner"] += 1
			_duran_baslat("korner", -savunan, Vector3(signf(p.x) * (Ayar.SAHA_X - 0.4), 0, signf(p.z if p.z != 0.0 else 1.0) * (Ayar.SAHA_Z - 0.4)))
		else:
			_duran_baslat("kale", savunan, Vector3(signf(p.x) * (Ayar.SAHA_X - 5.5), 0, signf(p.z) * 5.0))
	elif absf(p.z) > Ayar.SAHA_Z + Top.R:
		var t := -_takim(_son_dokunan) if _son_dokunan else 1
		_duran_baslat("tac", t, Vector3(clampf(p.x, -Ayar.SAHA_X + 1.0, Ayar.SAHA_X - 1.0), 0, signf(p.z) * (Ayar.SAHA_Z + 0.3)))

# ═════════════ duran toplar ═════════════
const DURAN_YAZI := {"serbest": "SERBEST VURUŞ", "korner": "KORNER", "penalti": "PENALTI", "tac": "TAÇ", "kale": "KALE VURUŞU"}

func _duran_baslat(tur: String, t: int, nokta: Vector3):
	var eski := {}                                    # hazırlık için: herkesin şimdiki yeri (dizilişten sonra geri konur)
	for tt in [1, -1]: for o in _aktif(tt): eski[o] = [o.position, o.rotation.y]
	var top_eski := top.position; var top_hiz := top.hiz
	surucu = null; _ofsayt_aday = null
	durum = "duran"
	if DURAN_YAZI.has(tur): _yaz(DURAN_YAZI[tur], 1.5)
	if tur == "kale" and _oyun_t - _son_sut.t < 4.0 and _son_sut.takim == -t: _anlat("kacti", null, {"takim_sut": _son_sut.takim})
	if tur in ["korner", "serbest", "penalti", "tac", "kale"]: _anlat(tur, null, {"duran_takim": t})
	# vurucu: duran top uzmanı (yoksa en yakın oyuncu; kale vuruşunda kaleci)
	var vurucu: Futbolcu
	if tur == "kale": vurucu = takim[t][0]
	else:
		var uzman = ana.duran_top_uzmani(t, tur, nokta) if ana.has_method("duran_top_uzmani") else null
		vurucu = uzman if uzman and _oyunda(uzman) else _en_yakin(_aktif(t).filter(func(o): return not _kaleci(o)), nokta)
	duran = {"tur": tur, "takim": t, "nokta": nokta, "vurucu": vurucu, "sure": 0.0}
	if t == 1 and not yapay_ev: kontrol = vurucu
	elif t == -1 and uzak_giris: kontrol_dep = vurucu
	var hedef := _kale(t)
	var geri := (nokta - hedef); geri.y = 0
	if tur == "tac": geri = Vector3(0, 0, signf(nokta.z))
	vurucu.position = nokta + geri.normalized() * (0.0 if tur == "tac" else 0.9)
	var bak := nokta - vurucu.position if tur != "tac" else Vector3(0, 0, -signf(nokta.z))
	vurucu.rotation.y = atan2(bak.x, bak.z)
	vurucu.hiz = Vector3.ZERO
	top.position = Vector3(nokta.x, Top.R if tur != "tac" else 2.1, nokta.z); top.vur(Vector3.ZERO)
	if tur == "tac": top.position.z = signf(nokta.z) * (Ayar.SAHA_Z - 0.2)
	_dizil(tur, t, nokta)
	if tur != "baslama" and not antrenman: _hazirlik_kur(eski, top_eski, top_hiz)

# ═════════════ penaltı atışları (IFAB) ═════════════
# Hakem yazı tura ile kaleyi ve ilk atan takımı belirler; iki takım sırayla (ABAB) 5'er atış, biri yetişemeyecek duruma
# düşünce biter; eşitse ani ölüm. Atanlar ve kaleciler dışında herkes orta yuvarlakta bekler. Kullanıcı kendi atışını
# yapar (duran top penaltısı gibi), rakip atışlarında kalecisi yapay zekâ ile tepki verir.
var _ps := {}
func penalti_atislari_baslat():
	surucu = null
	var ilk := 1 if randf() < 0.5 else -1
	_ps = {"sira": [ilk, -ilk], "atis": {1: [], -1: []}, "gol": {1: 0, -1: 0}, "no": 0, "ara_t": 2.5, "ucus_t": 0.0, "dizi": {1: 0, -1: 0}}
	_olay("penalti_atislari", null, {})
	durum = "penalti_ara"

func _ps_ara(dt: float):
	_olu_sure += dt
	_ps.ara_t -= dt
	for t in [1, -1]:
		for o in _aktif(t): o.sur(Vector3.ZERO, dt)
	if _ps.ara_t > 0.0: return
	if _ps_bitti():
		penalti = [_ps.gol[1], _ps.gol[-1]]
		_ps = {}; durum = "bitti"; surucu = null
		_olay("mac_sonu", null, {}); return
	_ps_atis_kur()

func _ps_bitti() -> bool:
	var a: int = _ps.atis[1].size(); var b: int = _ps.atis[-1].size()
	var ga: int = _ps.gol[1]; var gb: int = _ps.gol[-1]
	if a <= 5 and b <= 5:
		if ga + (5 - a) < gb or gb + (5 - b) < ga: return true          # yetişemez
		return a == 5 and b == 5 and ga != gb
	return a == b and ga != gb                                          # ani ölüm: eşit sayıda atış, fark var

func _ps_atis_kur():
	var t: int = _ps.sira[int(_ps.no) % 2]
	_ps.no += 1
	# atış kalesi hep +x tarafı: atan takımın hücum yönü +1 olacak şekilde
	var tek := devre % 2 == 1
	ters = (not tek) if t == 1 else tek
	var adaylar: Array = _aktif(t).filter(func(o): return not _kaleci(o))
	adaylar.sort_custom(func(x, y): return int(x.bilgi.get("sut", 60)) > int(y.bilgi.get("sut", 60)))
	if adaylar.is_empty(): adaylar = _aktif(t)
	var v: Futbolcu = adaylar[int(_ps.dizi[t]) % adaylar.size()]; _ps.dizi[t] += 1
	var kl: Futbolcu = takim[-t][0]
	_ps["kaleci"] = kl; _ps["atan"] = t; _ps.ucus_t = 0.0
	var nokta := Vector3(Ayar.SAHA_X - 11.0, 0, 0)
	var eski := {}
	for tt in [1, -1]: for o in _aktif(tt): eski[o] = [o.position, o.rotation.y]
	var top_eski := top.position
	# hedef yerler: orta yuvarlakta iki sıra, atış kalecisi çizgide, diğer kaleci ceza sahası dışında
	var sira := {1: 0, -1: 0}
	for tt in [1, -1]:
		for o in _aktif(tt):
			if o == v: o.position = nokta + Vector3(-1.2, 0, 0.3); o.rotation.y = PI / 2; continue
			if o == kl: o.position = Vector3(Ayar.SAHA_X - 0.3, 0, 0); o.rotation.y = -PI / 2; continue
			if _kaleci(o): o.position = Vector3(Ayar.SAHA_X - 19.0, 0, 12.0); o.rotation.y = -PI / 2; continue
			o.position = Vector3(-6.0 + sira[tt] * 1.2, 0, -1.2 if tt == 1 else 1.2); o.rotation.y = PI / 2; sira[tt] += 1
	duran = {"tur": "penalti", "takim": t, "nokta": nokta, "vurucu": v, "sure": 0.0}
	durum = "duran"; surucu = null; _ofsayt_aday = null
	if t == 1 and not yapay_ev: kontrol = v
	elif t == -1 and uzak_giris: kontrol_dep = v
	top.position = Vector3(nokta.x, Top.R, nokta.z); top.vur(Vector3.ZERO)
	_hazirlik_kur(eski, top_eski, Vector3.ZERO)

func _ps_ucus(dt: float):
	_ps.ucus_t += dt
	var dur: bool = top.hiz.length() < 1.2 and float(_ps.ucus_t) > 1.0
	if kaleci_elde or dur or _ps.ucus_t > 3.5 or top.position.x < Ayar.SAHA_X - 20.0: _ps_sonuc(false)

func _ps_sonuc(gol: bool):
	if OS.get_cmdline_user_args().has("--ps-iz"): print("PS sonuç gol=%s top=%s hız=%s uçuş=%.2f elde=%s" % [gol, top.position.snapped(Vector3.ONE * 0.1), top.hiz.snapped(Vector3.ONE * 0.1), _ps.ucus_t, kaleci_elde != null])
	var t: int = _ps.atan
	_ps.atis[t].append(gol)
	if gol: _ps.gol[t] += 1; Ses.cal("ag", 0.8); ana._tribun_patlama = 1.0
	_olay("penalti_atis", _ps.kaleci, {"gol": gol, "atan_takim": t})
	kaleci_elde = null; surucu = null
	durum = "penalti_ara"; _ps.ara_t = 2.2

# ═════════════ duran top hazırlığı (gerçek maç akışı) ═════════════
# Diziliş hesaplanır ama kimse ışınlanmaz: oyuncular yeni yerlerine yürür/koşar. Vurucu topun gittiği yere gider, topu
# eline alıp vuruş noktasına taşır ve yere koyar (taçta başının üstüne kaldırır). Top çok uzağa gittiyse (kale arkası,
# tribün dibi) top toplayıcı topu noktaya atar, vurucu doğrudan noktaya yürür. En fazla ~7 sn; bir tuş hazırlığı geçer.
func _hazirlik_kur(eski: Dictionary, top_eski: Vector3, top_hiz: Vector3):
	var hedef := {}
	for o in eski:
		hedef[o] = [o.position, o.rotation.y]
		o.position = eski[o][0]; o.rotation.y = eski[o][1]
	var top_hedef := top.position
	top.position = Vector3(top_eski.x, maxf(top_eski.y, Top.R), top_eski.z)
	var uzak := Vector2(top_eski.x - top_hedef.x, top_eski.z - top_hedef.z).length() > 14.0
	if uzak:                                          # top toplayıcı atışı (yaklaşık balistik, ~1,3 sn)
		var T := 1.3; var d := top_hedef - top.position
		top.position.y = maxf(top.position.y, 1.0); d = top_hedef - top.position
		top.vur(Vector3(d.x / T, (d.y + 0.5 * Top.G * T * T) / T, d.z / T) * 1.08)
	else: top.vur(top_hiz.limit_length(5.0))
	duran["hz"] = {"hedef": hedef, "t": 0.0, "asama": "getir", "top_hedef": top_hedef, "uzak": uzak}

func _yuru(o: Futbolcu, hedef: Vector3, roty: float, dt: float, hmax: float) -> bool:
	var d := hedef - o.position; d.y = 0
	o.bakis = Vector3.ZERO
	if d.length() > 0.3:
		o.sur(d.normalized() * clampf(d.length() * 1.8, 0.9, hmax), dt); return false
	o.sur(Vector3.ZERO, dt)
	o.rotation.y = lerp_angle(o.rotation.y, roty, clampf(dt * 6.0, 0.0, 1.0))
	return true

func _hazirlik(dt: float):
	var h: Dictionary = duran.hz
	h.t += dt
	var v: Futbolcu = duran.vurucu
	var herkes := true
	for o in h.hedef:
		if o == v or not is_instance_valid(o): continue
		if not _yuru(o, h.hedef[o][0], h.hedef[o][1], dt, 5.2): herkes = false
	var vh: Array = h.hedef.get(v, [v.position, v.rotation.y])
	var sag := v.global_transform.basis.z
	match h.asama:
		"getir":
			if h.uzak:
				var vardi := _yuru(v, vh[0], vh[1], dt, 5.5)
				if vardi and h.t > 1.5: h.asama = "koy"
			else:
				var bp := top.position; bp.y = 0
				_yuru(v, bp - (bp - v.position).normalized() * 0.4, v.rotation.y, dt, 5.5)
				if Vector2(bp.x - v.position.x, bp.z - v.position.z).length() < 0.9: h.asama = "tasi"
		"tasi":                                       # top ellerde (bel hizası), vuruş noktasına taşınır
			top.position = v.position + sag * 0.35 + Vector3(0, 1.0, 0); top.vur(Vector3.ZERO)
			if _yuru(v, vh[0], vh[1], dt, 4.2): h.asama = "koy"
		"koy":
			top.position = h.top_hedef; top.vur(Vector3.ZERO)
			_yuru(v, vh[0], vh[1], dt, 3.0)
			h.asama = "bekle"
		"bekle":
			top.position = h.top_hedef; top.vur(Vector3.ZERO)
			if _yuru(v, vh[0], vh[1], dt, 3.0) and herkes: _hazirlik_bitir(); return
	if h.t > 7.0: _hazirlik_bitir()

func _hazirlik_bitir():
	if not duran.has("hz"): return
	var h: Dictionary = duran.hz
	for o in h.hedef:
		if is_instance_valid(o): o.position = h.hedef[o][0]; o.rotation.y = h.hedef[o][1]; o.hiz = Vector3.ZERO
	top.position = h.top_hedef; top.vur(Vector3.ZERO)
	duran.erase("hz"); duran.sure = 0.0

# ═════════════ gol akışı ═════════════
# 1) sevinç (~5 sn): golcü köşe bayrağına / tribüne koşar, takım arkadaşları ona koşar, rakip başını sallayıp yürür.
#    Golcü kullanıcınınsa ekranda 3 sevinç seçeneği çıkar (seçmezse sevinç yok); yapay zekâ golcüsü kendisi seçer.
# 2) tekrar (ana, "gol_tekrar" olayı; mac.bekle iken akış durur)
# 3) dönüş: herkes başlama yerine yürür; gol yiyen kaleci topu ağlardan alıp orta sahaya atar → santra
var _gol := {}
var ilk_santra := 1                   # ilk yarıyı başlatan takım (törende yazı tura ile belirlenir)
func _gol_akis_baslat(atan: Futbolcu):
	var kose := Vector3(signf(top.position.x) * (Ayar.SAHA_X - 4.0), 0, Ayar.SAHA_Z - 3.0)   # kamera tarafı köşe
	_gol = {"t": 0.0, "asama": "sevinc", "atan": atan, "kose": kose, "sevinc": false, "kullanici": atan != null and _takim(atan) == 1 and not yapay_ev}
	for o in _aktif(-_gol_atan):
		if not _kaleci(o) and randf() < 0.6: o.eylem("hayir", 1.0)
	if _gol.kullanici: _olay("sevinc_sec", atan, {})

func sevinc_yap(ad: String):
	if _gol.is_empty() or _gol.sevinc or _gol.atan == null: return
	_gol.sevinc = true
	var o: Futbolcu = _gol.atan
	o.hiz = Vector3.ZERO
	o.eylem(ad, 1.0)

func _gol_akis(dt: float):
	_gol.t += dt
	var atan: Futbolcu = _gol.atan
	match _gol.asama:
		"sevinc":
			if atan and is_instance_valid(atan):
				var vardi := true
				if not _gol.sevinc: vardi = _yuru(atan, _gol.kose, atan.rotation.y, dt, 7.5)
				else: atan.sur(Vector3.ZERO, dt)
				if vardi and not _gol.sevinc and not _gol.kullanici and _gol.t > 1.2: sevinc_yap(["sevinc_1", "sevinc_2", "zipla", "sevinc_3"][randi() % 4])
				var i := 0
				for o in _aktif(_gol_atan):
					if o == atan or _kaleci(o): continue
					var hedef := atan.position + Vector3(cos(i * 1.3), 0, sin(i * 1.3)) * (1.4 + (i % 3) * 0.6)
					if o.position.distance_to(atan.position) < 25.0: _yuru(o, hedef, o.rotation.y, dt, 7.0)
					else: _yuru(o, o.position.lerp(atan.position, 0.02), o.rotation.y, dt, 3.0)
					i += 1
			for o in _aktif(-_gol_atan):
				var yer: Vector3 = o.position.lerp(Vector3(-_gol_atan * hy(1) * 8.0, 0, o.position.z * 0.8), 0.01)
				_yuru(o, yer, o.rotation.y, dt, 1.4)
			for o in _aktif(_gol_atan): if _kaleci(o): o.sur(Vector3.ZERO, dt)
			if _gol.t > (5.5 if not yapay_ev else 1.0):
				_gol.asama = "don"; _gol.t = 0.0
				_gol["yer"] = baslama_yerleri(-_gol_atan)
				_gol["kl"] = takim[-_gol_atan][0]; _gol["top_asama"] = "al"
				_olay("gol_tekrar", atan, {})               # ana tekrarı oynatır (bekle); bittiğinde akış sürer
		"don":
			var herkes := true
			var kl: Futbolcu = _gol.kl
			for o in _gol.yer:
				if o == kl and _gol.top_asama != "bitti": continue
				var ry := PI / 2 if hy(_takim(o)) > 0 else -PI / 2
				if not _yuru(o, _gol.yer[o], ry, dt, 4.0 if _takim(o) == _gol_atan else 3.2): herkes = false
			match _gol.top_asama:
				"al":                                    # kaleci topu ağlardan alır
					var bp := top.position; bp.y = 0
					_yuru(kl, bp, kl.rotation.y, dt, 3.5)
					if Vector2(bp.x - kl.position.x, bp.z - kl.position.z).length() < 1.0:
						_gol.top_asama = "at"; kl.eylem("kl_firlat", 1.0); _gol["at_t"] = 0.5
				"at":
					top.position = kl.position + kl.global_transform.basis.z * 0.3 + Vector3(0, 1.4, 0); top.vur(Vector3.ZERO)
					kl.sur(Vector3.ZERO, dt)
					_gol.at_t -= dt
					if _gol.at_t <= 0.0:                 # orta noktaya atış
						var T := 1.8; var d := Vector3(0, Top.R, 0) - top.position
						top.vur(Vector3(d.x / T, (d.y + 0.5 * Top.G * T * T) / T, d.z / T) * 1.1)
						_gol.top_asama = "bitti"
			if (herkes and _gol.top_asama == "bitti" and _gol.t > 2.5) or _gol.t > 12.0:
				_gol = {}
				baslama_vurusu(-_gol_atan)

# Duran topta diziliş: serbest vuruşta baraj (9,15 m), kornerde ceza sahası, penaltıda kaleci çizgide, diğerleri dışarıda.
func _dizil(tur: String, t: int, nokta: Vector3):
	var kale := _kale(t)
	if tur == "penalti":
		var kl: Futbolcu = takim[-t][0]; kl.position = kale + Vector3(-hy(t) * 0.3, 0, 0); kl.rotation.y = atan2(-hy(t), 0.0)
		for tt in [1, -1]:
			for o in _aktif(tt):
				if o == duran.vurucu or o == kl: continue
				o.position = Vector3(hy(t) * (Ayar.SAHA_X - 21.0) + randf_range(-3, 3) * hy(t), 0, randf_range(-18, 18))
		return
	if tur == "serbest" and nokta.distance_to(kale) < 32.0:
		# baraj: topla kalenin orta noktası arasındaki doğruda, 9,15 m uzakta, 3–5 oyuncu
		var yon := (kale - nokta); yon.y = 0; yon = yon.normalized()
		var adet := 5 if nokta.distance_to(kale) < 22.0 else 3
		var baraj := nokta + yon * 9.15
		var yan := yon.cross(Vector3.UP)
		var sira := 0
		for o in _aktif(-t):
			if _kaleci(o) or sira >= adet: continue
			o.position = baraj + yan * (sira - (adet - 1) * 0.5) * 0.6
			o.rotation.y = atan2(-yon.x, -yon.z); o.set_meta("baraj", true)
			sira += 1
	if tur == "korner":
		var i := 0
		for o in _aktif(t):
			if o == duran.vurucu or _kaleci(o): continue
			if i < 5: o.position = kale + Vector3(-hy(t) * randf_range(6, 14), 0, randf_range(-8, 8))
			i += 1
		i = 0
		for o in _aktif(-t):
			if _kaleci(o): continue
			if i < 7: o.position = kale + Vector3(-hy(t) * randf_range(4, 13), 0, randf_range(-9, 9))
			i += 1
	# herkes toptan en az 9,15 m (rakip)
	for o in _aktif(-t):
		if o.has_meta("baraj") and o.get_meta("baraj"): continue
		var d: Vector3 = o.position - nokta; d.y = 0
		if d.length() < 9.15: o.position = nokta + d.normalized() * 9.3

func _duran_top(dt: float, g):
	if duran.has("hz"): _hazirlik(dt); return
	duran.sure += dt
	var v: Futbolcu = duran.vurucu
	top.position = Vector3(duran.nokta.x, top.position.y, top.position.z) if duran.tur != "tac" else top.position
	if duran.tur == "tac" and is_instance_valid(v):      # taç: top atanın ellerinde, baş üstünde (düşmez)
		# atan çizginin dışında durur; top çizginin hemen içinde tutulur (dışında kalırsa atıldığı an yeniden taç olur → sonsuz döngü)
		top.position = Vector3(v.position.x, 2.05, signf(v.position.z) * (Ayar.SAHA_Z - 0.2)); top.vur(Vector3.ZERO)
	var insan: bool = not yapay_ev and (v == kontrol or (v == kontrol_dep and uzak_giris != null))
	if insan and duran.sure > 12.0: insan = false                # oyuncu duran topu kullanmazsa yapay zekâ kullanır
	if duran.tur == "baslama" and duran.sure > 1.6 and not insan:
		_duran_bitir(); _pas(v, Vector3(-hy(duran.takim), 0, randf_range(-0.6, 0.6)), "yer"); return
	if insan: return                                       # kullanıcı tuşla vuracak (_duran_kullanici)
	# yapay zekâ duran topu hemen kullanmaz: türe göre gerçekçi bekleme (yerleşme, baraj, düdük); önde olan takım
	# maçın sonlarında biraz daha oyalanır
	if not duran.has("ai_bekle"):
		var ab: float = {"tac": randf_range(2.4, 3.6), "kale": randf_range(3.0, 4.6), "korner": randf_range(3.6, 5.2),
			"penalti": randf_range(2.8, 4.0), "serbest": randf_range(3.4, 5.0)}.get(str(duran.tur), 2.5)
		if duran.tur == "serbest" and is_instance_valid(v) and v.position.distance_to(_kale(duran.takim)) < 28.0: ab += randf_range(1.2, 2.2)
		if dakika() > 75 and skor[duran.takim] > skor[-duran.takim]: ab += randf_range(1.0, 2.5)
		if yapay_ev and not ana.izleme(): ab *= 0.35        # simülasyon hızı (izlemede gerçek süre)
		duran["ai_bekle"] = ab
	if duran.sure < float(duran.ai_bekle): return
	# yapay zekâ kararları
	var t: int = duran.takim
	match duran.tur:
		"penalti":
			# penaltıcı çoğunlukla köşeye vurur (%15 ortaya): önceden rastgele yön çoğu topu kalecinin üstüne gönderiyordu
			var kose := (1.0 if randf() < 0.5 else -1.0) * randf_range(0.62, 0.95) if randf() > 0.15 else randf_range(-0.2, 0.2)
			_duran_bitir(); _sut(v, randf_range(0.6, 0.92), Vector3(0, 0, kose), "penalti")
		"korner":
			_duran_bitir(); _pas(v, (_kale(t) - v.position).normalized(), "hava"); _ofsayt_aday = null
		"serbest":
			_duran_bitir()
			if v.position.distance_to(_kale(t)) < 28.0: _sut(v, 0.75, Vector3(randf_range(-0.6, 0.6), 0, randf_range(-1, 1)))
			else: _pas(v, Vector3(hy(t), 0, randf_range(-0.7, 0.7)), "yer")
		"tac":
			_duran_bitir(); _tac_at(v, Vector3(hy(t), 0, -signf(v.position.z)), "hava" if randf() < 0.35 else "yer")
		"kale":
			_duran_bitir(); _pas(v, Vector3(hy(t), 0, randf_range(-0.5, 0.5)), "hava" if randf() < 0.6 else "yer"); _ofsayt_aday = null

func _duran_kullanici(g, istek: Vector3):
	var v: Futbolcu = duran.vurucu
	var yon := istek if istek.length() > 0.2 else (_kale(duran.takim) - v.position).normalized()
	if duran.tur == "tac" and istek.length() <= 0.2: yon = Vector3(hy(duran.takim), 0, -signf(v.position.z))
	if duran.tur == "tac":                 # taç elle atılır: PAS kısa (yere), ORTA / ŞUT uzun (havadan); ayakla vuruş yok
		if g.birak.has("pas"): _duran_bitir(); _tac_at(v, yon, "yer")
		elif g.birak.has("orta") or g.birak.has("sut"): _duran_bitir(); _tac_at(v, yon, "hava")
		return
	if g.birak.has("sut"):
		_duran_bitir(); _sut(v, clampf(g.birak["sut"] / 0.9, 0.15, 1.0), istek, "penalti" if duran.tur == "penalti" else "normal")
	elif g.birak.has("pas"):
		_duran_bitir(); _pas(v, yon, "yer")
		if duran.tur in ["korner", "kale"]: _ofsayt_aday = null      # kornerden / kale vuruşundan ofsayt olmaz
	elif g.birak.has("orta"):
		_duran_bitir(); _pas(v, yon, "hava")
		if duran.tur in ["korner", "kale"]: _ofsayt_aday = null

# Taç atışı: iki elle, baş üstünden. Pas hesabı kullanılır ama atış en fazla ~14 m/sn (elle atılan top), taçtan ofsayt olmaz,
# atan oyuncu başkası dokunmadan topa tekrar dokunamaz / doğrudan gol olmaz.
func _tac_at(v: Futbolcu, yon: Vector3, tur: String):
	_pas(v, yon, tur)
	v.eylem("tac", 1.2)
	_ofsayt_aday = null
	if _bekleyen_vurus.has(v):
		var hv: Vector3 = _bekleyen_vurus[v][1]
		var yatay := Vector3(hv.x, 0, hv.z)
		if yatay.length() > 14.0: yatay = yatay.normalized() * 14.0
		var dik := maxf(hv.y, 2.0 if tur == "yer" else 4.5)
		_bekleyen_vurus[v][1] = Vector3(yatay.x, dik, yatay.z)
		_bekleyen_vurus[v][3] = "tac"
	_tac_atan = v

func _duran_bitir():
	durum = "oyun"
	match duran.get("tur", ""):
		"baslama":
			if sure < 1.0: _anlat("ikinci" if devre == 2 else "basla"); Ses.cal("duduk", 0.8)
		"korner": _anlat("kornerOnce", duran.vurucu)
		"serbest": _anlat("serbestOnce", duran.vurucu)
	_baraj_list = []
	for tt in [1, -1]:
		for o in _aktif(tt):
			if duran.get("tur", "") == "serbest" and o.has_meta("baraj") and o.get_meta("baraj"): _baraj_list.append(o)
			o.set_meta("baraj", false)
	if duran.tur == "tac": top.position.y = Top.R + 1.5

func _en_yakin(liste: Array, p: Vector3) -> Futbolcu:
	var en: Futbolcu = null; var em := 1e9
	for o in liste:
		var d: float = o.position.distance_to(p)
		if d < em: em = d; en = o
	if en == null and liste.size() > 0:
		en = liste[0]
		if OS.get_cmdline_user_args().has("--gol-iz"): print("UYARI: en yakın bulunamadı (konum NaN?) ", liste[0].position)
	return en

# ═════════════ yapay zekâ ═════════════
# Takım şekli topa göre bütün olarak kayar; savunma hattı tek çizgi halinde ilerler/geriler (ofsayt tuzağı);
# hücumda kanatlar genişler, bekler bindirir, forvetler son savunmacı hizasında koşar.
# Pres: topa en çabuk ulaşacak oyuncu (tahminle) basar, gerideyse kale tarafını keser; ikinci oyuncu kaleye giden
# yolu kapatır, tehlikeli bölgede iki oyuncu bloke yapar; diğerleri pas yollarını kapatır.
func _yapay_zeka(dt: float):
	if (durum == "duran" and duran.has("hz")) or (durum == "gol" and not _gol.is_empty()): return    # oyuncuları akış yürütür
	if durum in ["uzatma_arasi", "penalti_ara", "var"] or not _ps.is_empty():        # ara / penaltılar: yalnız atış kalecisi tepki verir
		for t in [1, -1]:
			for o in takim[t]:
				if not _oyunda(o) or o == kontrol: continue
				if not _ps.is_empty() and o == _ps.get("kaleci") and durum == "oyun" and _bekleyen_vurus.is_empty() and top.hiz.length() > 3.0: _kaleci_ai(o, t, dt)   # vuruştan önce çizgide bekler
				elif durum == "duran" and o == duran.get("vurucu"): o.sur(Vector3.ZERO, dt)
				else: o.sur(Vector3.ZERO, dt)
		return
	for t in [1, -1]:
		var aktif := _aktif(t)
		# hücum: top bizdeyse ya da pas yolda (son dokunan bizden). Önceden pas anında "savunma" sayılıp forvetler
		# geri dönüyor, hiçbir zaman son savunmacı hizasına çıkamıyordu (ofsayt hiç olmuyordu).
		var hucum: bool = (surucu != null and _takim(surucu) == t) or (surucu == null and _son_dokunan != null and _takim(_son_dokunan) == t)
		var bas1: Futbolcu = null; var bas2: Futbolcu = null
		if durum == "oyun" and not hucum:
			var sirali: Array = aktif.filter(func(o): return not _kaleci(o) and o != kontrol and o != kontrol_dep)
			sirali.sort_custom(func(a, b): return _varis(a) < _varis(b))
			if sirali.size() > 0: bas1 = sirali[0]
			if sirali.size() > 1 and surucu != null: bas2 = sirali[1]
		var savunma_x := _savunma_cizgisi(t)
		for i in takim[t].size():
			var o: Futbolcu = takim[t][i]
			if not _kaleci(o): o.bakis = Vector3.ZERO
			if not _oyunda(o) or o == kontrol or (o == kontrol_dep and uzak_giris != null) or o == kaleci_elle: continue
			if durum == "duran" and (o == duran.vurucu or (o.has_meta("baraj") and o.get_meta("baraj"))):
				o.sur(Vector3.ZERO, dt); continue
			if o == surucu: _topla_ai(o, t, dt); continue
			if _kaleci(o): _kaleci_ai(o, t, dt); continue
			if o == _alici and surucu == null and durum == "oyun":
				o.sur(_karsilama_yonu(o), dt); continue
			var hedef: Vector3; var hiz := 5.2
			if o == bas1:
				var kale := _kendi_kale(t)
				hedef = top.position + top.hiz * 0.35
				if surucu and (o.position - kale).length() > (surucu.position - kale).length() + 1.0:
					hedef = surucu.position + (kale - surucu.position).normalized() * 2.5    # gerideyse kale tarafını kes
				hiz = 7.3 * clampf(baski[t], 0.75, 1.1)
				if surucu and _sersem.get(o, 0.0) <= 0.0 and o.position.distance_to(top.position) < 2.0 and o.eylem_suresi <= 0.0 and randf() < 0.0035:
					var b := surucu.position - o.position
					o.rotation.y = atan2(b.x, b.z); _kay(o)
			elif o == bas2:
				var kale := _kendi_kale(t)
				hedef = top.position + (kale - top.position).normalized() * (2.0 if top.position.distance_to(kale) < 25.0 else 4.5)
				hiz = 6.6
			else:
				hedef = _bolge(i, t, hucum, savunma_x)
			var d := hedef - o.position; d.y = 0
			var istek := d.normalized() * minf(d.length() * 1.5, hiz) if d.length() > 0.4 else Vector3.ZERO
			# Topa yakın savunmacı topa bakarak geri/yana kayar (yönlü hareket); pres yapan, topa 3 m'den yakınsa
			# hızını kesip karşısında bekler (çalım yememek için), sonra müdahale eder.
			var topa := top.position - o.position; topa.y = 0
			o.bakis = topa.normalized() if (not hucum and topa.length() < 18.0 and istek.length() < Futbolcu.YONLU_AZAMI) else Vector3.ZERO
			if o == bas1 and surucu and topa.length() < 3.0: istek = istek.limit_length(2.6); o.bakis = topa.normalized()
			if durum == "duran" or durum == "gol" or durum == "devre_arasi" or durum == "bitti": istek = istek.limit_length(2.0)
			if _sersem.get(o, 0.0) > 0.0: istek *= 0.35
			istek *= clampf(zorluk(t), 0.85, 1.1) * lerpf(0.94, 1.06, clampf((float(tempo[t]) - 0.75) / 0.55, 0.0, 1.0))
			o.sur(istek * _sakat_carpani(o), dt)
			if istek.length() < 0.5:
				var b := top.position - o.position
				o.rotation.y = lerp_angle(o.rotation.y, atan2(b.x, b.z), clampf(4.0 * dt, 0.0, 1.0))

# Pası karşılama: topun tahmini yolunda oyuncunun en erken yetişebileceği nokta (öne doğru karşılar).
func _karsilama_yonu(o: Futbolcu) -> Vector3:
	var k := 0.15
	var hedef := top.position
	while k < 2.6:
		var p := top.tahmin(k)
		if Vector2(p.x - o.position.x, p.z - o.position.z).length() / 7.0 <= k: hedef = p; break
		hedef = p; k += 0.15
	var d := hedef - o.position; d.y = 0
	return d.normalized() * minf(d.length() * 3.0, 7.4) if d.length() > 0.2 else Vector3.ZERO

func _varis(o: Futbolcu) -> float:
	var hedef := top.position + top.hiz * 0.4
	return o.position.distance_to(hedef) / 7.0

func _savunma_cizgisi(t: int) -> float:
	# hat: topun 22 m gerisi, kendi ceza sahası ile orta saha arasında; tek çizgi
	var y := hy(t)
	var s := clampf(top.position.x * y - 22.0 + float(cizgi[t]), -Ayar.SAHA_X + 10.0, 14.0)
	return s * y

func _bolge(i: int, t: int, hucum: bool, savunma_x: float) -> Vector3:
	var y := hy(t)
	var taban: Vector3 = _dizilis(t)[i] * Vector3(y, 1, y)
	var kay := clampf(top.position.x * 0.55, -28.0, 28.0)
	var ileri: float = ((8.0 if hucum else -4.0) + agirlik[t] * 5.0) * y
	var p := Vector3(taban.x + kay + ileri, 0, taban.z * (1.2 if hucum else 0.8) * float(genislik[t]) + top.position.z * 0.25)
	if i >= 1 and i <= 4:                      # savunma dörtlüsü tek çizgi
		p.x = savunma_x + (6.0 * y if hucum and (i == 1 or i == 4) else 0.0)   # bekler bindirir
		if hucum and (i == 1 or i == 4): p.z = taban.z * 1.35
	if i >= 9 and hucum:                       # forvetler son savunmacı hizasında koşu
		var son: float = _aktif(-t).map(func(r): return r.position.x * y).max() if _aktif(-t).size() > 0 else 40.0
		var rakip_iki: Array = _aktif(-t).map(func(r): return r.position.x * y); rakip_iki.sort()
		var cizgi: float = rakip_iki[rakip_iki.size() - 2] if rakip_iki.size() > 1 else son
		# zamanlama hatası: forvet bazen çizgiyi 0,5–2 m geçer (gerçek maçlarda olduğu gibi ofsayta düşer)
		var hk := i * 2 + (1 if t == 1 else 0)
		_ofs_hata[hk] = clampf(float(_ofs_hata.get(hk, -0.8)) + randf_range(-0.06, 0.06), -2.0, 1.8)
		p.x = (cizgi + _ofs_hata[hk]) * y
	if (i == 5 or i == 8) and hucum: p.z = signf(taban.z) * 28.0 * clampf(float(genislik[t]), 0.8, 1.15)     # kanatlar genişler
	p.x = clampf(p.x, -50.0, 50.0); p.z = clampf(p.z, -32.0, 32.0)
	return p

func _topla_ai(o: Futbolcu, t: int, dt: float):
	var k := o.get_instance_id()
	_karar[k] = _karar.get(k, 0.0) - dt * float(tempo[t])          # tempo: karar (pas / şut / sürme) sıklığı
	var kale := _kale(t)
	var d := kale - o.position; d.y = 0
	var baski := 99.0
	for r in _aktif(-t): baski = minf(baski, r.position.distance_to(o.position))
	if _kaleci(o):
		if t == 1 and not yapay_ev:                     # kullanıcının kalecisi: oyunu kullanıcı başlatır (PAS el ile, ORTA/ŞUT uzun)
			o.sur(Vector3.ZERO, dt); return
		if _karar.get(k, 0.0) <= -9.0 or _karar[k] > 2.0: _karar[k] = randf_range(1.0, 2.0)
		if _karar[k] <= 0.0:
			_karar[k] = 99.0
			kaleci_elde = null
			top.position = o.position + o.global_transform.basis.z * 0.8 + Vector3(0, 0.6, 0)
			if randf() < 0.5: o.eylem("kl_firlat", 1.2); _pas(o, Vector3(hy(t), 0, randf_range(-1, 1)), "yer")
			else: o.eylem("kl_vole", 1.2); _pas(o, Vector3(hy(t), 0, randf_range(-0.5, 0.5)), "hava")
		o.sur(Vector3.ZERO, dt); return
	if _karar[k] <= 0.0:
		_karar[k] = randf_range(0.25, 0.45)
		var aci: float = absf(atan2(o.position.z, absf(kale.x - o.position.x)))
		var sut_puan: float = (1.15 - d.length() / 30.0) * (1.0 - aci * 0.8) + (0.25 if baski < 3.0 else 0.0)
		sut_puan -= _yol_kapali(o.position, kale, t) * 0.25           # önü kapalıysa şut yerine pas aranır
		if d.length() < 26.0 and randf() < sut_puan:
			_sut(o, randf_range(0.5, 0.95), Vector3(0, 0, randf_range(-1, 1)), "plase" if d.length() < 13.0 and randf() < 0.4 else "normal"); return
		# kendi ceza sahasında baskı altındaki savunmacı topu uzaklaştırır (bir kısmı taca/kornere gider)
		var kendi_kale := _kendi_kale(t)
		if baski < 2.2 and o.position.distance_to(kendi_kale) < 22.0 and randf() < 0.5:
			var yan_z: float = signf(o.position.z if o.position.z != 0.0 else 1.0)
			var uzak := Vector3(-signf(kendi_kale.x) * randf_range(0.2, 1.0), 0, yan_z * randf_range(0.6, 1.4))
			if randf() < 0.3: uzak = Vector3(signf(kendi_kale.x) * 0.25, 0, yan_z)         # çizgiye doğru → korner/taç
			o.eylem("sut", 1.3)
			_bekleyen_vurus[o] = [0.25, uzak.normalized() * randf_range(16.0, 22.0) + Vector3(0, 7.0, 0), Vector3.ZERO, "uzaklastir"]
			return
		# Pas seçimi: her arkadaş için boşta olma, pas yolu, ilerleme ve mesafe puanlanır; sürmenin değeriyle
		# (öndeki boşluk) karşılaştırılır. Baskı arttıkça pasın eşiği düşer. (Önceden rastgele yöne verilen pas
		# yüzünden isabet %40'ta kalıyordu.)
		var en_pas := _en_iyi_pas(o, t)
		var on_bosluk := 99.0
		for r in _aktif(-t):
			var rd: Vector3 = r.position - o.position
			if rd.dot(d.normalized()) > 0.0: on_bosluk = minf(on_bosluk, rd.length())
		var surme_puan := clampf(on_bosluk / 10.0, 0.0, 1.2) - (0.6 if baski < 2.2 else 0.0)
		# baskı altında ara sıra çalım dener (yeteneğe göre)
		if baski < 2.4 and randf() < 0.22 * (0.5 + o.bilgi.get("hiz", 60) / 99.0) and o.hiz.length() > 2.0:
			var yan := Vector3(-d.z, 0, d.x).normalized() * (1.0 if randf() < 0.5 else -1.0)
			var ai_tur := "kes" if randf() < 0.7 else "it"
			var yy := yetenek(o.bilgi)                  # yetenekli yapay zekâ oyuncusu ara sıra makas / Zidane dener
			if yy >= 4 and randf() < 0.35: ai_tur = "zidane" if randf() < 0.4 else "makas"
			elif yy >= 2 and randf() < 0.2: ai_tur = "makas"
			_calim(o, (d.normalized() * 0.5 + yan).normalized(), ai_tur); return
		if en_pas.size() > 0 and en_pas[1] > surme_puan + (0.15 if baski < 3.5 else 0.45):
			var a: Futbolcu = en_pas[0]
			var uz := a.position.distance_to(o.position)
			var tur := "yer"
			if _yol_kapali(o.position, a.position, t) > 0.6 or uz > 32.0: tur = "hava"
			elif (a.position.x - o.position.x) * hy(t) > 6.0 and a.hiz.length() > 3.0: tur = "ara"
			_pas_kime(o, a, tur); return
	var yon := d.normalized()
	for r in _aktif(-t):
		var rd: Vector3 = o.position - r.position; rd.y = 0
		if rd.length() < 4.0: yon += rd.normalized() * (4.0 - rd.length()) * 0.25
	var depar: float = o.get_meta("depar", 0.0)
	if depar > 0.0: o.set_meta("depar", depar - dt)
	var hv := yon.normalized() * (7.6 if depar > 0.0 else 5.4) * _sakat_carpani(o)
	surme_istek[o] = hv
	o.sur(_topa_yonel(o, hv), dt)

func _kaleci_ai(o: Futbolcu, t: int, dt: float):
	var kale := _kendi_kale(t)
	var kb := top.position - o.position; kb.y = 0
	o.bakis = kb.normalized() if kb.length() > 0.5 else Vector3.ZERO      # kaleci hep topa bakar (yana kayar)
	var hedef := kale + (top.position - kale).normalized() * clampf(top.position.distance_to(kale) * 0.12, 1.0, 5.0)
	hedef.y = 0
	# ortalarda çıkar: ceza sahasına havadan gelen top
	var v := top.hiz
	if surucu == null and top.position.y > 1.5 and absf(top.tahmin(0.8).x - kale.x) < 6.0 and absf(top.tahmin(0.8).z) < 9.0:
		hedef = top.tahmin(0.8); hedef.y = 0
	# Yalnız rakibin şutuna / vuruşuna tepki (önceden kendi oyuncusunun geri pasına, uzaklaştırmasına da dalıyordu).
	# Varış noktası topun gerçek fiziğiyle (falso, hava direnci, yerçekimi) tahmin edilir; kalenin üstünden ya da 1 m+
	# dışından geçecek topa dalınmaz (önceden düz çizgi: falsolu şutta yanlış köşe, auta giden topa dalış).
	var rakip_vurdu: bool = _son_dokunan != null and _takim(_son_dokunan) != t
	if surucu == null and rakip_vurdu and signf(v.x) == signf(kale.x) and absf(v.x) > 9.0 and o.eylem_suresi <= 0.0:
		var tt := (kale.x - top.position.x) / v.x
		var varis := top.tahmin(maxf(tt, 0.0))
		for _i in 2:                                   # yavaşlayan top geç varır: süreyi tahmine göre düzelt
			var kalan := kale.x - varis.x
			if absf(v.x) > 0.1: tt += kalan / v.x
			varis = top.tahmin(maxf(tt, 0.0))
		if tt > 0.0 and tt < 1.0:
			if absf(varis.z) < Ayar.KALE_YARI + 1.0 and varis.y < Ayar.KALE_YUK + 0.4:
				var yan := varis.z - o.position.z
				if absf(yan) > 1.0:
					o.eylem("kl_dal_1" if yan * hy(t) < 0.0 else "kl_dal_2", 1.4)
					o.hiz = Vector3(0, 0, signf(yan) * minf(absf(yan) / 0.45, 7.0))
				else:
					o.eylem("kl_tut_1", 1.6)
				# sert şutu çeler, yumuşak topu tutar; yağmurda daha sık kaçırır
				# Uzanma: tepki (~0,12 sn) sonrası kalan sürede dalışla gidebileceği yan mesafe + kol boyu. Top bu sınırın
				# son 1,5 m'sine geliyorsa (yakın şut, penaltı, kafa köşeye) şans düşer; uzaktan şutlarda değişmez.
				# Önceden 3,2 m içindeki her top %85 kurtarılıyordu (penaltıların ~%90'ı).
				var ulasim := maxf(tt - 0.12, 0.0) * 6.0 + 1.1
				var sans := (0.85 if top.hiz.length() < 24.0 else 0.55) * zorluk(t) * (1.0 - 0.6 * clampf((absf(yan) - (ulasim - 1.5)) / 1.5, 0.0, 1.0))
				if top.zemin == "islak": sans -= 0.12
				if absf(yan) < minf(3.2, ulasim) and randf() < sans:
					ist[t]["kurtaris"] += 1; _anlat("kurtaris", o)
					if top.hiz.length() > 16.0: _olay("kurtaris", o, {})          # özet için büyük kurtarış
					var celme := top.hiz.length() > 20.0
					var cel_v := Vector3(-signf(kale.x) * 4.0, 1.5, signf(yan) * 3.0)
					if randf() < 0.6: cel_v = Vector3(signf(kale.x) * 3.0, 2.5, signf(yan + 0.01) * 7.0)   # kornere çeler
					_bekleyen_vurus[o] = [tt * 0.9, cel_v if celme else Vector3.ZERO, Vector3.ZERO, "kurtaris"]
				else:
					# kurtaramadı: bu şut boyunca topa elini değdiremez (önceden dalış topu yine yakalıyordu: penaltıların
					# ~%95'i kurtarılıyordu); köşeye giden topta yarı yarıya ters köşeye atlar
					o.set_meta("kacir_t", _oyun_t + tt + 0.5)
					if absf(yan) > 1.0 and randf() < 0.5:
						o.eylem("kl_dal_2" if yan * hy(t) < 0.0 else "kl_dal_1", 1.4)
						o.hiz = Vector3(0, 0, -signf(yan) * minf(absf(yan) / 0.45, 7.0))
	var d := hedef - o.position; d.y = 0
	if o.eylem_suresi > 0.0 and o._aktif_eylem.begins_with("kl_dal"):
		# dalış sürerken konumlanma dalışı ezmesin (önceden dalış ortasında geri dönüyordu); uçuş 0,45 sn, sonra yerde durur
		o.sur(o.hiz if o.eylem_gecen() < 0.45 else Vector3.ZERO, dt)
		o.position.z = clampf(o.position.z, -Ayar.KALE_YARI - 1.0, Ayar.KALE_YARI + 1.0)
		return
	o.sur(d.normalized() * minf(d.length() * 2.0, 5.5) if d.length() > 0.2 else Vector3.ZERO, dt)
	if d.length() <= 0.2:
		var b := top.position - o.position
		o.rotation.y = lerp_angle(o.rotation.y, atan2(b.x, b.z), clampf(4.0 * dt, 0.0, 1.0))
