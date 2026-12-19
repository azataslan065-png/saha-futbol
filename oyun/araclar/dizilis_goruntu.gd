# Diziliş sayfası (sürükle-bırak kadro) görüntüsü + değişim ve öneri testi
extends SceneTree
func _initialize():
	create_timer(200).timeout.connect(func(): quit(1))
	var k: String = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "ilk_giris": false, "sl": 9000, "son_odul": "", "lig_sezon": 1}
	var m: Node = load("res://menu.tscn").instantiate(); root.add_child(m)
	for i in 30: await process_frame
	m._dizilis_sayfasi(); for i in 10: await process_frame
	var ks = m.icerik.find_children("*", "KadroSaha", true, false)[0]
	var once: String = ayar.profil.kadro[9].soyad
	ks.degisti.emit(9, 12); for i in 10: await process_frame
	print("değişim: 10. sıra ", once, " → ", ayar.profil.kadro[9].soyad)
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/dizilis.jpg", 0.85)
	print("KARE")
	quit()
