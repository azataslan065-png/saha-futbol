# Sözleşmeler ve kiralık oyuncular (Z14).
# Sözleşme: her oyuncunun "soz" (sözleşmesinin bittiği sezon) ve "maas" (lig/kupa maçı başına SL) alanı vardır.
#   Maaşlar her resmi maçtan sonra bakiyeden düşer. Sözleşmesi biten oyuncu yeni sezonda kulüpten ayrılır (yerine
#   altyapıdan genç oyuncu gelir); uzatmak için imza parası ödenir (maaş %10 artar).
# Kiralık alma: piyasadaki oyuncu sezon sonuna kadar kiralanır (bedel değerinin 1/5'i); aynı mevkideki en zayıf oyuncu
#   o süre kadrodan çıkar, sezon sonunda geri döner. Kiralık oyuncunun maaşını kulüp öder.
# Kiralık verme: oyuncu sezon sonuna kadar başka kulübe gider (bedel değerinin 1/8'i hemen gelir, maaşı ödenmez);
#   yerine altyapıdan geçici oyuncu gelir; sezon sonunda döner (oynadığı için %50 ihtimalle +1 güç).
class_name Sozlesme
extends RefCounted

static func _ayar(): return Engine.get_main_loop().root.get_node("Ayar")
static func sezon() -> int: return Lig.sezon()

static func maas_hesap(o: Dictionary) -> int: return maxi(2, int(o.get("guc", 50)) * int(o.get("guc", 50)) / 700)

# alanları eksik oyuncuya sözleşme yazar (kalıcı: ad-soyaddan türeyen 0–2 sezon)
static func hazirla(k: Array) -> bool:
	var degisti := false
	for o in k:
		if not o.has("soz"):
			o["soz"] = sezon() + 1 + absi(hash(str(o.get("ad", "")) + str(o.get("soyad", "")))) % 3     # 2–4 sezon
			degisti = true
		if not o.has("maas"): o["maas"] = maas_hesap(o); degisti = true
	return degisti

static func kalan(o: Dictionary) -> int: return int(o.get("soz", sezon())) - sezon()

static func yazi(o: Dictionary) -> String:
	if o.get("kiralik", "") == "gelen": return "Kiralık · sezon sonunda kulübüne döner"
	if o.get("gecici", false): return "Altyapıdan geçici · sezon sonunda ayrılır"
	var k := kalan(o)
	return "Sezon %d sonuna kadar%s" % [int(o.get("soz", sezon())), "  (son sezon!)" if k <= 0 else ""]

static func toplam_maas() -> int:
	var t := 0
	for o in Kadro.kullanici(): t += int(o.get("maas", maas_hesap(o)))
	return t

static func imza_parasi(o: Dictionary, yil: int) -> int: return maas_hesap(o) * 14 * yil + (yil - 1) * 150

static func uzat(o: Dictionary, yil: int) -> bool:
	var a = _ayar(); var f := imza_parasi(o, yil)
	if int(a.profil.sl) < f: return false
	a.profil.sl = int(a.profil.sl) - f
	o["soz"] = maxi(int(o.get("soz", sezon())), sezon()) + yil
	o["maas"] = int(ceil(maxf(float(o.get("maas", maas_hesap(o))), float(maas_hesap(o))) * 1.1))
	a.kaydet()
	return true

# maç sonu: maaşlar (yalnız lig ve kupa maçları)
static func maaslari_ode() -> int:
	var a = _ayar(); var t := toplam_maas()
	a.profil.sl = int(a.profil.sl) - t; a.kaydet()
	return t

static func kiralik_bedel(o: Dictionary) -> int: return Kadro.fiyat(o) / 5
static func kiraya_bedel(o: Dictionary) -> int: return Kadro.fiyat(o) / 8

static func _genc(no: int, mevki: String, haric: Array) -> Dictionary:
	var ad := Kadro.kayitli_ad(haric)
	var g := randi_range(44, 54)
	var o := {"no": no, "ad": ad.ad, "soyad": ad.soyad, "mevki": mevki, "guc": g, "hiz": clampi(g + randi_range(-6, 8), 30, 99),
		"sut": clampi(g + randi_range(-6, 6), 30, 99), "pas": clampi(g + randi_range(-6, 6), 30, 99), "kaptan": false}
	o["soz"] = sezon() + 2; o["maas"] = maas_hesap(o)
	return o

static func _adlar(k: Array) -> Array: return k.map(func(x): return "%s %s" % [x.ad, x.soyad])

