# Kupa müzesi ve kulüp tarihi (2026-12-20).
#  · Kupalar: lig şampiyonluğu (Süper Lig / 1. Lig), Saha Kupası, Saha Avrupa Kupası, hazırlık turnuvası — 3D vitrinde.
#  · Sezon arşivi: her sezonun ligi, sırası, puanı, G-B-M, atılan-yenilen, gol kralı, kupa ve Avrupa sonucu.
#  · Rekorlar: en farklı galibiyet, en ağır yenilgi, en gollü maç, en uzun yenilmezlik / galibiyet serisi, tek sezonda en
#    çok puan ve gol, tek maçta en çok gol atan oyuncu.
#  · Efsaneler: kulüp formasıyla tüm zamanların golcüleri, en çok maça çıkanlar, asist ve maçın adamı sayıları.
# Resmî maçlar (lig, kupa, Avrupa) sayılır. Kayıt: Ayar.profil.muze
class_name Muze
extends RefCounted

const KUPA_TURLERI := {
	"lig": ["Saha Süper Lig şampiyonluğu", Color(1.0, 0.78, 0.25)],
	"bir_lig": ["Saha 1. Lig şampiyonluğu", Color(0.82, 0.84, 0.88)],
	"kupa": ["Saha Kupası", Color(0.95, 0.72, 0.3)],
	"avrupa": ["Saha Avrupa Kupası", Color(0.85, 0.88, 0.95)],
	"hazirlik": ["Hazırlık turnuvası", Color(0.8, 0.55, 0.3)]}

static func _ayar(): return Engine.get_main_loop().root.get_node("Ayar")

static func veri() -> Dictionary:
	var a = _ayar()
	var v = a.profil.get("muze")
	if not (v is Dictionary):
		v = {"kupalar": [], "arsiv": [], "rekor": {}, "oyuncular": {}, "toplam": {"mac": 0, "g": 0, "b": 0, "m": 0, "a": 0, "y": 0},
			"sezon": {"puan": 0, "gol": 0}, "seri": {"yenilmez": 0, "galibiyet": 0}, "kurulus": Lig.sezon()}
		a.profil["muze"] = v
	return v

static func kupalar() -> Array: return veri().kupalar
static func kupa_sayisi(tur: String) -> int: return (veri().kupalar as Array).filter(func(k): return str(k.tur) == tur).size()

static func kupa_ekle(tur: String, aciklama := ""):
	var v := veri()
	for k in v.kupalar: if str(k.tur) == tur and int(k.sezon) == Lig.sezon(): return          # aynı sezon iki kez yazılmaz
	(v.kupalar as Array).append({"tur": tur, "ad": KUPA_TURLERI[tur][0], "sezon": Lig.sezon(), "aciklama": aciklama,
		"kulup": str(_ayar().profil.get("takim", ""))})
	_ayar().kaydet()
	Haberler.kulup("%s müzesine yeni kupa: %s" % [str(_ayar().profil.get("takim", "")), KUPA_TURLERI[tur][0]], "Sezon %d. %s" % [Lig.sezon(), aciklama])

