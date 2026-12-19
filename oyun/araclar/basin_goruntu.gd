# Basın toplantısı (Z13) görüntüsü: soru, cevap (alt yazı, yakın plan), özet
extends SceneTree
var k := ""
func _kaydet(ad: String):
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/" + ad + ".jpg", 0.85)
	print("KARE ", ad)
func _initialize():
	create_timer(300).timeout.connect(func(): quit(1))
	k = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "ilk_giris": false, "sl": 2500, "son_odul": ""}
	ayar.mac = {"tur": "lig", "hava": "acik", "saat": "gunduz", "rakip_adi": "Sarıgöl FK"}
	var a: Node3D = load("res://ana.tscn").instantiate(); root.add_child(a)
	a.mac.bekle = true
	for i in 30: await physics_frame
	a.mac.skor[1] = 3; a.mac.skor[-1] = 1
	a.mac.olaylar.append([23, "gol", 1, "Özgür"]); a.mac.olaylar.append([67, "gol", 1, "Özgür"])
	var cl := CanvasLayer.new(); cl.layer = 20; root.add_child(cl)
	var b = load("res://arayuz/basin_toplantisi.gd").new(); cl.add_child(b); b.ac(a)
	for i in 90: await process_frame
	await _kaydet("1_soru")
	b._cevaplar.get_child(1).pressed.emit()
	for i in 70: await process_frame
	await _kaydet("2_cevap")
	for s in 2:
		while b._cevaplar.get_child_count() == 0 or b._cevaplar.get_child(0).is_queued_for_deletion(): await process_frame
		for i in 20: await process_frame
		b._cevaplar.get_child(0).pressed.emit()
	while b.sira < 3: await process_frame
	for i in 80: await process_frame
	await _kaydet("3_ozet")
	print("moral ", ayar.profil.get("moral"))
	quit()
