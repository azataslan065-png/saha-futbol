# Arkadaş ligi (Z16): arkadaşlarla özel lig. 3–10 kişi; kurucu kodu paylaşır, herkes katılınca başlatır.
# Fikstür herkesle bir (ya da iki: rövanşlı) maç — çember yöntemiyle haftalara dağıtılır. Maçlar normal arkadaş maçı
# (davet ile), istenen sırayla oynanabilir; sonucu maçı yöneten telefon (ev sahibi) yazar. Galibiyet 3, beraberlik 1.
# Ayrılan oyuncunun kalan maçları hükmen 0-3 kaybedilir. Bütün maçlar bitince lider şampiyon olur.
# Veri: [test/]arkadas_ligleri/<kod> = {ad, kurucu, kurucu_ad, rovans, durum: kayit|basladi|bitti,
#   uyeler: {profil: {ad, ayrildi}}, maclar: {"<hafta>_<sıra>": {a, b, hafta, skor: [a, b], hukmen}}, sampiyon, t}
class_name ArkadasLigi
extends RefCounted

const YOL := "arkadas_ligleri/"
static func benim() -> String: return Ortak.profil_of(Ayar.profil.ad)

static func kayitli() -> Array:
	var l = Ayar.profil.get("arkadas_ligleri", [])
	return l if l is Array else []

static func _kayit_ekle(kod: String):
	var l := kayitli()
	if not l.has(kod): l.append(kod)
	Ayar.profil["arkadas_ligleri"] = l; Ayar.kaydet()

static func _kayit_sil(kod: String):
	var l := kayitli(); l.erase(kod)
	Ayar.profil["arkadas_ligleri"] = l; Ayar.kaydet()

static func kur(ad: String, rovans: bool) -> String:
	var kod := "%06d" % (randi() % 1000000)
	var ok: bool = await Sunucu.yaz(YOL + kod, {"ad": ad, "kurucu": benim(), "kurucu_ad": Ayar.profil.ad, "rovans": rovans,
		"durum": "kayit", "uyeler": {benim(): {"ad": Ayar.profil.ad}}, "t": {".sv": "timestamp"}})
	if not ok: return ""
	_kayit_ekle(kod)
	return kod

static func katil(kod: String) -> String:
	var t = await Sunucu.oku(YOL + kod)
	if not (t is Dictionary): return "Bu kodla lig yok."
	var uy: Dictionary = t.get("uyeler", {})
	if uy.has(benim()): _kayit_ekle(kod); return ""
	if str(t.get("durum", "")) != "kayit": return "Lig başlamış, artık katılınamaz."
	if uy.size() >= 10: return "Lig dolu (en çok 10 kişi)."
	if not await Sunucu.yaz("%s%s/uyeler/%s" % [YOL, kod, benim()], {"ad": Ayar.profil.ad}): return "Katılınamadı (bağlantı)."
	_kayit_ekle(kod)
	return ""

# Çember yöntemi: n kişi (tekse "BAY" eklenir) → n-1 hafta; rövanşlıda ikinci devre ev/deplasman ters
static func fikstur(adlar: Array, rovans: bool) -> Dictionary:
	var l := adlar.duplicate()
	if l.size() % 2 == 1: l.append("")
	var n := l.size()
	var m := {}
	for h in n - 1:
		var s := 0
		for i in n / 2:
			var a: String = l[i]; var b: String = l[n - 1 - i]
			if a == "" or b == "": continue
			if h % 2 == 1: var x := a; a = b; b = x
			m["%d_%d" % [h + 1, s]] = {"a": a, "b": b, "hafta": h + 1}
			if rovans: m["%d_%d" % [h + n, s]] = {"a": b, "b": a, "hafta": h + n}
			s += 1
		var son: String = l.pop_back(); l.insert(1, son)
	return m

static func baslat(kod: String, t: Dictionary) -> bool:
	var adlar: Array = (t.uyeler as Dictionary).values().map(func(x): return str(x.get("ad", "?")))
	if adlar.size() < 3: return false
	adlar.shuffle()
	var ok: bool = await Sunucu.yaz("%s%s/maclar" % [YOL, kod], fikstur(adlar, bool(t.get("rovans", false))))
	ok = ok and await Sunucu.yaz("%s%s/durum" % [YOL, kod], "basladi")
	return ok

