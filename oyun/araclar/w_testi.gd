# W4–W8 mantık testi: pazarlık turları, menajer, transfer dönemi, finans (bütçe/tavan/kredi), yönetim kurulu, kamp, milli ara, hakem
extends SceneTree
func _initialize():
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "takim": "Azatspor FK", "sl": 60000, "stadyum": 3, "lig_sezon": 1}
	var P = load("res://cekirdek/pazarlik.gd"); var F = load("res://cekirdek/finans.gd"); var K = load("res://cekirdek/kamp.gd")
	var M = load("res://cekirdek/milli.gd"); var H = load("res://cekirdek/hakem_kadrosu.gd"); var KD = load("res://cekirdek/kadro.gd")
	print("dönem: ", P.donem())
	var o: Dictionary = KD.piyasa()[0]
	var an := "%s-%s-%s" % [Time.get_date_string_from_system(), o.ad, o.soyad]
	print("oyuncu %s %s güç %d fiyat %d madde %d kulüp %s menajer %s" % [o.ad, o.soyad, int(o.guc), P.fiyat(o), P.madde(o), P.kulup_tipi(o), P.menajer(o)])
	for oran in [0.7, 0.8, 0.9]:
		var r: Array = P.teklif(an, o, int(P.fiyat(o) * oran / 100.0) * 100)
		print("  teklif yüzde %d → %s (%d) %s" % [int(oran * 100), r[0], r[1], r[2]])
		if r[0] != "karsi": break
	print("menajer isteği: ", P.menajer_istegi(o))
	var f: Dictionary = F.veri()
	print("bütçe %d tavan %d maaş %d hava %.0f toplantı bekliyor %s" % [F.kalan_butce(), F.tavan(), F.maas_kullanim(), F.kurul_havasi(), F.toplanti_bekliyor()])
	print("toplantı: ", F.toplanti_yap("butce"), " → bütçe ", F.kalan_butce())
	print("uygunluk (çok pahalı): ", F.transfer_uygun(999999, 5, 3))
	print("kredi: '", F.kredi_al(0), "' kasa ", ayar.profil.sl, " taksit ", F.taksit(), " kalan ", F.kredi().get("kalan"))
	print("kamp seçilebilir: ", K.secilebilir(), " · seç: '", K.sec("antalya"), "' form ", K.form_carpani(), " sıradaki ", K.siradaki_mac())
	print("  yarı final kazandı: ", K.mac_sonu(true), " → ", K.siradaki_mac())
	print("  final kazandı: ", K.mac_sonu(true))
	print("milli: ", M.lig_haftasi_bitti(6))
	print("milli tekrar (işlenmiş): ", M.lig_haftasi_bitti(6))
	var h: Dictionary = H.ata("lig123", false); print("hakem: ", H.tarif(h), " · büyük maç: ", H.tarif(H.ata("lig123", true)))
	quit()
