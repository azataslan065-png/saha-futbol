# Maç içi taktik paneli görüntüsü
extends SceneTree
func _initialize():
	create_timer(200).timeout.connect(func(): quit(1))
	var k: String = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "ilk_giris": false, "sl": 9000, "son_odul": "", "stadyum": 4}
	ayar.mac = {"tur": "serbest", "hava": "acik", "saat": "gunduz", "rakip_adi": "Fehimspor FK"}
	var a: Node3D = load("res://ana.tscn").instantiate(); root.add_child(a)
	a.mac.bekle = false
	for i in 120: await physics_frame
	a.taktik_panel.ac(true)
	a.mac.skor[-1] = 1; a.mac.sure = 62 * a.mac.SURE_DAKIKA_SN; a.mac.yz_taktik()
	print("rakip taktik ", a.mac._yz_taktik, " çizgi ", a.mac.cizgi[-1], " tempo ", a.mac.tempo[-1])
	for i in 20: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/taktik.jpg", 0.85)
	print("KARE")
	quit()
