# Takımlar (Y8): ligde 18 takım — kullanıcının kendi kurduğu takım (ad, kısaltma, forma/şort rengi, arma, stadyum;
# Ayar.profil.takim_bilgi) + oyuna kayıtlı 17 hazır takım (LigVerisi; kadroları rastgele kurulmuş, adları sabit).
# Yönetici takım ekleyemez / çıkaramaz (Admin Paneli'ndeki takım listesi artık okunmaz).
class_name Takimlar
extends RefCounted

# bütün takımlar: kullanıcının takımı + Süper Lig ve 1. Lig hazır takımları (36). Lig üyeliği için lig_takimlari().
static var _onbellek := []
static var _onbellek_anahtar := ""
static func liste() -> Array:
	var k := kullanici_takimi()
	var ayar = Engine.get_main_loop().root.get_node_or_null("Ayar") if Engine.get_main_loop() else null
	var eskiler: Dictionary = ayar.profil.get("eski_takimlar", {}) if ayar else {}
	var anahtar := JSON.stringify(k) + str(eskiler.keys())
	if anahtar == _onbellek_anahtar and not _onbellek.is_empty(): return _onbellek
	var l := []
	if not k.is_empty(): l.append(k)
	for x in LigVerisi.tum_takimlar():
		if k.is_empty() or x.ad != k.ad: l.append(_duzelt(x))
	for ad in eskiler:                                     # kariyer: kullanıcının eski kulüpleri yapay zekâ takımı olarak
		if k.is_empty() or ad != k.ad:
			var b: Dictionary = (eskiler[ad].get("bilgi", {}) as Dictionary).duplicate(); b["ad"] = ad
			l.append(_duzelt(b))
	_onbellek = l; _onbellek_anahtar = anahtar
	return l

# kullanıcının takımı (kurmadıysa boş)
static func kullanici_takimi() -> Dictionary:
	var ayar = Engine.get_main_loop().root.get_node_or_null("Ayar") if Engine.get_main_loop() else null
	if ayar == null: return {}
	var ad := str(ayar.profil.get("takim", "")).strip_edges()
	if ad == "": return {}
	var b = ayar.profil.get("takim_bilgi", {})
	if not (b is Dictionary): b = {}
	var x: Dictionary = b.duplicate(); x["ad"] = ad
	if not x.has("guc"): x["guc"] = 72
	return _duzelt(x)

static func hazir_ad_mi(ad: String) -> bool:
	for x in LigVerisi.tum_takimlar(): if str(x.ad).to_lower() == ad.strip_edges().to_lower(): return true
	return false

static func _duzelt(x: Dictionary) -> Dictionary:
	var ad := str(x.get("ad", "")).strip_edges()
	var kisa := str(x.get("kisa", "")).strip_edges().to_upper()
	if kisa == "": kisa = ad.substr(0, 3).to_upper().replace("i", "İ")
	return {"ad": ad, "kisa": kisa.substr(0, 4), "forma": _renk(x.get("forma"), Color(0.82, 0.1, 0.1)),
		"sort": _renk(x.get("sort"), Color(0.95, 0.95, 0.95)), "guc": clampi(int(x.get("guc", 70)), 40, 99),
		"ligde": x.get("ligde", true) != false,
		"stadyum": str(x.get("stadyum", "")).strip_edges() if str(x.get("stadyum", "")).strip_edges() != "" else ad.replace(" FK", "").replace(" SK", "") + " Stadı",
		"koltuk": _renk(x.get("koltuk"), _renk(x.get("forma"), Color(0.82, 0.1, 0.1))),
		"arma": x.get("arma", {}) if x.get("arma", {}) is Dictionary else {},
		"logo1": _renk(x.get("logo1"), _renk(x.get("forma"), Color(0.82, 0.1, 0.1))), "logo2": _renk(x.get("logo2"), _renk(x.get("sort"), Color(0.95, 0.95, 0.95))),
		"logo": str(x.get("logo", ""))}

# Takımın kadrosu (yapay zekâ): her takımın kendi adından türeyen kalıcı kadrosu (önceden bütün rakipler aynıydı)
static func kadro_tohumu(ad: String) -> int: return 19 + absi(ad.hash()) % 100000

static func _renk(v, yedek: Color) -> Color:
	var s := str(v) if v != null else ""
	return Color.html(s) if s != "" and Color.html_is_valid(s) else yedek

static func bul(ad: String) -> Dictionary:
	for x in liste():
		if x.ad == ad: return x
	return {}

# kullanıcının oynadığı ligin 18 takımı (Süper Lig ya da 1. Lig; sezon sonunda 3 düşer, 3 çıkar)
static func lig_takimlari() -> Array: return Lig.uyeler(Lig.kademe())
