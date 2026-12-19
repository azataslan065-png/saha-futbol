# Taraftarlar yakın plan: normal (oturan / ayakta), gol sevinci (ev), gol yiyen taraf, maç sonu
extends SceneTree
var k := ""
func _kaydet(ad: String):
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/" + ad + ".jpg", 0.85)
	print("KARE ", ad)
func _initialize():
	create_timer(300).timeout.connect(func(): quit(1))
	k = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "takim_bilgi": {"kisa": "AZA", "forma": "c8141a", "sort": "ffffff"}, "ilk_giris": false, "sl": 2500, "son_odul": ""}
	ayar.mac = {"tur": "serbest", "hava": "acik", "saat": "gunduz", "rakip_adi": "Sarıgöl FK"}
	var a: Node3D = load("res://ana.tscn").instantiate(); root.add_child(a)
	a.mac.bekle = true
	for i in 30: await physics_frame
	a.set_process(false); a.set_physics_process(false)
	var c: Camera3D = a.kamera; c.fov = 40
	c.global_position = Vector3(8, 4.0, -30); c.look_at(Vector3(-2, 4.5, -42))
	a.stadyum.taraftar_durum({"cosku": 0.3, "gol_ev": 0.0, "gol_dep": 0.0, "uzgun_ev": 0.0, "uzgun_dep": 0.0, "bitti": 0.0, "sonuc_ev": 0.0})
	await _kaydet("1_normal")
	a.stadyum.taraftar_durum({"cosku": 1.0, "gol_ev": 1.0})
	await _kaydet("2_gol_ev")
	c.global_position = Vector3(46, 3.5, -10); c.look_at(Vector3(60, 5.0, 0))
	a.stadyum.taraftar_durum({"cosku": 0.4, "gol_ev": 0.0, "uzgun_dep": 1.0})
	await _kaydet("3_deplasman_uzgun")
	a.stadyum.taraftar_durum({"uzgun_dep": 0.0, "gol_dep": 1.0, "cosku": 1.0})
	await _kaydet("4_deplasman_gol")
	c.global_position = Vector3(0, 12, 0); c.look_at(Vector3(0, 6, -44)); c.fov = 55
	a.stadyum.taraftar_durum({"gol_dep": 0.0, "bitti": 1.0, "sonuc_ev": 1.0, "cosku": 0.6})
	await _kaydet("5_mac_sonu_ev_kazandi")
	quit()
