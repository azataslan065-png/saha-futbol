# Haberler: örnek maç sonu + basın toplantısı haberleri üretir, ana sayfa ve Haberler sayfası görüntüsü
extends SceneTree
func _kaydet(k: String, ad: String):
	for i in 10: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/" + ad + ".jpg", 0.86)
func _initialize():
	create_timer(300).timeout.connect(func(): quit(1))
	var ar := OS.get_cmdline_user_args(); var k: String = ar[ar.size() - 1]
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "takim_bilgi": {"kisa": "AZA", "forma": "c8141a", "sort": "ffffff"}, "ilk_giris": false, "sl": 9500, "son_odul": "", "stadyum": 3}
	ayar.mac = {"tur": "lig", "hava": "acik", "saat": "gunduz", "rakip_adi": "Fehimspor FK", "ev_sahibi": true}
	var a: Node3D = load("res://ana.tscn").instantiate(); root.add_child(a)
	a.mac.bekle = true
	for i in 20: await process_frame
	var H = load("res://cekirdek/haberler.gd")
	var m = a.mac
	var oy: Array = m.takim[1].filter(func(o): return o.bilgi and not m._kaleci(o))
	var g1 := str(oy[5].bilgi.soyad); var g2 := str(oy[3].bilgi.soyad)
	m.skor[1] = 3; m.skor[-1] = 1
	m.olaylar = [[12, "gol", -1, "Yıldız"], [34, "gol", 1, g1], [61, "gol", 1, g1], [89, "gol", 1, g2]]
	H.mac_sonu(m, a)
	H.basin([["Saha TV", "Galibiyetin anahtarı neydi?", "Planımız işledi, daha iyisini de yapacağız.", 1, 3, 2], ["Gol Radyo", "Taraftarlarınıza mesajınız?", "Desteğiniz için teşekkürler, sizin için oynuyoruz.", 0, 1, 3]], "AZAT")
	H.kulup("Azatspor FK'ya yeni transfer: Kerem Aydın", "Azatspor FK, orta sahada oynayan Kerem Aydın ile anlaştı.", "transfer")
	print("haber sayısı ", H.liste().size())
	a.queue_free()
	await process_frame
	ayar.profil["haber_okunan"] = 1
	var mn: Node = load("res://menu.tscn").instantiate(); root.add_child(mn)
	for i in 30: await process_frame
	mn.sec("ana"); mn._kaydirici.scroll_vertical = 900
	await _kaydet(k, "haber_ana")
	mn._haberler_sayfasi("manset")
	await _kaydet(k, "haber_manset")
	mn._haberler_sayfasi("sosyal")
	await _kaydet(k, "haber_sosyal")
	print("KARE")
	quit()
