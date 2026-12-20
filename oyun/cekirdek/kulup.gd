# Kulüp olaylarını tek yerden işler (2026-12-20): maç sonu (ezeli rakip, taraftar memnuniyeti, kulüp tarihi/müze,
# finans defteri, milli takım arası) ve sezon sonu (müze arşivi, memnuniyet, yönetim kurulu, kamp).
class_name Kulup
extends RefCounted

static func _ayar(): return Engine.get_main_loop().root.get_node("Ayar")

# Kullanıcının kendi takımıyla oynadığı tek kişilik maçın sonu. Notlar döner (maç sonu ekranında gösterilir).
static func mac_sonu(m, a) -> Array:
	var tur := str(_ayar().mac.get("tur", ""))
	if tur == "serbest" and bool(_ayar().mac.get("hazirlik", false)): tur = "hazirlik"
	if not tur in ["lig", "kupa", "avrupa", "serbest", "hazirlik"]: return []
	var b: int = a.biz()
	var rakip: String = a.takim_adi(-b)
	var attik := int(m.skor[b]); var yedik := int(m.skor[-b])
	var pen: Array = m.penalti
	var elendi := false
	if tur == "kupa" or (tur == "avrupa" and bool(_ayar().mac.get("eleme", false))):
		var kazandi: bool = attik > yedik or (attik == yedik and pen.size() == 2 and ((pen[0] > pen[1]) == (b == 1)))
		elendi = not kazandi
	var ev: bool = a.ev_sahibi_adi() == str(_ayar().profil.get("takim", ""))
	var notlar := []
	if tur in ["lig", "kupa", "avrupa"]: notlar.append_array(Rakiplik.mac_sonu(rakip, attik, yedik, tur))
	notlar.append_array(Memnuniyet.mac_sonu(tur, attik, yedik, ev, rakip, elendi))
	if tur in ["lig", "kupa", "avrupa", "hazirlik"]: notlar.append_array(Muze.mac_isle(m, a, tur, rakip, attik, yedik))
	var kazandi: bool = attik > yedik or (attik == yedik and pen.size() == 2 and ((pen[0] > pen[1]) == (b == 1)))
	if tur == "hazirlik": notlar.append_array(Kamp.mac_sonu(kazandi))
	if tur in ["lig", "kupa", "avrupa"]: Kamp.resmi_mac_oynandi()
	# hakem: kart ve tartışmalı karar istatistiği, haber, taraftar tepkisi
	var hk := str(m.hakem.get("ad", ""))
	if hk != "":
		var kart := 0
		for e in m.olaylar: if e[1] in ["sari", "kirmizi", "ikinci_sari"]: kart += 1
		HakemKadrosu.mac_sonu(hk, kart, int(m.tartisma))
		for e in m.olaylar:
			if e[1] != "tartismali": continue
			var aleyhe: bool = e[2] == b
			notlar.append("Tartışmalı karar (%d'): hakem %s ceza sahasındaki faulde penaltı vermedi%s." % [int(e[0]), hk, " — aleyhine" if aleyhe else " — lehine"])
			Haberler.kulup("Hakem kararı tartışma yarattı", "%s – %s maçında %d. dakikada %s, ceza sahasındaki pozisyonda penaltı vermedi. %s" % [a.takim_adi(1), a.takim_adi(-1), int(e[0]), hk,
				"Kulüp hakem raporuna itiraz etti." if aleyhe else "Rakip kulüp karara tepki gösterdi."])
			if aleyhe: Memnuniyet.degistir(-2.0, "hakemin tartışmalı kararı", false)
	# lig haftası: milli ara, yönetim kurulunun ara dönem toplantısı
	if tur == "lig":
		var fid := str(_ayar().mac.get("fikstur_id", ""))
		var hafta := 0
		for f in Lig.fikstur(): if str(f.id) == fid: hafta = int(f.get("hafta", 0))
		notlar.append_array(Milli.lig_haftasi_bitti(hafta))
		if hafta == 17: Finans.ara_toplanti()
	_ayar().kaydet()
	return notlar

# Sezon sonu: yeni sezon başlamadan (biten sezonun tablosuyla) çağrılır. Notlar döner.
static func sezon_sonu(sira: int, kademe: String) -> Array:
	var notlar := []
	var tablo := Lig.tablo()
	var ben := str(_ayar().profil.get("takim", ""))
	var ks := ""
	if Kupa.sampiyon() == ben: ks = "Şampiyon"
	elif Kupa.sampiyon() != "": ks = "Elendi"
	var asn := ""
	if Avrupa.katilimcilar_ligden().has(ben): asn = "Şampiyon" if Avrupa.sampiyon() == ben else "Katıldı"
	Muze.sezon_arsivle(sira, kademe, tablo, ks, asn)
	# taraftar: sezonun genel sonucu
	var hedef_sinir: int = Kariyer.HEDEFLER[Kariyer.hedef()][1]
	if sira == 1: Memnuniyet.degistir(20.0 if kademe == "super" else 14.0, "şampiyonluk", false); notlar.append("Şampiyonluk taraftarı coşturdu.")
	elif sira <= hedef_sinir: Memnuniyet.degistir(8.0, "sezon hedefi tuttu", false)
	else: Memnuniyet.degistir(-10.0, "sezon hedefi tutmadı", false)
	if kademe == "super" and sira > tablo.size() - Lig.DUSME: Memnuniyet.degistir(-25.0, "küme düştü", false); notlar.append("Küme düşmek taraftarı yıktı.")
	if kademe == "bir" and sira <= Lig.DUSME: Memnuniyet.degistir(20.0, "Süper Lig'e yükseldi", false)
	_ayar().kaydet()
	return notlar
