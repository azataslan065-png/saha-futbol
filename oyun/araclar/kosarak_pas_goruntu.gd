# Koşarken pas: vuruş anı ve 0,7 sn sonrası (oyuncu koşuya dönmeli, yerinde vuruş pozunda kaymamalı)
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
	ayar.mac = {"tur": "antrenman", "mod": "pas", "hava": "gunesli", "saat": "gunduz"}
	var a: Node3D = load("res://ana.tscn").instantiate(); root.add_child(a)
	for i in 10: await physics_frame
	var m = a.mac; var o = m.takim[1][9]; var d = a.dokunmatik
	d.visible = false; a.set_process(false)
	var c: Camera3D = a.kamera; c.fov = 38
	for i in 70:
		d.yon = Vector2(1, 0); d.basili["kos"] = true
		await physics_frame
	d._bas("pas"); await physics_frame; d._birak("pas")
	for i in 14: d.yon = Vector2(1, 0); await physics_frame
	c.global_position = o.position + Vector3(1.5, 1.6, 6.0); c.look_at(o.position + Vector3(1.0, 0.9, 0))
	await _kaydet(k, "kosarak_pas_1")
	for i in 30: d.yon = Vector2(1, 0); await physics_frame
	c.global_position = o.position + Vector3(1.5, 1.6, 6.0); c.look_at(o.position + Vector3(1.0, 0.9, 0))
	await _kaydet(k, "kosarak_pas_2")
	print("hız=%.1f eylem kalan=%.2f" % [o.hiz.length(), o.eylem_suresi])
	quit()
