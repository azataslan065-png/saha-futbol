# Takımlar (Admin Paneli → SAHA FUTBOL → Oyun ayarları → Lig → Takımlar). Liste alanı: ad, kısa, forma, şort, güç, ligde,
# stadyum adı, koltuk rengi (boşsa forma rengi).
# Panelde liste boşsa eski düz metin (lig_takimlar) ya da varsayılan dört takım kullanılır.
class_name Takimlar
extends RefCounted

const VARSAYILAN := [
	{"ad": "Azatspor FK", "kisa": "AZA", "forma": "#d11a1a", "sort": "#f2f2f2", "guc": 74, "ligde": true},
	{"ad": "Fehimspor FK", "kisa": "FEH", "forma": "#1a40cc", "sort": "#f2d91a", "guc": 72, "ligde": true},
	{"ad": "Mazlumspor FK", "kisa": "MAZ", "forma": "#1a8c3a", "sort": "#ffffff", "guc": 70, "ligde": true},
	{"ad": "Naimspor FK", "kisa": "NAI", "forma": "#f2a51a", "sort": "#1a1a1a", "guc": 71, "ligde": true}]

static func liste() -> Array:
	var ham = Ortak.ayar("takimlar", null)
	var l := []
	if ham is Dictionary: ham = ham.values()       # Firebase sıralı anahtarlı nesne de döndürebilir
	if ham is Array:
		for x in ham:
			if x is Dictionary and str(x.get("ad", "")).strip_edges() != "": l.append(_duzelt(x))
	if l.size() < 2:
		var eski := str(Ortak.ayar("lig_takimlar", ""))
		if eski != "":
			l.clear()
			for i in eski.split(",").size():
				var a := eski.split(",")[i].strip_edges()
				if a == "": continue
				var v: Dictionary = VARSAYILAN[i % VARSAYILAN.size()].duplicate(); v.ad = a; v.kisa = ""
				l.append(_duzelt(v))
	if l.size() < 2:
		l.clear()
		for v in VARSAYILAN: l.append(_duzelt(v))
	# aynı ad iki kez olmasın
	var gorulen := {}; var t := []
	for x in l:
		if not gorulen.has(x.ad): gorulen[x.ad] = true; t.append(x)
	return t

static func _duzelt(x: Dictionary) -> Dictionary:
	var ad := str(x.get("ad", "")).strip_edges()
	var kisa := str(x.get("kisa", "")).strip_edges().to_upper()
	if kisa == "": kisa = ad.substr(0, 3).to_upper().replace("i", "İ")
	return {"ad": ad, "kisa": kisa.substr(0, 4), "forma": _renk(x.get("forma"), Color(0.82, 0.1, 0.1)),
		"sort": _renk(x.get("sort"), Color(0.95, 0.95, 0.95)), "guc": clampi(int(x.get("guc", 70)), 40, 99),
		"ligde": x.get("ligde", true) != false,
		"stadyum": str(x.get("stadyum", "")).strip_edges() if str(x.get("stadyum", "")).strip_edges() != "" else ad.replace(" FK", "").replace(" SK", "") + " Stadı",
		"koltuk": _renk(x.get("koltuk"), _renk(x.get("forma"), Color(0.82, 0.1, 0.1)))}

# Takımın kadrosu (yapay zekâ): her takımın kendi adından türeyen kalıcı kadrosu (önceden bütün rakipler aynıydı)
static func kadro_tohumu(ad: String) -> int: return 19 + absi(ad.hash()) % 100000

static func _renk(v, yedek: Color) -> Color:
	var s := str(v) if v != null else ""
	return Color.html(s) if s != "" and Color.html_is_valid(s) else yedek

static func bul(ad: String) -> Dictionary:
	for x in liste():
		if x.ad == ad: return x
	return {}

static func lig_takimlari() -> Array:
	var l := []
	for x in liste():
		if x.ligde: l.append(x.ad)
	return l if l.size() >= 2 else liste().map(func(x): return x.ad)
