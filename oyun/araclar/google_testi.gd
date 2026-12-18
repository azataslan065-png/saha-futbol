extends SceneTree
# Oyun anahtarı akışı (Google ile girişin oyun veritabanı adımı) — GitHub Actions, test veritabanları.
# 1) Eski düzen: oyun hesabı "SAHA·<şifre>" ile açılmış → 2) şifreyle giriş: anahtar üretilir, oyun hesabının şifresi anahtara çevrilir
# → 3) şifresiz giriş (Google yolu): yalnız anahtarla oyun veritabanına girilir → 4) eski şifre artık geçmez.
func _initialize():
	create_timer(100).timeout.connect(func(): print("GOOGLE TESTİ: zaman aşımı"); quit(1))
	await process_frame
	var O = root.get_node("Ortak"); var S = root.get_node("Sunucu")
	var ad := "Saha Test Botu"; var pw := "agtesti123"
	var d: String = await O.ad_kontrol(ad)
	print("GOOGLE TESTİ: ad durumu=", d)
	var profil: String = O.profil_of(ad)
	var e0: String = O.eposta(profil, 0) if d == "yeni" else str(O._bekleyen.kayit.get("authEposta", ""))
	# eski düzen hesabı (yoksa) — anahtar kaydı varsa sıfırla ki geçiş denensin
	var eski: Dictionary = await S._auth("signUp", e0, O.sifre(pw))
	print("GOOGLE TESTİ: eski düzen oyun hesabı=", eski.kod)
	var r: String = await O.giris(pw, d == "yeni")
	var uid: String = O.oyuncu.get("uid", "")
	var K = await O.oku("oyunAnahtar/%s/saha-futbol" % uid)
	print("GOOGLE TESTİ: şifreyle giriş=%s · anahtar kayıtlı=%s · oyun db=%s" % [r, K is String and str(K).length() >= 24, S.kimlik_belirteci != ""])
	S.kimlik_belirteci = ""
	var g: bool = await O._oyun_db_giris(uid, e0, "")
	print("GOOGLE TESTİ: şifresiz (Google yolu) oyun db girişi=%s durum='%s'" % [g, O.oyun_db_durum])
	var eski2: Dictionary = await S._auth("signInWithPassword", e0, O.sifre(pw))
	print("GOOGLE TESTİ: eski şifre artık=", eski2.kod)
	var y = await S.yaz("cevrimici/google_testi", {"ad": ad, "t": {".sv": "timestamp"}})
	print("GOOGLE TESTİ: oyun db yazma=", y)
	await S.yaz("cevrimici/google_testi", null)
	quit()
