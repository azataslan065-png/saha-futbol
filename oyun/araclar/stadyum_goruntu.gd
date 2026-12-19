# Stadyum seviyesi görüntüsü: -- --oyna --stadyum=N <klasör>  → genel görünüm + yayın açısı (+ TV ekranı)
extends SceneTree
var k := ""
func _kaydet(ad: String):
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/" + ad + ".jpg", 0.85)
	print("KARE ", ad)
func _initialize():
	create_timer(300).timeout.connect(func(): quit(1))
	var ar := OS.get_cmdline_user_args(); k = ar[ar.size() - 1]
	var sv := "5"
	for a in ar: if a.begins_with("--stadyum="): sv = a.trim_prefix("--stadyum=")
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "takim_bilgi": {"kisa": "AZA", "forma": "c8141a", "sort": "ffffff"}, "ilk_giris": false, "sl": 2500, "son_odul": "", "stadyum": int(sv)}
	ayar.mac = {"tur": "serbest", "hava": "acik", "saat": "gunduz", "rakip_adi": "Sarıgöl FK"}
	var a: Node3D = load("res://ana.tscn").instantiate(); root.add_child(a)
	a.mac.bekle = true
	for i in 40: await physics_frame
	a.mac.skor[1] = 2; a.mac.skor[-1] = 1
	a._tv_t = 0.0
	for i in 3: await process_frame
	a.set_process(false); a.set_physics_process(false)
	a.dokunmatik.visible = false
	var c: Camera3D = a.kamera; c.fov = 50
	c.global_position = Vector3(95, 48, 85); c.look_at(Vector3(0, 0, 0))
	await _kaydet("s%s_genel" % sv)
	c.global_position = Vector3(-60, 30, -80); c.look_at(Vector3(0, 0, 10))
	await _kaydet("s%s_genel2" % sv)
	c.fov = 40; c.global_position = Vector3(10, 10, 20); c.look_at(Vector3(-70, 14, 0))
	await _kaydet("s%s_tv" % sv)
	c.fov = 30; c.global_position = Vector3(-30, 17, 0); c.look_at(Vector3(-75, 17, 0))
	await _kaydet("s%s_tv_yakin" % sv)
	quit()
