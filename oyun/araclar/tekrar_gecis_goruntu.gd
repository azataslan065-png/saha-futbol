# Tekrar geçişi kareleri: kapanış ve açılış (f = 0..2) şerit olarak
extends SceneTree
func _initialize():
	create_timer(300).timeout.connect(func(): quit(1))
	var k: String = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.mac = {"tur": "serbest", "hava": "gunesli", "saat": "gunduz", "rakip_adi": "DEP"}
	var a: Node3D = load("res://ana.tscn").instantiate(); root.add_child(a)
	a.mac.bekle = false
	for i in 200: await physics_frame
	var g = a.tekrar.gecis
	var i := 0
	for f in [0.08, 0.18, 0.28, 0.38, 0.48, 0.58, 0.68, 0.76, 0.84, 0.95, 1.3, 1.7]:
		g._ayarla(f)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_jpg(k + "/g%02d.jpg" % i, 0.85); i += 1
	g._ayarla(0.0); g.rozet_yazi = "TEKRAR"
	for j in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/rozet.jpg", 0.85)
	print("KARELER tamam")
	quit()