static func _ayrildi_mi(t: Dictionary, ad: String) -> bool:
	for p in t.get("uyeler", {}):
		var u: Dictionary = t.uyeler[p]
		if str(u.get("ad", "")) == ad: return bool(u.get("ayrildi", false))
	return false

static func ayril(kod: String, t: Dictionary):
	if str(t.get("durum", "")) == "kayit":
		await Sunucu.yaz("%s%s/uyeler/%s" % [YOL, kod, benim()], null)
	else:
		await Sunucu.yaz("%s%s/uyeler/%s/ayrildi" % [YOL, kod, benim()], true)
		t.uyeler[benim()]["ayrildi"] = true
		await ilerlet(kod, t)
	_kayit_sil(kod)

static func sil(kod: String):
	await Sunucu.yaz(YOL + kod, null)
	_kayit_sil(kod)

# Kullanıcının oynanmamış maçları: [[anahtar, rakip, hafta, ev_mi], ...] hafta sırasıyla
static func maclarim(t: Dictionary) -> Array:
	var ben: String = Ayar.profil.ad
	var l := []
	for k in t.get("maclar", {}):
		var m: Dictionary = t.maclar[k]
		if m.has("skor"): continue
		if m.a == ben: l.append([k, m.b, int(m.hafta), true])
		elif m.b == ben: l.append([k, m.a, int(m.hafta), false])
	l.sort_custom(func(x, y): return x[2] < y[2])
	return l

# Puan tablosu: [ad, O, G, B, M, AG, YG, Av, P]
static func tablo(t: Dictionary) -> Array:
	var r := {}
	for p in t.get("uyeler", {}):
		var ad := str(t.uyeler[p].get("ad", "?"))
		r[ad] = [ad, 0, 0, 0, 0, 0, 0, 0, 0]
	for k in t.get("maclar", {}):
		var m: Dictionary = t.maclar[k]
		if not m.has("skor"): continue
		var sk: Array = m.skor
		for x in [[m.a, int(sk[0]), int(sk[1])], [m.b, int(sk[1]), int(sk[0])]]:
			if not r.has(x[0]): continue
			var s: Array = r[x[0]]
			s[1] += 1; s[5] += x[1]; s[6] += x[2]; s[7] = s[5] - s[6]
			if x[1] > x[2]: s[2] += 1; s[8] += 3
			elif x[1] == x[2]: s[3] += 1; s[8] += 1
			else: s[4] += 1
	var l: Array = r.values()
	l.sort_custom(func(a, b): return a[8] > b[8] or (a[8] == b[8] and (a[7] > b[7] or (a[7] == b[7] and a[5] > b[5]))))
	return l

static func sonuc_yaz(kod: String, anahtar: String, ev_ad: String, dep_ad: String, ev_g: int, dep_g: int) -> String:
	var t = await Sunucu.oku(YOL + kod)
	if not (t is Dictionary) or not t.get("maclar", {}).has(anahtar): return ""
	var m: Dictionary = t.maclar[anahtar]
	if m.has("skor"): return ""
	var ga := ev_g if m.a == ev_ad else dep_g; var gb := dep_g if m.a == ev_ad else ev_g
	m["skor"] = [ga, gb]
	t.maclar[anahtar] = m
	await Sunucu.yaz("%s%s/maclar/%s" % [YOL, kod, anahtar], m)
	await ilerlet(kod, t)
	return "Arkadaş ligine işlendi: %s %d – %d %s" % [m.a, ga, gb, m.b]

# ayrılanların maçları hükmen; bütün maçlar bittiyse şampiyon
static func ilerlet(kod: String, t: Dictionary):
	var maclar: Dictionary = t.get("maclar", {})
	if maclar.is_empty(): return
	var bitmedi := false
	for k in maclar:
		var m: Dictionary = maclar[k]
		if m.has("skor"): continue
		var ay_a := _ayrildi_mi(t, m.a); var ay_b := _ayrildi_mi(t, m.b)
		if ay_a or ay_b:
			m["skor"] = [0, 3] if ay_a else [3, 0]; m["hukmen"] = true
			await Sunucu.yaz("%s%s/maclar/%s" % [YOL, kod, k], m)
		else: bitmedi = true
	if not bitmedi and str(t.get("durum", "")) != "bitti":
		var tb := tablo(t)
		t["sampiyon"] = tb[0][0]; t["durum"] = "bitti"
		await Sunucu.yaz("%s%s/sampiyon" % [YOL, kod], tb[0][0])
		await Sunucu.yaz("%s%s/durum" % [YOL, kod], "bitti")
