# Kaleci tepkisi: ceza sahası dışından köşeye şut, kale arkasından 3 kare (vuruş anı, +0,3 sn, +0,55 sn)
extends SceneTree
func _kaydet(k: String, ad: String):
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/" + ad + ".jpg", 0.86)
func _initialize():
	create_timer(200).timeout.connect(func(): quit(1))
	var k: String = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "ilk_giris": false, "sl": 2500, "son_odul": ""}
	ayar.mac = {"tur": "antrenman", "mod": "sut", "hava": "gunesli", "saat": "gunduz"}
	var a: Node3D = load("res://ana.tscn").instantiate(); root.add_child(a)
	for i in 10: await physics_frame
	var m = a.mac; var o = m.takim[1][9]; var d = a.dokunmatik
	var kx: float = m.hy(1) * 52.5
	o.position = Vector3(kx - m.hy(1) * 20.0, 0, -3.0); o.rotation.y = atan2(m.hy(1), 0.0)
	m.top.position = o.position + Vector3(m.hy(1) * 0.7, 0.11, 0); m.top.vur(Vector3.ZERO); m.surucu = null; m._al(o)
	m.takim[-1][0].position = Vector3(kx - m.hy(1) * 1.0, 0, 0)
	d.visible = false; a.set_process(false)
	var c: Camera3D = a.kamera; c.fov = 55
	for i in 20: await physics_frame
	m._sut(o, 0.85, Vector3(0, 0, 1.0))
	var adlar := ["kaleci_1", "kaleci_2", "kaleci_3"]; var bek := [16, 18, 15]
	for j in 3:
		for i in bek[j]: await physics_frame
		c.global_position = Vector3(kx + m.hy(1) * 7.0, 2.6, 0.0); c.look_at(Vector3(kx - m.hy(1) * 8.0, 0.8, 0.0))
		print("KARE ", j, " top=", m.top.position, " kaleci=", m.takim[-1][0].position, " eylem=", m.takim[-1][0]._aktif_eylem)
		await _kaydet(k, adlar[j])
	quit()
