extends SceneTree
func _initialize():
	await process_frame
	var S = load("res://cekirdek/sponsorluk.gd")
	var A = root.get_node("Ayar")
	A.profil = {"ad": "AZAT", "sponsor": {"ad": "Eski", "led": "ESKİ", "ucret": 50, "kalan": 2, "renk": "#fff"}}
	var a = S.aktif(); print("göç: ", a.forma.ad, " kalan ", a.forma.kalan, " tur ", a.forma.tur, " eski silindi ", not A.profil.has("sponsor"))
	print("forma dolu → ", S.kabul({"ad": "X", "tur": "forma", "sure": 3, "ucret": 10}))
	print("stadyum1 → '", S.kabul({"ad": "K", "tur": "stadyum", "sure": 2, "ucret": 100, "hedef": "gol", "hedef_sayi": 3, "prim": 500}), "'")
	print("stadyum2 → '", S.kabul({"ad": "L", "tur": "stadyum", "sure": 5, "ucret": 30, "hedef": "gol_yemeden", "hedef_sayi": 1, "prim": 200}), "'")
	print("stadyum3 → ", S.kabul({"ad": "M", "tur": "stadyum", "sure": 5, "ucret": 30}))
	print("maç1 (2-0): ", S.mac_sonu(2, 0))
	print("maç2 (1-1): ", S.mac_sonu(1, 1))
	print("kalan: ", S.hepsi().map(func(x): return "%s:%d" % [x.ad, x.kalan]))
	print("maç3 (0-0): ", S.mac_sonu(0, 0))
	print("kalan: ", S.hepsi().map(func(x): return "%s:%d" % [x.ad, x.kalan]))
	quit()
