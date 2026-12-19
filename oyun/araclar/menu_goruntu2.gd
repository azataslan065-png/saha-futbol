# Menü sayfaları görüntüsü (Z20)
extends SceneTree
func _initialize():
	create_timer(200).timeout.connect(func(): quit(1))
	var k: String = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	var on: String = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 2]
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "ilk_giris": false, "sl": 12500, "son_odul": "", "takim_bilgi": {"kisa": "AZA", "forma": "c8141a", "sort": "ffffff"}}
	var m: Node = load("res://menu.tscn").instantiate(); root.add_child(m)
	for i in 30: await process_frame
	for s in ["ana", "lig", "lig_tablo", "takim", "arkadas", "ayarlar"]:
		if s == "lig_tablo": m._lig_sekme = "tablo"; m.sec("lig")
		else: m.sec(s)
		for i in 8: await process_frame
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_jpg(k + "/" + on + s + ".jpg", 0.85)
	print("KARE")
	quit()
