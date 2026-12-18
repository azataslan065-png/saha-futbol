# Çevrimiçi arkadaş turnuvası (istem §6.2): 4 ya da 8 kişilik, eleme usulü. Veri: [test/]turnuvalar/<kod>
#   {ad, kurucu (profil), kurucu_ad, boyut, durum: kayit|basladi|bitti, uyeler: {profil: {ad, ayrildi}},
#    maclar: {"<tur>_<sıra>": {a, b, skor: [a, b], pen: "", kazanan}}, sampiyon, t}
# Maçlar normal arkadaş maçıdır (davet ile); sonucu maçı yöneten telefon (ev sahibi) yazar. Beraberlikte penaltı
# atışları hızlı sonuçlanır (5'er atış, %75 isabet, sonra tek tek). Ayrılan oyuncunun maçları hükmen 0-3 kaybedilir.
class_name Turnuva
extends RefCounted

static func benim() -> String: return Ortak.profil_of(Ayar.profil.ad)

static func tur_adi(tur: int, boyut: int) -> String:
	var kalan := boyut >> (tur - 1)
	return {8: "Çeyrek final", 4: "Yarı final", 2: "Final"}.get(kalan, "%d. tur" % tur)

static func kayitli() -> Array:
	var l = Ayar.profil.get("turnuvalar", [])
	return l if l is Array else []

static func _kayit_ekle(kod: String):
	var l := kayitli()
	if not l.has(kod): l.append(kod)
	Ayar.profil["turnuvalar"] = l; Ayar.kaydet()

static func _kayit_sil(kod: String):
	var l := kayitli(); l.erase(kod)
	Ayar.profil["turnuvalar"] = l; Ayar.kaydet()

static func kur(ad: String, boyut: int) -> String:
	var kod := "%06d" % (randi() % 1000000)
	var ok: bool = await Sunucu.yaz("turnuvalar/" + kod, {"ad": ad, "kurucu": benim(), "kurucu_ad": Ayar.profil.ad, "boyut": boyut,
		"durum": "kayit", "uyeler": {benim(): {"ad": Ayar.profil.ad}}, "t": {".sv": "timestamp"}})
	if not ok: return ""
	_kayit_ekle(kod)
	return kod

# "" = tamam, değilse hata metni
static func katil(kod: String) -> String:
	var t = await Sunucu.oku("turnuvalar/" + kod)
	if not (t is Dictionary): return "Bu kodla turnuva yok."
	var uy: Dictionary = t.get("uyeler", {})
	if uy.has(benim()): _kayit_ekle(kod); return ""
	if str(t.get("durum", "")) != "kayit": return "Turnuva başlamış, artık katılınamaz."
	if uy.size() >= int(t.get("boyut", 4)): return "Turnuva dolu."
	if not await Sunucu.yaz("turnuvalar/%s/uyeler/%s" % [kod, benim()], {"ad": Ayar.profil.ad}): return "Katılınamadı (bağlantı)."
	_kayit_ekle(kod)
	return ""

static func ayril(kod: String, t: Dictionary):
	if str(t.get("durum", "")) == "kayit":
		await Sunucu.yaz("turnuvalar/%s/uyeler/%s" % [kod, benim()], null)
	else:
		await Sunucu.yaz("turnuvalar/%s/uyeler/%s/ayrildi" % [kod, benim()], true)
		t.uyeler[benim()]["ayrildi"] = true
		await ilerlet(kod, t)                     # bekleyen maçım hükmen
	_kayit_sil(kod)

static func sil(kod: String):
	await Sunucu.yaz("turnuvalar/" + kod, null)
	_kayit_sil(kod)

static func baslat(kod: String, t: Dictionary) -> bool:
	var adlar: Array = (t.uyeler as Dictionary).values().map(func(x): return str(x.get("ad", "?")))
	if adlar.size() != int(t.boyut): return false
	adlar.shuffle()
	var m := {}
	for i in adlar.size() / 2: m["1_%d" % i] = {"a": adlar[i * 2], "b": adlar[i * 2 + 1]}
	var ok: bool = await Sunucu.yaz("turnuvalar/%s/maclar" % kod, m)
	ok = ok and await Sunucu.yaz("turnuvalar/%s/durum" % kod, "basladi")
	return ok

