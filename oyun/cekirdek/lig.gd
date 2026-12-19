# Lig (Y8): her oyuncunun kendi kariyer ligi — kendi takımı + oyuna kayıtlı 17 hazır takım = 18 takım, çift devreli
# 34 hafta. Fikstürü oyun kurar. Sonuçlar cihazda (user://lig_*.json) ve yedek olarak oyunun Firebase'inde
# kariyer/<uid>/lig/s<sezon>/sonuclar/<maç>; oynanan maç bağlantı gelince gönderilir (user://lig_bekleyen.json).
# Diğer maçlar izlenir ya da simüle edilir (Y7). Sezon oyuncunun kendi sayacıdır: fikstür bitince "Yeni sezon".
class_name Lig
extends RefCounted

static func _ayar(): return Engine.get_main_loop().root.get_node("Ayar")
static func sezon() -> int: return maxi(1, int(_ayar().profil.get("lig_sezon", 1)))

# yeni sezon: sayaç artar, cihazdaki sonuçlar temizlenir (eski sezon sunucuda kalır)
static func yeni_sezon():
	var a = _ayar(); a.profil["lig_sezon"] = sezon() + 1; a.kaydet()
	yaz("sonuclar", {}); yaz("bekleyen", {})

static func takimlar() -> Array: return Takimlar.lig_takimlari()      # kullanıcının takımı + 17 hazır takım

static func _oku(ad: String, varsayilan: Variant) -> Variant:
	var y := "user://lig_%s.json" % ad
	if not FileAccess.file_exists(y): return varsayilan
	var j = JSON.parse_string(FileAccess.get_file_as_string(y))
	return j if j != null else varsayilan

static func yaz(ad: String, veri: Variant):
	var f := FileAccess.open("user://lig_%s.json" % ad, FileAccess.WRITE); f.store_string(JSON.stringify(veri))

# Çift devreli fikstür (daire yöntemi; tek sayıda takımda her hafta biri dinlenir)
static func fikstur() -> Array:
	var t: Array = takimlar().duplicate()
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
		"zaman": Time.get_unix_time_from_system(), "simule": true, "olaylar": []}
	var b = _oku("bekleyen", {})
	if not (b is Dictionary): b = {}
	b["s%d/%s" % [sezon(), m.id]] = kayit
	yaz("bekleyen", b)
	return skor

static func _poisson(l: float, rng: RandomNumberGenerator) -> int:
	var e := exp(-clampf(l, 0.05, 6.0)); var k := 0; var p := 1.0
	while true:
		p *= rng.randf()
		if p <= e or k > 9: return k
		k += 1
	return k
