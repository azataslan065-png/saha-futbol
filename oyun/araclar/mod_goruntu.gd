extends SceneTree
# Antrenman modları, gol tekrarı ve maç sonu ekranı görüntüleri. Kullanım: -- --oyna <klasör>
var k := ""
func _foto(ad: String):
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/" + ad + ".jpg", 0.86)

func _sahne() -> Node3D:
	for c in root.get_children():
		if c is Node3D: c.queue_free()
	await process_frame
	var a: Node3D = load("res://ana.tscn").instantiate(); root.add_child(a)
	return a

func _initialize():
	create_timer(600).timeout.connect(func(): quit(1))
	k = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	var ayar = root.get_node("Ayar")
	ayar.profil["takim"] = "Azatspor FK"
	ayar.saat = "aksam"; ayar.hava = "gunesli"
	for m in ([] if OS.get_cmdline_user_args().has("--yalniz-mac") else ["penalti", "serbest_vurus", "surme"]):
		ayar.mac = {"tur": "antrenman", "mod": m, "saat": "aksam", "hava": "gunesli"}
		var a := await _sahne()
		for i in 120: await physics_frame
		if m == "surme":
			for i in 90:
				a.mac.kontrol.sur(Vector3(6, 0, 2.5 * sin(i * 0.1)), 1.0 / 60.0)
				await physics_frame
		await _foto("antrenman_" + m)
	# maç: gol + tekrar
	ayar.mac = {"tur": "lig", "saat": "aksam", "hava": "yagmur"}
	var a := await _sahne()
	for i in 200: await physics_frame
	var m = a.mac
	m.durum = "oyun"; m.surucu = null
	var atan: Futbolcu = m.takim[1][9]
	atan.position = Vector3(m.hy(1) * 38.0, 0, 4.0)
	a.top.position = atan.position + Vector3(m.hy(1) * 0.8, 0.11, 0)
	m._son_dokunan = atan
	m.takim[-1][0].position = Vector3(m.hy(1) * 50.0, 0, -12.0)
	m.takim[-1][0].set_meta("oyunda", false)
	a.top.vur(Vector3(m.hy(1) * 26.0, 3.0, -2.5))
	for i in 40: await physics_frame
	m.takim[-1][0].set_meta("oyunda", true)
	print("skor ", m.skor, " durum ", m.durum)
	for i in 180: await physics_frame
	for i in 70: await physics_frame
	await _foto("tekrar_1")
	for i in 260: await physics_frame
	await _foto("tekrar_2")
	while a.tekrar.oynuyor: await physics_frame
	# maç sonu
	m.devre = 2; m.uzatma[2] = 1; m.sure = 95.0 * m.SURE_DAKIKA_SN
	await create_timer(5.0).timeout
	for i in 5: await process_frame
	await _foto("mac_sonu")
	quit()
