extends SceneTree
# Çevrimiçi maç testi (GitHub Actions'ta iki ayrı süreç): godot --headless -s araclar/ag_testi.gd -- --oyna --rol=ev|dep --mac=<id>
func _initialize():
	create_timer(120).timeout.connect(func(): print("AĞ TESTİ: zaman aşımı"); quit(1))
	await process_frame
	var a := OS.get_cmdline_user_args()
	var rol := ""; var id := ""
	for x in a:
		if x.begins_with("--rol="): rol = x.trim_prefix("--rol=")
		if x.begins_with("--mac="): id = x.trim_prefix("--mac=")
	var s = root.get_node("Sunucu"); var ay = root.get_node("Ayar")
	var giris: bool = await s.ortak_giris("ag.%s@sahafutbol.oyun" % ("ev" if rol == "izle" else rol), "agtesti123")
	print("AĞ TESTİ [%s]: giriş=%s" % [rol, giris])
	if rol == "ev":
		await s.yaz("maclar/" + id, {"ev": s.kullanici_id, "ev_ad": "Ev Botu", "durum": "bekliyor", "t": {".sv": "timestamp"}})
		for i in 40:
			var m = await s.oku("maclar/" + id)
			if m is Dictionary and m.has("dep"): break
			await create_timer(0.5).timeout
	elif rol == "dep":
		for i in 40:
			var m = await s.oku("maclar/" + id)
			if m is Dictionary and m.has("ev"): break
			await create_timer(0.5).timeout
		await s.yaz("maclar/%s/dep" % id, s.kullanici_id); await s.yaz("maclar/%s/dep_ad" % id, "Dep Botu")
	else:
		# izleyici: canlı listesinde maç görünene kadar bekler
		var bulundu := false
		for i in 40:
			var c = await s.oku("canli")
			if c is Dictionary and c.has(id): bulundu = true; break
			await create_timer(0.5).timeout
		print("AĞ TESTİ [izle]: canlı listesinde maç=", bulundu)
	ay.mac = {"tur": "arkadas", "ag_rol": rol, "ag_mac": id, "ev_ad": "Ev Botu", "dep_ad": "Dep Botu", "hava": "gunesli", "saat": "aksam"}
	var ana: Node3D = load("res://ana.tscn").instantiate(); root.add_child(ana)
	for i in 30: await physics_frame
	var ilk: Vector3 = ana.mac.takim[-1][9].position
	var t0 := Time.get_ticks_msec()
	var du_goruldu := false; var bekle_goruldu := false
	while Time.get_ticks_msec() - t0 < 25000:
		var gecen := Time.get_ticks_msec() - t0
		if rol == "dep":
			ana.dokunmatik.yon = Vector2(1, 0)            # misafir: çubuk sağa (ekran) → dünya -x
			if ana.ag.karsi_duraklatti: du_goruldu = true
		else:
			# duraklatma yansıması: ev sahibi 14.–18. sn arası duraklatır (misafir "duraklattı" görmeli)
			if gecen > 14000 and gecen < 18000 and not ana.ag.ben_duraklattim: ana.ag.duraklat(true)
			if gecen >= 18000 and ana.ag.ben_duraklattim: ana.ag.duraklat(false)
			if ana.mac.bekle: bekle_goruldu = true
		await physics_frame
	print("AĞ TESTİ [%s]: duraklatma yansıması — %s" % [rol, ("misafir gördü=" + str(du_goruldu)) if rol == "dep" else ("ev sahibinde maç bekledi=" + str(bekle_goruldu))])
	if rol == "ev":
		var g = ana.mac.uzak_giris
		print("AĞ TESTİ [ev]: misafirden son tuş paketi=%s · misafir oyuncusu %.1f m hareket etti · yön=%s" % [str(ana.ag._son_veri > 0), ilk.distance_to(ana.mac.kontrol_dep.position if ana.mac.kontrol_dep else ilk), str(g.yon if g else "yok")])
		print("AĞ TESTİ [ev]: yayımlanan anlık görüntü=%d" % ana.ag._kare)
	elif rol == "izle":
		print("AĞ TESTİ [izle]: alınan son görüntü no=%s · skor yazısı='%s' · düğmeler gizli=%s" % [str(ana.ag._simdiki.get("k", -1)), ana.dokunmatik.skor_yazi, ana.dokunmatik.gizli_dugmeler])
	else:
		print("AĞ TESTİ [dep]: alınan son görüntü no=%s · top=%s · skor yazısı='%s'" % [str(ana.ag._simdiki.get("k", -1)), str(ana.top.position.snapped(Vector3.ONE * 0.1)), ana.dokunmatik.skor_yazi])
	quit()
