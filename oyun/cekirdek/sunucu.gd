# Oyunun kendi verisi (autoload "Sunucu"): SAHA FUTBOL'un Firebase projesi (saha-futbol-test), REST ile.
# Lig sonuçları, transferler, arkadaş davetleri burada. Hesap, Ortak sistemdeki hesabın aynısıdır (aynı e-posta ve şifre;
# yoksa ilk girişte burada da açılır). Yönetici ayarları, bakım, bildirim ve hata kaydı Ortak sistemden gelir (ortak.gd).
# Test sürümü yolları "test/" önekiyle yazar. Yapılandırma varliklar/firebase.json; yoksa çevrim dışı.
extends Node

var TEST: bool = not OS.has_feature("kok")
var yapilandirma := {}
var cevrimici := false
var kimlik_belirteci := ""
var kullanici_id := ""
var son_hata := 0                       # 0 tamam · -1 ağa ulaşılamadı · >0 HTTP kodu

func _ready():
	var dosya := "res://varliklar/firebase.json" if TEST else "res://varliklar/firebase_kok.json"   # test ve kök ayrı veritabanı
	if FileAccess.file_exists(dosya):
		yapilandirma = JSON.parse_string(FileAccess.get_file_as_string(dosya))
		cevrimici = yapilandirma.has("databaseURL")

func _yol(y: String) -> String: return ("test/" if TEST else "") + y.trim_prefix("/")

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
	if h.request(url, ["Content-Type: application/json"], yontem, JSON.stringify(veri)) != OK: h.queue_free(); son_hata = -1; return false
	var sonuc: Array = await h.request_completed
	h.queue_free()
	if sonuc[0] != HTTPRequest.RESULT_SUCCESS: son_hata = -1; return false
	son_hata = 0 if sonuc[1] < 400 else int(sonuc[1])
	return son_hata == 0

# Ortak hesapla (aynı e-posta/şifre) giriş; hesap yoksa açılır
func ortak_giris(eposta: String, sifre: String) -> bool:
	if not cevrimici or eposta == "": return false
	var r: Dictionary = await _auth("signInWithPassword", eposta, sifre)
	if r.kod in ["INVALID_LOGIN_CREDENTIALS", "EMAIL_NOT_FOUND"]:
		r = await _auth("signUp", eposta, sifre)
	return r.kod == "tamam"

func _auth(uc: String, eposta: String, sifre: String) -> Dictionary:
	var url: String = "https://identitytoolkit.googleapis.com/v1/accounts:%s?key=%s" % [uc, yapilandirma.apiKey]
	var h := HTTPRequest.new(); add_child(h); h.timeout = 10.0
	var govde := JSON.stringify({"email": eposta, "password": sifre, "returnSecureToken": true})
	if h.request(url, ["Content-Type: application/json"], HTTPClient.METHOD_POST, govde) != OK: h.queue_free(); return {"kod": "ag"}
	var sonuc: Array = await h.request_completed
	h.queue_free()
	if sonuc[0] != HTTPRequest.RESULT_SUCCESS: return {"kod": "ag"}
	var j = JSON.parse_string((sonuc[3] as PackedByteArray).get_string_from_utf8())
	if not (j is Dictionary): return {"kod": "ag"}
	if sonuc[1] >= 400: return {"kod": str(j.get("error", {}).get("message", "hata")).split(" ")[0]}
	kimlik_belirteci = j.get("idToken", ""); kullanici_id = j.get("localId", "")
	Ayar.profil["yenileme"] = j.get("refreshToken", "")       # şifre cihazda tutulmaz
	return {"kod": "tamam"}

# Açık oturumun şifresini değiştir (oyun anahtarına geçiş); yeni belirteçler saklanır
func sifre_guncelle(yeni: String) -> bool:
	if kimlik_belirteci == "": return false
	var url: String = "https://identitytoolkit.googleapis.com/v1/accounts:update?key=" + str(yapilandirma.apiKey)
	var h := HTTPRequest.new(); add_child(h); h.timeout = 10.0
	if h.request(url, ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify({"idToken": kimlik_belirteci, "password": yeni, "returnSecureToken": true})) != OK:
		h.queue_free(); return false
	var sonuc: Array = await h.request_completed
	h.queue_free()
	if sonuc[0] != HTTPRequest.RESULT_SUCCESS or sonuc[1] >= 400: return false
	var j = JSON.parse_string((sonuc[3] as PackedByteArray).get_string_from_utf8())
	if j is Dictionary and j.has("idToken"):
		kimlik_belirteci = j.idToken; Ayar.profil["yenileme"] = j.get("refreshToken", Ayar.profil.get("yenileme", ""))
	return true

