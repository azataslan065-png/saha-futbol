# Teknik direktör kariyeri (2026-12-19).
# Her sezon başında yönetim, takımın ligindeki gücüne göre bir hedef koyar (ör. "İlk 4", "Ligde kalmak", 1. Lig'de
# "Süper Lig'e yüksel"). Yönetim güveni (0–100) her resmî maçtan sonra beklentiye göre değişir: hedefin gerektirdiği
# maç başı puanın üstü güveni artırır, altı azaltır; kupadan erken elenmek de düşürür. Güven 30'un altına inince uyarı,
# 0'a inince ya da sezon sonunda hedef çok uzakta kalırsa görevden alınırsın: başka kulüplerden (çoğu daha zayıf)
# teklif gelir, birini seçersin. Hedefi tutturunca itibarın artar; sezon sonunda daha güçlü kulüpler teklif yapar
# (kabul edersen o kulübün kadrosu, renkleri ve stadyumuyla devam edersin; eski kulübün ligde yapay zekâ takımı
# olarak kalır, istersen ona da dönebilirsin). Kayıt: Ayar.profil.td
class_name Kariyer
extends RefCounted

const HEDEFLER := {
	"ilk2": ["Şampiyonluk yarışı (ilk 2)", 2, 2.15], "ilk4": ["Avrupa'ya katılmak (ilk 4)", 4, 1.85],
	"ilk8": ["Üst sıralar (ilk 8)", 8, 1.45], "kalmak": ["Ligde kalmak (ilk 15)", 15, 1.05],
	"yuksel": ["Süper Lig'e yükselmek (ilk 3)", 3, 1.95], "bir8": ["1. Lig'de ilk 8", 8, 1.4]}

static func _ayar(): return Engine.get_main_loop().root.get_node("Ayar")

static func td() -> Dictionary:
	var a = _ayar()
	var t = a.profil.get("td")
	if not (t is Dictionary):
		t = {"guven": 60, "itibar": 50, "gecmis": [], "hedef": "", "hedef_sezon": 0, "kovuldu": false, "teklifler": []}
		a.profil["td"] = t
	return t

static func kaydet(): _ayar().kaydet()

# takımın gücü: hazır takımda panel gücü; kullanıcının takımında ilk 11'in ortalaması + 15 (panel ölçeği)
static func guc(ad: String) -> float:
	if ad == str(_ayar().profil.get("takim", "")):
		var k: Array = Kadro.kullanici().slice(0, 11); var t := 0.0
		for o in k: t += float(o.guc)
		return t / maxf(k.size(), 1.0) + 15.0
	return float(Takimlar.bul(ad).get("guc", 60))

static func hedef() -> String:
	var t := td()
	if int(t.get("hedef_sezon", 0)) == Lig.sezon() and str(t.get("hedef", "")) != "": return t.hedef
	var ben := str(_ayar().profil.get("takim", ""))
	var l: Array = Lig.takimlar().duplicate()
	l.sort_custom(func(x, y): return guc(x) > guc(y))
	var r := l.find(ben) + 1
	var h := ""
	if Lig.kademe() == "bir": h = "yuksel" if r <= 5 else "bir8"
	else: h = "ilk2" if r <= 2 else ("ilk4" if r <= 5 else ("ilk8" if r <= 10 else "kalmak"))
	t["hedef"] = h; t["hedef_sezon"] = Lig.sezon()
	kaydet()
	return h

static func hedef_adi() -> String: return HEDEFLER[hedef()][0]
static func guven() -> int: return int(td().get("guven", 60))
static func itibar() -> int: return int(td().get("itibar", 50))
static func kovuldu() -> bool: return bool(td().get("kovuldu", false))

