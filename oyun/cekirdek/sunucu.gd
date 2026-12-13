# Arka uç (autoload "Sunucu", istem §1, §5, §8, §9): Firebase Realtime Database + Authentication, REST ile.
# Test sürümü bütün yolları "test/" önekiyle okur ve yazar (kök verisinden tamamen ayrı).
# Yapılandırma (apiKey, databaseURL) varliklar/firebase.json'dan okunur; dosya yoksa çevrimdışı çalışır
# (bakım/güncelleme denetimi geçilir, veriler cihazda tutulur).
extends Node

const TEST := true                      # test APK'sı: "test/" öneki
var yapilandirma := {}
var cevrimici := false
var kimlik_belirteci := ""              # Firebase Auth idToken
var kullanici_id := ""
var uygulama := {}                     # test/ayarlar/uygulama (Yönetim Paneli)
var duyurular := []                     # [{baslik, metin, zaman}]
var sponsorlar := {}                    # id → {ad, led, ucret, sure}
var son_hata := 0                       # 0 tamam · -1 ağa ulaşılamadı · >0 HTTP kodu

signal hazir(durum: Dictionary)

func _ready():
	if FileAccess.file_exists("res://varliklar/firebase.json"):
		yapilandirma = JSON.parse_string(FileAccess.get_file_as_string("res://varliklar/firebase.json"))
		cevrimici = yapilandirma.has("databaseURL")

func _yol(y: String) -> String:
	return ("test/" if TEST else "") + y.trim_prefix("/")

# Uygulama açılışında: bakım modu, izinli kullanıcılar, zorunlu güncelleme, sürüm damgası
func acilis_durumu() -> Dictionary:
	var d := {"baglanti": true, "bakim": false, "izinli": false, "zorunlu_guncelleme": false, "son_surum": Ayar.SURUM}
	if not cevrimici: return d
	var r0: Variant = await oku("ayarlar/uygulama")
	# Yalnız ağa hiç ulaşılamadıysa "bağlantı sorunu"; boş veri ya da izin hatası oyunu kilitlemez
	if son_hata == -1: d.baglanti = false; return d
	if not (r0 is Dictionary): return d
	var r: Dictionary = r0
	uygulama = r
	d.bakim = r.get("bakim", false)
	var izinli: Array = r.get("bakim_izinli", [])
	d.izinli = izinli.has(Ayar.profil.get("ad", "")) or izinli.has(kullanici_id)
	d.son_surum = r.get("surum", Ayar.SURUM)
	d.zorunlu_guncelleme = r.get("zorunlu_guncelleme", false) and d.son_surum != Ayar.SURUM
	return d

func oku(yol: String) -> Variant:
	if not cevrimici: return null
	var url := "%s/%s.json%s" % [yapilandirma.databaseURL, _yol(yol), ("?auth=" + kimlik_belirteci) if kimlik_belirteci != "" else ""]
	var h := HTTPRequest.new(); add_child(h); h.timeout = 8.0
	if h.request(url) != OK: h.queue_free(); son_hata = -1; return null
	var sonuc: Array = await h.request_completed
	h.queue_free()
	if sonuc[0] != HTTPRequest.RESULT_SUCCESS: son_hata = -1; return null
	son_hata = 0 if sonuc[1] < 400 else int(sonuc[1])
	if son_hata != 0: return null
	return JSON.parse_string((sonuc[3] as PackedByteArray).get_string_from_utf8())

func yaz(yol: String, veri: Variant, yontem := HTTPClient.METHOD_PUT) -> bool:
	if not cevrimici: return false
	var url := "%s/%s.json%s" % [yapilandirma.databaseURL, _yol(yol), ("?auth=" + kimlik_belirteci) if kimlik_belirteci != "" else ""]
	var h := HTTPRequest.new(); add_child(h); h.timeout = 8.0
	if h.request(url, ["Content-Type: application/json"], yontem, JSON.stringify(veri)) != OK: h.queue_free(); return false
	var sonuc: Array = await h.request_completed
	h.queue_free()
	return sonuc[0] == HTTPRequest.RESULT_SUCCESS and sonuc[1] < 400

# Firebase Auth (e-posta/şifre; e-posta kullanıcı adından türetilir). Sonuç: "tamam" · "sifre" (yanlış şifre)
# · "kisa" (şifre 6 karakterden kısa) · "cevrimdisi" (sunucuya ulaşılamadı ya da yöntem kapalı → cihazda devam)
func giris(ad: String, sifre: String) -> String:
	if not cevrimici: return "cevrimdisi"
	if sifre.length() < 6: return "kisa"
	var r: Dictionary = await _auth("signInWithPassword", ad, sifre)
	if r.kod == "tamam": return "tamam"
	if r.kod in ["INVALID_LOGIN_CREDENTIALS", "EMAIL_NOT_FOUND"]:
		var y: Dictionary = await _auth("signUp", ad, sifre)
		if y.kod == "tamam": return "tamam"
		if y.kod == "EMAIL_EXISTS": return "sifre"
		return "cevrimdisi"
	if r.kod == "INVALID_PASSWORD": return "sifre"
	return "cevrimdisi"

