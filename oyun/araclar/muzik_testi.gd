# Panelden eklenen müzik: "#yedek=" ekli adres indirilir ve çalınır mı (yerel sunucu 8765)
extends SceneTree
func _initialize():
	create_timer(30).timeout.connect(func(): print("MÜZİK: zaman aşımı"); quit(1))
	await process_frame
	var o = root.get_node("Ortak"); var s = root.get_node("Ses"); var su = root.get_node("Sunucu")
	o.ayarlar = {"t": 1, "muzikler": [{"acik": true, "dosya": "http://127.0.0.1:8765/muzik/1.wav#yedek=https%3A%2F%2Fx%2F1.wav", "yer": "menu"}]}
	var l: Array = s.muzik_listesi("menu"); var y: String = s.muzik_dosyasi(l[0])
	DirAccess.remove_absolute(y)
	await su._muzikleri_indir()
	print("MÜZİK: dosya ", y, " var=", FileAccess.file_exists(y))
	s.muzik(true, "menu"); await create_timer(0.5).timeout
	print("MÜZİK: çalıyor=", s._muzik.playing, " akış=", s._muzik.stream, " süre=", s._muzik.stream.get_length() if s._muzik.stream else -1)
	DirAccess.remove_absolute(y); quit()
