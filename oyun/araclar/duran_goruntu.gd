# Duran top görüntüleri: serbest vuruş (baraj), korner, penaltı, taç
extends SceneTree
func _initialize():
	create_timer(400).timeout.connect(func(): quit(1))
	var klasor: String = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	var ana: Node3D = load("res://ana.tscn").instantiate(); root.add_child(ana)
	for i in 10: await process_frame
	var mac = ana.mac
	var liste := [["serbest", Vector3(30, 0, 6)], ["korner", Vector3(52.1, 0, 33.6)], ["penalti", Vector3(41.5, 0, 0)], ["tac", Vector3(10, 0, 34.3)]]
	if OS.get_cmdline_user_args().has("--yalniz-tac"): liste = [liste[3]]
	for d in liste:
		mac._duran_baslat(d[0], 1, d[1])
		for i in 90: await physics_frame
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_jpg("%s/duran_%s.jpg" % [klasor, d[0]], 0.88)
	quit()