# Maç sonu (lig, kupa, Avrupa): güven değişir. Notlar döner.
static func mac_sonu(tur: String, puan: int, elendi := false) -> Array:
	var t := td(); var notlar := []
	if kovuldu(): return notlar
	var bek: float = HEDEFLER[hedef()][2]
	var d := 0.0
	if tur == "lig": d = (puan - bek) * 4.0
	elif elendi: d = -6.0 if hedef() in ["ilk2", "ilk4"] else -3.0
	elif puan >= 3: d = 2.0
	var eski := guven()
	t["guven"] = clampi(roundi(eski + d), 0, 100)
	if d != 0.0: notlar.append("Yönetim güveni: %d → %d (hedef: %s)" % [eski, int(t.guven), hedef_adi()])
	if int(t.guven) < 30 and eski >= 30: notlar.append("Yönetim sabırsızlanıyor: sonuçlar düzelmezse görevden alınabilirsin.")
	if int(t.guven) <= 0: notlar.append_array(_kov("Yönetim güveni tükendi."))
	kaydet()
	return notlar

static func _kov(neden: String) -> Array:
	var t := td()
	t["kovuldu"] = true; t["itibar"] = clampi(itibar() - 12, 0, 100)
	(t.gecmis as Array).append({"sezon": Lig.sezon(), "kulup": str(_ayar().profil.get("takim", "")), "olay": "görevden alındı"})
	t["teklifler"] = _teklif_uret(false)
	kaydet()
	Haberler.kulup("%s'de ayrılık: teknik direktör görevden alındı" % str(_ayar().profil.get("takim", "")), neden)
	return ["GÖREVDEN ALINDIN. " + neden + " Kulüplerden gelen tekliflerden birini seçmelisin (Ana sayfa)."]

# Sezon sonu (Lig.yeni_sezon'dan önce): hedef değerlendirilir. sira: kullanıcının ligindeki sırası (1'den)
static func sezon_sonu(sira: int, kademe: String) -> Array:
	var t := td(); var notlar := []
	if kovuldu(): return notlar
	var h := hedef(); var sinir: int = HEDEFLER[h][1]
	var tuttu := sira <= sinir
	(t.gecmis as Array).append({"sezon": Lig.sezon(), "kulup": str(_ayar().profil.get("takim", "")), "lig": Lig.lig_adi(kademe), "sira": sira, "hedef": HEDEFLER[h][0], "tuttu": tuttu})
	if tuttu:
		t["itibar"] = clampi(itibar() + (12 if sira == 1 else 7), 0, 100)
		t["guven"] = clampi(guven() + 20, 0, 100)
		notlar.append("Sezon hedefi tuttu (%s, %d. sıra). İtibarın %d." % [HEDEFLER[h][0], sira, int(t.itibar)])
		if itibar() >= 58: t["teklifler"] = _teklif_uret(true)
		if not (t.teklifler as Array).is_empty(): notlar.append("Başarın dikkat çekti: %d kulüp teklif yaptı (Takım › Kariyer)." % (t.teklifler as Array).size())
	else:
		t["itibar"] = clampi(itibar() - 6, 0, 100)
		notlar.append("Sezon hedefi tutmadı (%s, %d. sıra)." % [HEDEFLER[h][0], sira])
		if sira > sinir + 4 or guven() < 40: notlar.append_array(_kov("Sezon hedefi çok uzakta kaldı."))
		else: t["guven"] = clampi(guven() - 10, 15, 100)
	t["hedef_sezon"] = 0                                         # yeni sezonda yeniden belirlenir
	kaydet()
	return notlar

# Teklif üretimi: başarıda daha güçlü kulüpler, kovulmada daha zayıf (çoğu 1. Lig) kulüpler; her zaman en az 2
static func _teklif_uret(basari: bool) -> Array:
	var ben := str(_ayar().profil.get("takim", ""))
	var g := guc(ben)
	var aday: Array = Takimlar.liste().filter(func(x): return x.ad != ben and LigVerisi.yabanci_takimlar().all(func(y): return y.ad != x.ad))
	var r := RandomNumberGenerator.new(); r.seed = hash("teklif%d%s%d" % [Lig.sezon(), ben, int(basari)])
	if basari: aday = aday.filter(func(x): return float(x.guc) > g - 2.0 and float(x.guc) <= g + 4.0 + itibar() * 0.12)
	else: aday = aday.filter(func(x): return float(x.guc) < g + 1.0)
	for i in range(aday.size() - 1, 0, -1):                     # tohumlu karıştırma
		var j := r.randi_range(0, i); var x = aday[i]; aday[i] = aday[j]; aday[j] = x
	var l := aday.slice(0, 3).map(func(x): return str(x.ad))
	if l.size() < 2:
		var y: Array = Takimlar.liste().filter(func(x): return x.ad != ben and not l.has(x.ad))
		y.sort_custom(func(x, z): return float(x.guc) < float(z.guc))
		for x in y:
			if l.size() >= 2: break
			if LigVerisi.yabanci_takimlar().all(func(q): return q.ad != x.ad): l.append(str(x.ad))
	return l

