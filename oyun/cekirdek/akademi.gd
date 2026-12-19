# Altyapı akademisi ve gözlemci (2026-12-19).
# Akademi: en çok 8 genç (16–19 yaş). Her gencin görünen gücü ve gizli bir potansiyeli vardır; lig maçlarından sonra
# potansiyeline doğru gelişir (antrenman merkezi hızlandırır). Potansiyel tam bilinmez: gözlemcinin tahmini aralık
# olarak görünür (gözlemci seviyesi yükseldikçe aralık daralır). Genç A takıma alınabilir (seçtiğin bir oyuncu kadrodan
# ayrılır) ya da serbest bırakılır. Her yeni sezon başında altyapıdan 2 genç gelir.
# Gözlemci: bir bölgeye (yurt içi / Avrupa) gönderilir; 3 lig maçı sonra 3 yetenekli genç raporlar, ücret ödeyerek
# akademiye alınır. Bütün adlar oyuna kayıtlı havuzlardan gelir (spiker / yorumcu kayıtları için).
class_name Akademi
extends RefCounted

const EN_COK := 8
const BOLGELER := {"yurtici": ["Yurt içi", 600, 3], "avrupa": ["Avrupa", 1800, 3]}       # [ad, ücret, maç]
const GOZLEMCI_FIYAT := [0, 2500, 6000]                                                    # gözlemci seviyesi 1→2→3
const MEVKILER := ["K", "SĞB", "STP", "SLB", "SĞK", "MO", "SLK", "SF"]

static func _ayar(): return Engine.get_main_loop().root.get_node("Ayar")
static func _p() -> Dictionary: return _ayar().profil

static func gencler() -> Array:
	var g = _p().get("akademi")
	if not (g is Array):
		g = []
		_p()["akademi"] = g
		for i in 3: g.append(_genc_uret("yurtici", 0))
		_ayar().kaydet()
	return g

static func gozlemci_seviye() -> int: return clampi(int(_p().get("gozlemci_sv", 1)), 1, 3)

static func _kullanilan_adlar() -> Array:
	var l := []
	for o in Kadro.kullanici() + gencler_ham() + (_p().get("gozlem_rapor", []) as Array): l.append("%s %s" % [o.ad, o.soyad])
	return l

static func gencler_ham() -> Array:
	var g = _p().get("akademi")
	return g if g is Array else []

static func _genc_uret(bolge: String, yetenek: int) -> Dictionary:
	var havuz: Array = LigVerisi.veri().get("genc_yurtdisi" if bolge == "avrupa" else "genc_yurtici", [])
	var kul := _kullanilan_adlar()
	var aday := havuz.filter(func(x): return not kul.has("%s %s" % [x[0], x[1]]))
	if aday.is_empty(): aday = havuz
	var ad: Array = aday[randi() % aday.size()] if not aday.is_empty() else ["Genç", "Oyuncu"]
	var pot := clampi(randi_range(58, 78) + yetenek * randi_range(3, 7), 55, 94)
	var guc := clampi(pot - randi_range(16, 28), 38, 62)
	var mv: String = MEVKILER[randi() % MEVKILER.size()]
	var o := {"ad": str(ad[0]), "soyad": str(ad[1]), "yas": randi_range(16, 18), "mevki": mv, "guc": guc, "pot": pot,
		"hiz": clampi(guc + randi_range(-6, 8), 30, 99), "sut": clampi(guc + randi_range(-6, 6), 30, 99), "pas": clampi(guc + randi_range(-6, 6), 30, 99)}
	return o

# gözlemcinin potansiyel tahmini: seviye 1 ±10, 2 ±6, 3 ±3 (tohumlu: aynı oyuncuda hep aynı aralık)
static func tahmin(o: Dictionary) -> String:
	var h: int = [0, 10, 6, 3][gozlemci_seviye()]
	var r := RandomNumberGenerator.new(); r.seed = hash(str(o.ad) + str(o.soyad))
	var m := int(o.pot) + r.randi_range(-h / 2, h / 2)
	return "%d–%d" % [clampi(m - h, 40, 99), clampi(m + h, 40, 99)]

