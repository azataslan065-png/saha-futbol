# Ayarlar ve profil (autoload "Ayar"): cihazda kalıcı (user://ayarlar.cfg). İstem §6.5.
# Grafik kalitesi ve düşük performans modu tek yerden okunur; maç parametreleri (hava, saat, kamera) menüden gelir.
extends Node

const SAHA_X := 52.5
const SAHA_Z := 34.0
const KALE_YARI := 3.66
const KALE_YUK := 2.44
# Kanal: test APK'sı ile kök (gerçek) APK aynı koddan; kök dışa aktarımında "kok" özelliği vardır.
# Test her şeyi test/ altında ve ayrı veritabanında yapar; kök gerçek veriyi kullanır.
static var TEST: bool = not OS.has_feature("kok")
const SURUM := "2026-12-24-A"           # sürüm damgası (Puan Tablosu ve Yönetim Paneli ile aynı olacak)
const DOSYA := "user://ayarlar.cfg"

# ── görüntü ──
var kalite := "orta"                    # dusuk · orta · yuksek · otomatik
var dusuk_performans := false
var ag_golgesi := true
var fps_goster := true
var radar := true
var tekrarlar := true
var var_acik := true
var cozunurluk := 1.0                   # 0,7–1,0 (otomatik ölçek)
# ── oyun ──
var zorluk := "orta"
var kamera := "yayin"
var kamera_yukseklik := 0.0             # -1..1
var kamera_yakinlik := 0.0
var hava := "rastgele"                  # rastgele · acik · parcali · kapali · sisli · ciseleme · yagmur · firtina · hafif_kar · kar
var ruzgar := "rastgele"                # rastgele · yok · hafif · orta · sert
var hava_degisim := "rastgele"          # maç içinde hava: rastgele (bazen değişir) · sabit · degisken (mutlaka değişir)
var saat := "gunduz"
var kontrol_yardimi := "yari"           # otomatik · yari · manuel
var dinamik_zorluk := true
var beraberlikte_penalti := true
var kos_cubukla := true
var dugme_yerlesim := {}                 # ad → [sağ alttan uzaklık x, y, ölçek] (Ayarlar → Düğme yerleşimi)
# ── ses ──
var ses := {"tum": true, "efekt": true, "spiker": true, "yorumcu": true, "anons": true, "tus": true, "muzik": true}
var muzik_duzey := 0.6
var spiker_hiz := 1.0
var spiker_siklik := 0.7
# ── bildirim ──
var bildirim := {"lig": true, "transfer": true, "arkadas": true, "sponsor": true, "duyuru": true}
var sessiz_saat := true
# ── profil (cihazda bir kez) ──
var profil := {"ad": "", "kimlik": "", "google": false, "takim": "", "ilk_giris": true, "sl": -1, "son_odul": ""}   # sl -1: başlangıç parası henüz verilmedi

func _ready():
	Tema.kur(get_tree().root)                 # ortak arayüz teması (yazı tipi, düğme, anahtar, seçim)
	yukle()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kalite="): kalite = a.trim_prefix("--kalite=")
	_uygula()

func _uygula():
	dusuk_performans = kalite == "dusuk"
	ag_golgesi = not dusuk_performans
	var vp := get_tree().root
	_olcek = 0.7 if dusuk_performans else cozunurluk
	vp.scaling_3d_scale = _olcek
	vp.msaa_3d = Viewport.MSAA_DISABLED if dusuk_performans else Viewport.MSAA_2X
	Engine.max_fps = 60

# Otomatik çözünürlük (istem §1): maçta FPS 2 sn ortalaması 52'nin altına inerse 3D çözünürlük %8 düşer (en az %60),
# 6 sn boyunca 58'in üstündeyse geri yükselir (en çok ayardaki değer). Arayüz (yazılar, düğmeler) hep tam çözünürlükte.
# Çözünürlük en alta indiği hâlde hâlâ yavaşsa yük kademesi artar (0–2): canlı TV yayınının kare hızı ve gölgeler düşer (2026-12-24).
var yuk := 0
signal yuk_degisti
var _olcek := 1.0
var _fps_top := 0.0; var _fps_say := 0; var _iyi_sure := 0.0; var _olc_t := 0.0
func _process(dt: float):
	if DisplayServer.get_name() == "headless": return
	var alt := 0.55 if kalite == "dusuk" else 0.6; var ust := 0.7 if kalite == "dusuk" else cozunurluk
	_fps_top += 1.0 / maxf(dt, 0.0001); _fps_say += 1; _olc_t += dt
	if _olc_t < 2.0: return
	var ort := _fps_top / _fps_say
	_fps_top = 0.0; _fps_say = 0; _olc_t = 0.0
	var vp := get_tree().root
	if ort < 52.0 and _olcek > alt + 0.001:
		_olcek = maxf(alt, _olcek - 0.08); vp.scaling_3d_scale = _olcek; _iyi_sure = 0.0
	elif ort < 50.0 and yuk < 2:
		yuk += 1; _iyi_sure = 0.0; yuk_degisti.emit()
	elif ort > 58.0:
		_iyi_sure += 2.0
		if _iyi_sure >= 20.0 and yuk > 0: yuk -= 1; _iyi_sure = 0.0; yuk_degisti.emit()
		elif _iyi_sure >= 6.0 and yuk == 0 and _olcek < ust:
			_olcek = minf(ust, _olcek + 0.05); vp.scaling_3d_scale = _olcek; _iyi_sure = 0.0
	else: _iyi_sure = 0.0

func kaydet():
	var c := ConfigFile.new()
	for k in _anahtarlar(): c.set_value("ayar", k, get(k))
	c.save(DOSYA)
	_uygula()

func yukle():
	var c := ConfigFile.new()
	if c.load(DOSYA) != OK: return
	for k in _anahtarlar():
		if c.has_section_key("ayar", k): set(k, c.get_value("ayar", k))

func _anahtarlar() -> Array:
	return ["kalite", "fps_goster", "radar", "tekrarlar", "var_acik", "zorluk", "kamera", "kamera_yukseklik", "kamera_yakinlik",
		"hava", "saat", "ruzgar", "hava_degisim", "kontrol_yardimi", "dinamik_zorluk", "beraberlikte_penalti", "kos_cubukla", "ses", "muzik_duzey",
		"spiker_hiz", "spiker_siklik", "bildirim", "sessiz_saat", "profil", "dugme_yerlesim"]

# Zayıf cihaz tahmini: Adreno 5xx/6xx alt seri, Mali-G5x/G7x eski, ya da 4 çekirdek altı
func zayif_cihaz() -> bool:
	var e := RenderingServer.get_video_adapter_name().to_lower()
	if OS.get_processor_count() <= 4: return true
	for z in ["adreno (tm) 5", "adreno (tm) 610", "adreno (tm) 612", "adreno (tm) 618", "mali-g52", "mali-g57", "mali-g72", "powervr"]:
		if e.contains(z): return true
	return false

# Maç parametreleri (menüden maça)
var mac := {"tur": "serbest", "hava": "", "saat": "", "rakip": "DEP"}
