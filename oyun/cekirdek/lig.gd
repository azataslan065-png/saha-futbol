# Lig (Y8): her oyuncunun kendi kariyer ligi — kendi takımı + oyuna kayıtlı 17 hazır takım = 18 takım, çift devreli
# 34 hafta. Fikstürü oyun kurar. Sonuçlar cihazda (user://lig_*.json) ve yedek olarak oyunun Firebase'inde
# kariyer/<uid>/lig/s<sezon>/sonuclar/<maç>; oynanan maç bağlantı gelince gönderilir (user://lig_bekleyen.json).
# Diğer maçlar izlenir ya da simüle edilir (Y7). Sezon oyuncunun kendi sayacıdır: fikstür bitince "Yeni sezon".
class_name Lig
extends RefCounted

static func _ayar(): return Engine.get_main_loop().root.get_node("Ayar")
static func sezon() -> int: return maxi(1, int(_ayar().profil.get("lig_sezon", 1)))

# ─── İki lig (2026-12-19): Saha Süper Lig ve Saha 1. Lig, 18'er takım. Kullanıcı Süper Lig'de başlar. Sezon sonunda
# Süper Lig'in son 3'ü düşer, 1. Lig'in ilk 3'ü çıkar (kullanıcı da düşebilir / çıkabilir). Kullanıcının olmadığı lig
# aynı fikstürle arka planda simüle edilir (tohumlu: aynı sezonda hep aynı sonuç), tablosu Lig sayfasında görünür.
const LIG_ADI := {"super": "Saha Süper Lig", "bir": "Saha 1. Lig"}
const DUSME := 3

static func _uyelik() -> Dictionary:
	var a = _ayar()
	var u = a.profil.get("lig_uyelik")
	var ben := str(a.profil.get("takim", "")).strip_edges()
	if not (u is Dictionary) or not u.has("super") or not u.has("bir"):
		var sp: Array = LigVerisi.takimlar().map(func(x): return str(x.ad))
		if ben != "": sp.push_front(ben)
		u = {"super": sp, "bir": LigVerisi.alt_takimlar().map(func(x): return str(x.ad))}
		if ben != "": a.profil["lig_uyelik"] = u; a.kaydet()
	# takım adı değiştiyse üyelikte de güncellenir
	if ben != "" and not (u.super as Array).has(ben) and not (u.bir as Array).has(ben):
		var eski := str(a.profil.get("lig_uyelik_ben", ""))
		for k in ["super", "bir"]:
			var i: int = (u[k] as Array).find(eski)
			if i >= 0: u[k][i] = ben
		if not (u.super as Array).has(ben) and not (u.bir as Array).has(ben):
			(u.super as Array).push_front(ben)
			if (u.super as Array).size() > 18: (u.bir as Array).push_front((u.super as Array).pop_back())
		a.profil["lig_uyelik"] = u; a.kaydet()
	if ben != "": a.profil["lig_uyelik_ben"] = ben
	return u

static func uyeler(k: String) -> Array: return (_uyelik().get(k, []) as Array).duplicate()
static func kademe() -> String:
	var ben := str(_ayar().profil.get("takim", ""))
	return "bir" if uyeler("bir").has(ben) else "super"
static func lig_adi(k := "") -> String: return LIG_ADI.get(k if k != "" else kademe(), "Saha Süper Lig")
static func diger_kademe() -> String: return "bir" if kademe() == "super" else "super"

# yeni sezon: önce lig değişimleri (düşme/çıkma), sonra sayaç artar, cihazdaki sonuçlar temizlenir; notlar döner
static func yeni_sezon() -> Array:
	var notlar := kume_degisimi()
	var a = _ayar(); a.profil["lig_sezon"] = sezon() + 1; a.kaydet()
	yaz("sonuclar", {}); yaz("bekleyen", {})
	return notlar