func _auth(uc: String, ad: String, sifre: String) -> Dictionary:
	var url: String = "https://identitytoolkit.googleapis.com/v1/accounts:%s?key=%s" % [uc, yapilandirma.apiKey]
	var h := HTTPRequest.new(); add_child(h); h.timeout = 10.0
	var govde := JSON.stringify({"email": "%s@sahafutbol.oyun" % _eposta_adi(ad), "password": sifre, "returnSecureToken": true})
	if h.request(url, ["Content-Type: application/json"], HTTPClient.METHOD_POST, govde) != OK: h.queue_free(); return {"kod": "ag"}
	var sonuc: Array = await h.request_completed
	h.queue_free()
	if sonuc[0] != HTTPRequest.RESULT_SUCCESS: return {"kod": "ag"}
	var j = JSON.parse_string((sonuc[3] as PackedByteArray).get_string_from_utf8())
	if not (j is Dictionary): return {"kod": "ag"}
	if sonuc[1] >= 400:
		var m: String = str(j.get("error", {}).get("message", "hata"))
		return {"kod": m.split(" ")[0]}
	kimlik_belirteci = j.get("idToken", ""); kullanici_id = j.get("localId", "")
	Ayar.profil["yenileme"] = j.get("refreshToken", "")       # şifre cihazda tutulmaz, yalnız yenileme belirteci
	return {"kod": "tamam"}

# Türkçe harfler e-postada geçersiz: ad → ascii (Azat Aslan → azat.aslan)
func _eposta_adi(ad: String) -> String:
	var t := ad.strip_edges().to_lower()
	for c in [["ç", "c"], ["ğ", "g"], ["ı", "i"], ["ö", "o"], ["ş", "s"], ["ü", "u"], ["i̇", "i"], [" ", "."]]: t = t.replace(c[0], c[1])
	var s := ""
	for ch in t: if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") or ch == "." or ch == "_" or ch == "-": s += ch
	return s if s != "" else "oyuncu"

# Kayıtlı oturum: kimlik belirteci 1 saatte dolar; açılışta yenileme belirteciyle sessizce yenilenir
func oturum_yenile() -> void:
	var y: String = Ayar.profil.get("yenileme", "")
	if y == "" or not cevrimici: return
	var h := HTTPRequest.new(); add_child(h); h.timeout = 10.0
	var url: String = "https://securetoken.googleapis.com/v1/token?key=" + str(yapilandirma.apiKey)
	if h.request(url, ["Content-Type: application/x-www-form-urlencoded"], HTTPClient.METHOD_POST, "grant_type=refresh_token&refresh_token=" + y) != OK:
		h.queue_free(); return
	var sonuc: Array = await h.request_completed
	h.queue_free()
	if sonuc[0] != HTTPRequest.RESULT_SUCCESS or sonuc[1] >= 400: return
	var j = JSON.parse_string((sonuc[3] as PackedByteArray).get_string_from_utf8())
	if j is Dictionary:
		kimlik_belirteci = j.get("id_token", ""); kullanici_id = j.get("user_id", "")
		Ayar.profil["yenileme"] = j.get("refresh_token", y); Ayar.kaydet()

# Yönetim Paneli içeriği: duyurular, sponsor teklifleri, lig tablosu, ses kayıtları (indirip cihazda saklar)
func icerik_yukle() -> void:
	if not cevrimici or kimlik_belirteci == "": return
	var d = await oku("duyurular")
	if d is Dictionary:
		duyurular = d.values(); duyurular.sort_custom(func(a, b): return a.get("zaman", 0) > b.get("zaman", 0))
	var sp = await oku("sponsorlar")
	if sp is Dictionary: sponsorlar = sp
	var t = await oku("lig/tablo")
	if t is Array and t.size() > 0: Lig.yaz("tablo", t)
	var fk = await oku("lig/fikstur")
	if fk is Array: Lig.yaz("fikstur", fk)
	var sn = await oku("lig/sonuclar")
	if sn is Dictionary: Lig.yaz("sonuclar", sn)
	await lig_bekleyenleri_gonder()
	var ses = await oku("sesler")
	if ses is Dictionary: _sesleri_indir(ses)

func _sesleri_indir(ses: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute("user://ses")
	var kayitli := {}
	if FileAccess.file_exists("user://ses/liste.json"): kayitli = JSON.parse_string(FileAccess.get_file_as_string("user://ses/liste.json"))
	for ad in ses:
		var url: String = ses[ad]
		if kayitli.get(ad, "") == url and FileAccess.file_exists("user://ses/%s.ogg" % ad): continue
		var h := HTTPRequest.new(); add_child(h); h.timeout = 30.0
		h.download_file = "user://ses/%s.ogg" % ad
		if h.request(url) == OK:
			var r: Array = await h.request_completed
			if r[0] == HTTPRequest.RESULT_SUCCESS and r[1] < 400: kayitli[ad] = url
		h.queue_free()
	var f := FileAccess.open("user://ses/liste.json", FileAccess.WRITE); f.store_string(JSON.stringify(kayitli))

# Çevrimdışı oynanmış lig maçlarını gönderir
func lig_bekleyenleri_gonder() -> void:
	var b = Lig._oku("bekleyen", {})
	if not (b is Dictionary) or b.is_empty() or not cevrimici or kimlik_belirteci == "": return
	var kalan := {}
	var sn: Dictionary = Lig._oku("sonuclar", {})
	for id in b:
		if await yaz("lig/sonuclar/%s" % id, b[id]): sn[id] = b[id]
		elif son_hata == -1: kalan[id] = b[id]          # ağ yok: sonra yine dene (başkası kaydettiyse bırak)
	Lig.yaz("bekleyen", kalan); Lig.yaz("sonuclar", sn)

# Teşhis kaydı (istem §9): kullanıcı adı yazılmaz
func teshis(tur: String, veri: Dictionary):
	veri["cihaz"] = OS.get_model_name(); veri["surum"] = Ayar.SURUM; veri["zaman"] = Time.get_unix_time_from_system()
	veri["ekran"] = DisplayServer.screen_get_size(); veri["fps"] = Engine.get_frames_per_second()
	if cevrimici: yaz("teshis/%s/%d" % [tur, Time.get_ticks_usec()], veri)
