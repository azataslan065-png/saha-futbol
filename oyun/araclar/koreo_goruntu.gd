# Tribün koreografisi görüntüsü: -- --oyna --koreo=kart|dalga|mesale|pankart --stadyum=N <klasör>
extends SceneTree
func _initialize():
	create_timer(300).timeout.connect(func(): quit(1))
	var ar := OS.get_cmdline_user_args(); var k: String = ar[ar.size() - 1]
	var ko := ""
	for x in ar: if x.begins_with("--koreo="): ko = x.trim_prefix("--koreo=")
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "takim_bilgi": {"kisa": "AZA", "forma": "c8141a", "sort": "ffffff"}, "ilk_giris": false, "sl": 2500, "son_odul": "", "stadyum": 5}
	if ar.has("--protesto"): ayar.profil["taraftar"] = {"deger": 15.0, "gecmis": [], "seri": 0}; ayar.profil["takim"] = "Azatspor FK"
	ayar.mac = {"tur": "lig" if ar.has("--protesto") else "serbest", "ev_sahibi": true, "hava": "acik", "saat": "gunduz", "rakip_adi": "Sarıgöl FK"}
	print("kalite ", ayar.kalite); ayar.kalite = "orta"
	var a: Node3D = load("res://ana.tscn").instantiate(); root.add_child(a)
	a.mac.bekle = true
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 1500: await process_frame
	print("koreo=", a._tar.get("koreo", -1))
	a.set_process(false); a.set_physics_process(false); a.dokunmatik.visible = false
	a._tar["koreo"] = 1.0; a.stadyum.taraftar_durum(a._tar); a.stadyum.koreo_goster(1.0)
	if ar.has("--protesto"): print("protesto=", a._protesto); ko = "protesto"   # yavaş yazılımsal çizimde geçişi beklemeden
	var c: Camera3D = a.kamera; c.fov = 48
	c.global_position = Vector3(-20, 14, 18); c.look_at(Vector3(-68, 8, 0))
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/koreo_" + ko + ".jpg", 0.85)
	c.fov = 20; c.global_position = Vector3(-45, 8, 8); c.look_at(Vector3(-66, 6, 0))
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/koreo_" + ko + "_2.jpg", 0.85)
	print("KARE")
	quit()
