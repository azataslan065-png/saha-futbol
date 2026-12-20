# Milli takım arası (2026-12-20): lig 6, 13, 21 ve 29. haftalarından sonra milli ara verilir. Formdaki ve güçlü
# oyuncuların (güç 66+ ve kulübünde iyi oynayanlar) en çok 4'ü milli takıma çağrılır: çağrılanın morali ve piyasa
# değeri artar (yüzde 5), milli maçta gol atabilir; ama sakatlanıp dönme riski vardır (yüzde 12, 1–3 maç).
# Kayıt: Ayar.profil.milli {islenen: [hafta], gecmis: [{sezon, hafta, rakip, skor, cagrilanlar, sakat, golcu}]}
class_name Milli
extends RefCounted

const ARALAR := [6, 13, 21, 29]
const RAKIPLER := ["Hollanda", "Portekiz", "Hırvatistan", "Galler", "Norveç", "Macaristan", "İskoçya", "Polonya", "Danimarka", "Sırbistan", "Ukrayna", "Çekya"]

static func _ayar(): return Engine.get_main_loop().root.get_node("Ayar")
static func veri() -> Dictionary:
	var m = _ayar().profil.get("milli")
	if not (m is Dictionary): m = {"islenen": [], "gecmis": []}; _ayar().profil["milli"] = m
	return m

# lig maçından sonra: oynanan hafta bir milli araya denk geldiyse çağrılar ve milli maç
static func lig_haftasi_bitti(hafta: int) -> Array:
	if not hafta in ARALAR: return []
	var m := veri(); var anahtar := "%d-%d" % [Lig.sezon(), hafta]
	if (m.islenen as Array).has(anahtar): return []
	(m.islenen as Array).append(anahtar)
	var k: Array = Kadro.kullanici()
	var aday := []
	for i in k.size():
		var o: Dictionary = k[i]
		if not Kadro.musait(o): continue
		var puan := float(o.guc) + randf_range(-4.0, 4.0) + float(Muze.veri().oyuncular.get("%s %s" % [o.ad, o.soyad], {}).get("adam", 0)) * 0.5
		if puan >= 66.0: aday.append([puan, i])
	aday.sort_custom(func(x, y): return x[0] > y[0])
	aday = aday.slice(0, 4)
	var notlar := []
	if aday.is_empty(): return ["Milli ara: kadrondan milli takıma çağrılan olmadı."]
	var adlar := []; var sakatlar := []; var golcu := ""
	var rakip: String = RAKIPLER[randi() % RAKIPLER.size()]
	var a := randi_range(0, 3); var y := randi_range(0, 2)
	for x in aday:
		var o: Dictionary = k[x[1]]
		adlar.append("%s %s" % [o.ad, o.soyad])
		o["milli"] = int(o.get("milli", 0)) + 1
		o["fiyat"] = int(Kadro.fiyat(o) * 1.05)
		if randf() < 0.12: o["sakat"] = randi_range(1, 3); sakatlar.append("%s %s" % [o.ad, o.soyad])
		if golcu == "" and a > 0 and o.mevki in ["SF", "SĞK", "SLK", "MO"] and randf() < 0.45: golcu = "%s %s" % [o.ad, o.soyad]
	_ayar().profil.kadro = k
	_ayar().profil["moral"] = clampi(int(_ayar().profil.get("moral", 50)) + aday.size(), 0, 100)
	(m.gecmis as Array).push_front({"sezon": Lig.sezon(), "hafta": hafta, "rakip": rakip, "skor": [a, y], "cagrilanlar": adlar, "sakat": sakatlar, "golcu": golcu})
	m["gecmis"] = (m.gecmis as Array).slice(0, 24)
	_ayar().kaydet()
	notlar.append("Milli ara: %s milli takıma çağrıldı (piyasa değerleri yüzde 5 arttı)." % ", ".join(adlar))
	notlar.append("Milli maç: Türkiye %d-%d %s%s" % [a, y, rakip, (" · gol: " + golcu) if golcu != "" else ""])
	if not sakatlar.is_empty(): notlar.append("Milli maçta sakatlanıp döndü: %s" % ", ".join(sakatlar))
	Haberler.kulup("%s oyuncusu milli takımda" % str(_ayar().profil.get("takim", "")) if adlar.size() == 1 else "%s'den milli takıma %d oyuncu" % [str(_ayar().profil.get("takim", "")), adlar.size()],
		"Milli takım %d-%d %s maçında %s forma giydi.%s%s" % [a, y, rakip, ", ".join(adlar), (" Golü %s attı." % golcu) if golcu != "" else "", (" %s sakatlandı." % ", ".join(sakatlar)) if not sakatlar.is_empty() else ""])
	return notlar
