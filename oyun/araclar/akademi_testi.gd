# Akademi testi: gençler, gelişim, gözlemci raporu, A takıma alma + sayfa görüntüsü
extends SceneTree
func _initialize():
	create_timer(200).timeout.connect(func(): quit(1))
	var k: String = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "ilk_giris": false, "sl": 9000, "son_odul": "", "lig_sezon": 1}
	var AK = load("res://cekirdek/akademi.gd"); var KD = load("res://cekirdek/kadro.gd")
	var g: Array = AK.gencler()
	print("gençler ", g.map(func(o): return "%s %s %d/%d %s" % [o.ad, o.soyad, o.guc, o.pot, AK.tahmin(o)]))
	print("gözlemci ", AK.gozlemci_gonder("avrupa"), " sl ", ayar.profil.sl)
	for i in 3: print(AK.mac_sonu())
	print("rapor ", AK.rapor().map(func(o): return "%s %s %d/%d %d SL" % [o.ad, o.soyad, o.guc, o.pot, o.ucret]))
	print("al ", AK.rapordan_al(0), " akademi ", AK.gencler().size())
	print(AK.a_takima_al(0, 17), " kadro ", KD.kullanici().size(), " son ", KD.kullanici()[17].ad)
	print(AK.sezon_sonu())
	var m: Node = load("res://menu.tscn").instantiate(); root.add_child(m)
	for i in 30: await process_frame
	m._akademi_sayfasi(); for i in 8: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/akademi.jpg", 0.85)
	print("KARE")
	quit()
