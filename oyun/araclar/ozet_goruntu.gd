# Maç özeti görüntüsü: maç biraz oynanır, örnek anlar saklanır, özet oynatılırken açılış, an bandı, ara kart ve kapanış kaydedilir
extends SceneTree
func _kaydet(k: String, ad: String):
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/" + ad + ".jpg", 0.86)
	print("kare ", ad)
func _initialize():
	create_timer(400).timeout.connect(func(): quit(1))
	var ar := OS.get_cmdline_user_args(); var k: String = ar[ar.size() - 1]
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.kalite = "orta"
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "ilk_giris": false, "sl": 9000, "son_odul": "", "stadyum": 4}
	ayar.mac = {"tur": "lig", "hava": "acik", "saat": "gunduz", "rakip_adi": "Fehimspor FK", "ev_sahibi": true}
	var a: Node3D = load("res://ana.tscn").instantiate(); root.add_child(a)
	a.mac.bekle = false
	for i in 200: await physics_frame
	var m = a.mac
	var t = a.tekrar
	m.skor[1] = 2; m.skor[-1] = 1
	var oy: Array = m.takim[1].filter(func(o): return o.bilgi)
	m.olaylar = [[18, "gol", 1, str(oy[9].bilgi.soyad)], [52, "gol", -1, "Yıldız"], [77, "gol", 1, str(oy[10].bilgi.soyad)]]
	t.ozet = []
	t.ozet_sakla("kurtaris", str(oy[0].bilgi.soyad), 9, 1, [0, 0])
	t.gol_klibi_sakla(str(oy[9].bilgi.soyad), 18, 1, [1, 0])
	t.ozet_sakla("direk", "Yıldız", 39, -1, [1, 0])
	t.gol_klibi_sakla("Yıldız", 52, -1, [1, 1])
	t.ozet_sakla("kirmizi", str(oy[4].bilgi.soyad), 63, 1, [1, 1])
	t.gol_klibi_sakla(str(oy[10].bilgi.soyad), 77, 1, [2, 1])
	a.set_physics_process(false)
	var oz = load("res://arayuz/mac_ozeti.gd").new(); a.add_child(oz)
	oz.oynat(a)
	var t0 := Time.get_ticks_msec()
	var cekilen := {}
	while Time.get_ticks_msec() - t0 < 150000:
		await process_frame
		var bant: bool = is_instance_valid(oz._bant) and oz._bant.modulate.a > 0.9
		if not cekilen.has("acilis") and Time.get_ticks_msec() - t0 > 1500: cekilen["acilis"] = 1; await _kaydet(k, "ozet_acilis")
		elif bant and not cekilen.has("an1"): cekilen["an1"] = 1; await _kaydet(k, "ozet_an1"); a.tekrar.atla()
		elif bant and cekilen.has("an1") and not cekilen.has("gol") and str(oz._bant.get_child(0).get_child(0).text) == "18'":
			cekilen["gol"] = 1; await _kaydet(k, "ozet_gol"); oz._iptal = true; a.tekrar.atla()
		elif cekilen.has("gol") and not cekilen.has("son"):
			var sc: Array = oz.find_children("*", "ScrollContainer", true, false)
			if not sc.is_empty():
				await create_timer(0.8).timeout; cekilen["son"] = 1; await _kaydet(k, "ozet_kapanis"); break
		elif bant and cekilen.has("an1"): a.tekrar.atla()
	print("KARE ", cekilen.keys())
	quit()