# piyasadaki oyuncuyu kirala: aynı mevkideki en zayıf (kiralık olmayan) oyuncu sezon sonuna kadar kadro dışına çıkar
static func kirala(p: Dictionary) -> String:
	var a = _ayar(); var k: Array = Kadro.kullanici()
	var bedel := kiralik_bedel(p)
	if int(a.profil.sl) < bedel or bedel > Finans.kalan_butce() or not Pazarlik.donem().acik: return ""
	var en := -1
	for i in k.size():
		if k[i].get("kiralik", "") != "" or k[i].get("gecici", false): continue
		if k[i].mevki == p.mevki and (en < 0 or k[i].guc < k[en].guc): en = i
	if en < 0:
		for i in range(1, k.size()):
			if k[i].get("kiralik", "") == "" and k[i].mevki != "K" and (en < 0 or k[i].guc < k[en].guc): en = i
	if en < 0: return ""
	var giden: Dictionary = k[en]
	var yeni := p.duplicate(); yeni.no = giden.no; yeni["kaptan"] = false; yeni["kiralik"] = "gelen"
	yeni.erase("ozel"); yeni.erase("teklif_fiyat"); yeni["maas"] = maas_hesap(yeni); yeni["soz"] = sezon()
	var bekleyen: Array = a.profil.get("kadro_disi", [])
	bekleyen.append(giden)
	a.profil["kadro_disi"] = bekleyen
	k[en] = yeni
	a.profil.sl = int(a.profil.sl) - bedel; Finans.harca(bedel, "Kiralık oyuncu")
	a.profil.kadro = k; a.kaydet()
	return "%s %s sezon sonuna kadar kiralandı; %s %s o zamana kadar kadro dışı." % [yeni.ad, yeni.soyad, giden.ad, giden.soyad]

# kendi oyuncusunu kiraya ver
static func kiraya_ver(o: Dictionary) -> String:
	var a = _ayar(); var k: Array = Kadro.kullanici()
	var i := k.find(o)
	if i < 0: return ""
	var bedel := kiraya_bedel(o)
	var kiralikta: Array = a.profil.get("kiralikta", [])
	kiralikta.append(o)
	a.profil["kiralikta"] = kiralikta
	var g := _genc(int(o.no), str(o.mevki), _adlar(k)); g["gecici"] = true
	k[i] = g
	a.profil.sl = int(a.profil.sl) + bedel
	a.profil.kadro = k; a.kaydet()
	return "%s %s sezon sonuna kadar kiralık gitti (+%d SL). Yerine altyapıdan %s %s geldi." % [o.ad, o.soyad, bedel, g.ad, g.soyad]

# Yeni sezon: kiralıklar biter (gelenler döner, gidenler gelir), sözleşmesi bitenler ayrılır. Notlar döner.
static func sezon_sonu() -> Array:
	var a = _ayar(); var k: Array = Kadro.kullanici()
	hazirla(k)
	var notlar := []
	var yeni_sezon := sezon()                              # Lig.yeni_sezon() sonra çağrılır: sayaç artmış olur
	# kiralık gelenler kulüplerine döner, kadro dışı oyuncular yerlerine
	var disarda: Array = a.profil.get("kadro_disi", [])
	for i in k.size():
		if k[i].get("kiralik", "") == "gelen":
			notlar.append("%s %s kiralık süresi bitti, kulübüne döndü." % [k[i].ad, k[i].soyad])
			if not disarda.is_empty():
				var d: Dictionary = disarda.pop_front(); d.no = k[i].no; k[i] = d
				notlar.append("%s %s kadroya döndü." % [d.ad, d.soyad])
			else: k[i] = _genc(int(k[i].no), str(k[i].mevki), _adlar(k))
	a.profil["kadro_disi"] = disarda
	# kiralık gidenler döner (geçici altyapı oyuncusunun yerine)
	var kiralikta: Array = a.profil.get("kiralikta", [])
	for o in kiralikta:
		var yer := -1
		for i in k.size(): if k[i].get("gecici", false) and int(k[i].no) == int(o.no): yer = i
		if yer < 0:
			for i in k.size(): if k[i].get("gecici", false): yer = i; break
		if yer < 0: continue
		var gelisti := randf() < 0.5
		if gelisti:
			o["guc"] = mini(int(o.guc) + 1, 95); o["gelisim"] = int(o.get("gelisim", 0)) + 1
		notlar.append("%s %s kiralıktan döndü%s." % [o.ad, o.soyad, " (güç +1)" if gelisti else ""])
		k[yer] = o
	a.profil["kiralikta"] = []
	for i in k.size(): if k[i].get("gecici", false): k[i].erase("gecici")
	# sözleşmesi biten ayrılır (yeni sezon sayacı artmış: soz < sezon)
	for i in k.size():
		if int(k[i].get("soz", yeni_sezon)) < yeni_sezon and k[i].get("kiralik", "") == "":
			notlar.append("%s %s sözleşmesi bittiği için ayrıldı." % [k[i].ad, k[i].soyad])
			var kpt: bool = k[i].get("kaptan", false)
			k[i] = _genc(int(k[i].no), str(k[i].mevki), _adlar(k)); k[i].kaptan = kpt
			notlar.append("Altyapıdan %s %s A takıma yükseldi." % [k[i].ad, k[i].soyad])
	a.profil.kadro = k; a.kaydet()
	return notlar
