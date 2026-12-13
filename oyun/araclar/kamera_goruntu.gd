# Kamera açıları görüntüsü: godot --path . -s araclar/kamera_goruntu.gd -- --oyna <klasör>
# Her açı/ayar için top belirli bir yere konur, kamera oturana kadar beklenir, görüntü alınır.
extends SceneTree
func _initialize():
	create_timer(800).timeout.connect(func(): quit(1))
	var a := OS.get_cmdline_user_args()
	var klasor: String = a[a.size() - 1]
	var ana: Node3D = load("res://ana.tscn").instantiate(); root.add_child(ana)
	for i in 20: await process_frame
	var mac = ana.mac
	for t in [1, -1]:
		for o in mac.takim[t]: o.set_physics_process(false)
	mac.set_physics_process(false); mac.process_mode = Node.PROCESS_MODE_DISABLED
	var durumlar := [["yayin", 0.0, 0.0, Vector3(0, 0.11, 28)], ["yayin", 1.0, -1.0, Vector3(-30, 0.11, 30)],
		["genis", 1.0, -1.0, Vector3(20, 0.11, 25)], ["yakin", -1.0, 1.0, Vector3(40, 0.11, -20)],
		["yayin", 0.0, 0.0, Vector3(51, 0.11, 33)], ["arka", 0.0, 0.0, Vector3(-48, 0.11, 30)]]
	var n := 0
	for d in durumlar:
		ana.kamera_turu = d[0]; var ay = root.get_node("Ayar"); ay.kamera_yukseklik = d[1]; ay.kamera_yakinlik = d[2]
		ana.top.position = d[3]; ana.top.hiz = Vector3.ZERO
		if mac.kontrol: mac.kontrol.position = d[3] - Vector3(1, 0, 0)
		ana._k_ilk = true
		for i in 40: await process_frame
		await RenderingServer.frame_post_draw
		n += 1
		root.get_viewport().get_texture().get_image().save_jpg(klasor + "/kam_%d_%s.jpg" % [n, d[0]], 0.85)
	quit()
