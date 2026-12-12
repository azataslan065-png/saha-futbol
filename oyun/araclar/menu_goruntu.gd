extends SceneTree
func _initialize():
	create_timer(300).timeout.connect(func(): quit(1))
	var k: String = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	var ana: Node3D = load("res://ana.tscn").instantiate(); root.add_child(ana)
	for i in 30: await process_frame
	ana.menu.ac(false)
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/menu_ana.jpg", 0.88)
	ana.menu._degisiklik_menu()
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/menu_degisiklik.jpg", 0.88)
	ana.menu._taktik_menu()
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/menu_taktik.jpg", 0.88)
	ana.menu.kapat()
	# oyun içi: pas oku ve sırt numaraları (yakın kamera)
	ana.kamera_turu = "yakin"
	ana.mac._pas(ana.mac.kontrol, Vector3(1, 0, 0.3), "yer")
	for i in 12: await physics_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/oyun_yakin.jpg", 0.88)
	quit()
