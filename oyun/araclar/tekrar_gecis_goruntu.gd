# Tekrar geçişi görüntüleri: şeritler kapanırken, amblem (tam kapalı), tekrar sırasında rozet, ağır çekim geçişi
extends SceneTree
var k := ""
func _kaydet(ad: String):
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/" + ad + ".jpg", 0.85)
	print("KARE ", ad)
func _initialize():
	create_timer(400).timeout.connect(func(): quit(1))
	k = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.mac = {"tur": "serbest", "hava": "gunesli", "saat": "gunduz", "rakip_adi": "DEP"}
	var a: Node3D = load("res://ana.tscn").instantiate(); root.add_child(a)
	a.mac.bekle = false
	for i in 300: await physics_frame
	var tk = a.tekrar; var g = tk.gecis
	tk.gol_klibi_sakla("deneme", 12)
	tk.oynat(tk.klipler[-1].kareler, [["yayin", 1.0], ["kale", 0.5]], "TEKRAR  12'  deneme")
	var alinan := {}
	var n := 0
	while tk.oynuyor or g._f > 0.0:
		await process_frame; n += 1
		var f: float = g._f
		if f > 0.35 and f < 0.75 and not alinan.has("a"): alinan["a"] = 1; await _kaydet("1_kapaniyor")
		elif f >= 1.0 and f < 1.05 and not alinan.has("b"): alinan["b"] = 1; await _kaydet("2_amblem")
		elif f > 1.3 and f < 1.7 and not alinan.has("c"): alinan["c"] = 1; await _kaydet("3_aciliyor")
		elif f == 0.0 and g.rozet_yazi == "TEKRAR" and not alinan.has("d") and n > 60: alinan["d"] = 1; await _kaydet("4_tekrar_rozet")
		elif f == 0.0 and g.rozet_yazi == "AĞIR ÇEKİM" and not alinan.has("e"): alinan["e"] = 1; await _kaydet("5_agir_cekim")
		if n > 6000: break
	print("bitti oynuyor=", tk.oynuyor)
	quit()
