# Taraftar ve Müze sayfaları: örnek veriyle görüntü (memnuniyet, ezeli rakip geçmişi, kupalar, arşiv, rekorlar, efsaneler)
extends SceneTree
func _kaydet(k: String, ad: String):
	for i in 12: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/" + ad + ".jpg", 0.86)
func _initialize():
	create_timer(300).timeout.connect(func(): quit(1))
	var ar := OS.get_cmdline_user_args(); var k: String = ar[ar.size() - 1]
	var deger := 18.0
	for x in ar: if x.begins_with("--memnun="): deger = float(x.trim_prefix("--memnun="))
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "takim_bilgi": {"kisa": "AZA", "forma": "c8141a", "sort": "ffffff"}, "ilk_giris": false, "sl": 9500, "son_odul": "", "stadyum": 4, "lig_sezon": 4,
		"taraftar": {"deger": deger, "seri": -3, "gecmis": [
			{"t": 1766190000, "d": -9.5, "neden": "derbi yenilgisi, ağır yenilgi, 3 maçtır kazanılamıyor", "deger": deger},
			{"t": 1766180000, "d": -8.0, "neden": "yıldız oyuncu Emre Kaya satıldı", "deger": deger + 9.5},
			{"t": 1766170000, "d": -1.6, "neden": "beraberlik, pahalı bilet", "deger": deger + 17.5},
			{"t": 1766160000, "d": 4.5, "neden": "basın toplantısındaki sözler", "deger": deger + 19.1}]},
		"muze": {"kupalar": [{"tur": "lig", "sezon": 2, "ad": "Saha Süper Lig şampiyonluğu"}, {"tur": "kupa", "sezon": 3, "ad": "Saha Kupası"}, {"tur": "hazirlik", "sezon": 3, "ad": "Hazırlık turnuvası"}],
			"arsiv": [{"sezon": 1, "lig": "Saha Süper Lig", "sira": 5, "puan": 58, "g": 17, "b": 7, "m": 10, "kupa": "Elendi", "avrupa": "Katıldı", "golcu": "Burak Yıldız (14)"},
				{"sezon": 2, "lig": "Saha Süper Lig", "sira": 1, "puan": 79, "g": 24, "b": 7, "m": 3, "kupa": "Elendi", "avrupa": "", "golcu": "Burak Yıldız (22)"},
				{"sezon": 3, "lig": "Saha Süper Lig", "sira": 3, "puan": 66, "g": 20, "b": 6, "m": 8, "kupa": "Şampiyon", "avrupa": "Katıldı", "golcu": "Kerem Aydın (17)"}],
			"rekor": {"farkli_g": {"attik": 6, "yedik": 0, "rakip": "Fehimspor FK", "sezon": 2, "deger": 6}, "agir_m": {"attik": 0, "yedik": 4, "rakip": "Sarıgöl FK", "sezon": 1, "deger": 4},
				"gollu": {"attik": 5, "yedik": 4, "rakip": "Ilgazdağ Spor", "sezon": 3, "deger": 9}, "yenilmezlik": {"sezon": 2, "deger": 19}, "galibiyet_seri": {"sezon": 2, "deger": 9},
				"sezon_puan": {"sezon": 2, "deger": 79}, "sezon_gol": {"sezon": 2, "deger": 74}, "tek_mac_gol": {"oyuncu": "Burak Yıldız", "rakip": "Fehimspor FK", "sezon": 2, "deger": 4}},
			"oyuncular": {"Burak Yıldız": {"mac": 98, "gol": 53, "asist": 12, "adam": 19}, "Kerem Aydın": {"mac": 87, "gol": 31, "asist": 22, "adam": 11}, "Mert Kaya": {"mac": 102, "gol": 4, "asist": 9, "adam": 6}, "Onur Şahin": {"mac": 76, "gol": 12, "asist": 27, "adam": 8}},
			"toplam": {"mac": 118, "g": 66, "b": 23, "m": 29, "a": 214, "y": 121}, "kurulus": 1}}
	ayar.mac = {"tur": "lig", "hava": "acik", "saat": "gunduz", "rakip_adi": "Fehimspor FK", "ev_sahibi": true}
	var R = load("res://cekirdek/rakiplik.gd")
	var rv: Dictionary = R.veri()
	rv.merge({"g": 5, "b": 2, "m": 4, "attik": 17, "yedik": 15, "maclar": [{"sezon": 4, "tur": "lig", "attik": 0, "yedik": 3}, {"sezon": 3, "tur": "lig", "attik": 2, "yedik": 2}, {"sezon": 3, "tur": "kupa", "attik": 3, "yedik": 1}],
		"en_buyuk": {"sezon": 2, "attik": 4, "yedik": 0}, "en_agir": {"sezon": 4, "attik": 0, "yedik": 3}}, true)
	rm_yarim()
	var mn: Node = load("res://menu.tscn").instantiate(); root.add_child(mn)
	for i in 30: await process_frame
	mn.sec("ana"); await _kaydet(k, "kulup_ana")
	mn._taraftar_sayfasi(); await _kaydet(k, "taraftar")
	mn._muze_sayfasi(); await _kaydet(k, "muze")
	print("KARE ", rv.ad)
	quit()
func rm_yarim(): DirAccess.remove_absolute("user://yarim_mac.json")
