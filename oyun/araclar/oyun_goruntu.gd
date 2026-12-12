# Oyun sahnesinden ekran görüntüsü: godot --path . -s araclar/oyun_goruntu.gd -- --oyna <klasör>
extends SceneTree
func _initialize():
	create_timer(300).timeout.connect(func(): quit(1))
	var a := OS.get_cmdline_user_args()
	var klasor: String = a[a.size() - 1]
	var ana: Node3D = load("res://ana.tscn").instantiate(); root.add_child(ana)
	for i in 30: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(klasor + "/oyun_1.jpg", 0.88)
	ana.dokunmatik._cubuk_parmak = 1
	ana.dokunmatik.yon = Vector2(1, 0.2).normalized(); ana.dokunmatik.basili["kos"] = true
	for i in 150: await physics_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(klasor + "/oyun_2.jpg", 0.88)
	ana.dokunmatik.basili["kos"] = false; ana.dokunmatik._birak("sut"); ana.dokunmatik.birak["sut"] = 0.6
	for i in 25: await physics_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(klasor + "/oyun_3.jpg", 0.88)
	quit()
