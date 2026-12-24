# Çevrimiçi arkadaş maçı (istem §6.2). Ev sahibi cihaz maçın tamamını çalıştırır (fizik, kurallar, yapay zekâ);
# misafir cihaz yalnız kendi oyuncusunun tuşlarını gönderir ve ev sahibinin yayımladığı durumu ara değerlemeyle oynatır.
# Veri: oyunun Firebase'inde test/maclar/<maç>:
#   ev, dep, ev_ad, dep_ad, durum (bekliyor · basladi · bitti)
#   girdi  ← misafir, ~15/sn: {n, y:[x,z], b:{kos,pas,sut,orta}, e:[[no, "bas"|"birak", tuş, süre, çift]]}
#   anlik  ← ev sahibi, ~10/sn: {k, o:[x,z,yön,vx,vz…22 oyuncu], g:[görünür…], b:[x,y,z], s:[ev,dep], yz:yazı, d:durum, ey:[[i,ad,hız]], tp, son?}
# Misafir 15 sn sessiz kalırsa oyuncusu yapay zekâya geçer; ev sahibinden 10 sn veri gelmezse misafire "bağlantı koptu" gösterilir.
class_name AgMac
extends Node

class AgGiris:
	var yon := Vector2.ZERO
	var basili := {"kos": false, "pas": false, "sut": false, "orta": false}
	var bas := {}
	var birak := {}
	var cift := {}
	var toplu := false
	var kafa := false
	var skor_yazi := ""
	func kare_bitti(): bas.clear(); birak.clear()

var ana: Node3D
var rol := "ev"                 # ev · dep
var mac_id := ""
var akis: Akis
var _gonder_t := 0.0
var _son_veri := 0.0
var _girdi_no := 0
var _olay_no := 0
var _son_olay := 0
var _bekleyen_olaylar: Array = []
var _kare := 0
var _onceki := {}               # misafir: önceki anlık görüntü (ara değerleme)
var _simdiki := {}
var _ara := 0.0
var _son_yz := ""
var _ucusta := 0                 # aynı anda yolda olan yazma isteği (en çok 4; sıra numarasıyla eskisi yok sayılır)
const UCUS := 4
var _son_n := 0
var _aralik := 0.1
var _son_varis := 0.0                  # ev sahibi: işlenen son tuş paketi no
var bitti := false
var ben_duraklattim := false
var karsi_duraklatti := false

# Duraklatma yansıması: bir taraf duraklatınca maç ikisinde de bekler, öbür ekranda "X maçı duraklattı" yazar
func duraklat(acik: bool):
	if rol == "izle": return
	ben_duraklattim = acik
	_bekleme_uygula()

func _bekleme_uygula():
	if rol == "ev": ana.mac.bekle = ben_duraklattim or karsi_duraklatti

func _karsi_ad() -> String: return str(Ayar.mac.get("dep_ad" if rol == "ev" else "ev_ad", "Rakip"))

func kur(a: Node3D, r: String, id: String):
	ana = a; rol = r; mac_id = id
	akis = Akis.new(); add_child(akis)
	var url: String = "%s/%s/%s/%s.json?auth=%s" % [Sunucu.yapilandirma.databaseURL, Sunucu._yol("maclar"), id, "girdi" if rol == "ev" else "anlik", Sunucu.kimlik_belirteci]
	akis.degisti.connect(_veri)
	akis.baslat(url)
	_son_veri = Time.get_ticks_msec() / 1000.0
	if rol == "ev":
		ana.mac.uzak_giris = AgGiris.new()
		ana.mac.kontrol_dep = ana.mac.takim[-1][9]
		Sunucu.yaz("maclar/%s/durum" % id, "basladi")
	else:
		ana.mac.bekle = true                 # misafirde maç çalışmaz, ev sahibinden gelen durum oynatılır
		ana.ag_ayna = rol == "dep"           # misafir sahayı karşı taraftan görür (kendi kalesi solda); izleyici normal
		if rol == "izle" and ana.dokunmatik: ana.dokunmatik.gizli_dugmeler = true      # (dokunmatik sonra kurulursa ana.gd ayarlar)
	if rol == "ev": _canli_yaz()

# Canlı maç listesi (izleyiciler için): ev sahibi maç başında ve 20 sn'de bir skorla yazar, bitince siler
func _canli_yaz():
	while is_inside_tree() and not bitti:
		Sunucu.yaz("canli/" + mac_id, {"ev_ad": str(Ayar.mac.get("ev_ad", "EV")), "dep_ad": str(Ayar.mac.get("dep_ad", "DEP")),
			"skor": [ana.mac.skor[1], ana.mac.skor[-1]], "dk": ana.mac.dakika(), "t": {".sv": "timestamp"}})
		await get_tree().create_timer(20.0, true, false, true).timeout
	Sunucu.yaz("canli/" + mac_id, null)

