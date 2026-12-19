# Takım kurma (Z19): logo yükleme, logo/forma renkleri, forma önizlemesi, ayrıntılı renk seçici
extends SceneTree
func _kaydet(k: String, ad: String):
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/" + ad + ".jpg", 0.88)
func _initialize():
	create_timer(200).timeout.connect(func(): quit(1))
	var k: String = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "ilk_giris": false, "sl": 5000, "son_odul": "",
		"takim_bilgi": {"kisa": "AZA", "forma": "1a3fcc", "sort": "ffffff", "logo1": "f5c518", "logo2": "0b1f4d"}}
	var m: Node = load("res://menu.tscn").instantiate(); root.add_child(m)
	for i in 30: await process_frame
	m._takim_kur()
	for i in 8: await process_frame
	await _kaydet(k, "z19_1")
	# test logosu: renkli daire
	var im := Image.create(400, 300, false, Image.FORMAT_RGBA8); im.fill(Color(0, 0, 0, 0))
	for y in 300:
		for x in 400:
			var d := Vector2(x - 200, y - 150).length()
			if d < 120: im.set_pixel(x, y, Color(0.95, 0.75, 0.1) if d > 95 else (Color(0.1, 0.2, 0.6) if (x / 30 + y / 30) % 2 == 0 else Color(0.9, 0.9, 0.95)))
	im.save_png("user://test_logo.png")
	m._logo_yukle("user://test_logo.png")
	for i in 8: await process_frame
	await _kaydet(k, "z19_2")
	m._renk_sec("Forma", "1a3fcc", func(c): print("seçilen ", c))
	for i in 10: await process_frame
	await _kaydet(k, "z19_3")
	print("KARE")
	quit()
