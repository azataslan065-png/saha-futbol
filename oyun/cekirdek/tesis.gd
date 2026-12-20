# Stadyum ve tesisler (Z11): kullanıcı küçük, eski bir sahayla başlar; bütçesiyle (SL) stadyumu ve tesisleri yükseltir.
# Her stadyum seviyesinin mimarisi farklıdır (tribün sayısı ve yüksekliği, çatı, malzeme, aydınlatma, reklam panoları);
# 4. seviyeden sonra canlı TV ekranı gelir (yalnız skor, dakika, takım adları ve armaları).
# Tesisler: antrenman merkezi (oyuncu gelişimi), sağlık merkezi (sakatlık süresi), taraftar mağazası (iç saha geliri).
# Hazır takımların stadyumları güçlerine göre 3–5. seviyededir; nötr maçlar 4. seviyede oynanır.
class_name Tesis

const STADYUM := [
	{},
	{"ad": "Mahalle Sahası", "fiyat": 0, "ana": 5, "karsi": 0, "kale": 0, "cati": [false, false, false], "led": false, "tv": 0, "isik": "direk",
		"anlat": "Tek tarafta ahşap tribün, çatı yok; sahanın çevresi tel örgü, boyalı reklam panoları, alçak ışık direkleri."},
	{"ad": "İlçe Stadı", "fiyat": 4000, "ana": 9, "karsi": 6, "kale": 0, "cati": [true, false, false], "led": false, "tv": 0, "isik": "direk",
		"anlat": "Beton ana tribün ve sac çatı (direkli), karşıda açık tribün; boyalı panolar."},
	{"ad": "Şehir Stadı", "fiyat": 10000, "ana": 14, "karsi": 12, "kale": 8, "cati": [true, true, false], "led": true, "tv": 0, "isik": "kule",
		"anlat": "Dört tribün köşelerde birleşik, iki yan tribün çatılı, kale arkaları açık; LED panolar ve ışık kuleleri."},
	{"ad": "Modern Arena", "fiyat": 20000, "ana": 18, "karsi": 18, "kale": 14, "cati": [true, true, true], "led": true, "tv": 4, "isik": "kule",
		"anlat": "Dört tribün tamamen çatılı ve köşeleri kapalı, koltuklu; dört tarafta canlı yayın ekranı (maç 0,3 sn geriden, skor, dakika)."},
	{"ad": "Süper Arena", "fiyat": 35000, "ana": 22, "karsi": 22, "kale": 22, "cati": [true, true, true], "led": true, "tv": 4, "isik": "kule",
		"anlat": "En büyük kapasite, köşeleri kapalı tam kase, beyaz membran çatı, renkli cephe, dört tarafta canlı yayın ekranı."},
]
const EN_YUKSEK := 5

# Tribün koreografisi (2026-12-19): derbi (rakip ligde ilk 4'te), final ve Avrupa eleme iç saha maçlarında, maç
# öncesinde ve ilk dakikalarda ev sahibi taraftarı yapar. Kullanıcı seçer; bazıları stadyum seviyesi ister, katılım
# stadyum seviyesiyle artar.
const KOREO := {
	"pankart": {"ad": "Dev pankart", "sv": 1, "tur": 4, "anlat": "Kale arkasında kulüp adıyla dev pankart, taraftar ayakta alkışlar"},
	"dalga": {"ad": "Bayrak dalgası", "sv": 2, "tur": 2, "anlat": "Tribünlerde dolaşan dalga, kollar havada"},
	"mesale": {"ad": "Meşale şov", "sv": 3, "tur": 3, "anlat": "Taraftarın elinde yanan meşaleler"},
	"kart": {"ad": "Kart gösterisi", "sv": 4, "tur": 1, "anlat": "Kulüp renklerinde dev mozaik"},
}
static func koreo_secimi() -> String:
	var a = Engine.get_main_loop().root.get_node("Ayar")
	var k := str(a.profil.get("koreografi", "otomatik"))
	if k == "kapali": return ""
	var sv := seviye()
	if KOREO.has(k) and int(KOREO[k].sv) <= sv: return k
	var en := ""
	for x in KOREO: if int(KOREO[x].sv) <= sv: en = x       # otomatik: seviyenin izin verdiği en gösterişlisi
	return en
static func koreo_payi(sv: int) -> float: return 0.35 + 0.13 * sv

