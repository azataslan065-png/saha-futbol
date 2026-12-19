# Teknik direktör kariyeri testi: hedef, güven, kovulma, teklifler, kulüp değiştirme + görüntüler
extends SceneTree
func _kaydet(k: String, ad: String):
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/" + ad + ".jpg", 0.85)
func _initialize():
	create_timer(200).timeout.connect(func(): quit(1))
	var k: String = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "ilk_giris": false, "sl": 5000, "son_odul": "", "lig_sezon": 2,
		"takim_bilgi": {"kisa": "AZA", "forma": "c8141a", "sort": "ffffff"}}
	var KR = load("res://cekirdek/kariyer.gd"); var L = load("res://cekirdek/lig.gd"); var KD = load("res://cekirdek/kadro.gd"); var TK = load("res://cekirdek/takimlar.gd")
	print("hedef ", KR.hedef_adi(), " güven ", KR.guven())
	print(KR.mac_sonu("lig", 0)); print(KR.mac_sonu("lig", 3))
	ayar.profil.td.guven = 4
	print(KR.mac_sonu("lig", 0))
	print("kovuldu ", KR.kovuldu(), " teklifler ", KR.teklifler())
	var m: Node = load("res://menu.tscn").instantiate(); root.add_child(m)
	for i in 30: await process_frame
	m.sec("ana")
	for i in 8: await process_frame
	await _kaydet(k, "kariyer_kovuldu")
	var yeni: String = KR.teklifler()[0]
	KR.kulup_degistir(yeni)
	var sup: Array = L.uyeler("super"); var bir: Array = L.uyeler("bir")
	print("yeni kulüp ", ayar.profil.takim, " kademe ", L.kademe(), " süper ", sup.size(), " bir ", bir.size(), " eski takım ligde ", sup.has("Azatspor FK") or bir.has("Azatspor FK"))
	var tekrar := {}
	for x in sup + bir: tekrar[x] = int(tekrar.get(x, 0)) + 1
	print("çift kayıt ", tekrar.keys().filter(func(x): return tekrar[x] > 1))
	print("eski kadro ", KD.takim_kadrosu("Azatspor FK").size(), " bul ", TK.bul("Azatspor FK").get("ad"), " kullanıcı kadrosu ", KD.kullanici()[0].ad, " güç ", roundi(KR.guc(yeni)))
	print("hedef ", KR.hedef_adi())
	m.sec("takim"); for i in 6: await process_frame
	m._kariyer_sayfasi(); for i in 8: await process_frame
	await _kaydet(k, "kariyer_sayfa")
	print("KARE")
	quit()
