# Lig (istem §6.1): fikstür Yönetim Paneli'nden (test/lig/fikstur), sonuçlar oyunculardan (test/lig/sonuclar/<maç no>).
# Tablo sonuçlardan hesaplanır; her fikstür maçı yalnız bir kez kaydedilir (veritabanı kuralı). Çevrimdışıyken
# son kopyalar cihazda (user://lig_*.json); oynanan maç sonucu bağlantı gelince gönderilir (user://lig_bekleyen.json).
class_name Lig
extends RefCounted

const VARSAYILAN := ["Azatspor FK", "Fehimspor FK", "Mazlumspor FK", "Naimspor FK"]

static func _oku(ad: String, varsayilan: Variant) -> Variant:
	var y := "user://lig_%s.json" % ad
	if not FileAccess.file_exists(y): return varsayilan
	var j = JSON.parse_string(FileAccess.get_file_as_string(y))
	return j if j != null else varsayilan

static func yaz(ad: String, veri: Variant):
	var f := FileAccess.open("user://lig_%s.json" % ad, FileAccess.WRITE); f.store_string(JSON.stringify(veri))

static func fikstur() -> Array: return _oku("fikstur", [])
static func sonuclar() -> Dictionary:
	var s = _oku("sonuclar", {})
	var b = _oku("bekleyen", {})          # cihazda bekleyen (henüz gönderilmemiş) sonuçlar da tabloya girer
	if s is Dictionary and b is Dictionary: s.merge(b)
	return s if s is Dictionary else {}

# Tablo satırları: [takım, O, AG, Av, P] (puan, averaj, atılan gole göre sıralı)
static func tablo() -> Array:
	var takimlar: Array = []
	for m in fikstur():
		for t in [m.ev, m.dep]: if not takimlar.has(t): takimlar.append(t)
	var eski = _oku("tablo", [])
	if takimlar.is_empty():
		if eski is Array and eski.size() > 0: return eski
		takimlar = VARSAYILAN.duplicate()
	var t := {}
	for ad in takimlar: t[ad] = [ad, 0, 0, 0, 0]
	for m in sonuclar().values():
		for x in [[m.ev, int(m.skor[0]), int(m.skor[1])], [m.dep, int(m.skor[1]), int(m.skor[0])]]:
			if not t.has(x[0]): t[x[0]] = [x[0], 0, 0, 0, 0]
			var r: Array = t[x[0]]
			r[1] += 1; r[2] += x[1]; r[3] += x[1] - x[2]; r[4] += 3 if x[1] > x[2] else (1 if x[1] == x[2] else 0)
	var l: Array = t.values()
	l.sort_custom(func(a, b): return a[4] > b[4] or (a[4] == b[4] and (a[3] > b[3] or (a[3] == b[3] and a[2] > b[2]))))
	return l

# Kullanıcının takımının oynanmamış ilk fikstür maçı (yoksa {})
static func siradaki(takim: String) -> Dictionary:
	var s := sonuclar()
	for m in fikstur():
		if (m.ev == takim or m.dep == takim) and not s.has(str(m.id)): return m
	return {}
