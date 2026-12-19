extends SceneTree
func _initialize():
	var k: String = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	await process_frame
	var ayar = root.get_node("Ayar"); ayar.profil["ad"] = "AZAT ASLAN"; ayar.profil["sl"] = 1671
	var s = load("res://giris.tscn").instantiate(); root.add_child(s)
	for i in 60: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/giris.jpg", 0.85)
	print("KARE")
	quit()
