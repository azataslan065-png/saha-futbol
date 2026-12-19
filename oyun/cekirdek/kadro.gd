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
		var kayitli: Array = LigVerisi.adlar()             # adlar oyuna kayıtlı listeden (spiker kaydı olsun)
		var tam: String = kayitli[r.randi() % kayitli.size()] if not kayitli.is_empty() else "%s %s" % [ADLAR[r.randi() % ADLAR.size()], SOYADLAR[r.randi() % SOYADLAR.size()]]
		k.append({"no": NUMARA[i], "ad": tam.get_slice(" ", 0), "soyad": tam.substr(tam.find(" ") + 1),
			"mevki": MEVKI[i], "guc": g, "hiz": clampi(g + r.randi_range(-8, 8), 30, 99),
			"sut": clampi(g + r.randi_range(-8, 8), 30, 99), "pas": clampi(g + r.randi_range(-8, 8), 30, 99), "kaptan": i == 6})
	return k

# Takımın kadrosu (Y8): hazır takımlar oyuna kayıtlı kadrolarıyla (LigVerisi); bilinmeyen takım (arkadaş maçı vb.)
# adından türeyen kalıcı kadroyla. Bütün adlar kayıtlı havuzdan gelir.
static func takim_kadrosu(ad: String, guc := 57) -> Array:
	var es = Engine.get_main_loop().root.get_node("Ayar").profil.get("eski_takimlar", {})
	if es is Dictionary and es.has(ad): return (es[ad].get("kadro", []) as Array).duplicate(true)    # kariyer: eski kulüp
	var k := LigVerisi.kadro(ad)
	return k if k.size() >= 18 else olustur(19 + absi(ad.hash()) % 100000, guc)

# Kayıtlı havuzdan ad (altyapıdan gelen oyuncu vb.): kadroda olmayan bir serbest oyuncunun adı
static func kayitli_ad(haric: Array = []) -> Dictionary:
	var l: Array = LigVerisi.serbest().filter(func(o): return not haric.has("%s %s" % [o.ad, o.soyad]))
	if l.is_empty(): l = LigVerisi.serbest()
	var o: Dictionary = l[randi() % l.size()]
	return {"ad": o.ad, "soyad": o.soyad}

# Kullanıcının kendi kadrosu (transferlerle değişir); cihazda Ayar.profil.kadro'da tutulur.
static func kullanici() -> Array:
	var ayar = Engine.get_main_loop().root.get_node("Ayar")
	var k = ayar.profil.get("kadro")
	if k is Array and k.size() >= 18:
		if Sozlesme.hazirla(k): ayar.profil["kadro"] = k; ayar.kaydet()      # Z14: eski kayıtlara sözleşme
		return k
	k = LigVerisi.kullanici_kadro()                       # başlangıç kadrosu: oyuna kayıtlı adlar
	if k.size() < 18: k = olustur(7)
	Sozlesme.hazirla(k)
	ayar.profil["kadro"] = k; ayar.kaydet()
	return k

# ── Ceza ve sakatlık (istem §6.3, §7.5): sonraki maçlara taşınır ──
# Oyuncu kaydında: "ceza" (kalan cezalı maç), "sakat" (kalan sakat maç), "sari_birikim" (3 sarı = 1 maç ceza).
static func musait(o: Dictionary) -> bool: return int(o.get("ceza", 0)) <= 0 and int(o.get("sakat", 0)) <= 0

static func durum_yazisi(o: Dictionary) -> String:
	if int(o.get("sakat", 0)) > 0: return "SAKAT %d" % int(o.sakat)
	if int(o.get("ceza", 0)) > 0: return "CEZALI %d" % int(o.ceza)
	return ""

# kadro tablosu rozeti (Z14): kiralık / geçici / sözleşmesi bu sezon biten
static func sozlesme_rozeti(o: Dictionary) -> String:
	if o.get("kiralik", "") == "gelen": return "KİRALIK"
	if o.get("gecici", false): return "GEÇİCİ"
	if o.has("soz") and int(o.soz) <= Lig.sezon(): return "SON SEZON"
	return ""

static func _grup(m: String) -> String:
	if m == "K": return "K"
	if m in ["STP", "SĞB", "SLB"]: return "D"
	if m == "MO": return "O"
	return "F"

