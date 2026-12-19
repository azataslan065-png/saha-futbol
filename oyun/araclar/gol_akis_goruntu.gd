# Gol akışı (sevinç seçenekleri, sevinç, dönüş, kaleci topu atar) ve duran top hazırlığı (taç: vurucu topu alıp getirir)
extends SceneTree
var k := ""
func _kaydet(ad: String):
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/" + ad + ".jpg", 0.85)
	print("KARE ", ad)
func _initialize():
	create_timer(600).timeout.connect(func(): quit(1))
	k = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "ilk_giris": false, "sl": 2500, "son_odul": ""}
	ayar.mac = {"tur": "serbest", "hava": "gunesli", "saat": "gunduz", "rakip_adi": "Fehimspor FK"}
	ayar.tekrarlar = false
	var a: Node3D = load("res://ana.tscn").instantiate(); root.add_child(a)
	var m = a.mac; m.bekle = false
	for i in 120: await physics_frame
	# kullanıcı golü: forvet kalenin önünde, top ağlara
	var o = m.takim[1][9]; var hx: float = m.hy(1) * 52.5
	o.position = Vector3(hx - m.hy(1) * 6.0, 0, 2.0); m._son_dokunan = o
	m.durum = "oyun"; m.surucu = null
	m.top.position = Vector3(hx + m.hy(1) * 0.6, 0.5, 1.0); m.top.vur(Vector3(m.hy(1) * 8.0, 0, 0))
	var n := 0
	while m.durum != "gol" and n < 300: await physics_frame; n += 1
	print("durum ", m.durum, " asama ", m._gol.get("asama"))
	for i in 40: await physics_frame
	await _kaydet("1_sevinc_secenek")
	a._sevinc_kutu.get_child(1).pressed.emit()
	for i in 100: await physics_frame
	await _kaydet("2_sevinc")
	while m._gol.get("asama", "") == "sevinc": await physics_frame
	for i in 120: await physics_frame
	await _kaydet("3_donus")
	while m.durum == "gol": await physics_frame
	print("santra durum=", m.durum, " tur=", m.duran.get("tur"))
	await _kaydet("4_santra")
	# taç: top auta
	for i in 60: await physics_frame
	m.durum = "oyun"; m.surucu = null; m._son_dokunan = m.takim[-1][5]
	m.top.position = Vector3(5, 0.2, 33.0); m.top.vur(Vector3(0, 0, 6))
	n = 0
	while not m.duran.has("hz") and n < 200: await physics_frame; n += 1
	print("taç hazırlık ", m.duran.has("hz"), " vurucu ", m.duran.vurucu.name)
	for i in 50: await physics_frame
	await _kaydet("5_tac_getir")
	n = 0
	while m.duran.has("hz") and n < 600: await physics_frame; n += 1
	print("taç hazır, süre ", n / 60.0, " top y ", m.top.position.y)
	await _kaydet("6_tac_hazir")
	quit()