static func teklifler() -> Array: return (td().get("teklifler", []) as Array).duplicate()

static func teklifi_reddet():
	var t := td()
	if kovuldu(): return                                         # görevden alınınca seçim zorunlu
	t["teklifler"] = []; kaydet()

# Kulüp değiştirme: eski kulüp (ad, renkler, kadro, stadyum ve tesisler) saklanır, yapay zekâ takımı olarak ligde kalır;
# yeni kulübün kadrosu, renkleri ve stadyumu kullanıcıya geçer. Eski kulübüne de dönebilirsin.
static func kulup_degistir(yeni_ad: String):
	var a = _ayar()
	var p: Dictionary = a.profil
	var eski_ad := str(p.get("takim", ""))
	Haberler.kulup("%s'in yeni teknik direktörü %s" % [yeni_ad, str(p.get("ad", ""))], "%s, %s'den sonra %s ile anlaştı." % [str(p.get("ad", "")), eski_ad, yeni_ad])
	var eskiler: Dictionary = p.get("eski_takimlar", {})
	if eski_ad != "":
		var b: Dictionary = (p.get("takim_bilgi", {}) as Dictionary).duplicate(true)
		b["guc"] = roundi(guc(eski_ad))
		eskiler[eski_ad] = {"bilgi": b, "kadro": (p.get("kadro", []) as Array).duplicate(true), "stadyum": int(p.get("stadyum", 1)), "tesis": p.get("tesis", {}),
			"kadro_disi": p.get("kadro_disi", []), "kiralikta": p.get("kiralikta", [])}
	var x: Dictionary
	var kadro: Array
	if eskiler.has(yeni_ad):                                     # eski kulübüne dönüş
		x = eskiler[yeni_ad].bilgi; kadro = eskiler[yeni_ad].kadro
		p["stadyum"] = int(eskiler[yeni_ad].get("stadyum", 1)); p["tesis"] = eskiler[yeni_ad].get("tesis", {})
		p["kadro_disi"] = eskiler[yeni_ad].get("kadro_disi", []); p["kiralikta"] = eskiler[yeni_ad].get("kiralikta", [])
		eskiler.erase(yeni_ad)
	else:
		x = {}
		for y in LigVerisi.tum_takimlar(): if y.ad == yeni_ad: x = y
		x = {"kisa": x.get("kisa", ""), "forma": x.get("forma", "c8141a"), "sort": x.get("sort", "ffffff"), "arma": x.get("arma", {}), "stadyum": x.get("stadyum", ""), "guc": x.get("guc", 65)}
		kadro = LigVerisi.kadro(yeni_ad)
		for o in kadro: o.erase("soz"); o.erase("maas")
		Sozlesme.hazirla(kadro)
		p["stadyum"] = 3 + absi(hash(yeni_ad)) % 3                # hazır kulübün stadyumu (Tesis.mac_seviyesi ile aynı)
		p["tesis"] = {}; p["kadro_disi"] = []; p["kiralikta"] = []
	p["eski_takimlar"] = eskiler
	p["takim"] = yeni_ad; p["takim_bilgi"] = x; p["kadro"] = kadro
	p["lig_uyelik_ben"] = yeni_ad                               # yeni kulüp zaten bir ligde (üyelik yeniden adlandırılmaz)
	p.erase("uzman"); p.erase("satista")
	var t := td()
	(t.gecmis as Array).append({"sezon": Lig.sezon(), "kulup": yeni_ad, "olay": "göreve başladı"})
	t["kovuldu"] = false; t["teklifler"] = []; t["guven"] = 60; t["hedef_sezon"] = 0
	a.kaydet()
