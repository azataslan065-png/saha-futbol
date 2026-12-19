# Çalım hareketleri testi: her hareketi iyi ve zayıf oyuncuyla 10'ar kez dener, başarı ve rakip şaşırtma sayar
extends SceneTree
func _initialize():
	create_timer(300).timeout.connect(func(): quit(1))
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "ilk_giris": false, "sl": 9000, "son_odul": "", "stadyum": 1}
	ayar.mac = {"tur": "serbest", "hava": "acik", "saat": "gunduz", "rakip_adi": "Fehimspor FK"}
	var a: Node3D = load("res://ana.tscn").instantiate(); root.add_child(a)
	var m = a.mac; m.bekle = false
	for i in 60: await physics_frame
	var o = null
	for x in m._aktif(1):
		if not m._kaleci(x): o = x; break
	var rakip = null
	for x in m._aktif(-1):
		if not m._kaleci(x): rakip = x; break
	for tur in ["makas", "topuk", "rabona", "zidane"]:
		for guc in [5, 1]:
			var bas := 0; var ser := 0
			for k in 10:
				o.bilgi["yetenek"] = guc
				o.position = Vector3(0, 0, 0); o.rotation.y = PI / 2; o.hiz = Vector3(4, 0, 0)
				rakip.position = Vector3(2.0, 0, 0.3)
				m._sersem.clear(); m.kontrol = o; m._al(o); m._calim_bekleme = 0
				m._calim(o, Vector3(0, 0, 1), tur)
				if m._sersem.has(rakip): ser += 1
				if m._son_olay_basarisiz if "_son_olay_basarisiz" in m else false: pass
				for f in 30: await physics_frame
				if m.surucu == o or m._son_dokunan == o: bas += 1
			print(tur, " yıldız ", guc, ": topla kalan/pasta ", bas, "/10, rakip şaşırdı ", ser, "/10")
	o.bilgi.erase("yetenek")
	quit()
