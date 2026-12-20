# Sponsor yönetimi testi: panelden değişiklik, sonlandırma (oyuncuya özel / herkes), kapatma
extends SceneTree
func _initialize():
	await process_frame
	var ayar = root.get_node("Ayar"); var ortak = root.get_node("Ortak")
	var S = load("res://cekirdek/sponsorluk.gd")
	ayar.profil = {"ad": "AZAT", "takim": "Azatspor FK", "sl": 0}
	ortak.ayarlar = {"t": 1, "sponsorlar": [{"ad": "Aslan Market", "tur": "stadyum", "ucret": 100, "sure": 10, "acik": true}, {"ad": "Gül Sigorta", "tur": "forma", "ucret": 200, "sure": 10, "logo": "https://x/l.jpg#foto", "acik": true}]}
	for t in S.teklifler(): print("kabul ", t.ad, " → ", S.kabul(t))
	print("aktif: ", S.hepsi().map(func(x): return "%s %d SL logo=%s" % [x.ad, x.ucret, x.logo]))
	ortak.ayarlar.sponsorlar[0].ucret = 350
	print("ücret değişti: ", S.hepsi().map(func(x): return "%s %d" % [x.ad, x.ucret]))
	ortak.ayarlar["sponsor_iptal"] = [{"sponsor": "aslan market", "oyuncu": "BAŞKASI", "acik": true}]
	print("başkasına iptal: ", S.hepsi().size(), " sözleşme")
	ortak.ayarlar["sponsor_iptal"] = [{"sponsor": "Aslan Market", "oyuncu": "azat", "acik": true}]
	print("bana iptal: ", S.hepsi().map(func(x): return x.ad), " · teklif olarak geri gelmez: ", S.teklifler().size() == 0)
	ortak.ayarlar.sponsorlar[1].acik = false
	print("satır kapandı: ", S.hepsi().size(), " sözleşme")
	quit()
