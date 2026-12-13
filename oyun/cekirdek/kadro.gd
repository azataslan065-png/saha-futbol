# Kadrolar (geçici, çevrimdışı): ileride Firebase'den (kullanıcının kendi kadrosu, transferler) gelir.
# Her takım 18 kişi: ilk 11 + 7 yedek. [numara, ad, soyad, mevki, güç(1-99), hız, şut, pas]
class_name Kadro
extends RefCounted

const ADLAR := ["Ahmet", "Mehmet", "Emre", "Burak", "Can", "Kerem", "Mert", "Oğuz", "Yusuf", "Arda", "Selim",
	"Barış", "Hakan", "Onur", "Ufuk", "Serkan", "Tolga", "Volkan", "Eren", "Kaan", "Furkan", "Doğan", "Cem", "Umut"]
const SOYADLAR := ["Yılmaz", "Kaya", "Demir", "Şahin", "Çelik", "Yıldız", "Aydın", "Öztürk", "Arslan", "Doğan",
	"Koç", "Kurt", "Özdemir", "Polat", "Aslan", "Erdem", "Kılıç", "Güneş", "Aksoy", "Tekin", "Bulut", "Keskin", "Ateş", "Uçar"]
const MEVKI := ["K", "SĞB", "STP", "STP", "SLB", "SĞK", "MO", "MO", "SLK", "SF", "SF", "K", "STP", "MO", "SĞK", "SF", "SLB", "MO"]
const NUMARA := [1, 2, 4, 5, 3, 7, 8, 6, 11, 9, 10, 12, 13, 14, 15, 16, 17, 18]

static func olustur(tohum: int, guc := 57) -> Array:
	var r := RandomNumberGenerator.new(); r.seed = tohum
	var k := []
	for i in 18:
		var g := clampi(r.randi_range(guc - 9, guc + 9), 35, 99)    # takımlar düşük güçlü kadrolarla başlar (istem §6.3)
		k.append({"no": NUMARA[i], "ad": ADLAR[r.randi() % ADLAR.size()], "soyad": SOYADLAR[r.randi() % SOYADLAR.size()],
			"mevki": MEVKI[i], "guc": g, "hiz": clampi(g + r.randi_range(-8, 8), 30, 99),
			"sut": clampi(g + r.randi_range(-8, 8), 30, 99), "pas": clampi(g + r.randi_range(-8, 8), 30, 99), "kaptan": i == 6})
	return k

# Kullanıcının kendi kadrosu (transferlerle değişir); cihazda Ayar.profil.kadro'da tutulur.
static func kullanici() -> Array:
	var ayar = Engine.get_main_loop().root.get_node("Ayar")
	var k = ayar.profil.get("kadro")
	if k is Array and k.size() >= 18: return k
	k = olustur(7); ayar.profil["kadro"] = k; ayar.kaydet()
	return k

# Transfer piyasası: güçlü oyuncular (gün değişince yenilenir). Fiyat = güç² × 4 SL.
static func piyasa() -> Array:
	var l := []
	# Admin Paneli → Transfer piyasası: eklenen oyuncular hep en başta
	var ek = Ortak.ayar("piyasa_oyunculari", null)
	if ek is Dictionary: ek = ek.values()
	if ek is Array:
		var r0 := RandomNumberGenerator.new()
		for x in ek:
			if not (x is Dictionary) or str(x.get("ad", "")) == "": continue
			var g := clampi(int(x.get("guc", 80)), 30, 99); r0.seed = hash(str(x.get("ad")) + str(x.get("soyad")))
			var o := {"no": 0, "ad": str(x.ad), "soyad": str(x.get("soyad", "")), "mevki": str(x.get("mevki", "SF")), "guc": g,
				"hiz": clampi(g + r0.randi_range(-6, 6), 30, 99), "sut": clampi(g + r0.randi_range(-6, 6), 30, 99),
				"pas": clampi(g + r0.randi_range(-6, 6), 30, 99), "kaptan": false, "ozel": true}
			if x.get("fiyat") != null and str(x.fiyat) != "": o["fiyat"] = int(x.fiyat)
			l.append(o)
	var r := RandomNumberGenerator.new(); r.seed = hash(Time.get_date_string_from_system())
	for i in 12:
		var g := r.randi_range(62, 88)
		l.append({"no": 0, "ad": ADLAR[r.randi() % ADLAR.size()], "soyad": SOYADLAR[r.randi() % SOYADLAR.size()],
			"mevki": ["K", "STP", "SĞB", "SLB", "MO", "SĞK", "SLK", "SF"][r.randi() % 8], "guc": g,
			"hiz": clampi(g + r.randi_range(-8, 8), 30, 99), "sut": clampi(g + r.randi_range(-8, 8), 30, 99),
			"pas": clampi(g + r.randi_range(-8, 8), 30, 99), "kaptan": false})
	return l

static func fiyat(o: Dictionary) -> int: return int(o.fiyat) if o.has("fiyat") else int(o.guc) * int(o.guc) * 4
