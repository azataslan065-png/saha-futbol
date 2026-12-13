extends SceneTree
# Firebase bağlantı testi (GitHub Actions'ta çalışır): giriş, açılış durumu, yazma/okuma.
func _initialize():
	create_timer(60).timeout.connect(func(): print("SUNUCU TESTİ: zaman aşımı"); quit(1))
	await process_frame
	var s = root.get_node("Sunucu")
	print("SUNUCU TESTİ: yapılandırma var=", s.cevrimici)
	var g: String = await s.giris("Test Botu", "testbotu123")
	print("SUNUCU TESTİ: giriş=", g, " uid=", s.kullanici_id)
	var d: Dictionary = await s.acilis_durumu()
	print("SUNUCU TESTİ: açılış=", d, " son_hata=", s.son_hata)
	var w: bool = await s.yaz("oyuncular/%s/son_giris" % s.kullanici_id, Time.get_unix_time_from_system())
	print("SUNUCU TESTİ: kendi verisine yazma=", w)
	var o = await s.oku("oyuncular/%s/son_giris" % s.kullanici_id)
	print("SUNUCU TESTİ: okuma=", o, " son_hata=", s.son_hata)
	quit()