# Açılışta yenileme belirteciyle sessiz oturum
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

# Lig sonuçları (bu sezon) + ses kayıtları (Ortak ayarlarındaki adresler; indirilip cihazda saklanır)
func icerik_yukle() -> void:
	_sesleri_indir()
	if not cevrimici or kimlik_belirteci == "": return
	var sn = await oku("kariyer/%s/lig/s%d/sonuclar" % [kullanici_id, Lig.sezon()]) if kullanici_id != "" else null
	if sn is Dictionary: Lig.yaz("sonuclar", sn)
	elif son_hata == 0: Lig.yaz("sonuclar", {})
	await lig_bekleyenleri_gonder()

func _sesleri_indir() -> void:
	DirAccess.make_dir_recursive_absolute("user://ses")
	var kayitli := {}
	if FileAccess.file_exists("user://ses/liste.json"):
		var j = JSON.parse_string(FileAccess.get_file_as_string("user://ses/liste.json"))
		if j is Dictionary: kayitli = j
	for k in Ortak.ayarlar:
		if not String(k).begins_with("ses_"): continue
		var ad := String(k).trim_prefix("ses_")
		var url := str(Ortak.ayarlar[k]).strip_edges()
		if url == "" or (kayitli.get(ad, "") == url and FileAccess.file_exists("user://ses/%s.ogg" % ad)): continue
		var h := HTTPRequest.new(); add_child(h); h.timeout = 30.0
		h.download_file = "user://ses/%s.ogg" % ad
		if h.request(url) == OK:
			var r: Array = await h.request_completed
			if r[0] == HTTPRequest.RESULT_SUCCESS and r[1] < 400: kayitli[ad] = url
		h.queue_free()
	var f := FileAccess.open("user://ses/liste.json", FileAccess.WRITE); f.store_string(JSON.stringify(kayitli)); f.close()
	Ses.yenile()
	_muzikleri_indir()

# Z18: Yönetim Paneli'ndeki arka plan müzikleri (adres değişmedikçe yeniden inmez)
func _muzikleri_indir() -> void:
	DirAccess.make_dir_recursive_absolute("user://muzik")
	var yeni := false
	for yer in ["menu", "mac"]:
		for url in Ses.muzik_listesi(yer):
			var y: String = Ses.muzik_dosyasi(url)
			if FileAccess.file_exists(y): continue
			var h := HTTPRequest.new(); add_child(h); h.timeout = 90.0; h.download_file = y
			if h.request(url) == OK:
				var r: Array = await h.request_completed
				if r[0] == HTTPRequest.RESULT_SUCCESS and r[1] < 400: yeni = true
				else: DirAccess.remove_absolute(y)
			h.queue_free()
	if yeni and Ses._muzik_yer == "menu" and not Ses._muzik.playing: Ses.muzik(true, "menu")

# Çevrimdışı oynanmış lig maçlarını gönderir (her maç yalnız bir kez kaydedilir)
func lig_bekleyenleri_gonder() -> void:
	var b = Lig._oku("bekleyen", {})
	if not (b is Dictionary) or b.is_empty() or not cevrimici or kimlik_belirteci == "" or kullanici_id == "": return
	var kalan := {}
	var sn = Lig._oku("sonuclar", {})
	if not (sn is Dictionary): sn = {}
	for anahtar in b:
		var sezon_id: String = anahtar                 # "s<sezon>/<maç>"
		if not sezon_id.begins_with("s%d/" % Lig.sezon()): continue          # eski sezonun bekleyeni düşer
		if await yaz("kariyer/%s/lig/%s" % [kullanici_id, sezon_id.replace("/", "/sonuclar/")], b[anahtar]): sn[sezon_id.get_slice("/", 1)] = b[anahtar]
		elif son_hata == -1: kalan[anahtar] = b[anahtar]
	Lig.yaz("bekleyen", kalan); Lig.yaz("sonuclar", sn)