func _simdi() -> float: return Time.get_ticks_msec() / 1000.0

# ═════════════ ev sahibi ═════════════
func _veri(_olay: String, yol: String, veri: Variant):
	_son_veri = _simdi()
	if rol == "ev":
		if yol != "/" or not (veri is Dictionary): return
		if int(veri.get("n", 0)) < _son_n: return          # sırası karışmış eski paket
		_son_n = int(veri.get("n", 0))
		var g: AgGiris = ana.mac.uzak_giris
		if g == null: g = AgGiris.new(); ana.mac.uzak_giris = g; ana.dokunmatik.bilgi("Rakip geri döndü", 1.5)
		var du := bool(veri.get("du", false))
		if du != karsi_duraklatti: karsi_duraklatti = du; _bekleme_uygula()
		var y: Array = veri.get("y", [0, 0])
		g.yon = Vector2(float(y[0]), float(y[1]))
		var b: Dictionary = veri.get("b", {})
		for k in g.basili: g.basili[k] = bool(b.get(k, false))
		for e in veri.get("e", []):
			if int(e[0]) <= _son_olay: continue
			_son_olay = int(e[0])
			if e[1] == "bas": g.bas[e[2]] = true; g.cift[e[2]] = bool(e[4])
			else: g.birak[e[2]] = float(e[3]); g.cift[e[2]] = bool(e[4])
	else:
		if yol == "/" and veri is Dictionary:
			if not _simdiki.is_empty() and int(veri.get("k", 0)) <= int(_simdiki.get("k", 0)): return
			_onceki = _simdiki if not _simdiki.is_empty() else veri
			_simdiki = veri; _ara = 0.0
			var su := _simdi()
			_aralik = clampf(su - _son_varis, 0.08, 0.5) if _son_varis > 0.0 else 0.1
			_son_varis = su

func ev_adim(dt: float):
	var m: Mac = ana.mac
	if karsi_duraklatti: ana.dokunmatik.bilgi("%s maçı duraklattı" % _karsi_ad(), 0.6)
	if m.uzak_giris and _simdi() - _son_veri > 15.0:
		m.uzak_giris = null; ana.dokunmatik.bilgi("Rakibin bağlantısı koptu · yapay zekâ oynuyor", 3.0)
	_gonder_t += dt
	if _gonder_t < 0.1 or _ucusta >= UCUS: return
	_gonder_t = 0.0
	_kare += 1
	var o := PackedFloat32Array(); var gor := []
	var ey := []
	for i in ana.oyuncular.size():
		var f: Futbolcu = ana.oyuncular[i]
		o.append_array([snappedf(f.position.x, 0.01), snappedf(f.position.z, 0.01), snappedf(f.rotation.y, 0.01), snappedf(f.hiz.x, 0.01), snappedf(f.hiz.z, 0.01)])
		gor.append(1 if f.visible else 0)
		if f.has_meta("ag_eylem"): ey.append([i, f.get_meta("ag_eylem")[0], f.get_meta("ag_eylem")[1]]); f.remove_meta("ag_eylem")
	var d = ana.dokunmatik
	var anlik := {"k": _kare, "o": Array(o), "g": gor, "b": [snappedf(ana.top.position.x, 0.01), snappedf(ana.top.position.y, 0.01), snappedf(ana.top.position.z, 0.01)],
		"s": [m.skor[1], m.skor[-1]], "sy": d.skor_yazi, "d": m.durum, "ey": ey, "sb": _sb_yaz(d.skorbord),
		"yz": d.bilgi_yazi if d.bilgi_sure > 0.3 else "", "tp": m.uzak_giris != null and m.uzak_giris.toplu,
		"kd": ana.oyuncular.find(m.kontrol_dep) if m.kontrol_dep else -1, "ol": m.olaylar.size(), "du": ben_duraklattim}
	if m.durum == "bitti" and not bitti:
		bitti = true
		anlik["son"] = {"ist": {"1": m.ist[1], "-1": m.ist[-1]}, "olaylar": m.olaylar}
		Sunucu.yaz("maclar/%s/durum" % mac_id, "bitti")
	_ucusta += 1
	await Sunucu.yaz("maclar/%s/anlik" % mac_id, anlik)
	_ucusta -= 1

