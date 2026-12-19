# Gol / asist krallığı (Z15): 10 hafta simüle edilip Lig sayfası
extends SceneTree
func _initialize():
	create_timer(200).timeout.connect(func(): quit(1))
	var k: String = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "ilk_giris": false, "sl": 5000, "son_odul": "", "lig_sezon": 7}
	var LG = load("res://cekirdek/lig.gd")
	var rng := RandomNumberGenerator.new(); rng.seed = 5
	for f in LG.fikstur(): if int(f.hafta) <= 10: LG.simule_et(f, rng)
	var ist: Dictionary = LG.istatistik()
	print("gol ilk3 ", ist.gol.slice(0, 3), " asist ilk3 ", ist.asist.slice(0, 3))
	var m: Node = load("res://menu.tscn").instantiate(); root.add_child(m)
	for i in 30: await process_frame
	m.sec("lig")
	for i in 8: await process_frame
	_kaydir(m)
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/z15_gol.jpg", 0.88)
	m._ist_tur = "asist"; m.sec("lig")
	for i in 8: await process_frame
	_kaydir(m)
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/z15_asist.jpg", 0.88)
	print("KARE")
	quit()

func _kaydir(m):
	for c in m.icerik.find_children("*", "Label", true, false):
		if c.text.to_upper().begins_with("İSTATİSTİK"):
			m._kaydirici.scroll_vertical = int(c.global_position.y - m.icerik.global_position.y) - 10
			return
