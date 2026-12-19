# Hava geçişi testi: açık → parçalı → kapalı → çisenti → sağanak; her aşamada değerler ve bir görüntü
extends SceneTree
func _initialize():
	create_timer(400).timeout.connect(func(): quit(1))
	var ar := OS.get_cmdline_user_args(); var k: String = ar[ar.size() - 1]
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.kalite = "orta"
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "ilk_giris": false, "sl": 2500, "son_odul": "", "stadyum": 4}
	ayar.mac = {"tur": "serbest", "hava": "acik", "saat": "gunduz", "rakip_adi": "Sarıgöl FK", "hava_degisim": "degisken",
		"hava_plan": [{"tur": "parcali", "bas": 5, "sure": 6}, {"tur": "kapali", "bas": 13, "sure": 6}, {"tur": "ciseleme", "bas": 21, "sure": 6}, {"tur": "yagmur", "bas": 29, "sure": 6}]}
	var a: Node3D = load("res://ana.tscn").instantiate(); root.add_child(a)
	a.mac.bekle = false
	for i in 30: await process_frame
	var h = a.hava
	for dk in [0.0, 8.0, 16.0, 24.0, 26.0, 36.0]:
		a.mac.sure = dk * a.mac.SURE_DAKIKA_SN
		h._hava_t = 0.0
		for i in 3: await process_frame
		h._gecis()
		print("dk %d tur=%s bulut=%.2f koyu=%.2f yagmur=%.2f islak=%.2f oran=%.2f emit=%s" % [dk, h.tur, h._p.bulut, h._p.koyu, h._p.yagmur, h._p.islak, h._parcacik.amount_ratio if h._parcacik else -1.0, str(h._parcacik.emitting) if h._parcacik else "-"])
		if ar.has("--kare"):
			for i in 25: await process_frame
			await RenderingServer.frame_post_draw
			root.get_viewport().get_texture().get_image().save_jpg(k + "/hava_%02d.jpg" % int(dk), 0.85)
	quit()
