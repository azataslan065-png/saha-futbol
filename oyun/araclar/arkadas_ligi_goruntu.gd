# Arkadaş ligi (Z16): fikstür testi + sayfa görüntüsü (sunucusuz, örnek veri)
extends SceneTree
func _initialize():
	create_timer(200).timeout.connect(func(): quit(1))
	var k: String = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "ilk_giris": false, "sl": 5000, "son_odul": ""}
	var AL = load("res://cekirdek/arkadas_ligi.gd")
	for n in [3, 4, 5, 6]:
		var adlar := []
		for i in n: adlar.append("O%d" % i)
		var f: Dictionary = AL.fikstur(adlar, true)
		var cift := {}
		var hata := false
		for key in f:
			var m = f[key]; var c := [m.a, m.b]; c.sort(); var s := ",".join(c)
			cift[s] = int(cift.get(s, 0)) + 1
		for s in cift: if cift[s] != 2: hata = true
		print("n=%d maç=%d çift=%d her çift 2 kez=%s hafta=%d" % [n, f.size(), cift.size(), not hata, f.values().map(func(x): return x.hafta).max()])
	var t := {"ad": "Mahalle Ligi", "kurucu": "x", "rovans": false, "durum": "basladi",
		"uyeler": {"a": {"ad": "AZAT"}, "b": {"ad": "Fehim"}, "c": {"ad": "Naim"}, "d": {"ad": "Mazlum"}}}
	t["maclar"] = AL.fikstur(["AZAT", "Fehim", "Naim", "Mazlum"], false)
	var i := 0
	for key in t.maclar:
		if i < 3: t.maclar[key]["skor"] = [randi() % 4, randi() % 3]
		i += 1
	var m: Node = load("res://menu.tscn").instantiate(); root.add_child(m)
	for j in 30: await process_frame
	m._arkadas_ligi_ac("482913", t)
	for j in 8: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/z16.jpg", 0.88)
	print("KARE")
	quit()
