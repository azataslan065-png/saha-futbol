# ORTAK SİSTEM (autoload "Ortak"): AZAT'ın bütün oyunlarını yöneten Admin Paneli (futbol-ligi/admin.html → Merkez) ile
# bağlantı. futbol-ligi/ortak/baglanti.js'in GDScript karşılığı; veri yolları, hesap türetmesi ve kurallar birebir aynı:
#   · ORTAK HESAP: Puan Tablosu / SAHA / diğer oyunlarla aynı ad + şifre (Firebase Auth; şifre veritabanına yazılmaz)
#   · çevrim içi (cevrimici/<uyg>/<uid>) ve oyun kaydı (oyunKayit/<uyg>/<uid>: ilk/son giriş, oturum, toplam süre)
#   · yönetici ayarları (uygulamaAyar/<uyg>): bakım (anında/zamanlı), kullanıma kapalı, duyuru bandı, tam ekran duyuru
#   · oyun ayarları (uygulamaOzel/<uyg>, tanımı depodaki yonetim/test/yonetim.json) → Ortak.ayar("anahtar", varsayılan)
#   · engelleme, yöneticiden mesaj/uyarı, uygulama içi bildirim, etkinlik (puan çarpanı), skor tabloları, hata kaydı, geri bildirim
# Test APK'sı her şeyi test/ altında yapar (gerçek veriye dokunmaz). İnternet yoksa oyun ENGELLENMEZ.
# Oyunun kendi verisi (lig sonuçları, transfer, davet) kendi Firebase projesindedir (Sunucu); oraya da aynı hesapla girilir.
extends Node

const UYG := "saha-futbol"
static var TEST: bool = not OS.has_feature("kok")
static var ON: String = "test/" if TEST else ""
const API := "AIzaSyDzWf2yD0rlOUJCSHkHJg-JLvBssX1dNUY"
const DB := "https://superlig-208e3-default-rtdb.europe-west1.firebasedatabase.app"

var oyuncu := {}                 # {uid, ad, profil, misafir, eposta}
var ayarlar := {}                # uygulamaOzel/<uyg>
var uygulama_ayar := {}          # uygulamaAyar/<uyg>
var bildirimler := {}            # uygulamaBildirim/<uyg>
var etkinlikler := {}
var baglanti := true             # son istekte ağa ulaşıldı mı
var _token := ""
var _token_bitis := 0.0
var _yenileme := ""
var _srv_fark := 0.0             # sunucu saati - cihaz saati (ms)
var _engel = null
var _hata_kuyruk: Array = []
var _hata_kilit := Mutex.new()
var _hata_gorulen := {}
var _bas_t := 0.0
var ekran_adi := "açılış"
var _katman: CanvasLayer
var _kutu_sira: Array = []
var _kutu: Control
var _perde: Control
var _bant: Control

signal giris_yapti(o: Dictionary)
signal ayar_degisti

# ════════════ hata yakalama (Godot hataları → hatalar/<uyg>) ════════════
class HataKaydedici extends Logger:
	var ortak
	func _log_error(fonksiyon: String, dosya: String, satir: int, kod: String, aciklama: String, _editor: bool, tur: int, _yigin: Array[ScriptBacktrace]) -> void:
		if tur == ERROR_TYPE_WARNING: return
		var mesaj := (aciklama if aciklama != "" else kod).substr(0, 500)
		ortak.hata_ekle(mesaj, "%s:%d (%s)" % [dosya.get_file(), satir, fonksiyon])
	func _log_message(_m: String, _hata: bool) -> void: pass

func hata_ekle(mesaj: String, yer: String):
	_hata_kilit.lock()
	var imza := "h" + str(hash(mesaj + "|" + yer))
	if not _hata_gorulen.has(imza) and _hata_gorulen.size() < 10:
		_hata_gorulen[imza] = true
		_hata_kuyruk.append({"mesaj": mesaj.substr(0, 500), "yer": yer.substr(0, 300), "imza": imza.substr(0, 60), "t": Time.get_unix_time_from_system() * 1000.0})
	_hata_kilit.unlock()

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	var k := HataKaydedici.new(); k.ortak = self; OS.add_logger(k)
	_katman = CanvasLayer.new(); _katman.layer = 100; add_child(_katman)
	var o: Dictionary = Ayar.profil.get("ortak", {})
	_yenileme = o.get("yenileme", "")
	uygulama_ayar = Ayar.profil.get("ortak_ayar", {})
	ayarlar = Ayar.profil.get("ortak_ozel", {})
	var t := Timer.new(); t.wait_time = 15.0; t.autostart = true; add_child(t); t.timeout.connect(_yokla)      # yönetici komutları en geç 15 sn
	var n := Timer.new(); n.wait_time = 60.0; n.autostart = true; add_child(n); n.timeout.connect(_nabiz)
	_yokla()
	_telefon_bildirimi.call_deferred()

# Telefon bildirimleri (2026-12-20): Android eklentisi (SahaBildirim, Firebase Cloud Messaging) varsa izin ister ve
# "hepsi" konusuna abone olur. Yönetim Panelinden "Telefona bildirim" ile gönderilenler oyun kapalıyken de gelir.
var fcm_jeton := ""
func _telefon_bildirimi():
	if not Engine.has_singleton("SahaBildirim"): return
	var b = Engine.get_singleton("SahaBildirim")
	b.connect("jeton", func(j: String): fcm_jeton = j; Ayar.profil["fcm"] = {"jeton": j, "t": int(simdi())})
	b.connect("hata", func(h: String): push_warning("Telefon bildirimi: " + h))
	b.baslat("hepsi")

