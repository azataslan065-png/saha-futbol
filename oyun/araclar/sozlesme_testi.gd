# Sözleşme ve kiralık testi (Z14) + oyuncu kartı / kiralık piyasası görüntüsü
extends SceneTree
func _kaydet(k: String, ad: String):
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/" + ad + ".jpg", 0.85)
func _initialize():
	create_timer(200).timeout.connect(func(): quit(1))
	var k: String = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "ilk_giris": false, "sl": 50000, "son_odul": "", "lig_sezon": 1}
	var S = load("res://cekirdek/sozlesme.gd"); var KD = load("res://cekirdek/kadro.gd")
	var kad: Array = KD.kullanici()
	print("sözleşmeler: ", kad.map(func(o): return int(o.soz)), " toplam maaş ", S.toplam_maas())
	var p: Dictionary = KD.piyasa()[0]
	print("kirala: ", S.kirala(p))
	kad = KD.kullanici()
	var ver: Dictionary = kad[9]
	print("kiraya ver: ", S.kiraya_ver(ver))
	kad = KD.kullanici()
	var uz: Dictionary = kad[3]
	print("uzat önce soz=", uz.soz, " maas=", uz.maas, " → ", S.uzat(uz, 2), " soz=", uz.soz, " maas=", uz.maas)
	ayar.profil.kadro = kad
	var m: Node = load("res://menu.tscn").instantiate(); root.add_child(m)
	for i in 30: await process_frame
	m.sec("takim")
	for i in 6: await process_frame
	await _kaydet(k, "z14_kadro")
	m._oyuncu_karti(KD.kullanici()[3])
	for i in 6: await process_frame
	await _kaydet(k, "z14_kart")
	m._kiralik_modu = true; m._transfer()
	for i in 6: await process_frame
	await _kaydet(k, "z14_kiralik")
	# yeni sezon
	var LG = load("res://cekirdek/lig.gd")
	LG.yeni_sezon()
	for n in S.sezon_sonu(): print("  ", n)
	kad = KD.kullanici()
	print("sezon 2: kiralık var mı ", kad.any(func(o): return o.get("kiralik", "") != ""), " geçici ", kad.any(func(o): return o.get("gecici", false)), " kadro ", kad.size(), " dışarıda ", ayar.profil.get("kadro_disi", []).size(), " kiralıkta ", ayar.profil.get("kiralikta", []).size())
	quit()