# Maçta oynayacak sıra: ilk 11'deki müsait olmayan oyuncunun yerine aynı mevki grubundan (yoksa herhangi) müsait yedek
# geçer; müsait olmayanlar listenin sonuna (yedeklerin de dışına) itilir. Kayıtların kendisi değişmez.
static func mac_sirasi(kadro: Array) -> Array:
	var ilk := kadro.slice(0, 11); var yedek := kadro.slice(11)
	var dis := []
	for i in ilk.size():
		if musait(ilk[i]): continue
		var g := _grup(str(ilk[i].get("mevki", "")))
		var aday := -1
		for j in yedek.size():
			if musait(yedek[j]) and _grup(str(yedek[j].get("mevki", ""))) == g: aday = j; break
		if aday < 0:
			for j in yedek.size():
				if musait(yedek[j]) and (g != "K") == (_grup(str(yedek[j].get("mevki", ""))) != "K"): aday = j; break
		if aday < 0: continue                      # yedek kalmadı: cezalı/sakat oyuncu mecburen oynar
		dis.append(ilk[i]); ilk[i] = yedek[aday]; yedek.remove_at(aday)
	var kalan := yedek.filter(func(o): return musait(o))
	return ilk + kalan + dis + yedek.filter(func(o): return not musait(o))

# Maç sonu: bu maçta cezası/sakatlığı süren oyuncuların sayacı düşer, yeni kart ve sakatlıklar yazılır.
# olaylar: [{no, sari: int, kirmizi: bool, sakat: bool}]
static func mac_sonu_isle(olaylar: Array) -> Array:
	var ayar = Engine.get_main_loop().root.get_node("Ayar")
	var k: Array = kullanici()
	var notlar := []
	for o in k:
		if int(o.get("ceza", 0)) > 0: o["ceza"] = int(o.ceza) - 1
		if int(o.get("sakat", 0)) > 0: o["sakat"] = int(o.sakat) - 1
	for e in olaylar:
		for o in k:
			if int(o.get("no", -1)) != int(e.no): continue
			var ad := "%s %s" % [o.get("ad", ""), o.get("soyad", "")]
			if e.get("kirmizi", false):
				o["ceza"] = 1; o["sari_birikim"] = 0; notlar.append("%s kırmızı kart: 1 maç cezalı" % ad)
			elif int(e.get("sari", 0)) > 0:
				o["sari_birikim"] = int(o.get("sari_birikim", 0)) + 1
				if int(o.sari_birikim) >= 3: o["ceza"] = 1; o["sari_birikim"] = 0; notlar.append("%s 3. sarı kart: 1 maç cezalı" % ad)
			if e.get("sakat", false):
				var sg := Tesis.tesis("saglik")        # Z11 sağlık merkezi: sakatlık süresi kısalır
				o["sakat"] = randi_range(1, maxi(1, 3 - sg))
				if sg >= 3 and randf() < 0.4: o["sakat"] = 0; notlar.append("%s hafif sakatlandı, sağlık merkezinde iyileşti" % ad)
				else: notlar.append("%s sakatlandı: %d maç yok" % [ad, int(o.sakat)])
			# oyuncu kartı istatistikleri ve gelişim: iyi maç (7,5+) güç/özellik artırabilir, çok kötü maç düşürebilir
			if e.has("puan"):
				var p := float(e.puan)
				o["mac"] = int(o.get("mac", 0)) + 1; o["puan_top"] = float(o.get("puan_top", 0.0)) + p
				var dg := 0
				var am := Tesis.tesis("antrenman")      # Z11 antrenman merkezi: gelişme şansı artar
				if p >= 7.5 and randf() < 0.35 + 0.08 * am and int(o.guc) < 95: dg = 1
				elif p <= 4.5 and randf() < (0.25 if am < 3 else 0.125) and int(o.guc) > 40: dg = -1
				if dg != 0:
					o["guc"] = int(o.guc) + dg; o["gelisim"] = int(o.get("gelisim", 0)) + dg
					var oz: String = ["hiz", "sut", "pas"].pick_random(); o[oz] = clampi(int(o[oz]) + dg, 30, 99)
					notlar.append("%s %s (güç %d)" % [ad, "gelişti ▲" if dg > 0 else "düştü ▼", int(o.guc)])
	ayar.profil["kadro"] = k; ayar.kaydet()
	return notlar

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
	# günlük piyasa: oyuna kayıtlı serbest oyuncu havuzundan her gün 12 kişi (adlar kayıtlı → spiker söyleyebilir)
	var r := RandomNumberGenerator.new(); r.seed = hash(Time.get_date_string_from_system())
	var havuz: Array = LigVerisi.serbest().duplicate()
	for i in mini(12, havuz.size()):
		var j := r.randi_range(i, havuz.size() - 1)
		var x = havuz[i]; havuz[i] = havuz[j]; havuz[j] = x
		var o: Dictionary = (havuz[i] as Dictionary).duplicate(); o["no"] = 0; o["kaptan"] = false
		l.append(o)
	return l

static func fiyat(o: Dictionary) -> int: return int(o.fiyat) if o.has("fiyat") else int(o.guc) * int(o.guc) * 4
