# Y8: takım kurma ekranı, kaydettikten sonra 18 takımlı lig tablosu, fikstür hafta sayısı, kayıtlı adlar
extends SceneTree
func _kaydet(k: String, ad: String, n := 12):
	for i in n: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/" + ad + ".jpg", 0.88)
	print("KARE ", ad)
func _initialize():
	create_timer(300).timeout.connect(func(): quit(1))
	var k: String = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "", "ilk_giris": false, "sl": 2500, "son_odul": ""}
	var lig = load("res://cekirdek/lig.gd"); var tkm = load("res://cekirdek/takimlar.gd"); var lv = load("res://cekirdek/lig_verisi.gd")
	lig.yaz("sonuclar", {}); lig.yaz("bekleyen", {})
	var m: Node = load("res://menu.tscn").instantiate(); root.add_child(m)
	await _kaydet(k, "1_takim_kur", 40)
	m._tk_taslak.arma = {"sekil": "kalkan", "desen": "sevron", "amblem": "yildiz"}; m._tk_taslak.forma = "0b1f4d"; m._tk_taslak.sort = "f5c518"
	m._takim_kur(); await _kaydet(k, "2_takim_kur_secim")
	ayar.profil.takim = "Azatspor FK"; ayar.profil.takim_bilgi = {"kisa": "AZA", "forma": "0b1f4d", "sort": "f5c518", "arma": m._tk_taslak.arma, "stadyum": ""}
	print("TAKIM SAYISI ", tkm.lig_takimlari().size(), " · hafta ", lig.fikstur().map(func(f): return int(f.hafta)).max(), " · maç ", lig.fikstur().size(), " · kayıtlı ad ", lv.adlar().size())
	var kad = load("res://cekirdek/kadro.gd")
	var adlar: Array = lv.adlar()
	var hepsi_kayitli := true
	for t in tkm.lig_takimlari():
		for o in kad.takim_kadrosu(t): if not adlar.has("%s %s" % [o.ad, o.soyad]): hepsi_kayitli = false
	for o in kad.kullanici() + kad.piyasa(): if not adlar.has("%s %s" % [o.ad, o.soyad]): hepsi_kayitli = false
	print("BÜTÜN ADLAR KAYITLI: ", hepsi_kayitli, " · kullanıcı ilk oyuncu ", kad.kullanici()[0].ad, " ", kad.kullanici()[0].soyad)
	m.sec("lig"); await _kaydet(k, "3_lig")
	quit()
