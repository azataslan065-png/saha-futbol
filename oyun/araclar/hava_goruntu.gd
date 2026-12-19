# Hava türleri: her biri için yayın kamerasından bir kare (saat: argüman, varsayılan gunduz) + şimşek anı + kar izleri
# Çalıştırma: xvfb … -s araclar/hava_goruntu.gd -- --oyna <klasör> [tur1,tur2,...] [saat]
extends SceneTree
func _initialize():
	create_timer(1500).timeout.connect(func(): quit(1))
	var arg := OS.get_cmdline_user_args()
	var k: String = arg[1]
	var turler: Array = (arg[2] if arg.size() > 2 else "acik,parcali,kapali,sisli,ciseleme,yagmur,firtina,hafif_kar,kar").split(",")
	var saat: String = arg[3] if arg.size() > 3 else "gunduz"
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "ilk_giris": false, "sl": 2500, "son_odul": ""}
	for tur in turler:
		ayar.mac = {"tur": "serbest", "hava": tur, "saat": saat, "rakip_adi": "Fehimspor FK", "ruzgar": "orta"}
		var a: Node3D = load("res://ana.tscn").instantiate(); root.add_child(a)
		a.mac.bekle = false
		for i in (300 if tur.contains("kar") else 90): await physics_frame
		if tur == "firtina":
			a.isik.simsek(0.9)
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [k, tur, saat], 0.82)
		a.set_process(false)
		a.kamera.global_position = Vector3(-30, 9, 40); a.kamera.look_at(Vector3(20, 14, -40)); a.kamera.fov = 60
		for i in 3: await process_frame
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_jpg("%s/%s_%s_gok.jpg" % [k, tur, saat], 0.82)
		print("KARE ", tur, " → ", a.hava.tur, " rüzgâr %.1f" % a.hava.ruzgar.length())
		a.queue_free()
		for i in 5: await process_frame
	quit()
