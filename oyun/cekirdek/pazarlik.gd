# Transfer pazarlığı ve transfer dönemleri (2026-12-20).
#  · Transfer dönemleri: yaz dönemi lig 1–4. haftalar, ara dönem 16–19. haftalar. Dönem dışında oyuncu alınamaz ve
#    kiralanamaz (satış teklifleri sürer). Dönemin son haftası "transferin son günü": bazı kulüpler oyuncularını
#    yüzde 15–25 indirimle elden çıkarır, yıldızlar için ise fiyatlar şişer; kulüplerden son dakika teklifleri gelir.
#  · Pazarlık: her oyuncunun kulübü (sert / makul / yumuşak) ve menajeri vardır. En çok 3 tur teklif verilir; kulüp kabul
#    eder, karşı teklif yapar ya da masadan kalkar (o gün yeniden teklif verilemez). Serbest kalma maddesini ödeyen
#    pazarlıksız alır. Kulüple anlaşınca menajer maaş ve imza parası ister: kabul edilir ya da bir kez pazarlık edilir.
#  · Bedel yönetim kurulunun transfer bütçesinden düşer, maaş maaş tavanına sığmalıdır (Finans).
class_name Pazarlik
extends RefCounted

const KULUP_TIPI := {"sert": ["Sert pazarlıkçı", 0.95, 0.04], "makul": ["Makul", 0.87, 0.07], "yumusak": ["Satmaya hevesli", 0.78, 0.1]}
const MENAJERLER := ["Cengiz Aksoy", "Nuri Bal", "Selim Ekinci", "Rıza Türkmen", "Hülya Doğan", "Tarık Aydemir", "Okan Varol", "Sevda Kılınç"]

static func _ayar(): return Engine.get_main_loop().root.get_node("Ayar")
static func _h(o: Dictionary, tuz: String) -> int: return absi(hash(str(o.get("ad", "")) + str(o.get("soyad", "")) + tuz))

static func hafta() -> int:
	var s := Lig.siradaki(str(_ayar().profil.get("takim", "")))
	return int(s.get("hafta", 99)) if not s.is_empty() else 99

# {acik, ad, son_gun, bitis}
static func donem() -> Dictionary:
	var h := hafta()
	if h <= 4: return {"acik": true, "ad": "Yaz transfer dönemi", "son_gun": h == 4, "bitis": 4}
	if h >= 16 and h <= 19: return {"acik": true, "ad": "Ara transfer dönemi", "son_gun": h == 19, "bitis": 19}
	if h >= 99: return {"acik": true, "ad": "Sezon arası", "son_gun": false, "bitis": 0}
	return {"acik": false, "ad": "Transfer dönemi kapalı", "son_gun": false, "bitis": 16 if h < 16 else 0}

static func kulup_tipi(o: Dictionary) -> String: return ["sert", "makul", "yumusak"][_h(o, "k") % 3]
static func menajer(o: Dictionary) -> String: return MENAJERLER[_h(o, "m") % MENAJERLER.size()]
static func madde(o: Dictionary) -> int: return int(Kadro.fiyat(o) * (1.35 + (_h(o, "s") % 30) / 100.0) / 100.0) * 100

# son gün: bazı oyuncular indirimli, yıldızlar pahalı
static func fiyat(o: Dictionary) -> int:
	var f := Kadro.fiyat(o)
	if not donem().son_gun: return f
	if int(o.get("guc", 0)) >= 80: return int(f * 1.15 / 100.0) * 100
	if _h(o, Time.get_date_string_from_system()) % 10 < 4: return int(f * (0.75 + (_h(o, "i") % 10) / 100.0) / 100.0) * 100
	return f
static func indirimli(o: Dictionary) -> bool: return fiyat(o) < Kadro.fiyat(o)

# pazarlık durumu (gün içinde): {tur, kulup_iste, son_teklif, durum: "suruyor"|"anlasildi"|"bitti"}
static func durum(anahtar: String, o: Dictionary) -> Dictionary:
	var p: Dictionary = _ayar().profil.get("pazarlik", {})
	for k in p.keys(): if not str(k).begins_with(Time.get_date_string_from_system()): p.erase(k)        # eski günler
	if not p.has(anahtar):
		var t: Array = KULUP_TIPI[kulup_tipi(o)]
		p[anahtar] = {"tur": 0, "kulup_iste": int(fiyat(o) * (1.0 + (_h(o, "a") % 8) / 100.0) / 100.0) * 100, "esik": float(t[1]), "durum": "suruyor", "gecmis": []}
	_ayar().profil["pazarlik"] = p
	return p[anahtar]

# teklif: [sonuç ("kabul"|"karsi"|"red"), yeni istenen, kulübün sözü]
static func teklif(anahtar: String, o: Dictionary, tutar: int) -> Array:
	var d := durum(anahtar, o)
	if d.durum != "suruyor": return ["red", int(d.kulup_iste), "Görüşmeler bugün için bitti."]
	d.tur = int(d.tur) + 1
	var f := fiyat(o)
	var oran := float(tutar) / float(f)
	var g: Array = d.gecmis
	var sonuc := []
	if oran < 0.6:
		d.durum = "bitti"; sonuc = ["red", int(d.kulup_iste), "Bu teklif bizi küçümsemek. Görüşme burada biter."]
	elif tutar >= int(d.kulup_iste) or oran >= float(d.esik) + randf_range(-0.04, 0.04):
		d.durum = "anlasildi"; d["anlasilan"] = tutar; sonuc = ["kabul", tutar, "Anlaştık. Oyuncuyla menajeri üzerinden görüşebilirsiniz."]
	elif int(d.tur) >= 3:
		d.durum = "bitti"; sonuc = ["red", int(d.kulup_iste), "Son teklifimizi kabul etmediniz. Görüşme bitti."]
	else:
		var yeni := int(lerpf(float(d.kulup_iste), float(tutar), 0.35 + 0.1 * int(d.tur)) / 100.0) * 100
		d.kulup_iste = maxi(yeni, int(f * float(d.esik) / 100.0) * 100)
		sonuc = ["karsi", int(d.kulup_iste), _sec(["%s SL'nin altına inmeyiz." % _s(d.kulup_iste), "Oyuncumuz değerli. %s SL olursa konuşuruz." % _s(d.kulup_iste), "Biraz daha yaklaşın: %s SL." % _s(d.kulup_iste)])]
	g.append([tutar, sonuc[0], int(d.kulup_iste)])
	_ayar().kaydet()
	return sonuc

static func _sec(l: Array) -> String: return l[randi() % l.size()]
static func _s(n) -> String:
	var t := str(int(n)); var o := ""
	while t.length() > 3: o = "." + t.substr(t.length() - 3) + o; t = t.substr(0, t.length() - 3)
	return t + o

# menajerin isteği: [maaş (maç başı), imza parası]
static func menajer_istegi(o: Dictionary) -> Array:
	var m := Sozlesme.maas_hesap(o)
	var k := 1.0 + (_h(o, "w") % 25) / 100.0
	return [int(ceil(m * k)), int(Kadro.fiyat(o) * 0.05 / 100.0) * 100]
# maaş pazarlığı: indirim oranı (0.1 / 0.2) → kabul olasılığı
static func maas_pazarligi(o: Dictionary, indirim: float) -> bool:
	return randf() < (0.7 if indirim <= 0.1 else 0.35)
