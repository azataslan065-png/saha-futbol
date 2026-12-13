# Ayarlar ve profil (autoload "Ayar"): cihazda kalıcı (user://ayarlar.cfg). İstem §6.5.
# Grafik kalitesi ve düşük performans modu tek yerden okunur; maç parametreleri (hava, saat, kamera) menüden gelir.
extends Node

const SAHA_X := 52.5
const SAHA_Z := 34.0
const KALE_YARI := 3.66
const KALE_YUK := 2.44
const SURUM := "2026-12-13-E"           # sürüm damgası (Puan Tablosu ve Yönetim Paneli ile aynı olacak)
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
var hava := "rastgele"                  # rastgele · gunesli · bulutlu · yagmur · kar
var saat := "gunduz"
var kontrol_yardimi := "yari"           # otomatik · yari · manuel
var dinamik_zorluk := true
var beraberlikte_penalti := true
var kos_cubukla := true
# ── ses ──
var ses := {"tum": true, "efekt": true, "spiker": true, "yorumcu": true, "tus": true, "muzik": true}
var muzik_duzey := 0.6
var spiker_hiz := 1.0
var spiker_siklik := 0.7
# ── bildirim ──
var bildirim := {"lig": true, "transfer": true, "arkadas": true, "sponsor": true, "duyuru": true}
var sessiz_saat := true
# ── profil (cihazda bir kez) ──
var profil := {"ad": "", "kimlik": "", "google": false, "takim": "", "ilk_giris": true, "sl": -1, "son_odul": ""}   # sl -1: başlangıç parası henüz verilmedi

func _ready():
	yukle()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kalite="): kalite = a.trim_prefix("--kalite=")
	_uygula()

func _uygula():
	dusuk_performans = kalite == "dusuk"
	ag_golgesi = not dusuk_performans
	var vp := get_tree().root
	vp.scaling_3d_scale = 0.7 if dusuk_performans else cozunurluk
	vp.msaa_3d = Viewport.MSAA_DISABLED if dusuk_performans else Viewport.MSAA_2X
	Engine.max_fps = 60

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
		"hava", "saat", "kontrol_yardimi", "dinamik_zorluk", "beraberlikte_penalti", "kos_cubukla", "ses", "muzik_duzey",
		"spiker_hiz", "spiker_siklik", "bildirim", "sessiz_saat", "profil"]

# Zayıf cihaz tahmini: Adreno 5xx/6xx alt seri, Mali-G5x/G7x eski, ya da 4 çekirdek altı
func zayif_cihaz() -> bool:
	var e := RenderingServer.get_video_adapter_name().to_lower()
	if OS.get_processor_count() <= 4: return true
	for z in ["adreno (tm) 5", "adreno (tm) 610", "adreno (tm) 612", "adreno (tm) 618", "mali-g52", "mali-g57", "mali-g72", "powervr"]:
		if e.contains(z): return true
	return false

# Maç parametreleri (menüden maça)
var mac := {"tur": "serbest", "hava": "", "saat": "", "rakip": "DEP"}
