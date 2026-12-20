# Uçtan uca: lig maçı sonu → Kulup.mac_sonu (rakip, memnuniyet, müze, kamp, hakem, milli) + haberler + sezon sonu
extends SceneTree
func _initialize():
	create_timer(200).timeout.connect(func(): quit(1))
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "ilk_giris": false, "sl": 20000, "son_odul": "", "stadyum": 3, "lig_sezon": 1}
	var R = load("res://cekirdek/rakiplik.gd"); var K = load("res://cekirdek/kulup.gd"); var H = load("res://cekirdek/haberler.gd"); var L = load("res://cekirdek/lig.gd")
	var rakip: String = R.ad()
	var f: Dictionary = L.siradaki("Azatspor FK")
	ayar.mac = {"tur": "lig", "hava": "acik", "saat": "gunduz", "rakip_adi": rakip, "ev_sahibi": true, "fikstur_id": str(f.get("id", "")), "hakem": "Erdal Kocabaş"}
	var a: Node3D = load("res://ana.tscn").instantiate(); root.add_child(a)
	a.mac.bekle = false
	for i in 30: await physics_frame
	var m = a.mac
	m.skor[1] = 3; m.skor[-1] = 0
	var oy: Array = m.takim[1].filter(func(o): return o.bilgi)
	m.olaylar = [[12, "gol", 1, str(oy[9].bilgi.soyad)], [40, "tartismali", -1, "x"], [55, "gol", 1, str(oy[9].bilgi.soyad)], [80, "gol", 1, str(oy[9].bilgi.soyad)], [81, "sari", -1, "y"]]
	m.tartisma = 1
	print("derbi: ", a._derbi, " rakip ", rakip, " hakem ", m.hakem.ad)
	for n in K.mac_sonu(m, a): print("  · ", n)
	H.mac_sonu(m, a)
	print("haber sayısı: ", H.liste().size(), " ilk: ", H.liste()[0].baslik)
	print("müze oyuncular: ", load("res://cekirdek/muze.gd").efsaneler("gol", 2))
	for n in K.sezon_sonu(1, "super"): print("  sezon · ", n)
	print("arşiv: ", load("res://cekirdek/muze.gd").veri().arsiv, " kupalar ", load("res://cekirdek/muze.gd").kupalar())
	quit()
