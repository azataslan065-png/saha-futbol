# Top fiziği testi (başsız): godot --headless --fixed-fps 60 --path . -s araclar/top_testi.gd
extends SceneTree
func _initialize():
	create_timer(120).timeout.connect(func(): quit(1))
	var ana: Node3D = load("res://ana.tscn").instantiate(); root.add_child(ana); await process_frame
	var top := Top.new(); ana.add_child(top); top.kaleler = ana.saha.kaleler
	var dt := 1.0 / 60.0
	# 1) dikey düşme: sekme oranı
	top.position = Vector3(0, 3, 0); top.vur(Vector3.ZERO)
	var tepe := []; var onceki_vy := 0.0
	for i in 600:
		top.adim(dt)
		if onceki_vy > 0.0 and top.hiz.y <= 0.0: tepe.append(snappedf(top.position.y, 0.01))
		onceki_vy = top.hiz.y
	print("1) 3 m'den düşme, sekme tepeleri: ", tepe.slice(0, 4))
	# 2) yerden pas 15 m/s: durma mesafesi ve süresi (kuru / ıslak / kar)
	for z in ["kuru", "islak", "kar"]:
		top.zemin = z; top.position = Vector3(-40, Top.R, 0); top.vur(Vector3(15, 0, 0))
		var t := 0.0
		while top.hiz.length() > 0.05 and t < 30.0: top.adim(dt); t += dt
		print("2) 15 m/s yerden pas, zemin %s: %.1f m, %.1f s" % [z, top.position.x + 40.0, t])
	top.zemin = "kuru"
	# 3) falsolu şut: 25 m/s, 10° yukarı, dikey eksende 60 rad/s dönüş → yana sapma
	for f in [0.0, 60.0]:
		top.position = Vector3(25, Top.R, 0); top.vur(Vector3(25 * cos(0.17), 25 * sin(0.17), 0), Vector3(0, f, 0))
		var en := 0.0
		while top.position.x < 52.0 and top.position.y > 0.0 and top.hiz.x > 0.0:
			top.adim(dt); en = maxf(en, top.position.y)
		print("3) şut falso %d rad/s: 27 m sonra yana sapma %.2f m, yükseklik %.2f m, azami %.2f m" % [f, top.position.z, top.position.y, en])
	# 4) direk: sol direğe doğru 20 m/s
	var vuruldu := [0.0]
	top.direge_carpti.connect(func(g): vuruldu[0] = g)
	top.position = Vector3(40, 1.0, -3.66); top.vur(Vector3(20, 0, 0)); top.donus = Vector3.ZERO
	for i in 80: top.adim(dt)
	print("4) direk çarpması hız %.1f m/s → sonra hız %s" % [vuruldu[0], top.hiz.snapped(Vector3.ONE * 0.1)])
	# 5) ağ: kalenin ortasına 22 m/s
	top.position = Vector3(45, 1.0, 0.5); top.vur(Vector3(22, 0.5, 0))
	var ag := [false]; top.aga_girdi.connect(func(y): ag[0] = true)
	for i in 120: top.adim(dt); await physics_frame
	print("5) ağ: girdi=%s, top konumu %s, hız %.1f m/s" % [ag[0], top.position.snapped(Vector3.ONE * 0.01), top.hiz.length()])
	quit()
