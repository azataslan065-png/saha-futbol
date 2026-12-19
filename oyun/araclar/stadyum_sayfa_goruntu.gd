# Menü → Takım → Stadyum ve tesisler sayfası
extends SceneTree
func _initialize():
	create_timer(200).timeout.connect(func(): quit(1))
	var k: String = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "ilk_giris": false, "sl": 12500, "son_odul": "", "stadyum": 2, "tesis": {"antrenman": 1}}
	var m: Node = load("res://menu.tscn").instantiate(); root.add_child(m)
	for i in 30: await process_frame
	m.sec("takim")
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/takim.jpg", 0.88)
	m._stadyum_sayfasi()
	for i in 40: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/stadyum1.jpg", 0.88)
	m._kaydirici.scroll_vertical = 700
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/stadyum2.jpg", 0.88)
	print("KARE")
	quit()