const TESISLER := {
	"antrenman": {"ad": "Antrenman merkezi", "simge": "koni", "fiyat": [0, 2500, 6000, 12000],
		"etki": ["Etki yok", "İyi maçtan sonra gelişme şansı +8%", "Gelişme şansı +16%", "Gelişme şansı +24%, düşüş şansı yarıya iner"]},
	"saglik": {"ad": "Sağlık merkezi", "simge": "onay", "fiyat": [0, 2500, 6000, 12000],
		"etki": ["Sakatlık 1–3 maç", "Sakatlık 1–2 maç", "Sakatlık en çok 1 maç", "Sakatlık en çok 1 maç; %40 ihtimalle hiç kaçırmaz"]},
	"magaza": {"ad": "Taraftar mağazası", "simge": "forma", "fiyat": [0, 2000, 5000, 10000],
		"etki": ["Stadyum tezgâhı: atkı ve bayrak, satış yarım", "Mağaza: + şapka, tam satış", "Büyük mağaza: + forma, satış 1,6 kat", "Mega mağaza: tüm ürünler, satış 2,4 kat"]},
}
const MAGAZA_GELIR := [0, 60, 130, 220]

static func _ayar(): return Engine.get_main_loop().root.get_node("Ayar")

static func seviye() -> int: return clampi(int(_ayar().profil.get("stadyum", 1)), 1, EN_YUKSEK)
static func tesis(ad: String) -> int: return clampi(int(_ayar().profil.get("tesis", {}).get(ad, 0)), 0, 3)

static func kapasite(s: int) -> int:
	# stadyum.gd ile aynı hesap: her sıradaki koltuk, köşelerde komşu tribüne doğru uzayan sıralar dahil
	var d: Dictionary = STADYUM[s]
	var tr := [[int(d.karsi), true, int(d.kale), int(d.kale)], [int(d.ana), true, int(d.kale), int(d.kale)],
		[int(d.kale), false, int(d.ana), int(d.karsi)], [int(d.kale), false, int(d.karsi), int(d.ana)]]
	var n := 0
	for t in tr:
		var L := (2.0 * 52.5 + 14.0) if t[1] else (2.0 * 34.0 + 8.0)
		var h0 := (52.5 + 6.0) if t[1] else (34.0 + 7.5)
		for r in int(t[0]):
			var uz := 0.0
			for i in 2:
				var nb: int = t[2 + i]
				if nb == 0: uz += L * 0.5 - 3.0
				else: uz += h0 + (r * 0.85 if r * 0.85 <= nb * 0.85 else nb * 0.85 + 1.5) - 0.5
			n += int(uz / 0.55)
	return n

# Maçın oynandığı stadyum seviyesi: kullanıcının iç saha maçı → kendi seviyesi; hazır takım → güce göre 3–5; nötr → 4
static func mac_seviyesi(ev_sahibi: String) -> int:
	var a = _ayar()
	if ev_sahibi == "" : return 4
	if ev_sahibi == str(a.profil.get("takim", "")): return seviye()
	var h := absi(hash(ev_sahibi)) % 3
	return 3 + h

static func yukselt_stadyum() -> bool:
	var a = _ayar(); var s := seviye()
	if s >= EN_YUKSEK: return false
	var f: int = STADYUM[s + 1].fiyat
	f -= Finans.stadyum_destegi(f)                     # yönetim kurulu desteği (varsa)
	if int(a.profil.sl) < f: return false
	a.profil.sl = int(a.profil.sl) - f; a.profil["stadyum"] = s + 1; Finans.yaz("Stadyum", -f); a.kaydet()
	Memnuniyet.degistir(6.0, "stadyum büyütüldü", false)
	Haberler.kulup("%s stadyumunu büyüttü" % str(a.profil.get("takim", "")), "Yeni stadyum: %s, %d kişilik. Taraftarlar heyecanlı." % [STADYUM[s + 1].ad, kapasite(s + 1)])
	return true

static func yukselt_tesis(ad: String) -> bool:
	var a = _ayar(); var s := tesis(ad)
	if s >= 3: return false
	var f: int = TESISLER[ad].fiyat[s + 1]
	if int(a.profil.sl) < f: return false
	var t: Dictionary = a.profil.get("tesis", {}).duplicate()
	t[ad] = s + 1
	a.profil.sl = int(a.profil.sl) - f; a.profil["tesis"] = t; Finans.yaz("Tesis: " + str(TESISLER[ad].ad), -f); a.kaydet()
	return true

