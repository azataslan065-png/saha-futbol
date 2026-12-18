# Lig sayfası: sıradaki maç + Rakibi incele, rakip sayfası, sezon sonu ödülü; deplasmanda rakibin stadyumu
extends SceneTree
func _kaydet(k: String, ad: String, n := 6):
	for i in n: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/" + ad + ".jpg", 0.86)
func _initialize():
	create_timer(400).timeout.connect(func(): quit(1))
	var k: String = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "ilk_giris": false, "sl": 2500, "son_odul": ""}
	var lig = load("res://cekirdek/lig.gd")
	var fk: Array = lig.fikstur()
	var s := {}
	for i in 3: s[fk[i].id] = {"ev": fk[i].ev, "dep": fk[i].dep, "skor": [randi() % 4, randi() % 3]}
	lig.yaz("sonuclar", s)
	var m: Node3D = load("res://menu.tscn").instantiate(); root.add_child(m)
	for i in 40: await process_frame
	m.sec("lig"); await _kaydet(k, "lig")
	var sira: Dictionary = lig.siradaki("Azatspor FK")
	m._rakibi_incele(sira.dep if sira.ev == "Azatspor FK" else sira.ev); await _kaydet(k, "rakip")
	for f in fk: s[f.id] = {"ev": f.ev, "dep": f.dep, "skor": [3 if f.ev == "Azatspor FK" else 1, 0 if f.dep == "Azatspor FK" else 1]}
	lig.yaz("sonuclar", s)
	m.sec("lig"); await _kaydet(k, "lig_sezon_sonu")
	m.queue_free()
	lig.yaz("sonuclar", {})
	ayar.mac = {"tur": "lig", "hava": "gunesli", "saat": "gunduz", "rakip_adi": "Fehimspor FK", "ev_sahibi": false}
	var a: Node3D = load("res://ana.tscn").instantiate(); root.add_child(a)
	for i in 50: await physics_frame
	var c: Camera3D = a.kamera; a.set_process(false)
	c.global_position = Vector3(0, 14, 25); c.look_at(Vector3(0, 6, -45)); c.fov = 60
	await _kaydet(k, "deplasman_stadyum", 8)
	quit()
