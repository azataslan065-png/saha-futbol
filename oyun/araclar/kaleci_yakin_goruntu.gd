# Kaleci yakın çekim: forma rengi ve eldivenler (Y4 gerçek kaleci)
extends SceneTree
func _initialize():
	create_timer(200).timeout.connect(func(): quit(1))
	var k: String = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Mazlumspor FK", "ilk_giris": false, "sl": 2500, "son_odul": ""}
	ayar.mac = {"tur": "serbest", "hava": "gunesli", "saat": "gunduz", "rakip_adi": "Fehimspor FK"}
	var a: Node3D = load("res://ana.tscn").instantiate(); root.add_child(a)
	for i in 30: await physics_frame
	a.set_process(false); a.dokunmatik.visible = false
	var kl = a.mac.takim[1][0]
	kl.eylem("kl_tut_1", 0.6)
	for i in 14: await physics_frame
	var c: Camera3D = a.kamera; c.fov = 35
	var bak: Vector3 = kl.global_position + Vector3(0, 1.1, 0)
	c.global_position = bak + kl.global_transform.basis.z * 3.2 + Vector3(0.8, 0.3, 0); c.look_at(bak)
	a.set_physics_process(false)
	for i in 3: await process_frame
	c.global_position = bak + kl.global_transform.basis.z * 3.2 + Vector3(0.8, 0.3, 0); c.look_at(bak)
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/kaleci_yakin.jpg", 0.88)
	print("KARE kaleci renkleri ev=", a.mac.takim[1][0]._kumas["Shirt"].get_shader_parameter("renk"), " dep=", a.mac.takim[-1][0]._kumas["Shirt"].get_shader_parameter("renk"))
	quit()
