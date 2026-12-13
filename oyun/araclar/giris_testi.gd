extends SceneTree
# Giriş ekranı dokunma testi: ilk açılış (profil boş) → dokun → isim gir → Devam → ... → menü sahnesi
func _dokun(p: Vector2):
	for b in [true, false]:
		var e: InputEvent
		if OS.get_cmdline_user_args().has("--fare"):
			var m := InputEventMouseButton.new(); m.position = p; m.global_position = p; m.pressed = b; m.button_index = MOUSE_BUTTON_LEFT; e = m
		else:
			var t := InputEventScreenTouch.new(); t.position = p; t.pressed = b; t.index = 0; e = t
		Input.parse_input_event(e)
		for i in 3: await process_frame

func _initialize():
	create_timer(120).timeout.connect(func(): print("ZAMAN AŞIMI"); quit(1))
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "", "kimlik": "", "google": false, "takim": "", "ilk_giris": true, "sl": 0, "son_odul": ""}
	var g: Node3D = load("res://giris.tscn").instantiate(); root.add_child(g)
	for i in 30: await process_frame
	print("0) hazir=", g._hazir, " ipucu=", g._ipucu.text)
	await _dokun(Vector2(30, 30))
	var mm := InputEventMouseMotion.new(); mm.position = Vector2(30, 30); root.push_input(mm)
	await process_frame
	var h = root.gui_get_hovered_control()
	print("ui: ", g.ui.get_global_rect(), " alan: ", g.ui.get_child(0).get_global_rect(), " pencere: ", root.size, " gui_disabled=", root.gui_disable_input)
	print("üstteki kontrol: ", h, " ", h.get_path() if h else "")
	print("profil: ", ayar.profil)
	print("1) hazir=", g._hazir, " ipucu=", g._ipucu.text, " katman: ", is_instance_valid(g._katman))
	if not is_instance_valid(g._katman): quit(1); return
	var le: Array = g._katman.find_children("*", "LineEdit", true, false)
	le[0].text = "AZAT"
	for b in g._katman.find_children("*", "Button", true, false): if b.text == "Devam": b.pressed.emit()
	for i in 120:
		await process_frame
		var cd = g._katman.find_children("*", "Button", true, false).filter(func(x): return x.text == "Çevrim dışı devam et" and x.visible) if is_instance_valid(g._katman) else []
		if cd.size() > 0: print("   çevrim dışı seçeneği çıktı"); cd[0].pressed.emit(); break
	for i in 10: await process_frame
	print("2) ad: ", ayar.profil.ad)
	# tanıtım/takım/ödül katmanlarını ilk düğmeyle geç
	for adim in 12:
		if not is_instance_valid(g) or not g.is_inside_tree(): break
		if is_instance_valid(g._katman):
			var bs: Array = g._katman.find_children("*", "Button", true, false)
			if bs.size() > 0:
				print("   katman: ", bs.map(func(x): return x.text))
				bs[0].pressed.emit()
		for i in 10: await process_frame
	print("3) sahne: ", current_scene.name if current_scene else "yok", "  kökte: ", root.get_children().map(func(c): return c.name))
	quit()
