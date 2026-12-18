extends SceneTree
func _kaydet(k: String, ad: String):
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/" + ad + ".jpg", 0.86)
func _initialize():
	create_timer(300).timeout.connect(func(): quit(1))
	var k: String = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "ilk_giris": false, "sl": 2500, "son_odul": ""}
	ayar.dugme_yerlesim = {}
	var m: Node3D = load("res://menu.tscn").instantiate(); root.add_child(m)
	for i in 40: await process_frame
	m.sec("ayarlar")
	m._yerlesim_duzenle()
	await process_frame
	var dk = m.find_children("*", "Control", true, false).filter(func(x): return x.get("duzen_modu") == true)[0]
	var s: Vector2 = dk.get_viewport_rect().size
	var bas := s - Vector2(150, 150)          # ŞUT merkezi
	var e := InputEventScreenTouch.new(); e.index = 0; e.pressed = true; e.position = bas; dk._input(e)
	var d := InputEventScreenDrag.new(); d.index = 0; d.position = bas + Vector2(-120, -40); dk._input(d)
	e = InputEventScreenTouch.new(); e.index = 0; e.pressed = false; e.position = bas + Vector2(-120, -40); dk._input(e)
	dk.duzen_olcek("sut", 1.3)
	print("YERLESIM ", ayar.dugme_yerlesim)
	await _kaydet(k, "yerlesim_duzen")
	quit()
