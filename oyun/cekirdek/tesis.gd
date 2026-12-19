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

const TESISLER := {
	"antrenman": {"ad": "Antrenman merkezi", "simge": "koni", "fiyat": [0, 2500, 6000, 12000],
		"etki": ["Etki yok", "İyi maçtan sonra gelişme şansı +8%", "Gelişme şansı +16%", "Gelişme şansı +24%, düşüş şansı yarıya iner"]},
	"saglik": {"ad": "Sağlık merkezi", "simge": "onay", "fiyat": [0, 2500, 6000, 12000],
		"etki": ["Sakatlık 1–3 maç", "Sakatlık 1–2 maç", "Sakatlık en çok 1 maç", "Sakatlık en çok 1 maç; %40 ihtimalle hiç kaçırmaz"]},
	"magaza": {"ad": "Taraftar mağazası", "simge": "forma", "fiyat": [0, 2000, 5000, 10000],
		"etki": ["Gelir yok", "İç saha maçı başına +60 SL", "İç saha maçı başına +130 SL", "İç saha maçı başına +220 SL"]},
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
	if int(a.profil.sl) < f: return false
	a.profil.sl = int(a.profil.sl) - f; a.profil["stadyum"] = s + 1; a.kaydet()
	return true

static func yukselt_tesis(ad: String) -> bool:
	var a = _ayar(); var s := tesis(ad)
	if s >= 3: return false
	var f: int = TESISLER[ad].fiyat[s + 1]
	if int(a.profil.sl) < f: return false
	var t: Dictionary = a.profil.get("tesis", {}).duplicate()
	t[ad] = s + 1
	a.profil.sl = int(a.profil.sl) - f; a.profil["tesis"] = t; a.kaydet()
	return true

# İç saha geliri: bilet (kapasiteyle) + mağaza
static func ic_saha_geliri() -> Array:
	var bilet := kapasite(seviye()) / 100
	var mg: int = MAGAZA_GELIR[tesis("magaza")]
	var notlar := ["Bilet geliri: +%d SL" % bilet]
	if mg > 0: notlar.append("Taraftar mağazası: +%d SL" % mg)
	return [bilet + mg, notlar]
