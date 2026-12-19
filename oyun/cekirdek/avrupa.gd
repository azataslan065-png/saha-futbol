# Saha Avrupa Kupası (2026-12-19): 16 takım — Süper Lig'in önceki sezon ilk 4'ü (ilk sezonda: kullanıcı davetli +
# gücü en yüksek 3 Süper Lig takımı) ve 12 yabancı kulüp. Fikstür lig fikstürü gibidir: 4 grup × 4 takım, çift devreli
# (6 grup haftası), sonra Çeyrek final, Yarı final ve Final (tek maç, beraberlikte uzatma ve penaltılar).
# Her Avrupa haftası ligin belli bir haftasından sonra oynanır (Saha Kupası haftalarıyla çakışmaz). Kendi marşı,
# teması (gece mavisi + gümüş yıldızlar) ve tekrar geçişi vardır. Kayıt cihazda (Lig.yaz "avrupa"), sezona bağlı.
class_name Avrupa
extends RefCounted

const AD := "Saha Avrupa Kupası"
const GRUP_HAFTALARI := [2, 5, 7, 10, 12, 16]          # lig haftası → grup maç günü 1..6
const ELEMELER := [["Çeyrek final", 20], ["Yarı final", 25], ["Final", 32]]
const GRUPLAR := ["A", "B", "C", "D"]
const RENK := Color(0.02, 0.05, 0.2)
const RENK2 := Color(0.86, 0.9, 1.0)

static func _ayar(): return Engine.get_main_loop().root.get_node("Ayar")

static func katilimcilar_ligden() -> Array:
	var a = _ayar()
	var k = a.profil.get("avrupa_katilim", {})
	if k is Dictionary and int(k.get("sezon", 0)) == Lig.sezon(): return k.takimlar
	# ilk sezon: kullanıcı davetli + Süper Lig'in en güçlü 3 takımı
	var ben := str(a.profil.get("takim", ""))
	var sp: Array = Lig.uyeler("super").filter(func(x): return x != ben)
	sp.sort_custom(func(x, y): return int(Takimlar.bul(x).get("guc", 60)) > int(Takimlar.bul(y).get("guc", 60)))
	var l := ([ben] if ben != "" else []) + sp.slice(0, 4 - (1 if ben != "" else 0))
	return l

# sezon sonunda (Lig.kume_degisimi) Süper Lig'in ilk 4'ü sonraki sezona yazılır
static func katilim_yaz(sezon: int, takimlar: Array):
	var a = _ayar(); a.profil["avrupa_katilim"] = {"sezon": sezon, "takimlar": takimlar.slice(0, 4)}; a.kaydet()

static func veri() -> Dictionary:
	var v = Lig._oku("avrupa", {})
	if not (v is Dictionary) or int(v.get("sezon", 0)) != Lig.sezon() or not v.has("gruplar"):
		v = _yeni(); Lig.yaz("avrupa", v)
	return v

static func _karistir(t: Array, tohum: String) -> Array:
	var r := RandomNumberGenerator.new(); r.seed = hash(tohum)
	var l := t.duplicate()
	for i in range(l.size() - 1, 0, -1):
		var j := r.randi_range(0, i); var x = l[i]; l[i] = l[j]; l[j] = x
	return l

static func _yeni() -> Dictionary:
	var ligden := katilimcilar_ligden()
	var yab: Array = LigVerisi.yabanci_takimlar().map(func(x): return str(x.ad))
	# kura: her gruba 1 Türk takımı + 3 yabancı
	var tr := _karistir(ligden, "avr_tr%d" % Lig.sezon()); var yb := _karistir(yab, "avr_yb%d" % Lig.sezon())
	var gruplar := {}
	for gi in 4:
		var g: Array = [tr[gi] if gi < tr.size() else yb.pop_back()] + [yb[gi * 3], yb[gi * 3 + 1], yb[gi * 3 + 2]]
		gruplar[GRUPLAR[gi]] = g
	var maclar := []
	for gi in 4:
		var g: Array = gruplar[GRUPLAR[gi]]
		var fk := Lig.fikstur(g)                          # lig fikstürüyle aynı yöntem (çift devre, 6 hafta)
		for m in fk:
			maclar.append({"id": "a%s_%s" % [GRUPLAR[gi], m.id], "grup": GRUPLAR[gi], "gun": int(m.hafta), "ev": m.ev, "dep": m.dep,
				"hafta": GRUP_HAFTALARI[int(m.hafta) - 1]})
	var eleme := []
	for i in ELEMELER.size(): eleme.append({"ad": ELEMELER[i][0], "hafta": ELEMELER[i][1], "maclar": []})
	return {"sezon": Lig.sezon(), "gruplar": gruplar, "maclar": maclar, "eleme": eleme}

static func katiliyor(takim: String) -> bool:
	var v := veri()
	for g in v.gruplar: if (v.gruplar[g] as Array).has(takim): return true
	return false

# [takım, O, G, B, M, AG, YG, Av, P]
static func grup_tablosu(g: String) -> Array:
	var v := veri(); var t := {}
	for ad in v.gruplar[g]: t[ad] = [ad, 0, 0, 0, 0, 0, 0, 0, 0]
	for m in v.maclar:
		if m.grup != g or not m.has("skor"): continue
		for x in [[m.ev, int(m.skor[0]), int(m.skor[1])], [m.dep, int(m.skor[1]), int(m.skor[0])]]:
			var r: Array = t[x[0]]
			r[1] += 1; r[5] += x[1]; r[6] += x[2]; r[7] = r[5] - r[6]
			if x[1] > x[2]: r[2] += 1; r[8] += 3
			elif x[1] == x[2]: r[3] += 1; r[8] += 1
			else: r[4] += 1
	var l: Array = t.values()
	l.sort_custom(func(a, b): return a[8] > b[8] or (a[8] == b[8] and (a[7] > b[7] or (a[7] == b[7] and a[5] > b[5]))))
	return l