# Resmî maç sonucu: toplamlar, seriler, rekorlar ve oyuncu istatistikleri
static func mac_isle(m, a, tur: String, rakip: String, attik: int, yedik: int) -> Array:
	var v := veri(); var notlar := []
	var t: Dictionary = v.toplam
	var k := "g" if attik > yedik else ("b" if attik == yedik else "m")
	t.mac = int(t.mac) + 1; t[k] = int(t[k]) + 1; t.a = int(t.a) + attik; t.y = int(t.y) + yedik
	var sz: Dictionary = v.sezon
	if int(sz.get("no", 0)) != Lig.sezon(): sz.clear(); sz["no"] = Lig.sezon(); sz["puan"] = 0; sz["gol"] = 0
	if tur == "lig":
		sz.puan = int(sz.puan) + (3 if k == "g" else (1 if k == "b" else 0))
		var gbm: Dictionary = v.get("sezon_gbm", {})
		if int(gbm.get("no", 0)) != Lig.sezon(): gbm = {"no": Lig.sezon(), "g": 0, "b": 0, "m": 0}
		gbm[k] = int(gbm[k]) + 1; v["sezon_gbm"] = gbm
	sz.gol = int(sz.gol) + attik
	var mac := {"sezon": Lig.sezon(), "rakip": rakip, "attik": attik, "yedik": yedik, "tur": tur}
	var r: Dictionary = v.rekor
	var yeni_rekor := func(ad: String, deger: float, kayit: Dictionary, metin: String):
		var eski = r.get(ad)
		if eski == null or deger > float(eski.deger):
			var kk := kayit.duplicate(); kk["deger"] = deger; r[ad] = kk
			if eski != null: notlar.append("KULÜP REKORU: " + metin)
	if attik > yedik: yeni_rekor.call("farkli_g", attik - yedik, mac, "en farklı galibiyet (%d-%d %s)" % [attik, yedik, rakip])
	if yedik > attik: yeni_rekor.call("agir_m", yedik - attik, mac, "en ağır yenilgi (%d-%d %s)" % [attik, yedik, rakip])
	yeni_rekor.call("gollu", attik + yedik, mac, "en gollü maç (%d-%d)" % [attik, yedik])
	var s: Dictionary = v.seri
	s.yenilmez = (int(s.yenilmez) + 1) if k != "m" else 0
	s.galibiyet = (int(s.galibiyet) + 1) if k == "g" else 0
	yeni_rekor.call("yenilmezlik", s.yenilmez, {"sezon": Lig.sezon()}, "%d maçlık yenilmezlik serisi" % int(s.yenilmez))
	yeni_rekor.call("galibiyet_seri", s.galibiyet, {"sezon": Lig.sezon()}, "%d maçlık galibiyet serisi" % int(s.galibiyet))
	yeni_rekor.call("sezon_puan", sz.puan, {"sezon": Lig.sezon()}, "bir sezonda en çok puan (%d)" % int(sz.puan))
	yeni_rekor.call("sezon_gol", sz.gol, {"sezon": Lig.sezon()}, "bir sezonda en çok gol (%d)" % int(sz.gol))
	# oyuncular: maça çıkanlar, goller, asistler, maçın adamı
	var b: int = a.biz()
	var kimlik := {}
	var en_p := -1.0; var en_k := ""
	for o in m.takim[b]:
		if not o.bilgi: continue
		var ad := "%s %s" % [o.bilgi.get("ad", ""), o.bilgi.get("soyad", "")]
		kimlik[str(o.bilgi.get("soyad", ""))] = ad
		var oy: Dictionary = v.oyuncular.get(ad, {"mac": 0, "gol": 0, "asist": 0, "adam": 0, "ilk": Lig.sezon(), "mevki": o.bilgi.get("mevki", "")})
		oy.mac = int(oy.mac) + 1; oy["son"] = Lig.sezon(); v.oyuncular[ad] = oy
		var p: float = m.oyuncu_puani(o)
		if p > en_p: en_p = p; en_k = ad
	var mac_gol := {}
	for e in m.olaylar:
		if e[2] != b or not kimlik.has(str(e[3])): continue
		var ad2: String = kimlik[str(e[3])]
		if e[1] == "gol":
			v.oyuncular[ad2].gol = int(v.oyuncular[ad2].gol) + 1; mac_gol[ad2] = int(mac_gol.get(ad2, 0)) + 1
			var sg: Dictionary = v.oyuncular[ad2].get("sezon_gol", {}); sg[str(Lig.sezon())] = int(sg.get(str(Lig.sezon()), 0)) + 1; v.oyuncular[ad2]["sezon_gol"] = sg
		if e[1] == "asist": v.oyuncular[ad2].asist = int(v.oyuncular[ad2].asist) + 1
	if en_k != "": v.oyuncular[en_k].adam = int(v.oyuncular[en_k].adam) + 1
	for ad3 in mac_gol: yeni_rekor.call("tek_mac_gol", mac_gol[ad3], {"oyuncu": ad3, "rakip": rakip, "sezon": Lig.sezon()}, "%s tek maçta %d gol" % [ad3, mac_gol[ad3]])
	# kupa
	var kazandi: bool = attik > yedik or (attik == yedik and m.penalti.size() == 2 and ((m.penalti[0] > m.penalti[1]) == (b == 1)))
	if bool(_ayar().mac.get("final", false)) and kazandi:
		if tur == "kupa": kupa_ekle("kupa", "Finalde %s %d-%d" % [rakip, attik, yedik])
		elif tur == "avrupa": kupa_ekle("avrupa", "Finalde %s %d-%d" % [rakip, attik, yedik])
	if tur == "hazirlik" and bool(_ayar().mac.get("final", false)) and kazandi: kupa_ekle("hazirlik", str(_ayar().mac.get("turnuva_adi", "Hazırlık turnuvası")))
	_ayar().kaydet()
	return notlar

# Sezon sonu (yeni sezon başlamadan, biten sezonun tablosuyla): arşiv satırı, lig şampiyonluğu
static func sezon_arsivle(sira: int, kademe: String, tablo: Array, kupa_sonuc: String, avrupa_sonuc: String):
	var v := veri()
	var ben := str(_ayar().profil.get("takim", ""))
	var satir := {"sezon": Lig.sezon(), "lig": Lig.lig_adi(kademe), "sira": sira, "kulup": ben, "kupa": kupa_sonuc, "avrupa": avrupa_sonuc}
	for r in tablo:
		if str(r[0]) == ben:
			satir.merge({"o": int(r[1]), "atilan": int(r[2]), "averaj": int(r[3]), "puan": int(r[4])}, true)
	var sz: Dictionary = v.get("sezon_gbm", {})
	if int(sz.get("no", 0)) == Lig.sezon(): satir.merge({"g": int(sz.g), "b": int(sz.b), "m": int(sz.m)}, true)
	# sezonun en golcüsü (kulüpte)
	var en := ""; var eg := 0
	for ad in v.oyuncular:
		var o: Dictionary = v.oyuncular[ad]
		var g := int(o.get("sezon_gol", {}).get(str(Lig.sezon()), 0)) if o.get("sezon_gol") is Dictionary else 0
		if g > eg: eg = g; en = ad
	if en != "": satir["golcu"] = "%s (%d)" % [en, eg]
	(v.arsiv as Array).append(satir)
	if sira == 1: kupa_ekle("lig" if kademe == "super" else "bir_lig", "%d puan" % int(satir.get("puan", 0)))
	_ayar().kaydet()

static func efsaneler(alan: String, n := 10) -> Array:
	var v := veri(); var l := []
	for ad in v.oyuncular: l.append([ad, v.oyuncular[ad]])
	l = l.filter(func(x): return int(x[1].get(alan, 0)) > 0)
	l.sort_custom(func(x, y): return int(x[1].get(alan, 0)) > int(y[1].get(alan, 0)))
	return l.slice(0, n)