static func _ayrildi_mi(t: Dictionary, ad: String) -> bool:
	for p in t.get("uyeler", {}):
		var u: Dictionary = t.uyeler[p]
		if str(u.get("ad", "")) == ad: return bool(u.get("ayrildi", false))
	return false

# Kullanıcının oynanacak maçı: [anahtar, rakip adı] ya da []
static func siradaki(t: Dictionary) -> Array:
	var ben: String = Ayar.profil.ad
	for k in t.get("maclar", {}):
		var m: Dictionary = t.maclar[k]
		if m.has("kazanan"): continue
		if m.a == ben: return [k, m.b]
		if m.b == ben: return [k, m.a]
	return []

static func penalti() -> Array:
	var a := 0; var b := 0
	for i in 5:
		if randf() < 0.75: a += 1
		if randf() < 0.75: b += 1
	while a == b:
		var x := int(randf() < 0.75); var y := int(randf() < 0.75)
		a += x; b += y
	return [a, b]

# Maç sonucu (ev sahibinin telefonu yazar). ev_ad/dep_ad: maçtaki taraflar. Dönen: sonuç notu
static func sonuc_yaz(kod: String, anahtar: String, ev_ad: String, dep_ad: String, ev_g: int, dep_g: int) -> String:
	var t = await Sunucu.oku("turnuvalar/" + kod)
	if not (t is Dictionary) or not t.get("maclar", {}).has(anahtar): return ""
	var m: Dictionary = t.maclar[anahtar]
	if m.has("kazanan"): return ""
	var ga := ev_g if m.a == ev_ad else dep_g; var gb := dep_g if m.a == ev_ad else ev_g
	var not_ := ""
	var kaz: String = m.a if ga > gb else m.b
	if ga == gb:
		var p := penalti()
		kaz = m.a if p[0] > p[1] else m.b
		m["pen"] = "%d-%d" % p
		not_ = "Penaltılar %s · " % m.pen
	m["skor"] = [ga, gb]; m["kazanan"] = kaz
	t.maclar[anahtar] = m
	await Sunucu.yaz("turnuvalar/%s/maclar/%s" % [kod, anahtar], m)
	await ilerlet(kod, t)
	return "%sTurnuvada tur atlayan: %s" % [not_, kaz]

# Tur bitti mi? Ayrılanların maçlarını hükmen sonuçlandırır; tur bittiyse sonraki turu ya da şampiyonu yazar.
static func ilerlet(kod: String, t: Dictionary):
	var maclar: Dictionary = t.get("maclar", {})
	if maclar.is_empty(): return
	var son_tur := 0
	for k in maclar: son_tur = maxi(son_tur, int(str(k).get_slice("_", 0)))
	var bu := []
	for i in 64:
		var k := "%d_%d" % [son_tur, i]
		if not maclar.has(k): break
		var m: Dictionary = maclar[k]
		if not m.has("kazanan"):
			var ay_a := _ayrildi_mi(t, m.a); var ay_b := _ayrildi_mi(t, m.b)
			if ay_a or ay_b:
				m["skor"] = [0, 3] if ay_a else [3, 0]; m["kazanan"] = m.b if ay_a else m.a; m["hukmen"] = true
				await Sunucu.yaz("turnuvalar/%s/maclar/%s" % [kod, k], m)
		bu.append(m)
	if bu.any(func(m): return not m.has("kazanan")): return
	if bu.size() == 1:
		await Sunucu.yaz("turnuvalar/%s/sampiyon" % kod, bu[0].kazanan)
		await Sunucu.yaz("turnuvalar/%s/durum" % kod, "bitti")
		return
	var yeni := {}
	for i in bu.size() / 2: yeni["%d_%d" % [son_tur + 1, i]] = {"a": bu[i * 2].kazanan, "b": bu[i * 2 + 1].kazanan}
	for k in yeni: await Sunucu.yaz("turnuvalar/%s/maclar/%s" % [kod, k], yeni[k])
