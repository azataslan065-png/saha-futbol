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
	if not (r0 is Dictionary): d.baglanti = r0 != null or false; return d
	var r: Dictionary = r0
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
	if h.request(url) != OK: h.queue_free(); return null
	var sonuc: Array = await h.request_completed
	h.queue_free()
	if sonuc[0] != HTTPRequest.RESULT_SUCCESS or sonuc[1] >= 400: return null
	return JSON.parse_string((sonuc[3] as PackedByteArray).get_string_from_utf8())

func yaz(yol: String, veri: Variant, yontem := HTTPClient.METHOD_PUT) -> bool:
	if not cevrimici: return false
	var url := "%s/%s.json%s" % [yapilandirma.databaseURL, _yol(yol), ("?auth=" + kimlik_belirteci) if kimlik_belirteci != "" else ""]
	var h := HTTPRequest.new(); add_child(h); h.timeout = 8.0
	if h.request(url, ["Content-Type: application/json"], yontem, JSON.stringify(veri)) != OK: h.queue_free(); return false
	var sonuc: Array = await h.request_completed
	h.queue_free()
	return sonuc[0] == HTTPRequest.RESULT_SUCCESS and sonuc[1] < 400

# Firebase Auth (e-posta/şifre hesabı kullanıcı adından türetilir; Google bağlama ileride)
func giris(ad: String, sifre: String, yeni := false) -> bool:
	if not cevrimici: return true
	var uc := "signUp" if yeni else "signInWithPassword"
	var url := "https://identitytoolkit.googleapis.com/v1/accounts:%s?key=%s" % [uc, yapilandirma.apiKey]
	var h := HTTPRequest.new(); add_child(h); h.timeout = 10.0
	var govde := JSON.stringify({"email": "%s@sahafutbol.oyun" % ad.to_lower().replace(" ", "."), "password": sifre, "returnSecureToken": true})
	if h.request(url, ["Content-Type: application/json"], HTTPClient.METHOD_POST, govde) != OK: h.queue_free(); return false
	var sonuc: Array = await h.request_completed
	h.queue_free()
	if sonuc[1] >= 400: return false
	var j: Dictionary = JSON.parse_string((sonuc[3] as PackedByteArray).get_string_from_utf8())
	kimlik_belirteci = j.get("idToken", ""); kullanici_id = j.get("localId", "")
	return kimlik_belirteci != ""

# Teşhis kaydı (istem §9): kullanıcı adı yazılmaz
func teshis(tur: String, veri: Dictionary):
	veri["cihaz"] = OS.get_model_name(); veri["surum"] = Ayar.SURUM; veri["zaman"] = Time.get_unix_time_from_system()
	veri["ekran"] = DisplayServer.screen_get_size(); veri["fps"] = Engine.get_frames_per_second()
	if cevrimici: yaz("teshis/%s/%d" % [tur, Time.get_ticks_usec()], veri)
