# Tekrar geçişi temaları: lig / kupa / avrupa — kapanışın 4 anı
extends SceneTree
func _initialize():
	var k: String = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	await process_frame
	var arka := ColorRect.new(); arka.color = Color(0.2, 0.45, 0.2); root.add_child(arka); arka.size = Vector2(1280, 592)
	for tema in ["lig", "kupa", "avrupa"]:
		var g = load("res://arayuz/tekrar_gecis.gd").new(); g.tema = tema; root.add_child(g)
		await process_frame
		for f in [0.3, 0.55, 0.8, 1.4]:
			g._ayarla(f)
			await RenderingServer.frame_post_draw
			root.get_viewport().get_texture().get_image().save_jpg(k + "/g_%s_%d.jpg" % [tema, int(f * 100)], 0.8)
		g.queue_free()
		await process_frame
	print("KARE")
	quit()
