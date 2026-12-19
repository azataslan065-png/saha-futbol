# İki lig (alt lig) testi: üyelik, fikstür, diğer lig tablosu, sezon sonu düşme/çıkma
extends SceneTree
func _initialize():
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "ilk_giris": false, "sl": 5000, "son_odul": "", "lig_sezon": 3}
	var L = load("res://cekirdek/lig.gd")
	L.yaz("sonuclar", {}); L.yaz("bekleyen", {})
	print("kademe ", L.kademe(), " · ", L.lig_adi(), " · üye ", L.takimlar().size(), " diğer ", L.uyeler("bir").size(), " fikstür ", L.fikstur().size())
	var rng := RandomNumberGenerator.new(); rng.seed = 3
	for f in L.fikstur(): L.simule_et(f, rng)
	var t: Array = L.tablo()
	print("tablo ilk ", t[0], " son ", t[17], " · ben ", t.filter(func(r): return r[0] == "Azatspor FK"))
	var d: Array = L.diger_tablo(); print("diğer lig ilk ", d[0], " son ", d[17])
	for n in L.yeni_sezon(): print("  ", n)
	print("yeni sezon ", L.sezon(), " kademe ", L.kademe(), " süper ", L.uyeler("super").size(), " bir ", L.uyeler("bir").size())
	quit()
