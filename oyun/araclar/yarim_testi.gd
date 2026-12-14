# Yarım maç testi: maç ortasında kaydet → sahneyi kapat → "devam" ile yeniden kur → durum aynı mı
#   godot --headless --fixed-fps 60 --path . -s araclar/yarim_testi.gd -- --oyna
extends SceneTree
func _initialize():
	create_timer(300).timeout.connect(func(): quit(1))
	await process_frame
	var ay = root.get_node("Ayar")
	ay.mac = {"tur": "serbest", "rakip_adi": "Fehimspor FK", "hava": "gunesli", "saat": "aksam"}
	var ana: Node3D = load("res://ana.tscn").instantiate(); root.add_child(ana)
	for i in 240: await physics_frame
	var m = ana.mac
	m.skor[1] = 2; m.skor[-1] = 1; m.sure = 1234.0; m.devre = 2
	m.olaylar.append([60, "gol", 1, "Ateş"])
	m._kart(m.takim[-1][5], "kirmizi")
	m.takim[1][3].set_meta("sari", 1)
	load("res://cekirdek/yarim_mac.gd").kaydet(ana)
	var once := [m.dakika(), m.skor[1], m.skor[-1], m.devre, m.olaylar.size(), m._oyunda(m.takim[-1][5]), m.takim[1][3].get_meta("sari"), m.hy(1)]
	ana.queue_free(); await process_frame; await process_frame
	ay.mac = {"tur": "serbest", "rakip_adi": "Fehimspor FK", "hava": "gunesli", "saat": "aksam", "devam": true}
	var ana2: Node3D = load("res://ana.tscn").instantiate(); root.add_child(ana2)
	for i in 5: await physics_frame
	var m2 = ana2.mac
	var sonra := [m2.dakika(), m2.skor[1], m2.skor[-1], m2.devre, m2.olaylar.size(), m2._oyunda(m2.takim[-1][5]), m2.takim[1][3].get_meta("sari"), m2.hy(1)]
	print("önce : ", once); print("sonra: ", sonra); print(("TAMAM" if once == sonra else "FARKLI"))
	quit()