func simdi() -> float: return Time.get_unix_time_from_system() * 1000.0 + _srv_fark
func ayar(ad: String, varsayilan: Variant = null) -> Variant:
	var v = ayarlar.get(ad)
	return varsayilan if v == null or (v is String and v == "") else v

# ════════════ REST ════════════
func _istek(yontem: int, yol: String, veri: Variant = null, sorgu := "", kok := false) -> Dictionary:
	if oyuncu.get("uid", "") != "" and simdi() > _token_bitis - 120000.0 and _yenileme != "": await _token_yenile()
	var url := "%s/%s.json?%s%s" % [DB, (yol if kok else ON + yol), ("auth=" + _token + "&") if _token != "" else "", sorgu]
	var h := HTTPRequest.new(); add_child(h); h.timeout = 12.0
	var govde := "" if veri == null else JSON.stringify(veri)
	if h.request(url, ["Content-Type: application/json"], yontem, govde) != OK: h.queue_free(); baglanti = false; return {"ok": false, "kod": -1}
	var r: Array = await h.request_completed
	h.queue_free()
	if r[0] != HTTPRequest.RESULT_SUCCESS: baglanti = false; return {"ok": false, "kod": -1}
	baglanti = true
	var j = JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8()) if (r[3] as PackedByteArray).size() > 0 else null
	return {"ok": r[1] < 400, "kod": r[1], "veri": j}

# Ortamdan bağımsız (önekli yol elle verilir) okuma: Anlatım kayıtları hem test/ hem kök altında aranır
func istek_kok(yol: String) -> Dictionary: return await _istek(HTTPClient.METHOD_GET, yol, null, "", true)

func oku(yol: String, sorgu := "") -> Variant:
	var r := await _istek(HTTPClient.METHOD_GET, yol, null, sorgu)
	return r.get("veri") if r.ok else null
func yaz(yol: String, veri: Variant) -> bool: return (await _istek(HTTPClient.METHOD_PUT, yol, veri)).ok
func guncelle(yol: String, veri: Dictionary) -> bool: return (await _istek(HTTPClient.METHOD_PATCH, yol, veri)).ok
func ekle(yol: String, veri: Variant) -> bool: return (await _istek(HTTPClient.METHOD_POST, yol, veri)).ok
func sil(yol: String) -> bool: return (await _istek(HTTPClient.METHOD_DELETE, yol)).ok
const SUNUCU_SAATI := {".sv": "timestamp"}

func _auth(uc: String, govde: Dictionary) -> Dictionary:
	var h := HTTPRequest.new(); add_child(h); h.timeout = 12.0
	var url := "https://identitytoolkit.googleapis.com/v1/accounts:%s?key=%s" % [uc, API]
	if h.request(url, ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(govde)) != OK: h.queue_free(); return {"hata": "ag"}
	var r: Array = await h.request_completed
	h.queue_free()
	if r[0] != HTTPRequest.RESULT_SUCCESS: baglanti = false; return {"hata": "ag"}
	baglanti = true
	var j = JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8())
	if not (j is Dictionary): return {"hata": "ag"}
	if r[1] >= 400: return {"hata": str(j.get("error", {}).get("message", "hata")).split(" ")[0]}
	_token = j.get("idToken", ""); _yenileme = j.get("refreshToken", "")
	_token_bitis = simdi() + float(j.get("expiresIn", "3600")) * 1000.0
	return j

func _token_yenile() -> bool:
	if _yenileme == "": return false
	var h := HTTPRequest.new(); add_child(h); h.timeout = 12.0
	if h.request("https://securetoken.googleapis.com/v1/token?key=" + API, ["Content-Type: application/x-www-form-urlencoded"],
			HTTPClient.METHOD_POST, "grant_type=refresh_token&refresh_token=" + _yenileme) != OK: h.queue_free(); return false
	var r: Array = await h.request_completed
	h.queue_free()
	if r[0] != HTTPRequest.RESULT_SUCCESS: baglanti = false; return false
	var j = JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8())
	if r[1] >= 400 or not (j is Dictionary): return false
	_token = j.get("id_token", ""); _yenileme = j.get("refresh_token", _yenileme)
	_token_bitis = simdi() + float(j.get("expires_in", "3600")) * 1000.0
	return true

