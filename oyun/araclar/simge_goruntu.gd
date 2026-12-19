# Y10: bütün simgeler ve takım armaları tek sayfada + ana menü görüntüsü
extends SceneTree
func _kaydet(k: String, ad: String, n := 8):
	for i in n: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/" + ad + ".jpg", 0.88)
	print("KARE ", ad)
func _initialize():
	create_timer(300).timeout.connect(func(): quit(1))
	var k: String = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "ilk_giris": false, "sl": 2500, "son_odul": ""}
	var sg = load("res://arayuz/simge.gd"); var tm = load("res://arayuz/tema.gd"); var tk = load("res://cekirdek/takimlar.gd")
	var bg := ColorRect.new(); bg.color = tm.ZEMIN; bg.size = Vector2(1280, 592); root.add_child(bg)
	var g := GridContainer.new(); g.columns = 10; g.position = Vector2(30, 20); g.add_theme_constant_override("h_separation", 34); g.add_theme_constant_override("v_separation", 18); bg.add_child(g)
	var src: String = FileAccess.get_file_as_string("res://arayuz/simge.gd")
	var adlar := []
	for l in src.split("\n"):
		var t := l.split("#")[0].strip_edges()
		if t.begins_with("\"") and t.ends_with("\":") and l.begins_with("\t\t\""): adlar.append(t.trim_suffix(":").trim_prefix("\"").trim_suffix("\""))
	for ad in adlar:
		var v := VBoxContainer.new(); g.add_child(v)
		v.add_child(sg.yeni(ad, 64, tm.YAZI))
		var l := Label.new(); l.text = ad; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.add_theme_font_size_override("font_size", 16); v.add_child(l)
	var h := HBoxContainer.new(); h.position = Vector2(30, 430); h.add_theme_constant_override("separation", 30); bg.add_child(h)
	for t in tk.liste(): h.add_child(sg.Arma.yeni(t, 120))
	print("simge sayısı ", adlar.size())
	await _kaydet(k, "simgeler")
	bg.queue_free()
	var m: Node3D = load("res://menu.tscn").instantiate(); root.add_child(m)
	for i in 40: await process_frame
	await _kaydet(k, "menu_ana")
	m.sec("takim"); await _kaydet(k, "menu_takim")
	quit()
