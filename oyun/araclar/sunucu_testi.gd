extends SceneTree
# Bağlantı testi (GitHub Actions'ta çalışır): Ortak sistem (Admin Paneli) + oyunun kendi Firebase'i.
func _initialize():
	create_timer(90).timeout.connect(func(): print("SUNUCU TESTİ: zaman aşımı"); quit(1))
	await process_frame
	var o = root.get_node("Ortak"); var s = root.get_node("Sunucu")
	var ay = await o.oku("uygulamaAyar/saha-futbol")
	print("SUNUCU TESTİ: ortak bağlantı=", o.baglanti, " uygulamaAyar=", ay)
	var oz = await o.oku("uygulamaOzel/saha-futbol")
	print("SUNUCU TESTİ: oyun ayarları=", oz)
	var d: String = await o.ad_kontrol("Azat Aslan")
	print("SUNUCU TESTİ: 'Azat Aslan' ortak hesap durumu=", d)
	var m: String = await o.misafir()
	print("SUNUCU TESTİ: misafir giriş=", m, " uid=", o.oyuncu.get("uid", "").substr(0, 6), "…")
	var c = await o.oku("oyunKayit/saha-futbol/" + o.oyuncu.get("uid", "x"))
	print("SUNUCU TESTİ: oyun kaydı yazıldı=", c is Dictionary)
	await o.sil("cevrimici/saha-futbol/" + o.oyuncu.get("uid", "x"))
	print("SUNUCU TESTİ: oyun Firebase yapılandırma=", s.cevrimici, " giriş=", await s.ortak_giris("test.botu@sahafutbol.oyun", "testbotu123"))
	print("SUNUCU TESTİ: lig yazma=", await s.yaz("lig/s0/sonuclar/deneme_%d" % Time.get_ticks_usec(), {"ev": "A", "dep": "B", "skor": [1, 0]}))
	quit()
