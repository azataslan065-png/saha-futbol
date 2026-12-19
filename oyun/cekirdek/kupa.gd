# Saha Kupası (Z7): lige paralel, tek maç eleme. 18 takım: ön eleme (4 takım, 2 maç) → Son 16 → Çeyrek final →
# Yarı final → Final. Her tur ligin belli bir haftasından sonra oynanır (gerçek takvim gibi): kullanıcı o haftanın lig
# maçını oynayınca kupa maçı sıraya girer. Beraberlikte uzatma (2×15) ve penaltılar. Kura her tur bitince çekilir.
# Kayıt cihazda (Lig.yaz "kupa") ve lig sonuçlarıyla birlikte sezona bağlı.
class_name Kupa
extends RefCounted

const AD := "Saha Kupası"
const TURLAR := [["Ön eleme", 4], ["Son 16", 8], ["Çeyrek final", 14], ["Yarı final", 22], ["Final", 30]]

static func veri() -> Dictionary:
	var v = Lig._oku("kupa", {})
	if not (v is Dictionary) or int(v.get("sezon", 0)) != Lig.sezon() or (v.get("turlar", []) as Array).is_empty():
		v = _yeni()
		Lig.yaz("kupa", v)
	return v

static func _yeni() -> Dictionary:
	var r := RandomNumberGenerator.new(); r.seed = hash("kupa%d" % Lig.sezon())
	var t: Array = Lig.takimlar().duplicate()
	for i in range(t.size() - 1, 0, -1):
		var j := r.randi_range(0, i); var x = t[i]; t[i] = t[j]; t[j] = x
	var turlar := []
	for i in TURLAR.size(): turlar.append({"ad": TURLAR[i][0], "hafta": TURLAR[i][1], "maclar": [], "bay": []})
	var on_sayi := maxi(0, t.size() - 16) * 2           # 18 takım → 4 takım ön elemede, 14 takım bay geçer
	var on: Array = t.slice(t.size() - on_sayi)
	turlar[0].bay = t.slice(0, t.size() - on_sayi)
	for i in range(0, on.size(), 2): turlar[0].maclar.append(_mac(0, i / 2, on[i], on[i + 1]))
	if on.is_empty(): _kura(turlar, 1, turlar[0].bay)
	return {"sezon": Lig.sezon(), "turlar": turlar}

static func _mac(tur: int, i: int, ev: String, dep: String) -> Dictionary:
	return {"id": "k%d_%d" % [tur, i], "tur": tur, "ev": ev, "dep": dep}

static func _kura(turlar: Array, tur: int, takimlar: Array):
	var r := RandomNumberGenerator.new(); r.seed = hash("kura%d_%d" % [Lig.sezon(), tur])
	var t := takimlar.duplicate()
	for i in range(t.size() - 1, 0, -1):
		var j := r.randi_range(0, i); var x = t[i]; t[i] = t[j]; t[j] = x
	for i in range(0, t.size() - 1, 2): turlar[tur].maclar.append(_mac(tur, i / 2, t[i], t[i + 1]))

# kullanıcının oynadığı en son lig haftası (kupa turları buna göre açılır)
static func _lig_haftasi(takim: String) -> int:
	var s := Lig.sonuclar(); var h := 0
	for m in Lig.fikstur():
		if (m.ev == takim or m.dep == takim) and s.has(m.id): h = maxi(h, int(m.hafta))
	return h

static func acik_turlar(takim: String) -> Array:
	var hf := _lig_haftasi(takim)
	var l := []
	var v := veri()
	for tur in v.turlar:
		if int(tur.hafta) <= hf and not (tur.maclar as Array).is_empty(): l.append(tur)
	return l

# kullanıcının sıradaki kupa maçı (açık turda, oynanmamış); yoksa {}
static func siradaki(takim: String) -> Dictionary:
	for tur in acik_turlar(takim):
		for m in tur.maclar:
			if not m.has("kazanan") and (m.ev == takim or m.dep == takim): return m
	return {}

# açık turlardaki diğer oynanmamış kupa maçları (izle / simüle)
static func diger_maclar(takim: String) -> Array:
	var l := []
	for tur in acik_turlar(takim):
		for m in tur.maclar:
			if not m.has("kazanan") and m.ev != takim and m.dep != takim: l.append(m)
	return l

static func tur_adi(m: Dictionary) -> String: return str(TURLAR[int(m.get("tur", 0))][0])
static func final_mi(m: Dictionary) -> bool: return int(m.get("tur", 0)) == TURLAR.size() - 1

# sonuç: skor [ev, dep] (uzatma dahil), pen [ev, dep] ya da []
static func sonuc_yaz(id: String, skor: Array, pen: Array = []):
	var v := veri()
	for ti in v.turlar.size():
		var tur: Dictionary = v.turlar[ti]
		for m in tur.maclar:
			if m.id != id or m.has("kazanan"): continue
			m["skor"] = skor; m["pen"] = pen
			var ev_kazandi: bool = skor[0] > skor[1] or (skor[0] == skor[1] and pen.size() == 2 and pen[0] > pen[1])
			m["kazanan"] = m.ev if ev_kazandi else m.dep
			# tur bittiyse sonraki turun kurası
			if ti + 1 < v.turlar.size() and tur.maclar.all(func(x): return x.has("kazanan")) and (v.turlar[ti + 1].maclar as Array).is_empty():
				var gecen: Array = tur.get("bay", []).duplicate() + tur.maclar.map(func(x): return x.kazanan)
				_kura(v.turlar, ti + 1, gecen)
			Lig.yaz("kupa", v)
			return

static func sampiyon() -> String:
	var f: Dictionary = veri().turlar[TURLAR.size() - 1]
	return str(f.maclar[0].get("kazanan", "")) if not (f.maclar as Array).is_empty() else ""

# hızlı simülasyon: 90 dk (+ uzatma + penaltılar)
static func simule_et(m: Dictionary, rng: RandomNumberGenerator = null) -> Array:
	if rng == null: rng = RandomNumberGenerator.new(); rng.randomize()
	var ge := float(Takimlar.bul(m.ev).get("guc", 70)); var gd := float(Takimlar.bul(m.dep).get("guc", 70))
	var oran := pow(ge / gd, 2.5)
	var a := Lig._poisson(1.2 * oran + 0.15, rng); var b := Lig._poisson(1.2 / oran, rng)
	if a == b:                                          # uzatma
		a += Lig._poisson(0.35 * oran, rng); b += Lig._poisson(0.35 / oran, rng)
	var pen := []
	if a == b:                                          # penaltılar: 5'er atış, sonra ani ölüm (%76 isabet)
		var p := [0, 0]
		for i in 5:
			if rng.randf() < 0.76: p[0] += 1
			if rng.randf() < 0.76: p[1] += 1
		while p[0] == p[1]:
			if rng.randf() < 0.76: p[0] += 1
			if rng.randf() < 0.76: p[1] += 1
		pen = p
	sonuc_yaz(m.id, [a, b], pen)
	return [a, b, pen]
