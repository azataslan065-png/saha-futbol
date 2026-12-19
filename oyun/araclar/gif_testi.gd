# GIF yazıcı testi: rastgele + gradyan kareler, süre ölçümü
extends SceneTree
func _initialize():
	var k: String = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	var G = load("res://cekirdek/gif_yazici.gd")
	var kareler := []
	for n in 6:
		var im := Image.create(400, 186, false, Image.FORMAT_RGB8)
		for y in 186:
			for x in 400:
				im.set_pixel(x, y, Color(fmod(x / 400.0 + n * 0.1, 1.0), y / 186.0, 0.5 + 0.5 * sin(x * 0.05 + n)))
		kareler.append(im)
	var t := Time.get_ticks_msec()
	var d: PackedByteArray = G.yaz(kareler, 8)
	print("6 kare 400x186: %d ms, %d bayt" % [Time.get_ticks_msec() - t, d.size()])
	var f := FileAccess.open(k + "/test.gif", FileAccess.WRITE); f.store_buffer(d); f.close()
	# beklenen dizinler
	var ex := PackedByteArray()
	var f2 := FileAccess.open(k + "/test_k2.bin", FileAccess.WRITE); f2.store_buffer(ex); f2.close()
	quit()
