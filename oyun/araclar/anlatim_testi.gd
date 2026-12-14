# Anlatım testi (ağsız): sahte Ses Kaydı dizini + önbelleğe konmuş ses dosyaları; hızlandırılmış maçta hangi olayda ne
# çaldığı yazılır.  godot --headless --path . -s araclar/anlatim_testi.gd -- --oyna <wav> <mp3>
extends SceneTree
func _initialize():
	create_timer(2000).timeout.connect(func(): quit(1))
	var a := OS.get_cmdline_user_args()
	var wav := FileAccess.get_file_as_bytes(a[a.size() - 2]); var mp3 := FileAccess.get_file_as_bytes(a[a.size() - 1])
	await process_frame
	var an = root.get_node("Anlatim")
	var koy := func(url: String, b: PackedByteArray):
		var f := FileAccess.open(an._dosya(url), FileAccess.WRITE); f.store_buffer(b); f.close()
	var dz := {"spiker": {}, "yorumcu": {}, "anons": {}, "taraftar": {}}
	for rol in ["spiker", "yorumcu"]:
		var say := {}
		for id in an.harita[rol]:
			var et: String = an.harita[rol][id][0]
			if say.get(et, 0) >= 2: continue
			say[et] = say.get(et, 0) + 1
			var u := "https://test.invalid/%s/%s.wav" % [rol, id]; dz[rol][id] = {"url": u}; koy.call(u, wav)
	for d in an.harita.diyalog:          # birkaç diyalog tam kayıtlı olsun
		if not (d.tur[0] in ["direk", "durgun", "kurtaris", "faul", "devreEvUstun"]): continue
		for s_ in d.s:
			var u := "https://test.invalid/%s/%s.wav" % [s_[0], s_[1]]; dz[s_[0]][s_[1]] = {"url": u}; koy.call(u, wav)
	for k in ["_bas", "_gol", "_golBagir", "_sari", "_kirmizi", "_ikisari", "_son", "_ikinci", "_cikan", "_giren", "_kk"]:
		var u := "https://test.invalid/anons/%s.wav" % k; dz.anons[k] = {"url": u}; koy.call(u, wav)
	for n in range(1, 31):
		var u := "https://test.invalid/anons/n_%d.wav" % n; dz.anons["n_%d" % n] = {"url": u}; koy.call(u, wav)
	for k in ["_ilk11"]:
		var u := "https://test.invalid/anons/%s.wav" % k; dz.anons[k] = {"url": u}; koy.call(u, wav)
	dz["isim"] = {}
	dz.anons["_eski"] = {"url": "https://test.invalid/anons/eski.webm"}       # çalınamaz: atlanmalı
	an.dizin = dz; an._etiketle()
	print("etiket sayısı: spiker %d yorumcu %d diyalog %d" % [an._etiket.spiker.size(), an._etiket.yorumcu.size(), an._diyalog.size()])
	var ayar = root.get_node("Ayar"); ayar.spiker_siklik = 1.0
	var ana: Node3D = load("res://ana.tscn").instantiate()
	# stat sahibinin taraftar kayıtları (takım adı maç kurulunca belli)
	root.add_child(ana)
	await process_frame
	print("maç kuruldu: ", ana.mac != null, " anlatıcı: ", ana.anlatici != null, " açık: ", an.mac_acik)
	var sl: String = an.slug(ana.takim_adi(1))
	dz.taraftar[sl] = {}
	for t in ["mars", "tez", "gol", "golMuzik"]:
		var u := "https://test.invalid/taraftar/%s/%s.%s" % [sl, t, "mp3" if t == "golMuzik" else "wav"]
		dz.taraftar[sl][t] = {"tur": t, "url": u}; koy.call(u, mp3 if t == "golMuzik" else wav)
	an.ev_takim = sl
	# ilk 11 anonsu ve isim sesleri: ev takımı adı, ilk 4 oyuncunun adı (anons + spiker isim kaydı)
	var tu := "https://test.invalid/anons/t_%s.wav" % sl; dz.anons["t_" + sl] = {"url": tu}; koy.call(tu, wav)
	for o in ana.mac.takim[1].slice(0, 11):
		var an_: String = "o_" + an.slug("%s %s" % [o.bilgi.ad, o.bilgi.soyad])
		var u2 := "https://test.invalid/anons/%s.wav" % an_; dz.anons[an_] = {"url": u2}; koy.call(u2, wav)
		for ton in ["normal", "heyecan", "bagir"]:
			var u3 := "https://test.invalid/isim/%s_%s.wav" % [an_, ton]; dz.isim["spiker/%s/%s" % [an_, ton]] = {"url": u3}; koy.call(u3, wav)
	var mac = ana.mac
	var olaylar := {}
	mac.olay.connect(func(t, _v): olaylar[t] = olaylar.get(t, 0) + 1)
	mac.anlatim.connect(func(t, _v): olaylar["~" + t] = olaylar.get("~" + t, 0) + 1)
	var bas := Time.get_ticks_msec()
	print("döngü başlıyor")
	while Time.get_ticks_msec() - bas < 150000 and mac.durum != "bitti": await physics_frame
	print("dakika: ", mac.dakika(), "  skor: ", mac.skor[1], "-", mac.skor[-1])
	print("olaylar: ", olaylar)
	var say := {}
	for g in an.gunluk: say[g[1]] = say.get(g[1], 0) + 1
	print("çalınan: ", say, "  çözülemeyen: ", an.cozulemeyen)
	for g in an.gunluk.slice(0, 90): print("  ", g)
	quit()
