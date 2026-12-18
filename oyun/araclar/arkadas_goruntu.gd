# Arkadaş sekmesi (girişli oturum taklidi; ağ yanıtı yok → listeler boş)
extends SceneTree
func _initialize():
	create_timer(200).timeout.connect(func(): quit(1))
	var k: String = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "ilk_giris": false, "sl": 2500, "son_odul": ""}
	root.get_node("Sunucu").kimlik_belirteci = "deneme"; root.get_node("Ortak").oyuncu["misafir"] = false
	var m: Node3D = load("res://menu.tscn").instantiate(); root.add_child(m)
	for i in 40: await process_frame
	m.sec("arkadas")
	for i in 30: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/arkadas.jpg", 0.86)
	for n in m.find_children("*", "ScrollContainer", true, false): (n as ScrollContainer).scroll_vertical = 600
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/arkadas2.jpg", 0.86)
	quit()