# ───── Fiyatlar (2026-12-19): bilet ve mağaza ürünlerinin fiyatını kullanıcı belirler ─────
# Bilet: pahalılaştıkça doluluk düşer (tribünde görünür şekilde daha az taraftar), büyük maçta talep artar.
# Gelir (SL) = seyirci × fiyat ÷ 15000 (varsayılan 150 ₺ eski gelirle aynı). Mağaza: her ürünün seyirci başına satış
# oranı fiyatla değişir (ucuzda çok satar ama az kazandırır, pahalıda az satar); mağaza seviyesi çeşit ve satışı artırır.
const BILET_VARSAYILAN := 150
const BILET_ARALIK := [50, 600]
const URUNLER := {
	"atki": {"ad": "Atkı", "fiyat": 150, "oran": 0.08, "sv": 0},
	"bayrak": {"ad": "Bayrak", "fiyat": 100, "oran": 0.05, "sv": 0},
	"sapka": {"ad": "Şapka", "fiyat": 120, "oran": 0.05, "sv": 1},
	"forma": {"ad": "Forma", "fiyat": 600, "oran": 0.04, "sv": 2},
}
const MAGAZA_CARPAN := [0.5, 1.0, 1.6, 2.4]
const SL_KUR := 15000.0
const MAGAZA_KUR := 6000.0          # mağaza kâr payı biletten yüksek
static func fiyat(ad: String) -> int:
	var f: Dictionary = _ayar().profil.get("fiyatlar", {})
	if ad == "bilet": return clampi(int(f.get("bilet", BILET_VARSAYILAN)), BILET_ARALIK[0], BILET_ARALIK[1])
	var v: int = URUNLER[ad].fiyat
	return clampi(int(f.get(ad, v)), ceili(v * 0.3 / 10.0) * 10, v * 3)
static func fiyat_yaz(ad: String, deger: int):
	var f: Dictionary = _ayar().profil.get("fiyatlar", {})
	f[ad] = deger; _ayar().profil["fiyatlar"] = f; _ayar().kaydet()
static func doluluk(buyuk := false, bilet := -1) -> float:
	var b := fiyat("bilet") if bilet < 0 else bilet
	return clampf((1.05 - 0.0016 * (b - 100) + (0.12 if buyuk else 0.0)) * Memnuniyet.doluluk_carpani(), 0.05, 1.0)
static func seyirci(buyuk := false, bilet := -1) -> int:
	return int(kapasite(seviye()) * doluluk(buyuk, bilet))
static func urun_talebi(ad: String, f := -1) -> float:
	var x := float(fiyat(ad) if f < 0 else f) / float(URUNLER[ad].fiyat)
	return clampf(1.6 - 0.6 * x, 0.05, 1.6)
# [SL, notlar, {ürün: adet}]
static func magaza_satisi(sey: int) -> Array:
	var sv := tesis("magaza"); var c: float = MAGAZA_CARPAN[sv] * Memnuniyet.magaza_carpani()
	var tl := 0.0; var adet := {}; var notlar := []
	for ad in URUNLER:
		if int(URUNLER[ad].sv) > sv: continue
		var n := int(sey * float(URUNLER[ad].oran) * urun_talebi(ad) * c)
		adet[ad] = n; tl += n * fiyat(ad)
		if n > 0: notlar.append("%s %d adet" % [URUNLER[ad].ad, n])
	return [int(tl / MAGAZA_KUR), notlar, adet]
# Büyük maç: final, Avrupa eleme ya da ligde ilk 4'teki rakip (koreografi ve bilet talebi)
static func buyuk_mac(rakip: String) -> bool:
	var m: Dictionary = _ayar().mac
	var tur := str(m.get("tur", ""))
	if bool(m.get("final", false)) or (tur == "avrupa" and bool(m.get("eleme", false))): return true
	if tur in ["lig", "kupa", "avrupa"] and Rakiplik.derbi_mi(rakip): return true          # ezeli rakip
	if tur == "lig":
		var tb := Lig.tablo()
		for i in mini(4, tb.size()): if str(tb[i][0]) == rakip: return true
	return false

# İç saha geliri: bilet (seyirci × fiyat) + mağaza satışları
static func ic_saha_geliri() -> Array:
	var m: Dictionary = _ayar().mac
	var sey := int(m.get("seyirci", seyirci(false)))
	var bilet := int(sey * fiyat("bilet") / SL_KUR)
	var mg := magaza_satisi(sey)
	var notlar := ["Bilet geliri (%d seyirci × %d ₺): +%d SL" % [sey, fiyat("bilet"), bilet]]
	if int(mg[0]) > 0: notlar.append("Mağaza (%s): +%d SL" % [", ".join(mg[1]), int(mg[0])])
	return [bilet + int(mg[0]), notlar, bilet, int(mg[0])]
