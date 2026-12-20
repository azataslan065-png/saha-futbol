# Sezon öncesi kamp ve hazırlık turnuvası (2026-12-20).
# Her sezonun başında (ilk lig maçından önce) kamp yeri seçilir: bedeli kulüp kasasından ödenir, takım moralini yükseltir
# ve ilk 6 resmî maç boyunca kondisyon üstünlüğü verir (oyuncuların hız/şut/pas değerleri yüzde 2–5 artar). Her kampın
# sonunda 4 takımlı bir hazırlık turnuvası oynanır: yarı final ve final (berabere biterse uzatma ve penaltı); kazanan
# kupayı müzeye koyar ve SL ödülü alır. Kayıt: Ayar.profil.kamp {sezon, yer, kalan, turnuva {ad, rakipler, asama, sonuc}}
class_name Kamp
extends RefCounted

const YERLER := {
	"antalya": {"ad": "Antalya, Belek", "fiyat": 3000, "moral": 6, "form": 0.03, "turnuva": "Belek Kupası", "anlat": "Ilık hava, mükemmel çim; dengeli hazırlık."},
	"bolu": {"ad": "Bolu Dağları", "fiyat": 1500, "moral": 3, "form": 0.04, "turnuva": "Köroğlu Kupası", "anlat": "Yüksek irtifa: kondisyona çok iyi gelir, keyif biraz azdır."},
	"avusturya": {"ad": "Avusturya Alpleri", "fiyat": 6000, "moral": 8, "form": 0.05, "turnuva": "Alp Kupası", "anlat": "En iyi tesisler ve güçlü Avrupa rakipleri."},
	"hollanda": {"ad": "Hollanda", "fiyat": 4500, "moral": 5, "form": 0.04, "turnuva": "Lale Turnuvası", "anlat": "Taktik çalışmalar ve prestijli turnuva; ödül daha yüksek."},
	"evde": {"ad": "Kulüp tesisleri", "fiyat": 0, "moral": 0, "form": 0.02, "turnuva": "SAHA Hazırlık Kupası", "anlat": "Masrafsız; etkisi küçük."}}
const ODUL := {"sampiyon": 2000, "final": 800}

static func _ayar(): return Engine.get_main_loop().root.get_node("Ayar")
static func veri() -> Dictionary:
	var k = _ayar().profil.get("kamp")
	if not (k is Dictionary) or int(k.get("sezon", 0)) != Lig.sezon(): k = {"sezon": Lig.sezon(), "yer": "", "kalan": 0, "turnuva": {}}; _ayar().profil["kamp"] = k
	return k

# sezonun ilk lig maçı oynanmadıysa kamp seçilebilir
static func secilebilir() -> bool:
	var ben := str(_ayar().profil.get("takim", ""))
	var s := Lig.siradaki(ben)
	return str(veri().yer) == "" and not s.is_empty() and int(s.get("hafta", 1)) <= 1

static func sec(yer: String) -> String:
	var y: Dictionary = YERLER[yer]
	if int(_ayar().profil.sl) < int(y.fiyat): return "Bu kamp için %d SL gerekiyor." % int(y.fiyat)
	var k := veri()
	k["yer"] = yer; k["kalan"] = 6
	_ayar().profil.sl = int(_ayar().profil.sl) - int(y.fiyat)
	Finans.yaz("Kamp: " + str(y.ad), -int(y.fiyat))
	_ayar().profil["moral"] = clampi(int(_ayar().profil.get("moral", 50)) + int(y.moral), 0, 100)
	# hazırlık turnuvası: 3 rakip (Avusturya ve Hollanda'da yabancı kulüpler)
	var havuz: Array = LigVerisi.yabanci_takimlar().map(func(x): return str(x.ad)) if yer in ["avusturya", "hollanda"] else Lig.takimlar().filter(func(x): return x != str(_ayar().profil.get("takim", "")))
	havuz = havuz.duplicate(); havuz.shuffle()
	k["turnuva"] = {"ad": y.turnuva, "rakipler": havuz.slice(0, 3), "asama": "yari", "sonuc": ""}
	_ayar().kaydet()
	Haberler.kulup("%s kampa girdi: %s" % [str(_ayar().profil.get("takim", "")), y.ad], "%s Kampın sonunda %s oynanacak." % [y.anlat, y.turnuva])
	return ""

# maçta oyuncu değerlerine çarpan (ilk 6 resmî maç)
static func form_carpani() -> float:
	var k := veri()
	if str(k.yer) == "" or int(k.kalan) <= 0: return 1.0
	return 1.0 + float(YERLER[k.yer].form)
static func resmi_mac_oynandi():
	var k := veri(); if int(k.kalan) > 0: k["kalan"] = int(k.kalan) - 1

# hazırlık turnuvasında sıradaki maç: {rakip, final, ad} ya da {}
static func siradaki_mac() -> Dictionary:
	var t: Dictionary = veri().get("turnuva", {})
	if t.is_empty() or str(t.asama) in ["bitti", ""]: return {}
	return {"rakip": t.rakipler[0] if t.asama == "yari" else str(t.get("finalist", t.rakipler[1])), "final": t.asama == "final", "ad": t.ad}

# turnuva maçı sonucu (kazandı mı); notlar
static func mac_sonu(kazandi: bool) -> Array:
	var k := veri(); var t: Dictionary = k.get("turnuva", {})
	if t.is_empty(): return []
	var n := []
	if t.asama == "yari":
		if kazandi:
			t["finalist"] = t.rakipler[1 + randi() % 2]; t.asama = "final"
			n.append("%s finaline yükseldin: rakip %s." % [t.ad, t.finalist])
		else: t.asama = "bitti"; t.sonuc = "Yarı final"; n.append("%s yarı finalinde elendin." % t.ad)
	elif t.asama == "final":
		t.asama = "bitti"
		var o: int = ODUL.sampiyon if kazandi else ODUL.final
		if str(k.yer) == "hollanda": o = int(o * 1.5)
		_ayar().profil.sl = int(_ayar().profil.sl) + o; Finans.yaz("Hazırlık turnuvası ödülü", o)
		t.sonuc = "Şampiyon" if kazandi else "Finalist"
		n.append(("%s şampiyonu oldun! +%d SL" if kazandi else "%s finalini kaybettin. +%d SL") % [t.ad, o])
	_ayar().kaydet()
	return n
