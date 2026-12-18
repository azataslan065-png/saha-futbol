# LED pano: şeritte fotoğraf (sahte), video kare şeridi (sahte, 4 kare) ve kayma yönü (iki kare arası)
extends SceneTree
func _kaydet(k: String, ad: String):
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/" + ad + ".jpg", 0.88)
func _initialize():
	create_timer(200).timeout.connect(func(): quit(1))
	var k: String = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	await process_frame
	var L = load("res://cekirdek/led_medya.gd")
	DirAccess.make_dir_recursive_absolute("user://led")
	var foto := Image.create(200, 100, false, Image.FORMAT_RGBA8); foto.fill(Color(0.1, 0.6, 0.2))
	foto.fill_rect(Rect2i(20, 20, 160, 60), Color(1, 1, 1)); foto.fill_rect(Rect2i(60, 35, 80, 30), Color(0.9, 0.1, 0.1))
	foto.save_png(L.yol("https://ornek/foto.png"))
	# panelin tarayıcıda ürettiği gerçek kare şeridi varsa onu kullan (24 kare, 12 sütun), yoksa 2x2 renk ızgarası
	var vs := "user://_serit.jpg"
	if FileAccess.file_exists(vs):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(vs), ProjectSettings.globalize_path(L.yol("https://ornek/video.jpg")))
	else:
		var vid := Image.create(512, 288, false, Image.FORMAT_RGBA8)
		var rk := [Color(0.9, 0.1, 0.1), Color(0.1, 0.4, 0.95), Color(0.1, 0.8, 0.2), Color(0.95, 0.8, 0.1)]
		for i in 4: vid.fill_rect(Rect2i((i % 2) * 256, (i / 2) * 144, 256, 144), rk[i])
		vid.save_png(L.yol("https://ornek/video.jpg"))
	root.get_node("Ortak").ayarlar["led_medya"] = [{"medya": "https://ornek/foto.png", "sure": 8, "acik": true},
		{"medya": "https://ornek/video.jpg#kare=4&sutun=2&fps=2&en=256&boy=144", "sure": 8, "acik": true}]
	var a: Node3D = load("res://ana.tscn").instantiate(); root.add_child(a)
	for i in 10: await process_frame
	var c: Camera3D = a.kamera
	c.global_position = Vector3(-10, 3, 20); c.look_at(Vector3(-10, 0.8, -38)); c.fov = 45
	a.stadyum.kamera_ayarla(c.global_position)
	await _kaydet(k, "led_1")
	await create_timer(0.6).timeout
	await _kaydet(k, "led_2")
	var m: ShaderMaterial = a.stadyum.led_mat
	m.set_shader_parameter("video", L.doku("https://ornek/video.jpg"))
	var gercek := FileAccess.file_exists("user://_serit.jpg")
	for p in [["video_kare", 24.0 if gercek else 4.0], ["video_sutun", 12.0 if gercek else 2.0], ["video_satir", 2.0], ["video_fps", 8.0 if gercek else 2.0], ["video_en_boy", 256.0 / 144.0], ["video_karisim", 1.0]]:
		m.set_shader_parameter(p[0], p[1])
	c.global_position = Vector3(-10, 2.2, 22); c.look_at(Vector3(-10, 0.8, -38)); c.fov = 16
	await _kaydet(k, "led_video")
	await create_timer(1.3).timeout
	await _kaydet(k, "led_video2")
	quit()
