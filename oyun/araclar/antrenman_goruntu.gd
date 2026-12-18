extends SceneTree
func _kaydet(k: String, ad: String, n := 6):
	for i in n: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/" + ad + ".jpg", 0.86)
func _initialize():
	create_timer(500).timeout.connect(func(): quit(1))
	var k: String = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "ilk_giris": false, "sl": 2500, "son_odul": ""}
	var m: Node3D = load("res://menu.tscn").instantiate(); root.add_child(m)
	for i in 40: await process_frame
	m.sec("antrenman"); await _kaydet(k, "menu_antrenman")
	for n in m.find_children("*", "ScrollContainer", true, false): (n as ScrollContainer).scroll_vertical = 4000
	await _kaydet(k, "menu_antrenman2")
	m.queue_free(); await process_frame
	for mod in ["kapi_avi", "penalti_kurtarma", "kafa", "kontrol"]:
		ayar.mac = {"tur": "antrenman", "mod": mod, "hava": "gunesli", "saat": "gunduz"}
		var a: Node3D = load("res://ana.tscn").instantiate(); root.add_child(a)
		var bekle: int = {"kapi_avi": 60, "penalti_kurtarma": 70, "kafa": 52, "kontrol": 90}[mod]
		for i in bekle: await physics_frame
		await _kaydet(k, "ant_" + mod, 2)
		a.queue_free()
		for c in root.get_children():
			if c is CanvasLayer: c.queue_free()
		for i in 4: await process_frame
	quit()
