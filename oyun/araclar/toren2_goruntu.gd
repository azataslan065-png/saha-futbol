# Gerçek akış seremonisi: selamlaşma, yazı tura (para havada, kaptanlar + hakem), maç sonu tebrik ve tünele çıkış
# Çalıştırma: xvfb … -s araclar/toren2_goruntu.gd -- --oyna --toren <klasör>
extends SceneTree
var k := ""
func _kaydet(ad: String):
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/" + ad + ".jpg", 0.85)
	print("KARE ", ad)
func _bekle(a, asama: String, sn: float, alan := "t"):
	var n := 0
	while not (a.toren.asama == asama and float(a.toren.get(alan)) >= sn):
		await physics_frame; n += 1
		if n > 60 * 50: print("ZAMAN AŞIMI ", asama); return
func _initialize():
	create_timer(900).timeout.connect(func(): quit(1))
	k = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "ilk_giris": false, "sl": 2500, "son_odul": ""}
	ayar.mac = {"tur": "serbest", "hava": "gunesli", "saat": "gunduz", "rakip_adi": "Fehimspor FK"}
	ayar.tekrarlar = false
	var a: Node3D = load("res://ana.tscn").instantiate(); root.add_child(a)
	await _bekle(a, "tunel", 3.0)
	# selamlaşmaya atla: herkesi dizilişe koy
	var tr = a.toren
	for kk in tr._yollar: var n: Array = tr._yollar[kk].n; if n.size() > 0: kk.position = n[n.size() - 1]; kk.visible = true
	tr._yollar.clear(); tr.asama = "dizilis"; tr.t = 6.4
	await _bekle(a, "selam", 3.0); await _kaydet("1_selam")
	await _bekle(a, "yazi_tura", 0.0)
	var n2 := 0
	while tr._para_t < 0.45 and n2 < 900: await physics_frame; n2 += 1
	await _kaydet("2_yazi_tura_para")
	while tr._para_t < 1.9 and n2 < 1200: await physics_frame; n2 += 1
	await _kaydet("3_yazi_tura_sonuc")
	print("ilk santra ", a.mac.ilk_santra, " kazanan ", tr._kazanan, " seçim ", tr._secim)
	while tr.calisiyor(): await physics_frame
	for i in 30: await physics_frame
	await _kaydet("4_santra")
	a.mac.skor[1] = 2; a.mac.skor[-1] = 1
	a.mac.devre = 2; a.mac.uzatma[2] = 1; a.mac.sure = a.mac.SURE_DAKIKA_SN * 46.5
	await _bekle(a, "son", 4.2); await _kaydet("5_tebrik")
	await _bekle(a, "son", 8.0); await _kaydet("6_cikis")
	quit()
