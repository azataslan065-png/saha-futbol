# Oyuncu görünüm farkları (ten, saç, kel): iki takımdan 8 oyuncu yan yana, yakın çekim
extends SceneTree
func _initialize():
	create_timer(200).timeout.connect(func(): quit(1))
	var k: String = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "ilk_giris": false, "sl": 2500, "son_odul": ""}
	ayar.mac = {"tur": "serbest", "hava": "gunesli", "saat": "gunduz", "rakip_adi": "DEP"}
	var a: Node3D = load("res://ana.tscn").instantiate(); root.add_child(a)
	for i in 20: await physics_frame
	a.mac.bekle = true
	var l: Array = a.mac.takim[1].slice(1, 7)
	# panel listesi denemesi: 0 sarı saç, 1 kızıl, 2 kel + koyu ten, 3 kumral + esmer
	var ort = root.get_node("Ortak")
	ort.ayarlar["oyuncu_gorunum"] = [{"ad": str(l[0].bilgi.soyad), "ten": 0, "sac": 3}, {"ad": str(l[1].bilgi.soyad), "ten": 1, "sac": 4},
		{"ad": str(l[2].bilgi.soyad), "ten": 4, "sac": 5}, {"ad": str(l[3].bilgi.soyad), "ten": 2, "sac": 2}]
	for o in l: o.gorunum_uygula()
	a.dokunmatik.visible = false
	for i in l.size():
		l[i].position = Vector3(-2.5 + i * 1.0, 0, 0); l[i].rotation.y = 0.0; l[i].hiz = Vector3.ZERO
	a.set_process(false)
	var c: Camera3D = a.kamera
	c.global_position = Vector3(0, 1.75, 3.2); c.look_at(Vector3(0, 1.45, 0)); c.fov = 55
	for i in 10: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/gorunum.jpg", 0.88)
	for o in l: print(o.bilgi.get("ad"), " ", o.bilgi.get("soyad"))
	quit()
