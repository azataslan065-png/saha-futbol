# KolPoz testi: hakem kulak / tv / isaret pozları
extends SceneTree
func _initialize():
	create_timer(120).timeout.connect(func(): quit(1))
	var k: String = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	await process_frame
	var d := Node3D.new(); root.add_child(d)
	var we := WorldEnvironment.new(); we.environment = Environment.new(); we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.4, 0.5, 0.6); we.environment.ambient_light_color = Color.WHITE; we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	d.add_child(we)
	var gl := DirectionalLight3D.new(); gl.rotation_degrees = Vector3(-40, 30, 0); d.add_child(gl)
	var FB = load("res://oyuncu/futbolcu.gd")
	var ler := []
	for i in 3:
		var f = FB.new(); d.add_child(f); f.kur(); f.position = Vector3(-2.0 + i * 2.0, 0, 0)
		ler.append(f)
	var c := Camera3D.new(); d.add_child(c); c.position = Vector3(2.5, 1.5, 3.2); c.look_at(Vector3(0, 1.1, 0)); c.current = true; c.fov = 45
	for i in 10: await process_frame
	ler[0].kol_poz("kulak", 30)
	ler[1].kol_poz("tv", 30)
	ler[2].kol_poz("isaret", 30, Vector3(1, -0.15, 0.6))
	for j in 3:
		for i in 30: await process_frame
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_jpg(k + "/kol%d.jpg" % j, 0.9)
	print("KARE")
	quit()
