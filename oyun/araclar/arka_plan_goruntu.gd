# Arka plan teması: giriş ekranı ve ana menü
extends SceneTree
func _kaydet(k: String, ad: String, n := 30):
	for i in n: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/" + ad + ".jpg", 0.88)
	print("KARE ", ad)
func _initialize():
	create_timer(300).timeout.connect(func(): quit(1))
	var k: String = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "ilk_giris": false, "sl": 2500, "son_odul": ""}
	var g: Node = load("res://giris.tscn").instantiate(); root.add_child(g)
	await _kaydet(k, "giris")
	g.queue_free()
	var m: Node = load("res://menu.tscn").instantiate(); root.add_child(m)
	await _kaydet(k, "menu")
	m.sec("lig"); await _kaydet(k, "menu_lig", 10)
	quit()