static func _hafta(takim: String) -> int:
	# kullanıcının oynadığı son lig haftası (ligde olmasa da Kupa ile aynı kural)
	var s := Lig.sonuclar(); var h := 0
	for m in Lig.fikstur():
		if (m.ev == takim or m.dep == takim) and s.has(m.id): h = maxi(h, int(m.hafta))
	return h

static func _tum_maclar() -> Array:
	var v := veri(); var l: Array = v.maclar.duplicate()
	for e in v.eleme: l += e.maclar
	return l

static func acik_maclar(takim: String) -> Array:
	var hf := _hafta(takim)
	return _tum_maclar().filter(func(m): return int(m.hafta) <= hf and not m.has("skor"))

static func siradaki(takim: String) -> Dictionary:
	for m in acik_maclar(takim):
		if m.ev == takim or m.dep == takim: return m
	return {}

static func diger_maclar(takim: String) -> Array:
	return acik_maclar(takim).filter(func(m): return m.ev != takim and m.dep != takim)

static func eleme_mi(m: Dictionary) -> bool: return str(m.get("id", "")).begins_with("e")
static func final_mi(m: Dictionary) -> bool: return str(m.get("id", "")).begins_with("e2_")
static func tur_adi(m: Dictionary) -> String:
	if eleme_mi(m): return str(ELEMELER[int(str(m.id).substr(1, 1))][0])
	return "%s Grubu · %d. maç" % [m.grup, int(m.gun)]

static func sonuc_yaz(id: String, skor: Array, pen: Array = []):
	var v := veri()
	var bulundu := false
	for m in v.maclar:
		if m.id == id and not m.has("skor"): m["skor"] = skor; bulundu = true
	for ei in v.eleme.size():
		for m in v.eleme[ei].maclar:
			if m.id == id and not m.has("skor"):
				m["skor"] = skor; m["pen"] = pen; bulundu = true
				var ev_k: bool = skor[0] > skor[1] or (skor[0] == skor[1] and pen.size() == 2 and pen[0] > pen[1])
				m["kazanan"] = m.ev if ev_k else m.dep
	if not bulundu: return
	Lig.yaz("avrupa", v)
	_ilerle()

# gruplar bitince çeyrek final eşleşmeleri (A1-B2, B1-A2, C1-D2, D1-C2); her eleme turu bitince sonraki
static func _ilerle():
	var v := veri()
	var e: Array = v.eleme
	if (e[0].maclar as Array).is_empty() and v.maclar.all(func(m): return m.has("skor")):
		var t := {}
		for g in GRUPLAR: t[g] = grup_tablosu(g)
		var cift := [[t.A[0][0], t.B[1][0]], [t.B[0][0], t.A[1][0]], [t.C[0][0], t.D[1][0]], [t.D[0][0], t.C[1][0]]]
		for i in cift.size(): e[0].maclar.append({"id": "e0_%d" % i, "ev": cift[i][0], "dep": cift[i][1], "hafta": e[0].hafta})
	for ti in range(0, e.size() - 1):
		var tur: Array = e[ti].maclar
		if tur.is_empty() or not tur.all(func(m): return m.has("kazanan")) or not (e[ti + 1].maclar as Array).is_empty(): continue
		var k: Array = tur.map(func(m): return m.kazanan)
		for i in range(0, k.size() - 1, 2): e[ti + 1].maclar.append({"id": "e%d_%d" % [ti + 1, i / 2], "ev": k[i], "dep": k[i + 1], "hafta": e[ti + 1].hafta})
	Lig.yaz("avrupa", v)

static func sampiyon() -> String:
	var f: Array = veri().eleme[ELEMELER.size() - 1].maclar
	return str(f[0].get("kazanan", "")) if not f.is_empty() else ""

static func simule_et(m: Dictionary, rng: RandomNumberGenerator = null) -> Array:
	if rng == null: rng = RandomNumberGenerator.new(); rng.randomize()
	var ge := float(Takimlar.bul(m.ev).get("guc", 70)); var gd := float(Takimlar.bul(m.dep).get("guc", 70))
	var oran := pow(ge / gd, 2.5)
	var a := Lig._poisson(1.2 * oran + 0.15, rng); var b := Lig._poisson(1.2 / oran, rng)
	var pen := []
	if eleme_mi(m) and a == b:
		a += Lig._poisson(0.35 * oran, rng); b += Lig._poisson(0.35 / oran, rng)
		if a == b:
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

# kullanıcının oynamadığı Avrupa maçları sezon ilerledikçe kendiliğinden (tohumlu) simüle edilir: haftası gelen,
# kullanıcının takımının olmadığı maçlar Lig sayfası açılınca sonuçlanır
static func gecmisi_simule(takim: String):
	var hf := _hafta(takim)
	for m in _tum_maclar():
		if m.has("skor") or int(m.hafta) > hf: continue
		if m.ev == takim or m.dep == takim: continue
		var r := RandomNumberGenerator.new(); r.seed = hash("avr|%d|%s" % [Lig.sezon(), m.id])
		simule_et(m, r)
	# kullanıcı elendiyse / katılmıyorsa sonraki turlar da kendiliğinden
	if not _tum_maclar().any(func(m): return not m.has("skor") and (m.ev == takim or m.dep == takim)):
		for i in 3:
			for m in _tum_maclar():
				if not m.has("skor") and int(m.hafta) <= hf:
					var r2 := RandomNumberGenerator.new(); r2.seed = hash("avr|%d|%s" % [Lig.sezon(), m.id]); simule_et(m, r2)
