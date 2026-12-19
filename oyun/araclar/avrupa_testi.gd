# Avrupa Kupası testi: kura, grup fikstürü, simülasyon, gruplardan çeyrek finale, final, şampiyon + Lig sayfası görüntüsü
extends SceneTree
func _initialize():
	create_timer(200).timeout.connect(func(): quit(1))
	var k: String = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "ilk_giris": false, "sl": 5000, "son_odul": "", "lig_sezon": 5}
	var L = load("res://cekirdek/lig.gd"); var A = load("res://cekirdek/avrupa.gd")
	L.yaz("sonuclar", {}); L.yaz("bekleyen", {}); L.yaz("avrupa", {})
	var v: Dictionary = A.veri()
	for g in v.gruplar: print(g, " ", v.gruplar[g])
	print("grup maçı ", v.maclar.size(), " haftalar ", v.maclar.map(func(m): return m.hafta).reduce(func(a, b): return a if a.has(b) else a + [b], []))
	# lig 6 hafta oynanmış gibi: kullanıcının haftası
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	for f in L.fikstur(): if int(f.hafta) <= 6: L.simule_et(f, rng)
	A.gecmisi_simule("Azatspor FK")
	print("açık kullanıcı maçı ", A.siradaki("Azatspor FK"))
	# her şeyi bitir
	for f in L.fikstur(): if int(f.hafta) > 6: L.simule_et(f, rng)
	for i in 6:
		for m in A._tum_maclar(): if not m.has("skor") and (m.ev == "Azatspor FK" or m.dep == "Azatspor FK"): A.simule_et(m, rng)
		A.gecmisi_simule("Azatspor FK")
	for g in ["A", "B"]: print(g, " tablo ", A.grup_tablosu(g).map(func(r): return [r[0], r[8]]))
	for e in A.veri().eleme: print(e.ad, " ", e.maclar.map(func(m): return "%s %s %s" % [m.ev, m.get("skor"), m.dep]))
	print("şampiyon ", A.sampiyon())
	var m: Node = load("res://menu.tscn").instantiate(); root.add_child(m)
	for i in 30: await process_frame
	m._lig_sekme = "avrupa"; m.sec("lig")
	for i in 10: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/avrupa.jpg", 0.85)
	print("KARE")
	quit()