# ═════════════ misafir ═════════════
func misafir_adim(dt: float):
	var g = ana.dokunmatik
	# tuşlar (ekran yönü dünyaya ters: misafir sahayı karşıdan görüyor)
	for ad in g.bas: _olay_no += 1; _bekleyen_olaylar.append([_olay_no, "bas", ad, 0.0, g.cift.get(ad, false)])
	for ad in g.birak: _olay_no += 1; _bekleyen_olaylar.append([_olay_no, "birak", ad, float(g.birak[ad]), g.cift.get(ad, false)])
	g.kare_bitti()
	while _bekleyen_olaylar.size() > 12: _bekleyen_olaylar.pop_front()
	_gonder_t += dt
	if rol == "izle":                              # izleyici girdi göndermez
		if bool(_simdiki.get("du", false)): g.bilgi("Maç duraklatıldı", 0.6)
		_oynat(dt); return
	if _gonder_t >= 0.066 and _ucusta < UCUS:
		_gonder_t = 0.0; _girdi_no += 1
		var y: Vector2 = -g.yon
		_ucusta += 1
		await Sunucu.yaz("maclar/%s/girdi" % mac_id, {"n": _girdi_no, "y": [snappedf(y.x, 0.01), snappedf(y.y, 0.01)],
			"b": {"kos": g.basili["kos"], "pas": g.basili["pas"], "sut": g.basili["sut"], "orta": g.basili["orta"]}, "e": _bekleyen_olaylar.duplicate(),
			"du": ben_duraklattim})
		_ucusta -= 1
	karsi_duraklatti = bool(_simdiki.get("du", false))
	if karsi_duraklatti: g.bilgi("%s maçı duraklattı" % _karsi_ad(), 0.6)
	elif _simdi() - _son_veri > 10.0 and not bitti:
		g.bilgi("Bağlantı bekleniyor…", 1.0)
	_oynat(dt)

func _oynat(dt: float):
	if _simdiki.is_empty(): return
	_ara = minf(_ara + dt / _aralik, 1.0)
	var a: Array = _onceki.get("o", []); var b: Array = _simdiki.get("o", [])
	var gor: Array = _simdiki.get("g", [])
	for i in ana.oyuncular.size():
		if b.size() < i * 5 + 5: break
		var f: Futbolcu = ana.oyuncular[i]
		var j: int = i * 5
		var p0 := Vector3(float(a[j]), 0, float(a[j + 1])) if a.size() > j + 1 else Vector3(float(b[j]), 0, float(b[j + 1]))
		var p1 := Vector3(float(b[j]), 0, float(b[j + 1]))
		var r0 := float(a[j + 2]) if a.size() > j + 2 else float(b[j + 2])
		f.tekrar_kare(p0.lerp(p1, _ara), lerp_angle(r0, float(b[j + 2]), _ara), Vector3(float(b[j + 3]), 0, float(b[j + 4])))
		f.visible = int(gor[i]) == 1 if gor.size() > i else true
	var t0: Array = _onceki.get("b", _simdiki.b); var t1: Array = _simdiki.b
	ana.top.position = Vector3(float(t0[0]), float(t0[1]), float(t0[2])).lerp(Vector3(float(t1[0]), float(t1[1]), float(t1[2])), _ara)
	# bir anlık görüntü yalnız bir kez işlenir
	if _simdiki.get("_islendi", false): return
	_simdiki["_islendi"] = true
	for e in _simdiki.get("ey", []): ana.oyuncular[int(e[0])].eylem(str(e[1]), float(e[2]))
	var d = ana.dokunmatik
	d.skor_yazi = str(_simdiki.get("sy", ""))
	var sb = _simdiki.get("sb")
	if sb is Dictionary:
		sb.ev_renk = Color(str(sb.get("ev_renk", "ff0000"))); sb.dep_renk = Color(str(sb.get("dep_renk", "0000ff")))
		d.skorbord = sb
	d.toplu = bool(_simdiki.get("tp", false))
	var kd := int(_simdiki.get("kd", -1))
	ana.mac.kontrol = ana.oyuncular[kd] if kd >= 0 else null
	var yz := str(_simdiki.get("yz", ""))
	if yz != "" and yz != _son_yz:
		d.bilgi(yz, 2.0, false)
		if ana.anlatici: ana.anlatici.uzak_yazi(yz)
		if yz.begins_with("GO"): Ses.cal("ag", 1.0)
		elif yz in ["FAUL", "OFSAYT", "SARI KART", "KIRMIZI KART"]: Ses.cal("duduk", 0.9)
	_son_yz = yz
	var s: Array = _simdiki.get("s", [0, 0])
	ana.mac.skor[1] = int(s[0]); ana.mac.skor[-1] = int(s[1])
	if _simdiki.has("son") and not bitti:
		bitti = true
		var son: Dictionary = _simdiki.son
		var ist: Dictionary = son.get("ist", {})
		if ist.has("1"): ana.mac.ist[1] = ist["1"]; ana.mac.ist[-1] = ist["-1"]
		ana.mac.olaylar = son.get("olaylar", [])
		ana.mac.durum = "bitti"
		ana.ag_bitti()

func _sb_yaz(sb: Dictionary) -> Dictionary:
	var x := sb.duplicate()
	if x.has("ev_renk"): x.ev_renk = (x.ev_renk as Color).to_html(false)
	if x.has("dep_renk"): x.dep_renk = (x.dep_renk as Color).to_html(false)
	return x

func _exit_tree():
	if akis: akis.durdur()
