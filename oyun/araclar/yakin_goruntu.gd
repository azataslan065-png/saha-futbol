extends SceneTree
# Maçtan yakın çekim: topa bakarak geri/yana kayan savunmacı ve depar atan oyuncu (gövde eğimi).
#   godot --path . -s araclar/yakin_goruntu.gd -- --oyna <klasör>
var k := ""
func _foto(ad: String):
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/" + ad + ".jpg", 0.88)

func _initialize():
	create_timer(500).timeout.connect(func(): quit(1))
	var a := OS.get_cmdline_user_args(); k = a[a.size() - 1]
	var ana: Node3D = load("res://ana.tscn").instantiate()
	ana.set_meta("yapay_ev", true); root.add_child(ana)
	for i in 240: await physics_frame
	var m = ana.mac
	var cekilen := {}
	var kam: Camera3D = ana.kamera
	for deneme in 900:
		await physics_frame
		for t in [1, -1]:
			for o in m._aktif(t):
				var v: float = o.hiz.length()
				var tur := ""
				if o.bakis.length() > 0.1 and v > 1.2 and not m._kaleci(o):
					var ileri: Vector3 = o.global_transform.basis.z
					if o.hiz.normalized().dot(ileri) < -0.3: tur = "geri"
					elif absf(o.hiz.normalized().dot(ileri)) < 0.4: tur = "yan"
				elif v > 6.8 and o != m.surucu: tur = "depar"
				if tur == "" or cekilen.has(tur): continue
				cekilen[tur] = true
				ana.set_physics_process(false)          # kamera elle
				var p: Vector3 = o.position
				var yan: Vector3 = o.global_transform.basis.x
				kam.fov = 32.0
				kam.position = p + yan * 5.5 + Vector3(0, 1.3, 0) + o.global_transform.basis.z * 1.5
				kam.look_at(p + Vector3(0, 1.0, 0))
				ana.golge_odak = p
				for i in 2: await process_frame
				await _foto("yakin_" + tur)
				ana.set_physics_process(true)
		if cekilen.size() >= 3: break
	print("çekilen: ", cekilen.keys())
	quit()