# ════════════ ORTAK HESAP (SahaKimlik / baglanti.js ile birebir aynı türetme) ════════════
static func profil_of(ad: String) -> String:
	var t := ad.strip_edges().replace("İ", "i").replace("I", "ı").to_lower()
	var s := ""
	for ch in t:
		s += ch if ((ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") or "çğıöşü".contains(ch)) else "_"
	return "v_" + s

static func eposta(profil: String, surum: int) -> String:
	return "u" + (("test" if TEST else "kok") + "|" + profil + "|" + str(surum)).sha256_text().substr(0, 32) + "@saha-lig.app"

static func sifre(pw: String) -> String: return "SAHA·" + pw

var _bekleyen := {}              # ad kontrolü sonucu: {ad, profil, kayit}

# Ada bak: "sifre" (hesap var) · "yeni" (hesap yok) · "tasinmamis" · "cevrimdisi"
func ad_kontrol(ad: String) -> String:
	ad = " ".join(ad.strip_edges().split(" ", false))
	var profil := profil_of(ad)
	if _token == "":
		var a := await _auth("signUp", {"returnSecureToken": true})        # anonim oturum: profili okumak için
		if a.has("hata"): return "cevrimdisi"
	var r := await _istek(HTTPClient.METHOD_GET, "userProfiles/" + profil)
	if not r.ok: return "cevrimdisi" if r.kod == -1 else "hata"
	var v = r.get("veri")
	_bekleyen = {"ad": ad, "profil": profil, "kayit": v}
	if v is Dictionary and v.has("name"): _bekleyen.ad = str(v.name)
	if v == null: return "yeni"
	if v.has("authEposta"): return "sifre"
	if (v.has("password") or v.has("tempPassword")) and not TEST: _bekleyen["eski"] = true; return "sifre"
	if v.has("password") or v.has("tempPassword"): return "tasinmamis"
	return "yeni"

func bekleyen_ad() -> String: return _bekleyen.get("ad", "")

# Şifreyle giriş ya da yeni hesap. Dönüş: "tamam" · "sifre" (yanlış) · "cevrimdisi" · "cok" · hata kodu
func giris(pw: String, yeni: bool) -> String:
	var kayit = _bekleyen.get("kayit")
	var profil: String = _bekleyen.profil
	var e0 := ""
	if not yeni and _bekleyen.get("eski", false) and kayit is Dictionary:
		# kök: Puan Tablosu'nun eski şifresiyle aynıysa ortak hesap burada açılır
		if pw != str(kayit.get("password", "")) and pw != str(kayit.get("tempPassword", "")): return "sifre"
		yeni = true
	if not yeni and kayit is Dictionary:
		e0 = kayit.authEposta
		var j := await _auth("signInWithPassword", {"email": e0, "password": sifre(pw), "returnSecureToken": true})
		if j.has("hata"): return _hata_cevir(j.hata)
		await yaz("kimlik/" + j.localId, {"p": profil, "ts": SUNUCU_SAATI})
		return await _girdi(j.localId, false, e0, pw)
	# yeni hesap (SahaKimlik.olustur ile aynı sıra: hesap → profil → kimlik bağı)
	var s := int(kayit.get("authSurum", 0)) if kayit is Dictionary else 0
	for deneme in 6:
		e0 = eposta(profil, s)
		var j := await _auth("signUp", {"email": e0, "password": sifre(pw), "returnSecureToken": true})
		if j.has("hata") and j.hata == "EMAIL_EXISTS":
			j = await _auth("signInWithPassword", {"email": e0, "password": sifre(pw), "returnSecureToken": true})
			if j.has("hata"): s += 1; continue
		if j.has("hata"): return _hata_cevir(j.hata)
		var p := {"authEposta": e0, "authSurum": s, "authUid": j.localId, "authTs": SUNUCU_SAATI}
		if kayit == null:
			p["name"] = _bekleyen.ad; p["createdAt"] = SUNUCU_SAATI; p["ilkUygulama"] = UYG
		await guncelle("userProfiles/" + profil, p)
		await yaz("kimlik/" + j.localId, {"p": profil, "ts": SUNUCU_SAATI})
		return await _girdi(j.localId, false, e0, pw)
	return "hata"

func _hata_cevir(h: String) -> String:
	if h in ["INVALID_PASSWORD", "INVALID_LOGIN_CREDENTIALS", "EMAIL_NOT_FOUND"]: return "sifre"
	if h == "ag": return "cevrimdisi"
	if h.begins_with("TOO_MANY"): return "cok"
	return h

func misafir() -> String:
	var a := await _auth("signUp", {"returnSecureToken": true})
	if a.has("hata"): return "cevrimdisi"
	return await _girdi(a.localId, true, "", "")

func _girdi(uid: String, misafir_mi: bool, e0: String, pw: String) -> String:
	oyuncu = {"uid": uid, "ad": "Misafir" if misafir_mi else _bekleyen.get("ad", ""), "profil": "" if misafir_mi else _bekleyen.get("profil", ""), "misafir": misafir_mi, "eposta": e0}
	Ayar.profil["ortak"] = {"yenileme": _yenileme, "uid": uid, "ad": oyuncu.ad, "profil": oyuncu.profil, "misafir": misafir_mi, "eposta": e0}
	if not misafir_mi:
		Ayar.profil.ad = oyuncu.ad
		await _oyun_db_giris(uid, e0, pw)                 # oyunun kendi verisi için aynı e-postalı hesap (oyun anahtarıyla)
		if _google_bek != "": await _google_bagla_belge(_google_bek); _google_bek = ""
	Ayar.kaydet()
	await _basla()
	return "tamam"

# ════════════ OYUN VERİTABANI: OYUN ANAHTARI ════════════
# Oyunun kendi veritabanına (saha-futbol[-test]) ortak hesabın e-postasıyla girilir. Önceden şifre "SAHA·<şifre>" idi; Google ile
# girişte şifre olmadığından artık her oyuncu için rastgele bir oyun anahtarı kullanılır (oyunAnahtar/<uid>/saha-futbol, ortak
# veritabanında). İlk şifreli girişte eski hesabın şifresi bu anahtara çevrilir (bir kerelik geçiş).
static func _rastgele(n: int) -> String:
	var h := "abcdefghijklmnopqrstuvwxyz0123456789"; var s := ""
	var c := Crypto.new(); var b := c.generate_random_bytes(n)
	for x in b: s += h[x % h.length()]
	return s

var oyun_db_durum := ""          # "" tamam · "sifre_gerek" (Google ile girildi, eski oyun hesabı şifreli: bir kez şifreyle giriş gerek)
func _oyun_db_giris(uid: String, e0: String, pw: String) -> bool:
	oyun_db_durum = ""
	if not Sunucu.cevrimici or e0 == "": return false
	var yol := "oyunAnahtar/%s/%s" % [uid, UYG]
	var K = await oku(yol)
	var kayitli: bool = K is String and str(K).length() >= 24
	if kayitli:
		var r: Dictionary = await Sunucu._auth("signInWithPassword", e0, str(K))
		if r.kod == "tamam": return true
		if r.kod == "EMAIL_NOT_FOUND": return (await Sunucu._auth("signUp", e0, str(K))).kod == "tamam"
	else:
		K = _rastgele(32)
		if not await yaz(yol, K): return await Sunucu.ortak_giris(e0, sifre(pw)) if pw != "" else false
		kayitli = true
	if pw != "":
		var r2: Dictionary = await Sunucu._auth("signInWithPassword", e0, sifre(pw))
		if r2.kod == "tamam":
			await Sunucu.sifre_guncelle(str(K))
			return true
		if r2.kod != "EMAIL_NOT_FOUND": return false
	var r3: Dictionary = await Sunucu._auth("signUp", e0, str(K))
	if r3.kod == "EMAIL_EXISTS": oyun_db_durum = "sifre_gerek"
	return r3.kod == "tamam"

# ════════════ GOOGLE İLE GİRİŞ (ekosistemle aynı model: Google, oyuncunun hesabına ikinci giriş yolu olarak bağlanır) ════════════
# Giriş telefonun tarayıcısında futbol-ligi google-giris.html sayfasında yapılır; sayfa Google belgesini oturum koduyla
# [test/]googleDonus/<kod> altına bırakır, oyun oradan alıp siler. Bağlı olmayan Google hesabında açılan geçici hesap silinir,
# oyuncu bir kez adını ve şifresini girer, Google o an bağlanır.
static var GOOGLE_SAYFA: String = "https://azataslan065-png.github.io/futbol-ligi/" + ON + "google-giris.html"
var _google_bek := ""            # bağlanmayı bekleyen Google belgesi (ad + şifre girişinden sonra bağlanır)
var google_iptal := false
func _paket() -> String: return "com.azat.sahafutbol.test" if TEST else "com.azat.sahafutbol"

# Tarayıcıda Google'ı aç, belgeyi bekle. Dönüş: belge ya da "" (iptal/zaman aşımı/ağ)
func _google_belgesi(mod: String) -> String:
	google_iptal = false
	if _token == "":
		var a := await _auth("signUp", {"returnSecureToken": true})          # okumak için anonim oturum
		if a.has("hata"): return ""
	var kod := _rastgele(32)
	OS.shell_open("%s?d=%s&m=%s&s=%s" % [GOOGLE_SAYFA, _paket(), mod, kod])
	var bas := Time.get_ticks_msec()
	while Time.get_ticks_msec() - bas < 300000 and not google_iptal:
		await get_tree().create_timer(1.5).timeout
		var v = await oku("googleDonus/" + kod)
		if v is Dictionary:
			sil("googleDonus/" + kod)
			return str(v.get("t", ""))
	return ""

# Dönüş: "tamam" · "bagli_degil" (bir kez ad+şifre gerek; Google bekletilir) · "iptal" · "yonetici" · "cevrimdisi" · hata
func google_giris() -> String:
	var t := await _google_belgesi("giris")
	if t == "": return "iptal" if google_iptal else "cevrimdisi"
	var j := await _auth("signInWithIdp", {"postBody": "id_token=%s&providerId=google.com" % t, "requestUri": "http://localhost",
		"returnSecureToken": true, "returnIdpCredential": true})
	if j.has("hata"): return _hata_cevir(j.hata)
	if j.get("isNewUser", false):                         # bağlı değil: geçici hesabı sil, belgeyi bekle
		await _auth_sil(str(j.get("idToken", "")))
		_token = ""; _google_bek = t
		return "bagli_degil"
	var e0 := str(j.get("email", ""))
	if not e0.ends_with("@saha-lig.app"): _token = ""; return "yonetici"
	var k = await oku("kimlik/" + str(j.localId))
	var p := str(k.get("p", "")) if k is Dictionary else ""
	if p == "": _google_bek = t; _token = ""; return "bagli_degil"
	var pr = await oku("userProfiles/" + p)
	_bekleyen = {"ad": str(pr.get("name", p)) if pr is Dictionary else p, "profil": p, "kayit": pr}
	guncelle("userProfiles/" + p, {"googleSon": SUNUCU_SAATI})
	return await _girdi(str(j.localId), false, e0, "")

func _auth_sil(id_token: String) -> void:
	if id_token == "": return
	var h := HTTPRequest.new(); add_child(h); h.timeout = 12.0
	h.request("https://identitytoolkit.googleapis.com/v1/accounts:delete?key=" + API, ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify({"idToken": id_token}))
	await h.request_completed
	h.queue_free()

# Belgeyi açık oturumdaki hesaba bağla. Dönüş: "tamam" · "baska" (Google başka hesaba bağlı) · hata
func _google_bagla_belge(t: String) -> String:
	if _token == "" or not oyuncu.has("profil") or str(oyuncu.get("profil", "")) == "": return "oturum_yok"
	var j := await _auth("signInWithIdp", {"postBody": "id_token=%s&providerId=google.com" % t, "requestUri": "http://localhost",
		"idToken": _token, "returnSecureToken": true})
	if j.has("hata"):
		if str(j.hata) in ["FEDERATED_USER_ID_ALREADY_LINKED", "EMAIL_EXISTS"]: return "baska"
		return str(j.hata)
	await guncelle("userProfiles/" + str(oyuncu.profil), {"googleBagli": SUNUCU_SAATI})
	Ayar.profil["ortak"]["yenileme"] = _yenileme; Ayar.profil["google"] = true; Ayar.kaydet()
	return "tamam"

# Ayarlar → Google hesabını bağla (oturum açıkken)
func google_bagla() -> String:
	var t := await _google_belgesi("bagla")
	if t == "": return "iptal" if google_iptal else "cevrimdisi"
	return await _google_bagla_belge(t)

func google_bekliyor() -> bool: return _google_bek != ""

# Kayıtlı oturum: ekran göstermeden devam
func oturum_ac() -> bool:
	var o: Dictionary = Ayar.profil.get("ortak", {})
	if o.is_empty() or _yenileme == "": return false
	if not await _token_yenile():
		if not baglanti:          # çevrim dışı: kayıtlı kimlikle devam (bağlanınca yenilenir)
			oyuncu = {"uid": o.uid, "ad": o.ad, "profil": o.profil, "misafir": o.misafir, "eposta": o.get("eposta", ""), "cevrimdisi": true}
			return true
		return false
	oyuncu = {"uid": o.uid, "ad": o.ad, "profil": o.profil, "misafir": o.misafir, "eposta": o.get("eposta", "")}
	Ayar.profil["ortak"]["yenileme"] = _yenileme; Ayar.kaydet()
	await Sunucu.oturum_yenile()
	await _basla()
	return true

func cikis():
	if oyuncu.has("uid"): sil("cevrimici/%s/%s" % [UYG, oyuncu.uid])
	oyuncu = {}; _token = ""; _yenileme = ""
	Ayar.profil.erase("ortak"); Ayar.profil.ad = ""; Ayar.kaydet()

# ════════════ giriş sonrası: çevrim içi, oyun kaydı ════════════
func _cihaz() -> String: return (OS.get_model_name() + " · uygulama").substr(0, 80)

func _basla():
	_bas_t = Time.get_ticks_msec() / 1000.0
	_cevrimici_yaz()
	var k = await oku("oyunKayit/%s/%s" % [UYG, oyuncu.uid])
	var t0 := simdi()
	var kayit: Dictionary = k if k is Dictionary else {"ilk": t0, "oturum": 0, "sure": 0}
	kayit.merge({"ad": str(oyuncu.ad).substr(0, 40), "profil": str(oyuncu.profil).substr(0, 80), "misafir": oyuncu.misafir,
		"son": t0, "surum": Ayar.SURUM, "cihaz": _cihaz(), "t": t0}, true)
	kayit.oturum = int(kayit.get("oturum", 0)) + 1
	await yaz("oyunKayit/%s/%s" % [UYG, oyuncu.uid], kayit)
	giris_yapti.emit(oyuncu)
	_yokla()
	_hatalari_gonder()

func _cevrimici_yaz():
	if not oyuncu.has("uid") or oyuncu.get("cevrimdisi", false): return
	yaz("cevrimici/%s/%s" % [UYG, oyuncu.uid], {"ad": str(oyuncu.ad).substr(0, 40), "ekran": ekran_adi.substr(0, 60), "surum": Ayar.SURUM,
		"cihaz": _cihaz(), "misafir": oyuncu.misafir, "profil": str(oyuncu.profil).substr(0, 80), "t": SUNUCU_SAATI})

func ekran(ad: String):
	ekran_adi = ad
	if oyuncu.has("uid"): guncelle("cevrimici/%s/%s" % [UYG, oyuncu.uid], {"ekran": ad.substr(0, 60), "t": SUNUCU_SAATI})

func _sure_yaz():
	if not oyuncu.has("uid"): return
	var simdi_s := Time.get_ticks_msec() / 1000.0
	var ek := roundi(simdi_s - _bas_t); _bas_t = simdi_s
	if ek <= 0 or ek > 3600: return
	var k = await oku("oyunKayit/%s/%s" % [UYG, oyuncu.uid])
	if k is Dictionary:
		k.sure = int(k.get("sure", 0)) + ek; k.son = simdi(); k.t = simdi()
		yaz("oyunKayit/%s/%s" % [UYG, oyuncu.uid], k)

func _nabiz():
	if not oyuncu.has("uid"): return
	_sure_yaz()
	guncelle("cevrimici/%s/%s" % [UYG, oyuncu.uid], {"t": SUNUCU_SAATI, "ekran": ekran_adi.substr(0, 60)})
	_hatalari_gonder()

func _notification(n: int):
	if not oyuncu.has("uid"): return
	if n == NOTIFICATION_APPLICATION_PAUSED or n == NOTIFICATION_WM_CLOSE_REQUEST:
		_sure_yaz(); sil("cevrimici/%s/%s" % [UYG, oyuncu.uid])
	elif n == NOTIFICATION_APPLICATION_RESUMED:
		_bas_t = Time.get_ticks_msec() / 1000.0; _cevrimici_yaz(); _yokla()

# ════════════ yönetici ayarları ve dinleme (30 sn'de bir yoklama) ════════════
func _yokla():
	var r0 := await _istek(HTTPClient.METHOD_GET, "uygulamaAyar/" + UYG)
	var a = r0.get("veri") if r0.ok else null
	if baglanti and r0.ok:                                # okuma başarısızsa (yetki/ağ) son bilinen ayar korunur
		uygulama_ayar = a if a is Dictionary else {}
		Ayar.profil["ortak_ayar"] = uygulama_ayar
	var oz = await oku("uygulamaOzel/" + UYG)
	if baglanti and oz is Dictionary and oz != ayarlar:
		ayarlar = oz; Ayar.profil["ortak_ozel"] = oz; ayar_degisti.emit()
	if oyuncu.has("uid") and not oyuncu.get("cevrimdisi", false):
		_engel = await oku("oyunEngel/%s/%s" % [UYG, oyuncu.uid])
		var m = await oku("oyuncuMesaj/%s/%s" % [UYG, oyuncu.uid])
		if m is Dictionary:
			for id in m:
				var x: Dictionary = m[id]
				if x.has("okundu") or _kutu_sira.any(func(k): return k.id == "m:" + id): continue
				kutu("Uyarı" if x.get("tur") == "uyari" else "Yöneticiden mesaj", str(x.get("metin", "")), "m:" + id,
					func(): yaz("oyuncuMesaj/%s/%s/%s/okundu" % [UYG, oyuncu.uid, id], SUNUCU_SAATI), x.get("tur") == "uyari")
		var b = await oku("uygulamaBildirim/" + UYG, 'orderBy="zaman"&limitToLast=20')
		if b is Dictionary: bildirimler = b; _bildirim_kontrol()
		var e = await oku("etkinlik/" + UYG)
		if e is Dictionary: etkinlikler = e; _etkinlik_kontrol()
	ayar_uygula()

# Bakım / kapalı / engel → tam ekran perde; duyuru bandı; tam ekran duyuru (bir kez)
func ayar_uygula():
	var a := uygulama_ayar
	var s := simdi()
	var en_az: String = str(ayar("enDusukSurum", ""))
	var perde_b := ""; var perde_m := ""
	if en_az != "" and Ayar.SURUM < en_az:
		perde_b = "Güncelleme gerekli"; perde_m = "Bu sürüm artık kullanılmıyor. Lütfen Uygulama Merkezi'nden güncelleyin."
	else:
		var zamanli: bool = a.has("bakimBas") and s >= float(a.bakimBas) and (not a.has("bakimBit") or s < float(a.bakimBit))
		var bakim: bool = (a.get("bakim", false) and not (a.has("bakimBit") and s >= float(a.bakimBit))) or zamanli
		var eng: bool = _engel is Dictionary and (not _engel.has("bitis") or s < float(_engel.bitis))
		if bakim:
			perde_b = "Bakımdayız"; perde_m = str(a.get("bakimMesaj", "Kısa bir süre sonra tekrar dene."))
			if a.has("bakimBit"): perde_m += "\n\nTahmini bitiş: " + _tarih(float(a.bakimBit))
		elif a.get("kapali", false):
			perde_b = "Şu an kullanıma kapalı"; perde_m = str(a.get("kapaliMesaj", ""))
		elif eng:
			perde_b = "Hesabın engellendi"; perde_m = ("Sebep: " + str(_engel.neden) if _engel.has("neden") else "") + ("\nBitiş: " + _tarih(float(_engel.bitis)) if _engel.has("bitis") else "")
	_perde_goster(perde_b, perde_m)
	var metin: String = str(a.get("duyuru", "")) if a.get("duyuruAcik", false) else ""
	_bant_goster(metin if metin != Ayar.profil.get("bant_kapali", "") else "")
	var te: Dictionary = a.get("tamEkran", {}) if a.get("tamEkran") is Dictionary else {}
	if oyuncu.has("uid") and te.get("acik", false) and te.has("id") and Ayar.profil.get("tam_ekran", "") != te.id and not _kutu_sira.any(func(k): return k.id == te.id):
		kutu(str(te.get("baslik", "Duyuru")), str(te.get("metin", "")), te.id, func(): Ayar.profil["tam_ekran"] = te.id; Ayar.kaydet(), false, str(te.get("gorsel", "")), str(te.get("dugme", "")))

func engelli() -> bool: return _perde != null and _perde.visible

func _tarih(ms: float) -> String:
	var d := Time.get_datetime_dict_from_unix_time(int(ms / 1000.0) + 3 * 3600)
	var aylar := ["", "Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran", "Temmuz", "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık"]
	return "%d %s %02d:%02d" % [d.day, aylar[d.month], d.hour, d.minute]

func _bildirim_kontrol():
	var gor: Dictionary = Ayar.profil.get("bildirim_gor", {})
	var s := simdi()
	var idler := bildirimler.keys()
	idler.sort_custom(func(x, y): return float(bildirimler[x].get("zaman", 0)) < float(bildirimler[y].get("zaman", 0)))
	for id in idler:
		var b: Dictionary = bildirimler[id]
		if gor.has(id) or float(b.get("zaman", 0)) > s or s - float(b.get("zaman", 0)) > 7 * 86400000.0: continue
		if b.get("icte", true) == false: continue          # yalnız telefona gönderilmiş: açılır kutu yok (zil listesinde durur)
		if _kutu_sira.any(func(k): return k.id == "b:" + id): continue
		kutu(str(b.get("baslik", "Bildirim")), str(b.get("metin", "")), "b:" + id, func():
			var g: Dictionary = Ayar.profil.get("bildirim_gor", {}); g[id] = 1; Ayar.profil["bildirim_gor"] = g; Ayar.kaydet())

# Son 7 günün bildirimleri (zil)
func son_bildirimler() -> Array:
	var l: Array = bildirimler.values().filter(func(b): return float(b.get("zaman", 0)) <= simdi())
	l.sort_custom(func(x, y): return float(x.get("zaman", 0)) > float(y.get("zaman", 0)))
	return l

# ════════════ etkinlik ve skor ════════════
func etkinlik_suren() -> Array:
	var s := simdi(); var l := []
	for id in etkinlikler:
		var e: Dictionary = etkinlikler[id]
		if e.get("acik", true) != false and float(e.get("bas", 0)) <= s and s <= float(e.get("bit", 0)):
			var x := e.duplicate(); x["id"] = id; l.append(x)
	return l

func carpan(alan := "puan") -> float:
	var c := 1.0
	for e in etkinlik_suren():
		var k: Dictionary = e.get("kural", {})
		if k.get("tip") == "carpan" and float(k.get("deger", 0)) > 0 and (not k.has("alan") or k.alan == alan): c *= float(k.deger)
	return c

func _etkinlik_kontrol():
	for e in etkinlik_suren():
		var g := "etkinlik:%s:%s" % [e.id, str(e.get("t", 0))]
		if Ayar.profil.get("etk_gor", {}).has(g) or _kutu_sira.any(func(k): return k.id == g): continue
		var satir := []
		if e.has("metin"): satir.append(str(e.metin))
		var k: Dictionary = e.get("kural", {})
		if k.get("tip") == "carpan": satir.append("Bu etkinlikte kazandığın puanlar ve SL %s kat sayılır." % str(k.get("deger")))
		if k.get("tip") == "turnuva": satir.append("Etkinlik boyunca en çok puanı toplayan kazanır.")
		if e.has("odul"): satir.append("Ödül: " + str(e.odul))
		satir.append("Bitiş: " + _tarih(float(e.bit)))
		kutu(str(e.get("baslik", "Etkinlik")), "\n\n".join(satir), g, func():
			var gg: Dictionary = Ayar.profil.get("etk_gor", {}); gg[g] = 1; Ayar.profil["etk_gor"] = gg; Ayar.kaydet())

func _tablolar() -> Array:
	var t := Time.get_datetime_dict_from_unix_time(int(simdi() / 1000.0) + 3 * 3600)
	var gun: int = Time.get_unix_time_from_datetime_dict({"year": t.year, "month": t.month, "day": t.day})
	var hg: int = (int(t.weekday) + 6) % 7      # pazartesi 0
	var per: Dictionary = Time.get_datetime_dict_from_unix_time(gun + (3 - hg) * 86400)       # ISO hafta: o haftanın perşembesi
	var yil_bas: int = Time.get_unix_time_from_datetime_dict({"year": per.year, "month": 1, "day": 1})
	var hafta := int(floor(float(gun + (3 - hg) * 86400 - yil_bas) / 86400.0 / 7.0)) + 1
	var l := ["tum", "h-%04d-%02d" % [per.year, hafta], "g-%04d%02d%02d" % [t.year, t.month, t.day]]
	for e in etkinlik_suren(): l.append("e-" + e.id)
	return l

# Skor tablolarına puan ekler (maç sonu: galibiyet 3, beraberlik 1 · etkinlik çarpanıyla). Misafir yazmaz.
func skor_ekle(miktar: int):
	if not oyuncu.has("uid") or oyuncu.misafir or miktar <= 0: return
	miktar = mini(5000, miktar)
	for tb in _tablolar():
		var yol := "skor/%s/%s/%s" % [UYG, tb, oyuncu.uid]
		var k = await oku(yol)
		var eski := int(k.get("puan", 0)) if k is Dictionary else 0
		yaz(yol, {"puan": eski + miktar, "ad": str(oyuncu.ad).substr(0, 40), "t": SUNUCU_SAATI})

func skor_tablosu(tablo := "tum", n := 20) -> Array:
	var v = await oku("skor/%s/%s" % [UYG, tablo], 'orderBy="puan"&limitToLast=%d' % n)
	var l := []
	if v is Dictionary:
		for uid in v: l.append({"uid": uid, "ad": v[uid].get("ad", "Oyuncu"), "puan": int(v[uid].get("puan", 0)), "ben": uid == oyuncu.get("uid", "")})
	l.sort_custom(func(a, b): return a.puan > b.puan)
	return l

# ════════════ hata kaydı ve geri bildirim ════════════
func _hatalari_gonder():
	if not oyuncu.has("uid") or oyuncu.get("cevrimdisi", false): return
	_hata_kilit.lock()
	var l := _hata_kuyruk.duplicate(); _hata_kuyruk.clear()
	_hata_kilit.unlock()
	for h in l:
		h.merge({"uid": oyuncu.uid, "ad": str(oyuncu.ad).substr(0, 40), "surum": Ayar.SURUM, "cihaz": _cihaz(), "ekran": ekran_adi.substr(0, 40)}, true)
		ekle("hatalar/" + UYG, h)

func geri_bildirim(tur: String, metin: String) -> bool:
	if not oyuncu.has("uid"): return false
	return await ekle("geriBildirim/" + UYG, {"tur": tur, "metin": metin.substr(0, 1000), "ad": str(oyuncu.ad).substr(0, 40), "surum": Ayar.SURUM,
		"cihaz": _cihaz(), "uid": oyuncu.uid, "t": simdi()})

# ════════════ ekran katmanı: perde, duyuru bandı, mesaj kutuları ════════════
func _perde_goster(baslik: String, metin: String):
	if baslik == "":
		if _perde: _perde.visible = false
		return
	if _perde == null:
		_perde = ColorRect.new(); (_perde as ColorRect).color = Color(0.04, 0.04, 0.08)
		_perde.mouse_filter = Control.MOUSE_FILTER_STOP
		_katman.add_child(_perde); _perde.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var v := VBoxContainer.new(); v.alignment = BoxContainer.ALIGNMENT_CENTER
		_perde.add_child(v); v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var b := Tema.etiket("", 40, Tema.VURGU); b.name = "B"; b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(b)
		var m := Tema.etiket("", 26, Tema.YAZI, true); m.name = "M"; m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(m)
	_perde.visible = true
	_perde.get_node("VBoxContainer/B").text = baslik
	_perde.get_node("VBoxContainer/M").text = metin

func _bant_goster(metin: String):
	if metin == "":
		if _bant: _bant.visible = false
		return
	if _bant == null:
		_bant = PanelContainer.new(); _bant.add_theme_stylebox_override("panel", Tema.kutu_stil(Color(0.43, 0.16, 0.85, 0.95), 0))
		_katman.add_child(_bant); _bant.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		var h := HBoxContainer.new(); _bant.add_child(h)
		var e := Tema.etiket("", 22, Color.WHITE, true); e.name = "E"; h.add_child(e)
		var x := Button.new(); x.text = "×"; x.add_theme_font_size_override("font_size", 28); x.custom_minimum_size = Vector2(56, 44); h.add_child(x)
		x.pressed.connect(func(): Ayar.profil["bant_kapali"] = _bant.get_node("HBoxContainer/E").text; Ayar.kaydet(); _bant.visible = false)
	_bant.visible = true
	_bant.get_node("HBoxContainer/E").text = metin

# Aynı anda tek kutu; sıradakiler sonra
func kutu(baslik: String, metin: String, id: String, kapaninca: Callable = Callable(), uyari := false, gorsel := "", dugme := ""):
	_kutu_sira.append({"baslik": baslik, "metin": metin, "id": id, "f": kapaninca, "uyari": uyari, "gorsel": gorsel, "dugme": dugme})
	if _kutu == null: _kutu_ac()

func _gorsel_indir(url: String, tr: TextureRect) -> void:
	var h := HTTPRequest.new(); add_child(h); h.timeout = 15.0
	if h.request(url) != OK: h.queue_free(); return
	var r: Array = await h.request_completed
	h.queue_free()
	if r[0] != HTTPRequest.RESULT_SUCCESS or r[1] >= 400 or not is_instance_valid(tr): return
	var b: PackedByteArray = r[3]; var im := Image.new()
	if im.load_jpg_from_buffer(b) != OK and im.load_png_from_buffer(b) != OK and im.load_webp_from_buffer(b) != OK: return
	tr.texture = ImageTexture.create_from_image(im)

func _kutu_ac():
	if _kutu_sira.is_empty(): _kutu = null; return
	var k: Dictionary = _kutu_sira[0]
	_kutu = ColorRect.new(); (_kutu as ColorRect).color = Color(0, 0, 0, 0.6)
	_katman.add_child(_kutu); _kutu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := Tema.panel(); p.custom_minimum_size = Vector2(700, 0)
	_kutu.add_child(p); p.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH; p.grow_vertical = Control.GROW_DIRECTION_BOTH
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 14); p.add_child(v)
	var b := Tema.etiket(k.baslik, 32, Color(0.98, 0.75, 0.15) if k.uyari else Tema.VURGU); b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(b)
	if str(k.get("gorsel", "")).begins_with("https://"):          # tam ekran duyurunun görseli (Yönetim Paneli)
		var tr := TextureRect.new(); tr.custom_minimum_size = Vector2(660, 300); tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; v.add_child(tr)
		_gorsel_indir(str(k.gorsel), tr)
	var m := Tema.etiket(k.metin, 24, Tema.YAZI, true); m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(m)
	v.add_child(Tema.dugme(str(k.get("dugme", "")) if str(k.get("dugme", "")) != "" else "Tamam", func():
		var x: Dictionary = _kutu_sira.pop_front()
		_kutu.queue_free(); _kutu = null
		if x.f.is_valid(): x.f.call()
		_kutu_ac(), true))
