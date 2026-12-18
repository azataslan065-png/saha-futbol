# Topla koşu animasyonu: tek oyuncu topla ~3 m/s sürer; yan yakın kamera, 4 kare
extends SceneTree
func _initialize():
	create_timer(200).timeout.connect(func(): quit(1))
	var k: String = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "ilk_giris": false, "sl": 2500, "son_odul": ""}
	ayar.mac = {"tur": "antrenman", "mod": "serbest_antrenman", "hava": "gunesli", "saat": "gunduz"}
	var a: Node3D = load("res://ana.tscn").instantiate(); root.add_child(a)
	for i in 10: await physics_frame
	var m = a.mac; var o = m.takim[1][9]
	o.position = Vector3(-10, 0, 0); m.top.position = Vector3(-9.3, 0.11, 0); m.top.vur(Vector3.ZERO); m._al(o)
	a.dokunmatik.visible = false; a.set_process(false)
	var c: Camera3D = a.kamera; c.fov = 40
	for f in 4:
		for i in 25:
			a.dokunmatik.yon = Vector2(0.55, 0)
			await physics_frame
		c.global_position = o.position + Vector3(0.5, 1.4, 5.0); c.look_at(o.position + Vector3(0.8, 0.8, 0))
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_jpg(k + "/surme_%d.jpg" % f, 0.86)
		print("kare %d hız=%.2f topla=%s ağırlık=%.2f" % [f, o.hiz.length(), o.topla, o._topla_agirlik])
	quit()
