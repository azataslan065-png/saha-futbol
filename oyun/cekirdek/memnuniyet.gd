# Taraftar memnuniyeti (2026-12-20) — 0–100, başlangıç 60. İyisiyle kötüsüyle:
#  Neler etkiler: maç sonucu (derbide iki kat, farklı skorlar ve seriler ayrıca), bilet ve mağaza fiyatları, kupadan elenme /
#  kupa kazanma, şampiyonluk, küme düşme / yükselme, sezon hedefi, yıldız oyuncu satışı ya da yıldız transferi, basın
#  toplantısındaki sözler, stadyum büyütme. Her maç değer 60'a doğru biraz yaklaşır (tepkiler zamanla yatışır).
#  Durumlar ve etkileri:
#   90+ Efsanevi destek — tribün tıklım tıklım (+%12 doluluk), mağaza satışı +%30, her iç saha maçında koreografi, takım morali her maç artar, yönetim güveni artar
#   75+ Coşkulu        — doluluk +%8, mağaza +%15, tribün daha gürültülü ve bayraklı, moral artar
#   55+ Memnun         — normal
#   40+ Kararsız       — doluluk −%5, tribün sessizleşir
#   25+ Huzursuz       — doluluk −%15, mağaza −%15, iç sahada gol yiyince ıslık ve yuhalama, sosyal medyada eleştiri, moral düşer
#   12+ Protesto       — doluluk −%30, mağaza −%35, tribünde protesto pankartı ve beyaz mendiller, yönetim güveni her maç düşer
#   <12 Boykot         — taraftar stada gelmiyor (doluluk ×0,3), mağaza neredeyse satmıyor, yönetim güveni hızla düşer
# Kayıt: Ayar.profil.taraftar {deger, gecmis: [{t, d, neden, deger}], seri}
class_name Memnuniyet
extends RefCounted

const DURUMLAR := [
	[90, "Efsanevi destek", Color(0.2, 0.9, 0.45), "Tribünler tıklım tıklım, her iç saha maçında koreografi var."],
	[75, "Coşkulu", Color(0.45, 0.85, 0.35), "Taraftar takıma inanıyor; tribün gürültülü ve bayraklı."],
	[55, "Memnun", Color(0.75, 0.82, 0.4), "Taraftar genel olarak memnun."],
	[40, "Kararsız", Color(0.95, 0.75, 0.25), "Taraftar kararsız; tribün sessizleşmeye başladı."],
	[25, "Huzursuz", Color(0.98, 0.5, 0.2), "Huzursuzluk var: iç sahada gol yiyince ıslıklar yükseliyor."],
	[12, "Protesto", Color(0.95, 0.25, 0.2), "Tribünde protesto pankartları ve beyaz mendiller."],
	[0, "Boykot", Color(0.7, 0.1, 0.12), "Taraftar maçları boykot ediyor, tribünler boş."]]

static func _ayar(): return Engine.get_main_loop().root.get_node("Ayar")

static func veri() -> Dictionary:
	var a = _ayar()
	var t = a.profil.get("taraftar")
	if not (t is Dictionary):
		t = {"deger": 60.0, "gecmis": [], "seri": 0}
		a.profil["taraftar"] = t
	return t

static func deger() -> float: return clampf(float(veri().deger), 0.0, 100.0)

static func durum(d := -1.0) -> Array:
	var v := deger() if d < 0.0 else d
	for x in DURUMLAR: if v >= float(x[0]): return x
	return DURUMLAR[DURUMLAR.size() - 1]

static func degistir(d: float, neden: String, kaydet := true):
	if absf(d) < 0.05: return
	var t := veri()
	var once := deger()
	t["deger"] = clampf(once + d, 0.0, 100.0)
	var g: Array = t.get("gecmis", [])
	g.push_front({"t": int(Time.get_unix_time_from_system()), "d": snappedf(d, 0.1), "neden": neden, "deger": snappedf(float(t.deger), 0.1)})
	t["gecmis"] = g.slice(0, 40)
	# durum değişince haber
	var d0: Array = durum(once); var d1: Array = durum(float(t.deger))
	if d0[1] != d1[1]:
		var takim := str(_ayar().profil.get("takim", ""))
		if float(t.deger) > once: Haberler.kulup("%s taraftarı: %s" % [takim, d1[1]], d1[3])
		else: Haberler.kulup("%s tribünlerinde %s" % [takim, str(d1[1]).to_lower()], d1[3])
	if kaydet: _ayar().kaydet()

# ── etkiler ──
static func doluluk_carpani() -> float:
	var v := deger()
	if v < 12.0: return 0.3
	if v < 25.0: return 0.7
	if v < 40.0: return 0.85
	if v < 55.0: return 0.95
	if v < 75.0: return 1.0
	return 1.08 if v < 90.0 else 1.12
