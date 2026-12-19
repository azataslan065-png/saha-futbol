# VAR akışı (Z12): penaltı incelemesi (kulak → ekran işareti → monitör → tekrar → dönüş → karar) ve ofsayt golü
#   -- --oyna [--toren yok] <klasör>
extends SceneTree
var k := ""
func _kaydet(ad: String):
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/" + ad + ".jpg", 0.85)
	print("KARE ", ad)
func _initialize():
	create_timer(600).timeout.connect(func(): quit(1))
	k = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "ilk_giris": false, "sl": 2500, "son_odul": "", "stadyum": 4}
	ayar.mac = {"tur": "serbest", "hava": "acik", "saat": "gunduz", "rakip_adi": "Fehimspor FK"}
	var a: Node3D = load("res://ana.tscn").instantiate(); root.add_child(a)
	var m = a.mac; m.bekle = false
	for i in 200: await physics_frame
	# penaltı: rakip savunmacı ceza sahasında forvetimizi düşürür
	var hx: float = m.hy(1) * 52.5
	var f = m.takim[1][9]; var s = m.takim[-1][4]
	f.position = Vector3(hx - m.hy(1) * 10.0, 0, 3.0); s.position = f.position + Vector3(-m.hy(1) * 0.8, 0, 0.3)
	m.durum = "oyun"; m.surucu = f; m.top.position = f.position + Vector3(m.hy(1) * 0.5, 0.11, 0)
	for i in 30: await physics_frame
	var bas := Time.get_ticks_msec()
	var spot := Vector3(m.hy(1) * (52.5 - 11.0), 0, 0)
	var pdevam := func(): m._duran_baslat("penalti", 1, spot)
	m._var_basla({"tur": "penalti", "oyuncu": f, "iptal": false, "monitor": true, "nokta": spot, "takim": 1, "devam": pdevam})
	var cekilen := {}
	var n := 0
	while m.durum == "var" and n < 4000:
		await physics_frame; n += 1
		var asm: String = str(m._var.get("asama", ""))
		if asm == "tekrar" or a.tekrar.oynuyor: asm = "tekrar_" + str(m._var.get("asama", ""))
		if not cekilen.has(asm) and (m._var.get("t", 0.0) > 1.0 or a.tekrar.oynuyor):
			if a.tekrar.oynuyor:
				for i in 80: await physics_frame
			cekilen[asm] = true
			await _kaydet("p_%d_%s" % [cekilen.size(), asm])
	print("penaltı VAR bitti, kare=", n, " durum=", m.durum, " duran=", m.duran.get("tur"))
	for i in 30: await physics_frame
	await _kaydet("p_son")
	# ofsayt golü
	for i in 60: await physics_frame
	m.durum = "oyun"; m.duran = {}
	var o = m.takim[1][9]
	o.position = Vector3(hx - m.hy(1) * 6.0, 0, 2.0); m._son_dokunan = o
	m._kacan_ofsayt = {"oyuncu": o, "takim": 1, "zaman": m.sure, "cizgi": hx - m.hy(1) * 14.0, "nokta": o.position}
	m.surucu = null
	m.top.position = Vector3(hx + m.hy(1) * 0.6, 0.5, 1.0); m.top.vur(Vector3(m.hy(1) * 8.0, 0, 0))
	cekilen = {}; n = 0
	while m.durum != "var" and n < 300: await physics_frame; n += 1
	print("ofsayt: durum=", m.durum)
	while m.durum == "var" and n < 4000:
		await physics_frame; n += 1
		var asm2: String = "tekrar" if a.tekrar.oynuyor else str(m._var.get("asama", ""))
		if not cekilen.has(asm2) and (m._var.get("t", 0.0) > 1.2 or a.tekrar.oynuyor):
			if a.tekrar.oynuyor:
				for i in 90: await physics_frame
			cekilen[asm2] = true
			await _kaydet("o_%d_%s" % [cekilen.size(), asm2])
	print("ofsayt VAR bitti durum=", m.durum, " duran=", m.duran.get("tur"), " skor ", m.skor[1], "-", m.skor[-1])
	print("süre ", (Time.get_ticks_msec() - bas) / 1000.0)
	quit()
