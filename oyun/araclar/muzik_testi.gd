# Arka plan müziği (Z18): yerel dosyalarla liste, yer süzgeci, sıradaki parça
extends SceneTree
func _initialize():
	await process_frame
	var ortak = root.get_node("Ortak"); var ses = root.get_node("Ses")
	ortak.ayarlar["muzikler"] = [{"ad": "A", "dosya": "https://x.test/a.wav", "yer": "menu", "acik": true},
		{"ad": "B", "dosya": "https://x.test/b.wav", "yer": "hepsi", "acik": true},
		{"ad": "C", "dosya": "https://x.test/c.wav", "yer": "mac", "acik": false}]
	DirAccess.make_dir_recursive_absolute("user://muzik")
	for u in ["https://x.test/a.wav", "https://x.test/b.wav"]:
		var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = 22050
		var d := PackedByteArray(); d.resize(22050 * 2)
		for i in 22050: d.encode_s16(i * 2, int(sin(i * 0.05) * 8000))
		w.data = d
		w.save_to_wav(ses.muzik_dosyasi(u) + ".wav")          # save_to_wav uzantı ekler
		DirAccess.rename_absolute(ses.muzik_dosyasi(u) + ".wav", ses.muzik_dosyasi(u))
	var yy: String = ses.muzik_dosyasi("https://x.test/a.wav")
	print("dosya var ", FileAccess.file_exists(yy), " boy ", FileAccess.get_file_as_bytes(yy).size(), " çözüm ", SesCozucu.dosyadan(yy), " acik ", ses._acik("muzik"))
	print("menü listesi ", ses.muzik_listesi("menu").size(), " maç listesi ", ses.muzik_listesi("mac").size())
	ses.muzik(true, "menu")
	for i in 5: await process_frame
	print("çalıyor ", ses._muzik.playing, " akış ", ses._muzik.stream)
	ses.muzik(true, "mac")
	for i in 5: await process_frame
	print("maç: çalıyor ", ses._muzik.playing, " yer ", ses._muzik_yer)
	ses.muzik(false)
	print("kapalı ", ses._muzik.playing)
	quit()
