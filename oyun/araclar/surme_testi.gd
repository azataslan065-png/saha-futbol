# Top sürme testi: tek oyuncu (diğerleri sahadan alınır), çubuk senaryosu: hafif koşu → 90° dönüş → depar → bırak (dur)
# → yavaş yürüme geri. Ölçüm: dokunuş sayısı/aralığı, top–oyuncu uzaklığı (en az/ort/en çok), topun serbest
# yuvarlandığı kare oranı (top hızı ≠ oyuncu hızı), sahiplik kaybı.
#   godot --headless --fixed-fps 60 --path . -s araclar/surme_testi.gd
extends SceneTree

func _initialize():
	create_timer(600).timeout.connect(func(): quit(1))
	var ana: Node3D = load("res://ana.tscn").instantiate()
	root.add_child(ana)
	await process_frame
	await physics_frame
	var mac = ana.mac
	var k = mac.takim[1][9]
	for t in [1, -1]:
		for o in mac.takim[t]:
			if o != k: mac._oyundan_cik(o)
	mac.kontrol = k
	var g = ana.dokunmatik
	mac.durum = "oyun"
	k.position = Vector3(-40, 0, -14)
	mac.top.position = Vector3(-39.4, 0.11, -14); mac.top.hiz = Vector3.ZERO
	mac._al(k)
	var plan := [[3.0, Vector2(0.6, 0), false, "koşu (yarım)"], [4.0, Vector2(1, 0), true, "depar düz"],
		[2.0, Vector2(0, 1), true, "90° dönüş"], [2.5, Vector2(0, 1), true, "depar (yeni yön)"], [2.0, Vector2.ZERO, false, "bırak/dur"],
		[3.0, Vector2(-0.3, 0), false, "yürüme geri"]]
	var satir := []
	var top_kayip := 0
	for p in plan:
		var n := int(p[0] * 60.0)
		var d0: int = mac.dokunus_say
		var dmin := 99.0; var dmax := 0.0; var dtop := 0.0; var serbest := 0; var yap := 0
		for i in n:
			g.yon = p[1]; g.basili["kos"] = p[2]
			await physics_frame
			if p[3] in ["bırak/dur", "yürüme geri"] and i % 10 == 0:
				print("%3d oy(%.1f,%.1f) v(%.1f,%.1f)  top(%.1f,%.1f) th(%.1f,%.1f) dok=%d sur=%s" % [i, k.position.x, k.position.z, k.hiz.x, k.hiz.z, mac.top.position.x, mac.top.position.z, mac.top.hiz.x, mac.top.hiz.z, mac.dokunus_say, mac.surucu == k])
			if mac.surucu != k:
				top_kayip += 1
			var d := Vector2(mac.top.position.x - k.position.x, mac.top.position.z - k.position.z).length()
			dmin = minf(dmin, d); dmax = maxf(dmax, d); dtop += d
			var fark := Vector2(mac.top.hiz.x - k.hiz.x, mac.top.hiz.z - k.hiz.z).length()
			if fark > 0.25: serbest += 1
			if fark < 0.02 and k.hiz.length() > 1.0: yap += 1
		var dk: int = mac.dokunus_say - d0
		satir.append("%-11s dokunuş %2d (%.2f sn'de bir)  uzaklık en az %.2f ort %.2f en çok %.2f m  serbest yuvarlanma %%%d  yapışık kare %d  oyuncu hızı %.1f m/s" % [
			p[3], dk, p[0] / maxf(dk, 1), dmin, dtop / n, dmax, int(100.0 * serbest / n), yap, k.hiz.length()])
	satir.append("sahipliğin kaybolduğu kare: %d" % top_kayip)
	print("\n".join(satir))
	var f := FileAccess.open("res://araclar/raporlar/surme_testi.txt", FileAccess.WRITE); f.store_string("\n".join(satir) + "\n"); f.close()
	quit()
