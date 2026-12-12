# Oyun sahnesinden görüntüler (stadyum, saat, hava):
#   godot --path . -s araclar/sahne_goruntu.gd -- --oyna --saat=gece --hava=yagmur <klasör> <önek>
extends SceneTree
func _initialize():
	create_timer(400).timeout.connect(func(): quit(1))
	var a := OS.get_cmdline_user_args()
	var klasor: String = a[a.size() - 2]; var onek: String = a[a.size() - 1]
	var ana: Node3D = load("res://ana.tscn").instantiate(); root.add_child(ana)
	for i in 40: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg("%s/%s_yayin.jpg" % [klasor, onek], 0.88)
	# geniş stadyum açısı
	ana.set_physics_process(false)
	ana.kamera.fov = 60; ana.kamera.position = Vector3(-62, 30, 52); ana.kamera.look_at(Vector3(0, 0, -5))
	for i in 10: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg("%s/%s_genis.jpg" % [klasor, onek], 0.88)
	# kale önü yakın
	ana.kamera.fov = 50; ana.kamera.position = Vector3(42, 1.7, 8); ana.kamera.look_at(Vector3(52.5, 1.0, -1))
	ana.odak = Vector3(50, 0, 0)
	for i in 10: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg("%s/%s_kale.jpg" % [klasor, onek], 0.88)
	quit()
