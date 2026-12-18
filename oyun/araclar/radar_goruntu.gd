extends SceneTree
func _initialize():
	create_timer(300).timeout.connect(func(): quit(1))
	var k: String = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "ilk_giris": false, "sl": 2500, "son_odul": ""}
	ayar.mac = {"tur": "serbest", "hava": "gunesli", "saat": "gunduz", "rakip_adi": "DEP"}
	var a: Node3D = load("res://ana.tscn").instantiate(); root.add_child(a)
	for i in 30: await physics_frame
	if a.mac.bekle: a.mac.bekle = false
	for i in 240: await physics_frame
	a.dokunmatik.kenar = Vector4(48, 0, 0, 0); a.dokunmatik._kenar_t = 999.0
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/mac_radar_centik.jpg", 0.86)
	quit()