static func kume_degisimi() -> Array:
	var ben := str(_ayar().profil.get("takim", ""))
	var tk := kademe()
	var t_ben := tablo()                                     # kullanıcının ligi (gerçek sonuçlar)
	var t_diger := diger_tablo(true)                          # diğer lig (sezonun tamamı simüle)
	var t_sup: Array = t_ben if tk == "super" else t_diger
	var t_bir: Array = t_ben if tk == "bir" else t_diger
	var dusen: Array = t_sup.slice(t_sup.size() - DUSME).map(func(r): return str(r[0]))
	var cikan: Array = t_bir.slice(0, DUSME).map(func(r): return str(r[0]))
	Avrupa.katilim_yaz(sezon() + 1, t_sup.map(func(r): return str(r[0])))     # Avrupa Kupası: Süper Lig'in ilk 4'ü
	var u := _uyelik()
	for d in dusen: (u.super as Array).erase(d); (u.bir as Array).append(d)
	for c in cikan: (u.bir as Array).erase(c); (u.super as Array).append(c)
	_ayar().profil["lig_uyelik"] = u; _ayar().kaydet()
	var n := ["%s şampiyonu: %s" % [LIG_ADI.super, t_sup[0][0]], "%s şampiyonu: %s" % [LIG_ADI.bir, t_bir[0][0]],
		"Avrupa Kupası'na katılan: " + ", ".join(t_sup.slice(0, 4).map(func(r): return str(r[0]))),
		"Süper Lig'e çıkan: " + ", ".join(cikan), "1. Lig'e düşen: " + ", ".join(dusen)]
	if dusen.has(ben): n.push_front("Takımın 1. Lig'e düştü. Yeni sezonda Süper Lig'e dönmek için ilk 3'e gir!")
	elif cikan.has(ben): n.push_front("Tebrikler! Takımın Saha Süper Lig'e yükseldi.")
	return n

static func takimlar() -> Array: return Takimlar.lig_takimlari()      # kullanıcının ligindeki 18 takım

static func _oku(ad: String, varsayilan: Variant) -> Variant:
	var y := "user://lig_%s.json" % ad
	if not FileAccess.file_exists(y): return varsayilan
	var j = JSON.parse_string(FileAccess.get_file_as_string(y))
	return j if j != null else varsayilan

static func yaz(ad: String, veri: Variant):
	var f := FileAccess.open("user://lig_%s.json" % ad, FileAccess.WRITE); f.store_string(JSON.stringify(veri))

# Çift devreli fikstür (daire yöntemi; tek sayıda takımda her hafta biri dinlenir)
static func fikstur(liste: Array = []) -> Array:
	var t: Array = (liste if not liste.is_empty() else takimlar()).duplicate()
	if t.size() % 2: t.append("")
	var n := t.size(); var l := []
	for devre in 2:
		for h in n - 1:
			for i in n / 2:
				var a: String = t[i]; var b: String = t[n - 1 - i]
				if a != "" and b != "":
					if (h + i + devre) % 2: var x := a; a = b; b = x
					var hafta := devre * (n - 1) + h + 1
					l.append({"hafta": hafta, "ev": a, "dep": b, "id": "h%d_%d" % [hafta, i]})
			t.insert(1, t.pop_back())
	return l

static func sonuclar() -> Dictionary:
	var s = _oku("sonuclar", {})
	if not (s is Dictionary): s = {}
	var b = _oku("bekleyen", {})
	if b is Dictionary:
		var on := "s%d/" % sezon()
		for k in b: if String(k).begins_with(on): s[String(k).trim_prefix(on)] = b[k]
	return s

