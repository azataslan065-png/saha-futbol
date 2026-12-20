# Kulüp finansı (2026-12-20).
#  · Defter: her gelir ve gider kalem kalem yazılır (bilet, mağaza, sponsor, maç ödülü, maaşlar, transfer, satış, kiralık,
#    tesis, kamp, kredi taksiti, imza parası).
#  · Bütçe: sezon başında ve ara dönemde yönetim kurulu toplantısı transfer bütçesini ve maaş tavanını belirler.
#    Transfer bütçesi aşılamaz; yeni oyuncunun maaşı tavanı aşıyorsa transfer yapılamaz.
#  · Kredi: bankadan bir kredi (faizli), her resmî maç sonrası taksitle ödenir; erken kapatılabilir.
# Kayıt: Ayar.profil.finans
class_name Finans
extends RefCounted

const KREDILER := [[5000, 0.12, 10], [15000, 0.18, 15], [40000, 0.25, 20]]      # tutar, faiz, taksit (maç)

static func _ayar(): return Engine.get_main_loop().root.get_node("Ayar")

static func veri() -> Dictionary:
	var a = _ayar()
	var f = a.profil.get("finans")
	if not (f is Dictionary):
		f = {"defter": [], "butce_sezon": 0, "transfer_butce": 0, "harcanan": 0, "maas_tavan": 0, "kredi": {}, "toplanti": {}, "bekleyen_toplanti": true}
		a.profil["finans"] = f
	if int(f.get("butce_sezon", 0)) != Lig.sezon() and not bool(f.get("bekleyen_toplanti", false)):
		f["bekleyen_toplanti"] = true                 # yeni sezon: yönetim kurulu toplanır
	if int(f.get("maas_tavan", 0)) <= 0: _varsayilan_butce(f)
	return f

static func _varsayilan_butce(f: Dictionary):
	f["transfer_butce"] = onerilen_butce(); f["maas_tavan"] = onerilen_tavan(); f["harcanan"] = 0; f["butce_sezon"] = Lig.sezon()

static func onerilen_butce() -> int:
	var sv := Tesis.seviye()
	var taban := 30000 if Lig.kademe() == "super" else 15000
	return int((taban + sv * 6000) * lerpf(0.7, 1.3, Kariyer.guven() / 100.0) / 1000.0) * 1000
static func onerilen_tavan() -> int:
	# mevcut maaşların biraz üstü: güven yüksekse kurul daha cömert
	return int(Sozlesme.toplam_maas() * lerpf(1.05, 1.3, Kariyer.guven() / 100.0)) + Tesis.seviye() * 2 + (6 if Lig.kademe() == "super" else 2)

static func yaz(kalem: String, tutar: int, kaydet := false):
	if tutar == 0: return
	var f := veri()
	var d: Array = f.defter
	d.push_front({"t": int(Time.get_unix_time_from_system()), "kalem": kalem, "tutar": tutar, "sezon": Lig.sezon()})
	f["defter"] = d.slice(0, 120)
	if kaydet: _ayar().kaydet()

static func sezon_ozet() -> Dictionary:
	var g := 0; var c := 0; var kalemler := {}
	for x in veri().defter:
		if int(x.sezon) != Lig.sezon(): continue
		if int(x.tutar) > 0: g += int(x.tutar)
		else: c += int(x.tutar)
		kalemler[x.kalem] = int(kalemler.get(x.kalem, 0)) + int(x.tutar)
	return {"gelir": g, "gider": c, "kalemler": kalemler}

static func kalan_butce() -> int:
	var f := veri(); return maxi(0, int(f.transfer_butce) - int(f.harcanan))
static func maas_kullanim() -> int: return Sozlesme.toplam_maas()
static func tavan() -> int: return int(veri().maas_tavan)

# transfer kontrolü: "" uygun; değilse sebep
static func transfer_uygun(bedel: int, yeni_maas: int, giden_maas: int) -> String:
	if bedel > kalan_butce(): return "Yönetim kurulunun verdiği transfer bütçesi yetmiyor (kalan %d SL, gereken %d SL)." % [kalan_butce(), bedel]
	if maas_kullanim() - giden_maas + yeni_maas > tavan(): return "Maaş tavanı aşılıyor (tavan %d SL/maç, transferden sonra %d SL/maç)." % [tavan(), maas_kullanim() - giden_maas + yeni_maas]
	return ""
static func harca(bedel: int, kalem: String):
	var f := veri(); f["harcanan"] = int(f.harcanan) + bedel; yaz(kalem, -bedel)

# ── kredi ──
static func kredi() -> Dictionary: return veri().get("kredi", {})
static func kredi_al(i: int) -> String:
	var f := veri()
	if not kredi().is_empty(): return "Önce mevcut krediyi kapatmalısın."
	var k: Array = KREDILER[i]
	var toplam := int(k[0] * (1.0 + k[1]))
	f["kredi"] = {"ana": k[0], "toplam": toplam, "kalan": toplam, "taksit": int(ceil(float(toplam) / k[2])), "faiz": k[1]}
	_ayar().profil.sl = int(_ayar().profil.sl) + int(k[0])
	yaz("Kredi", int(k[0])); _ayar().kaydet()
	return ""
