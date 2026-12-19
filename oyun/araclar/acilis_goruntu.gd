extends SceneTree
func _initialize():
	var k: String = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	await process_frame
	var s: Control = load("res://acilis.tscn").instantiate(); root.add_child(s)
	for t in [1.0, 4.0, 7.0]:
		await create_timer(t - (0.0 if t == 1.0 else (3.0))).timeout
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_jpg(k + "/acilis_%d.jpg" % int(t), 0.8)
		print("KARE ", t)
	quit()
