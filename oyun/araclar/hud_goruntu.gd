# Maç içi arayüz, duraklatma ve maç sonu görüntüleri: godot --path . -s araclar/hud_goruntu.gd -- --oyna --hava=gunesli <klasör>
extends SceneTree
func _kaydet(k: String, ad: String):
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/" + ad + ".jpg", 0.86)

func _initialize():
	create_timer(600).timeout.connect(func(): quit(1))
	var a := OS.get_cmdline_user_args(); var k: String = a[a.size() - 1]
	var ana: Node3D = load("res://ana.tscn").instantiate(); root.add_child(ana)
	for i in 30: await process_frame
	var d = ana.dokunmatik
	d._cubuk_parmak = 1; d._cubuk_merkez = Vector2(230, 420); d._cubuk_uc = Vector2(290, 390)
	d.yon = Vector2(0.8, -0.4); d.basili["kos"] = true
	for i in 140: await physics_frame
	# olay şeridi için örnek gol ve kart
	ana.mac.skor[1] = 1; ana.mac.olaylar.append([23, "gol", 1, "Ateş"])
	d.basili["sut"] = true; d.sure["sut"] = 0.55
	await _kaydet(k, "hud")
	d.basili["sut"] = false; d._cubuk_parmak = -1
	ana.menu.ac(false)
	await _kaydet(k, "duraklat")
	ana.menu.kapat()
	ana.mac.ist[1]["sut"] = 9; ana.mac.ist[-1]["sut"] = 4
	ana.mac.olaylar.append([57, "sari", -1, "Keskin"])
	ana._mac_bitti()
	await create_timer(3.2).timeout
	for i in 20: await process_frame
	await _kaydet(k, "mac_sonu")
	var kay = ana._mac_sonu.find_children("*", "ScrollContainer", true, false)[0]
	kay.scroll_vertical = 100000
	await _kaydet(k, "mac_sonu_alt")
	quit()