# [takım, O, AG, Av, P] (puan, averaj, atılan gole göre sıralı)
static func tablo() -> Array:
	var t := {}
	for ad in takimlar(): t[ad] = [ad, 0, 0, 0, 0]
	var gecerli := {}
	for m in fikstur(): gecerli[m.id] = m
	var s := sonuclar()
	for id in s:
		if not gecerli.has(id): continue
		var m: Dictionary = s[id]
		for x in [[m.ev, int(m.skor[0]), int(m.skor[1])], [m.dep, int(m.skor[1]), int(m.skor[0])]]:
			if not t.has(x[0]): continue
			var r: Array = t[x[0]]
			r[1] += 1; r[2] += x[1]; r[3] += x[1] - x[2]; r[4] += 3 if x[1] > x[2] else (1 if x[1] == x[2] else 0)
	var l: Array = t.values()
	l.sort_custom(func(a, b): return a[4] > b[4] or (a[4] == b[4] and (a[3] > b[3] or (a[3] == b[3] and (a[2] > b[2] or (a[2] == b[2] and str(a[0]).naturalnocasecmp_to(str(b[0])) < 0))))))
	return l

# Kullanıcının olmadığı ligin tablosu: o ligin fikstürü, kullanıcının oynadığı son haftaya kadar (tamami=true: bütün
# sezon) tohumlu simülasyonla oynanmış sayılır. [takım, O, AG, Av, P]
static func diger_tablo(tamami := false) -> Array:
	var liste := uyeler(diger_kademe())
	var son_hafta := 99
	if not tamami:
		son_hafta = 0
		var s := sonuclar()
		for m in fikstur(): if s.has(m.id): son_hafta = maxi(son_hafta, int(m.hafta))
	var t := {}
	for ad in liste: t[ad] = [ad, 0, 0, 0, 0]
	for m in fikstur(liste):
		if int(m.hafta) > son_hafta: continue
		var rng := RandomNumberGenerator.new(); rng.seed = hash("%d|%s|%s|%s" % [sezon(), m.id, m.ev, m.dep])
		var ge := float(Takimlar.bul(m.ev).get("guc", 60)); var gd := float(Takimlar.bul(m.dep).get("guc", 60))
		var oran := pow(ge / gd, 2.5)
		var sk := [_poisson(1.25 * oran + 0.2, rng), _poisson(1.25 / oran, rng)]
		for x in [[m.ev, sk[0], sk[1]], [m.dep, sk[1], sk[0]]]:
			var r: Array = t[x[0]]
			r[1] += 1; r[2] += x[1]; r[3] += x[1] - x[2]; r[4] += 3 if x[1] > x[2] else (1 if x[1] == x[2] else 0)
	var l: Array = t.values()
	l.sort_custom(func(a, b): return a[4] > b[4] or (a[4] == b[4] and (a[3] > b[3] or (a[3] == b[3] and a[2] > b[2]))))
	return l

static func siradaki(takim: String) -> Dictionary:
	var s := sonuclar()
	for m in fikstur():
		if (m.ev == takim or m.dep == takim) and not s.has(m.id): return m
	return {}

# Y7: kullanıcının oynadığı haftalara kadar (o hafta dahil) sonucu olmayan diğer fikstür maçları — izlenebilir ya da
# simüle edilebilir. Kullanıcının fikstürü bittiyse kalan bütün maçlar.
static func diger_maclar(takim: String) -> Array:
	if takim == "": return []
	var s := sonuclar(); var son_hafta := 0; var bitti := true
	for m in fikstur():
		if m.ev == takim or m.dep == takim:
			if s.has(m.id): son_hafta = maxi(son_hafta, int(m.hafta))
			else: bitti = false
	var l := []
	for m in fikstur():
		if m.ev == takim or m.dep == takim or s.has(m.id): continue
		if bitti or int(m.hafta) <= son_hafta: l.append(m)
	return l

# Hızlı simülasyon: takım güçlerine göre Poisson gol sayıları (ev sahibine küçük avantaj); sonuç bekleyenlere yazılır
# ve bağlantı varsa gönderilir (sunucuda her maç yalnız bir kez kaydedilir).
static func simule_et(m: Dictionary, rng: RandomNumberGenerator = null) -> Array:
	if rng == null: rng = RandomNumberGenerator.new(); rng.randomize()
	var ge := float(Takimlar.bul(m.ev).get("guc", 70)); var gd := float(Takimlar.bul(m.dep).get("guc", 70))
	var oran := pow(ge / gd, 2.5)
	var skor := [_poisson(1.25 * oran + 0.2, rng), _poisson(1.25 / oran, rng)]
	var kayit := {"ev": m.ev, "dep": m.dep, "skor": skor, "oyuncu": Ayar.profil.get("kimlik", ""),
		"zaman": Time.get_unix_time_from_system(), "simule": true, "olaylar": sim_olaylar(m.ev, m.dep, skor, rng)}
	var b = _oku("bekleyen", {})
	if not (b is Dictionary): b = {}
	b["s%d/%s" % [sezon(), m.id]] = kayit
	yaz("bekleyen", b)
	return skor