static func magaza_carpani() -> float:
	var v := deger()
	if v < 12.0: return 0.1
	if v < 25.0: return 0.65
	if v < 40.0: return 0.85
	if v < 75.0: return 1.0
	return 1.15 if v < 90.0 else 1.3
static func cosku_carpani() -> float: return lerpf(0.55, 1.25, deger() / 100.0)
static func protesto() -> bool: return deger() < 25.0
static func islik() -> bool: return deger() < 40.0
static func her_mac_koreo() -> bool: return deger() >= 90.0

# Maç sonu (kullanıcının resmî maçı ya da hazırlık maçı): memnuniyet değişir, moral ve yönetim güvenine etkisi; notlar döner
static func mac_sonu(tur: String, attik: int, yedik: int, ev: bool, rakip: String, elendi := false) -> Array:
	var t := veri(); var once := deger(); var notlar := []
	var derbi := Rakiplik.derbi_mi(rakip)
	var c := 2.0 if derbi else 1.0
	if tur in ["serbest", "hazirlik"]: c = 0.35
	var fark := attik - yedik
	var d := 0.0; var neden := []
	if fark > 0: d += 3.0 * c; neden.append("derbi galibiyeti" if derbi else "galibiyet")
	elif fark == 0: d += -1.0 * c; neden.append("derbide beraberlik" if derbi else "beraberlik")
	else: d += -4.0 * c; neden.append("derbi yenilgisi" if derbi else "mağlubiyet")
	if fark >= 3: d += 2.0 * c; neden.append("farklı skor")
	if fark <= -3: d -= 3.0 * c; neden.append("ağır yenilgi")
	# seri
	var s := int(t.get("seri", 0))
	if tur in ["lig", "kupa", "avrupa"]:
		s = (maxi(s, 0) + 1) if fark > 0 else ((mini(s, 0) - 1) if fark < 0 else 0)
		t["seri"] = s
		if s >= 3: d += 1.5; neden.append("%d maçlık galibiyet serisi" % s)
		if s <= -3: d -= 2.0; neden.append("%d maçtır kazanılamıyor" % -s)
	if elendi: d -= 5.0; neden.append("kupadan elendi")
	# iç saha: fiyatlar
	if ev and tur in ["lig", "kupa", "avrupa"]:
		var b := Tesis.fiyat("bilet")
		if b > 250: d -= clampf((b - 250) / 120.0, 0.0, 2.5); neden.append("pahalı bilet")
		elif b < 110: d += 0.8; neden.append("ucuz bilet")
		var oran := 0.0; var n := 0
		for u in Tesis.URUNLER:
			oran += float(Tesis.fiyat(u)) / float(Tesis.URUNLER[u].fiyat); n += 1
		if n > 0 and oran / n > 1.6: d -= 1.0; neden.append("pahalı forma ve atkı")
	# yatışma: 60'a doğru
	d += (60.0 - once) * 0.03
	degistir(d, ", ".join(neden), false)
	var son := deger()
	notlar.append("Taraftar memnuniyeti: %d → %d (%s) · %s" % [roundi(once), roundi(son), ", ".join(neden), durum()[1]])
	# moral ve yönetim güveni
	var a = _ayar()
	var moral := int(a.profil.get("moral", 50))
	if son >= 75.0: moral += 2
	elif son < 25.0: moral -= 3
	elif son < 40.0: moral -= 1
	if derbi: moral += 6 if fark > 0 else (-6 if fark < 0 else 0)
	a.profil["moral"] = clampi(moral, 0, 100)
	if tur in ["lig", "kupa", "avrupa"]:
		var td := Kariyer.td()
		var g := 0
		if son < 12.0: g = -4
		elif son < 25.0: g = -2
		elif son >= 90.0: g = 1
		if g != 0 and not Kariyer.kovuldu():
			td["guven"] = clampi(int(td.get("guven", 60)) + g, 0, 100)
			notlar.append("Taraftarın tepkisi yönetimi etkiledi: güven %+d" % g)
	a.kaydet()
	return notlar

# Transfer: yıldız (kadronun en iyi 3'ü düzeyinde) satmak taraftarı kızdırır, yıldız almak sevindirir
static func transfer(o: Dictionary, satis: bool):
	var gl: Array = Kadro.kullanici().map(func(x): return int(x.guc))
	gl.sort(); gl.reverse()
	var esik: int = gl[mini(2, gl.size() - 1)] if not gl.is_empty() else 99
	if int(o.get("guc", 0)) < esik: return
	if satis: degistir(-8.0, "yıldız oyuncu %s %s satıldı" % [o.get("ad", ""), o.get("soyad", "")])
	else: degistir(5.0, "yıldız transfer %s %s" % [o.get("ad", ""), o.get("soyad", "")])
