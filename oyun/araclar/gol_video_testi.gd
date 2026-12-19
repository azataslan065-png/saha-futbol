# Gol videosu (Z17): gol atılır, maç sonu ekranından GIF kaydedilir; süre ve dosya
extends SceneTree
func _initialize():
	create_timer(600).timeout.connect(func(): quit(1))
	var k: String = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "ilk_giris": false, "sl": 2500, "son_odul": "", "stadyum": 5}
	ayar.mac = {"tur": "serbest", "hava": "acik", "saat": "gunduz", "rakip_adi": "Fehimspor FK"}
	ayar.tekrarlar = false
	var a: Node3D = load("res://ana.tscn").instantiate(); root.add_child(a)
	var m = a.mac; m.bekle = false
	for i in 200: await physics_frame
	var o = m.takim[1][9]; var hx: float = m.hy(1) * 52.5
	o.position = Vector3(hx - m.hy(1) * 14.0, 0, 6.0); m._son_dokunan = o; m.surucu = o
	m.durum = "oyun"
	for i in 20: await physics_frame
	m.surucu = null
	m.top.position = o.position + Vector3(m.hy(1) * 0.7, 0.2, 0); m.top.vur((Vector3(hx + m.hy(1) * 0.5, 0.8, 1.5) - m.top.position).normalized() * 24.0)
	var n := 0
	while a.tekrar.klipler.is_empty() and n < 240: await physics_frame; n += 1
	if a.tekrar.klipler.is_empty(): a.tekrar.gol_klibi_sakla("Test", 12)
	print("klip ", a.tekrar.klipler.size(), " kare ", a.tekrar.klipler[0].kareler.size() if not a.tekrar.klipler.is_empty() else 0)
	m.bekle = true
	var cl := CanvasLayer.new(); cl.layer = 10; a.add_child(cl)
	var ms = load("res://arayuz/mac_sonu.gd").new(); cl.add_child(ms); ms.goster(a)
	var t := Time.get_ticks_msec()
	await ms._gol_videosu(a.tekrar.klipler[0])
	print("video süresi ", (Time.get_ticks_msec() - t) / 1000.0, " sn · ", ms._bilgi.text)
	print("YOL ", ProjectSettings.globalize_path(ms.son_video))
	quit()
