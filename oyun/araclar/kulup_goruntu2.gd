# Kulüp yönetimi sayfası, yönetim kurulu penceresi ve pazarlık penceresi görüntüsü
extends SceneTree
func _kaydet(k: String, ad: String):
	for i in 12: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/" + ad + ".jpg", 0.86)
func _initialize():
	create_timer(300).timeout.connect(func(): quit(1))
	var ar := OS.get_cmdline_user_args(); var k: String = ar[ar.size() - 1]
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "takim_bilgi": {"kisa": "AZA", "forma": "c8141a", "sort": "ffffff"}, "ilk_giris": false, "sl": 48500, "son_odul": "", "stadyum": 3, "lig_sezon": 2,
		"milli": {"islenen": [], "gecmis": [{"sezon": 1, "hafta": 21, "rakip": "Portekiz", "skor": [2, 1], "cagrilanlar": ["Burak Yıldız", "Kerem Aydın"], "sakat": ["Kerem Aydın"], "golcu": "Burak Yıldız"}]},
		"hakem_ist": {"Hüseyin Arslan": {"mac": 3, "kart": 17, "tartisma": 0}, "Erdal Kocabaş": {"mac": 2, "kart": 7, "tartisma": 2}}}
	var F = load("res://cekirdek/finans.gd")
	F.yaz("Bilet", 1840); F.yaz("Mağaza", 620); F.yaz("Sponsor", 900); F.yaz("Maaşlar", -74); F.yaz("Transfer: Ege Ünal", -15600); F.yaz("Kamp: Antalya, Belek", -3000)
	DirAccess.remove_absolute("user://yarim_mac.json")
	var mn: Node = load("res://menu.tscn").instantiate(); root.add_child(mn)
	for i in 30: await process_frame
	mn.sec("ana"); await _kaydet(k, "kulup_ana12")
	mn._kulup_sayfasi(); await _kaydet(k, "yonetim_kurulu")
	for c in mn.get_children(): if c is CanvasLayer and c.layer == 80: c.queue_free()
	await _kaydet(k, "kulup_sayfa")
	mn.sec("ana"); mn._transfer()
	var KD = load("res://cekirdek/kadro.gd")
	var o: Dictionary = KD.piyasa()[1]
	var an := "%s-%s-%s" % [Time.get_date_string_from_system(), o.ad, o.soyad]
	load("res://cekirdek/pazarlik.gd").teklif(an, o, int(KD.fiyat(o) * 0.72 / 100.0) * 100)
	mn._pazarlik_penceresi(o, an); await _kaydet(k, "pazarlik")
	print("KARE")
	quit()