static func kredi_kapat() -> String:
	var k := kredi()
	if k.is_empty(): return ""
	var odenecek := int(k.kalan)
	if int(_ayar().profil.sl) < odenecek: return "Krediyi kapatmak için %d SL gerekiyor." % odenecek
	_ayar().profil.sl = int(_ayar().profil.sl) - odenecek
	yaz("Kredi kapatma", -odenecek); veri()["kredi"] = {}; _ayar().kaydet()
	return ""
# her resmî maçtan sonra taksit; SL'den düşülecek tutar döner
static func taksit() -> int:
	var k := kredi()
	if k.is_empty(): return 0
	var t := mini(int(k.taksit), int(k.kalan))
	k["kalan"] = int(k.kalan) - t
	if int(k.kalan) <= 0: veri()["kredi"] = {}
	yaz("Kredi taksiti", -t)
	return t

# ── yönetim kurulu ──
static func toplanti_bekliyor() -> bool: return bool(veri().get("bekleyen_toplanti", false))
# Ara dönem toplantısı (lig 17. haftası) Kulup tarafından açılır
static func ara_toplanti(): var f := veri(); if int(f.get("ara_sezon", 0)) != Lig.sezon(): f["ara_sezon"] = Lig.sezon(); f["bekleyen_toplanti"] = true

# Kurulun ruh hali: güven, kasa, borç, taraftar
static func kurul_havasi() -> float:
	var h := Kariyer.guven() * 0.5 + Memnuniyet.deger() * 0.3
	h += clampf(int(_ayar().profil.sl) / 2000.0, -10.0, 15.0)
	if not kredi().is_empty(): h -= 10.0
	return clampf(h, 0.0, 100.0)

# talep: "butce" | "tavan" | "stadyum" | "yok"; [başarılı mı, kurulun cevabı]
static func toplanti_yap(talep: String) -> Array:
	var f := veri()
	var hava := kurul_havasi()
	var butce := onerilen_butce(); var tvn := onerilen_tavan()
	var ilk := int(f.get("butce_sezon", 0)) != Lig.sezon()
	var olasilik := clampf((hava - 30.0) / 50.0, 0.1, 0.9)
	var olumlu := randf() < olasilik
	var cevap := ""
	match talep:
		"butce":
			if olumlu: butce = int(butce * 1.3 / 1000.0) * 1000; cevap = "Kurul transfer bütçesini yüzde 30 artırdı."
			else: butce = int(butce * 0.9 / 1000.0) * 1000; cevap = "Kurul talebini geri çevirdi, bütçe biraz kısıldı."
		"tavan":
			if olumlu: tvn += 30; cevap = "Kurul maaş tavanını 30 SL yükseltti."
			else: cevap = "Kurul maaş tavanını yükseltmedi."
		"stadyum":
			if olumlu: f["stadyum_destek"] = Lig.sezon(); cevap = "Kurul bir sonraki stadyum büyütmesinin yüzde 30'unu karşılayacak."
			else: cevap = "Kurul stadyum yatırımına şimdilik sıcak bakmıyor."
		_: cevap = "Kurul önerilen bütçeyi onayladı."; olumlu = true
	var talepler := []
	if not kredi().is_empty(): talepler.append("Kredi borcunu azalt")
	if Memnuniyet.deger() < 40.0: talepler.append("Taraftarı yeniden kazan")
	if Kariyer.guven() < 45: talepler.append("Sonuçları düzelt")
	if talepler.is_empty(): talepler.append("Sezon hedefini tuttur: " + Kariyer.hedef_adi())
	if ilk or talep != "yok": f["transfer_butce"] = butce
	if ilk: f["harcanan"] = 0
	f["maas_tavan"] = maxi(tvn, Sozlesme.toplam_maas())       # mevcut maaşlar zaten tavanın altında sayılır
	f["butce_sezon"] = Lig.sezon(); f["bekleyen_toplanti"] = false
	f["toplanti"] = {"sezon": Lig.sezon(), "t": int(Time.get_unix_time_from_system()), "talep": talep, "cevap": cevap, "olumlu": olumlu,
		"butce": int(f.transfer_butce), "tavan": int(f.maas_tavan), "talepler": talepler, "hava": roundi(hava)}
	_ayar().kaydet()
	Haberler.kulup("%s yönetim kurulu toplandı" % str(_ayar().profil.get("takim", "")), "%s Transfer bütçesi %d SL, maaş tavanı maç başına %d SL." % [cevap, int(f.transfer_butce), int(f.maas_tavan)])
	return [olumlu, cevap]

static func stadyum_destegi(fiyat: int) -> int:
	return int(fiyat * 0.3) if int(veri().get("stadyum_destek", 0)) == Lig.sezon() else 0
