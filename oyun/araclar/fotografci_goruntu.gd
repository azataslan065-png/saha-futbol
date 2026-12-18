extends SceneTree
func _initialize():
	create_timer(200).timeout.connect(func(): quit(1))
	var k: String = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	await process_frame
	var a: Node3D = load("res://ana.tscn").instantiate(); root.add_child(a)
	for i in 20: await process_frame
	var c: Camera3D = a.kamera
	for v in [[Vector3(50.5, 1.6, 10.5), Vector3(54.1, 0.8, 12.5), "foto3"]]:
		c.global_position = v[0]; c.look_at(v[1]); c.fov = 40
		if a.stadyum: a.stadyum.kamera_ayarla(c.global_position)
		for i in 4: await process_frame
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_jpg(k + "/" + v[2] + ".jpg", 0.86)
	quit()
