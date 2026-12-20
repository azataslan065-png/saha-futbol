# Ezeli rakip (2026-12-20): kulübün tarihî rakibi. İlk açılışta ligdeki güce en yakın takım atanır; Taraftar sayfasından
# değiştirilebilir (sezonda bir kez). Rakiple her resmî maç "derbi"dir: tribün daha coşkulu (ve koreografi), maç daha
# sert (yapay zekâ daha çok faul yapar), taraftar memnuniyetine ve takım moraline etkisi iki kat, haberler ve sosyal
# medya derbiye özel. Rekabet geçmişi saklanır: galibiyet/beraberlik/mağlubiyet, goller, son maçlar, en farklı sonuçlar.
# Kayıt: Ayar.profil.rakiplik
class_name Rakiplik
extends RefCounted

static func _ayar(): return Engine.get_main_loop().root.get_node("Ayar")

static func veri() -> Dictionary:
	var a = _ayar()
	var r = a.profil.get("rakiplik")
	if not (r is Dictionary):
		r = {"ad": "", "g": 0, "b": 0, "m": 0, "attik": 0, "yedik": 0, "maclar": [], "en_buyuk": {}, "en_agir": {}, "degisim_sezon": 0}
		a.profil["rakiplik"] = r
	if str(r.get("ad", "")) == "" or Takimlar.bul(str(r.ad)).is_empty() or str(r.ad) == str(a.profil.get("takim", "")):
		r["ad"] = _oner()
	return r

static func ad() -> String: return str(veri().ad)

# ligdeki güce en yakın takım (kulüp adından tohumlu: her seferinde aynı)
static func _oner() -> String:
	var ben := str(_ayar().profil.get("takim", ""))
	var l: Array = Lig.takimlar().filter(func(x): return x != ben)
	if l.is_empty(): return ""
	var g := Kariyer.guc(ben)
	l.sort_custom(func(x, y): return absf(Kariyer.guc(x) - g) < absf(Kariyer.guc(y) - g))
	var aday: Array = l.slice(0, mini(3, l.size()))
	return aday[absi(hash(ben)) % aday.size()]

static func derbi_mi(rakip: String) -> bool: return rakip != "" and rakip == ad()

static func degistirebilir() -> bool: return int(veri().get("degisim_sezon", 0)) != Lig.sezon()

static func sec(yeni: String) -> String:
	var r := veri()
	if not degistirebilir(): return "Ezeli rakip bu sezon zaten değiştirildi."
	if yeni == str(_ayar().profil.get("takim", "")): return "Kendi takımın rakip olamaz."
	r["ad"] = yeni; r["degisim_sezon"] = Lig.sezon()
	for k in ["g", "b", "m", "attik", "yedik"]: r[k] = 0
	r["maclar"] = []; r["en_buyuk"] = {}; r["en_agir"] = {}
	_ayar().kaydet()
	Haberler.kulup("%s'in yeni ezeli rakibi: %s" % [str(_ayar().profil.get("takim", "")), yeni], "Taraftarlar artık %s maçlarını derbi olarak görüyor." % yeni)
	return ""

# Resmî maç sonucu (rakip ezeli rakipse): geçmişe yazılır; notlar döner
static func mac_sonu(rakip: String, attik: int, yedik: int, tur: String) -> Array:
	if not derbi_mi(rakip): return []
	var r := veri()
	var k := "g" if attik > yedik else ("b" if attik == yedik else "m")
	r[k] = int(r[k]) + 1; r["attik"] = int(r.attik) + attik; r["yedik"] = int(r.yedik) + yedik
	var m := {"sezon": Lig.sezon(), "tur": tur, "attik": attik, "yedik": yedik}
	var l: Array = r.get("maclar", []); l.push_front(m); r["maclar"] = l.slice(0, 20)
	var fark := attik - yedik
	if fark > 0 and (r.en_buyuk.is_empty() or fark > int(r.en_buyuk.attik) - int(r.en_buyuk.yedik)): r["en_buyuk"] = m
	if fark < 0 and (r.en_agir.is_empty() or -fark > int(r.en_agir.yedik) - int(r.en_agir.attik)): r["en_agir"] = m
	_ayar().kaydet()
	var notlar := ["Derbi: %s ile rekabette %d galibiyet, %d beraberlik, %d mağlubiyet" % [rakip, int(r.g), int(r.b), int(r.m)]]
	var seri := _seri(l)
	if absi(seri) >= 3: notlar.append(("%s karşısında üst üste %d maçtır yenilmiyorsun" % [rakip, seri]) if seri > 0 else ("%s'e karşı %d maçtır kazanamıyorsun" % [rakip, -seri]))
	return notlar

# son maçlardan seri: + yenilmezlik, − galibiyetsizlik
static func _seri(l: Array) -> int:
	if l.is_empty(): return 0
	var yenilmez: bool = int(l[0].attik) >= int(l[0].yedik)
	var n := 0
	for m in l:
		if yenilmez and int(m.attik) >= int(m.yedik): n += 1
		elif not yenilmez and int(m.attik) <= int(m.yedik): n += 1
		else: break
	return n if yenilmez else -n
