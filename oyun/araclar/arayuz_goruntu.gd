extends SceneTree
# Giriş ekranı ve ana menü sekmelerinin ekran görüntüleri
func _kaydet(k: String, ad: String):
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/" + ad + ".jpg", 0.86)

func _initialize():
	create_timer(400).timeout.connect(func(): quit(1))
	var k: String = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "ilk_giris": false, "sl": 2500, "son_odul": ""}
	var g: Node3D = load("res://giris.tscn").instantiate(); root.add_child(g)
	for i in 150: await process_frame
	await _kaydet(k, "giris")
	g._takim_sec()
	await _kaydet(k, "giris_takim")
	g._katman.queue_free()
	g._gunluk_odul()
	await _kaydet(k, "giris_odul")
	g.queue_free()
	if OS.get_cmdline_user_args().has("--yalniz_menu"): pass
	var m: Node3D = load("res://menu.tscn").instantiate(); root.add_child(m)
	for i in 40: await process_frame
	for s in ["ana", "lig", "arkadas", "takim", "antrenman", "ayarlar"]:
		m.sec(s)
		await _kaydet(k, "menu_" + s)
	m._transfer(); await _kaydet(k, "menu_transfer")
	m._sponsorlar(); await _kaydet(k, "menu_sponsor")
	m._forma_duzenle(); await _kaydet(k, "menu_forma")
	m._uzmanlar(); await _kaydet(k, "menu_uzman")
	quit()
