# Maç öncesi ayarlar ekranı
extends SceneTree
func _initialize():
	create_timer(200).timeout.connect(func(): quit(1))
	var k: String = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "ilk_giris": false, "sl": 2500, "son_odul": ""}
	ayar.hava = "firtina"; ayar.saat = "aksam"
	var m: Node = load("res://menu.tscn").instantiate(); root.add_child(m)
	for i in 30: await process_frame
	m.mac_baslat("serbest", {"rakip_adi": "Fehimspor FK"})
	for i in 12: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/mac_ayarlari.jpg", 0.88)
	print("KARE")
	quit()
