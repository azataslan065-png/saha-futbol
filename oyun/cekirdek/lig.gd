# Lig (istem §6.1): takımlar ve sezon Admin Paneli → SAHA FUTBOL → Oyun ayarları'ndan (lig_takimlar, lig_sezon).
# Fikstürü oyun kendisi kurar (çift devreli; her cihazda aynı sırayla). Sonuçlar oyunun Firebase'inde
# lig/s<sezon>/sonuclar/<maç> (her maç yalnız bir kez). Tablo sonuçlardan hesaplanır. Çevrimdışıyken son kopyalar
# cihazda (user://lig_*.json); oynanan maç bağlantı gelince gönderilir (user://lig_bekleyen.json).
class_name Lig
extends RefCounted

const VARSAYILAN := "Azatspor FK, Fehimspor FK, Mazlumspor FK, Naimspor FK"

static func sezon() -> int: return maxi(1, int(Ortak.ayar("lig_sezon", 1)))

static func takimlar() -> Array:
	var l := []
	for t in str(Ortak.ayar("lig_takimlar", VARSAYILAN)).split(","):
		var a := t.strip_edges()
		if a != "" and not l.has(a): l.append(a)
	return l if l.size() >= 2 else Array(VARSAYILAN.split(", "))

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
	l.sort_custom(func(a, b): return a[4] > b[4] or (a[4] == b[4] and (a[3] > b[3] or (a[3] == b[3] and a[2] > b[2]))))
	return l

static func siradaki(takim: String) -> Dictionary:
	var s := sonuclar()
	for m in fikstur():
		if (m.ev == takim or m.dep == takim) and not s.has(m.id): return m
	return {}