# lig maçı sonrası: gençler gelişir; gözlemci görevi ilerler. Notlar döner.
static func mac_sonu() -> Array:
	var n := []
	var am := Tesis.tesis("antrenman")
	for o in gencler():
		var fark := int(o.pot) - int(o.guc)
		if fark > 0 and randf() < clampf(fark / 45.0, 0.08, 0.6) * (1.0 + am * 0.15):
			o.guc = int(o.guc) + 1
			for oz in ["hiz", "sut", "pas"]: if randf() < 0.5: o[oz] = mini(int(o[oz]) + 1, 99)
	var gv = _p().get("gozlem")
	if gv is Dictionary and int(gv.get("kalan", 0)) > 0:
		gv.kalan = int(gv.kalan) - 1
		if int(gv.kalan) == 0:
			var rp := []
			for i in 3: rp.append(_genc_uret(str(gv.bolge), gozlemci_seviye()))
			for o in rp: o["ucret"] = 400 + int(o.pot) * (25 if gv.bolge == "avrupa" else 15)
			_p()["gozlem_rapor"] = rp
			n.append("Gözlemci raporu geldi: %s bölgesinden 3 yetenek (Takım › Akademi)." % BOLGELER[gv.bolge][0])
	_ayar().kaydet()
	return n

static func gozlemci_gonder(bolge: String) -> bool:
	var f: int = BOLGELER[bolge][1]
	if int(_p().sl) < f: return false
	_p().sl = int(_p().sl) - f
	_p()["gozlem"] = {"bolge": bolge, "kalan": int(BOLGELER[bolge][2])}
	_p()["gozlem_rapor"] = []
	_ayar().kaydet()
	return true

static func gozlem() -> Dictionary:
	var g = _p().get("gozlem")
	return g if g is Dictionary else {}

static func rapor() -> Array: return _p().get("gozlem_rapor", []) if _p().get("gozlem_rapor") is Array else []

static func rapordan_al(i: int) -> String:
	var r := rapor()
	if i < 0 or i >= r.size(): return "Oyuncu bulunamadı."
	if gencler().size() >= EN_COK: return "Akademi dolu (en çok %d genç)." % EN_COK
	var o: Dictionary = r[i]
	if int(_p().sl) < int(o.ucret): return "Bakiye yetersiz."
	_p().sl = int(_p().sl) - int(o.ucret)
	o.erase("ucret"); gencler().append(o); r.remove_at(i)
	_ayar().kaydet()
	return ""

static func serbest_birak(i: int):
	var g := gencler()
	if i >= 0 and i < g.size(): g.remove_at(i); _ayar().kaydet()

# genci A takıma al: giden (kadro sırası) kulüpten ayrılır; genç onun numarası ve yeriyle gelir (3 sezonluk sözleşme)
static func a_takima_al(i: int, giden_i: int) -> String:
	var g := gencler(); var k: Array = Kadro.kullanici()
	if i < 0 or i >= g.size() or giden_i < 0 or giden_i >= k.size(): return "Seçim geçersiz."
	var o: Dictionary = g[i]; var giden: Dictionary = k[giden_i]
	var yeni := {"no": giden.no, "ad": o.ad, "soyad": o.soyad, "mevki": o.mevki, "guc": o.guc, "hiz": o.hiz, "sut": o.sut, "pas": o.pas,
		"kaptan": false, "yas": o.yas, "pot": o.pot, "altyapi": true}
	yeni["soz"] = Lig.sezon() + 3; yeni["maas"] = Sozlesme.maas_hesap(yeni)
	k[giden_i] = yeni; g.remove_at(i)
	_p().kadro = k; _ayar().kaydet()
	Haberler.kulup("Altyapıdan A takıma: %s %s" % [o.ad, o.soyad], "%d yaşındaki %s %s (%s), %s A takımına yükseldi." % [int(o.yas), o.ad, o.soyad, o.mevki, str(_p().get("takim", ""))])
	return "%s %s A takıma yükseldi; %s %s kulüpten ayrıldı." % [o.ad, o.soyad, giden.ad, giden.soyad]

# yeni sezon: gençler bir yaş büyür, 20 yaşına giren akademiden çıkmak zorunda (A takıma alınmazsa ayrılır); 2 yeni genç
static func sezon_sonu() -> Array:
	var n := []
	var g := gencler()
	for i in range(g.size() - 1, -1, -1):
		g[i].yas = int(g[i].yas) + 1
		if int(g[i].yas) >= 20: n.append("%s %s (20 yaş) akademiden ayrıldı." % [g[i].ad, g[i].soyad]); g.remove_at(i)
	for j in 2:
		if g.size() < EN_COK:
			var y := _genc_uret("yurtici", 0); g.append(y)
			n.append("Altyapıdan yeni genç: %s %s (%s, %d yaş)." % [y.ad, y.soyad, y.mevki, int(y.yas)])
	_ayar().kaydet()
	return n

static func gozlemci_yukselt() -> bool:
	var s := gozlemci_seviye()
	if s >= 3: return false
	var f: int = GOZLEMCI_FIYAT[s]
	if int(_p().sl) < f: return false
	_p().sl = int(_p().sl) - f; _p()["gozlemci_sv"] = s + 1; _ayar().kaydet()
	return true
