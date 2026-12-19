# Y7: haftanın diğer maçları — Lig sekmesi listesi, simülasyon sonucu, izleme modu (yapay zekâlar, hız düğmesi)
extends SceneTree
func _kaydet(k: String, ad: String, n := 6):
	for i in n: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/" + ad + ".jpg", 0.86)
	print("KARE ", ad)
func _initialize():
	create_timer(500).timeout.connect(func(): quit(1))
	var k: String = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "ilk_giris": false, "sl": 2500, "son_odul": ""}
	var lig = load("res://cekirdek/lig.gd")
	var tkm = load("res://cekirdek/takimlar.gd")
	var fk: Array = lig.fikstur()
	lig.yaz("bekleyen", {})
	var s := {}
	for f in fk:                                  # 1. haftada kullanıcının maçı oynandı
		if int(f.hafta) == 1 and (f.ev == "Azatspor FK" or f.dep == "Azatspor FK"): s[f.id] = {"ev": f.ev, "dep": f.dep, "skor": [2, 1]}
	lig.yaz("sonuclar", s)
	var d: Array = lig.diger_maclar("Azatspor FK")
	print("DİĞER: ", d.map(func(x): return "%s %s-%s" % [x.hafta, x.ev, x.dep]))
	var m: Node3D = load("res://menu.tscn").instantiate(); root.add_child(m)
	for i in 40: await process_frame
	m.sec("lig"); await _kaydet(k, "1_diger_maclar")
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	var dag := {}
	for i in 400:
		var sk: Array = lig.simule_et(d[0], rng); dag[str(sk)] = dag.get(str(sk), 0) + 1
	var ort := [0.0, 0.0]
	for x in dag: var a = str_to_var(x); ort[0] += a[0] * dag[x]; ort[1] += a[1] * dag[x]
	print("SİM ortalama gol: ev %.2f dep %.2f (%s gücü %s, %s gücü %s)" % [ort[0] / 400, ort[1] / 400, d[0].ev, tkm.bul(d[0].ev).guc, d[0].dep, tkm.bul(d[0].dep).guc])
	print("bekleyende: ", lig._oku("bekleyen", {}).keys())
	print("diğer (simülasyondan sonra): ", lig.diger_maclar("Azatspor FK").size())
	m.sec("lig"); await _kaydet(k, "2_sonra")
	m.queue_free()
	lig.yaz("bekleyen", {}); lig.yaz("sonuclar", {})
	ayar.mac = {"tur": "lig", "hava": "gunesli", "saat": "gunduz", "izle": true, "ev_adi": d[0].ev, "rakip_adi": d[0].dep, "fikstur_id": str(d[0].id), "ev_sahibi": true}
	var a: Node3D = load("res://ana.tscn").instantiate(); root.add_child(a)
	print("İZLE: ", a.takim_adi(1), " – ", a.takim_adi(-1), " yapay_ev=", a.mac.yapay_ev, " kontrol=", a.mac.kontrol, " stadyum=", a.stadyum_adi())
	a.mac.bekle = false
	for i in 400: await physics_frame
	await _kaydet(k, "3_izleme", 4)
	print("İZLE sure=", a.mac.sure, " skor=", a.mac.skor)
	quit()