# Simüle maçın golcüleri ve asistçileri (Z15): mevkiye göre ağırlıklı (forvet > kanat > orta saha > savunma)
const GOL_AGIRLIK := {"SF": 6.0, "SĞK": 3.0, "SLK": 3.0, "MO": 2.0, "SĞB": 0.7, "SLB": 0.7, "STP": 0.6, "K": 0.0}
const ASIST_AGIRLIK := {"SF": 2.5, "SĞK": 4.0, "SLK": 4.0, "MO": 4.0, "SĞB": 1.5, "SLB": 1.5, "STP": 0.5, "K": 0.1}
static func sim_olaylar(ev: String, dep: String, skor: Array, rng: RandomNumberGenerator) -> Array:
	var l := []
	for i in 2:
		var ad: String = ev if i == 0 else dep
		var k: Array = (Kadro.kullanici() if ad == str(_ayar().profil.get("takim", "")) else Kadro.takim_kadrosu(ad)).slice(0, 11)
		for g in int(skor[i]):
			var dk := rng.randi_range(2, 90)
			var atan := _agirlikli_sec(k, GOL_AGIRLIK, rng, null)
			if atan.is_empty(): continue
			l.append([dk, "gol", ad, str(atan.soyad)])
			if rng.randf() < 0.72:
				var as_ := _agirlikli_sec(k, ASIST_AGIRLIK, rng, atan)
				if not as_.is_empty(): l.append([dk, "asist", ad, str(as_.soyad)])
	l.sort_custom(func(a, b): return a[0] < b[0])
	return l

static func _agirlikli_sec(k: Array, w: Dictionary, rng: RandomNumberGenerator, haric) -> Dictionary:
	var t := 0.0
	for o in k: if o != haric: t += float(w.get(str(o.get("mevki", "")), 1.0))
	if t <= 0.0: return {}
	var r := rng.randf() * t
	for o in k:
		if o == haric: continue
		r -= float(w.get(str(o.get("mevki", "")), 1.0))
		if r <= 0.0: return o
	return k[0]

# Gol ve asist krallığı (Z15): bu sezonun sonuçlarındaki olaylardan; [soyad, takım, sayı] çoktan aza
static func istatistik() -> Dictionary:
	var say := {"gol": {}, "asist": {}, "sari": {}}
	for id in sonuclar():
		var m = sonuclar()[id]
		if not (m is Dictionary): continue
		for o in m.get("olaylar", []):
			if not (o is Array) or o.size() < 4 or str(o[3]) == "": continue
			var tur := str(o[1]); if tur == "ikinci_sari": tur = "sari"
			if not say.has(tur): continue
			var key := str(o[2]) + "|" + str(o[3])
			say[tur][key] = int(say[tur].get(key, 0)) + 1
	var son := {}
	for tur in say:
		var l := []
		for key in say[tur]: l.append([key.get_slice("|", 1), key.get_slice("|", 0), say[tur][key]])
		l.sort_custom(func(a, b): return a[2] > b[2] or (a[2] == b[2] and str(a[0]) < str(b[0])))
		son[tur] = l
	return son

static func _poisson(l: float, rng: RandomNumberGenerator) -> int:
	var e := exp(-clampf(l, 0.05, 6.0)); var k := 0; var p := 1.0
	while true:
		p *= rng.randf()
		if p <= e or k > 9: return k
		k += 1
	return k
