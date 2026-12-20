# Ses (autoload "Ses", istem §7.7): efektler, tribün uğultusu, tuş sesi, müzik. Kayıtlı ses dosyası yoksa sessiz geçer
# (spiker ve yorumcu yalnız kayıtlı gerçek insan sesiyle konuşur). Efektler varliklar/ses/ altındaki kayıtlardan çalınır;
# Efektler (Y11) araclar/ses_uret.py ile üretilmiş özgün kayıtlar: vuruş (şut/pas/kafa), dokunuş, sekme, tutuş, direk,
# ağ, düdük (tek / devre / maç sonu); hepsi aynı açık stadyum yankısıyla. Yönetim Paneli'nden gelen kayıt bunların önüne geçer.
extends Node

var _oynaticilar: Array[AudioStreamPlayer] = []
var _ugultu: AudioStreamPlayer
var _muzik: AudioStreamPlayer
var _sentez := {}
var _yuklu := {}
func yenile(): _yuklu.clear()

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 8:
		var p := AudioStreamPlayer.new(); add_child(p); _oynaticilar.append(p)
	_ugultu = AudioStreamPlayer.new(); add_child(_ugultu)
	_muzik = AudioStreamPlayer.new(); add_child(_muzik)
	_muzik.finished.connect(func(): if _muzik_yer != "": _muzik_sonraki())
	_sentez["duduk"] = _ton([[2900.0, 0.18], [0.0, 0.05], [2900.0, 0.5]], 0.35, true)
	_sentez["vurus"] = _gurultu(0.06, 0.8, 400.0)
	_sentez["direk"] = _ton([[1250.0, 0.35]], 0.4, false, 7.0)
	_sentez["ag"] = _gurultu(0.25, 0.35, 1800.0)
	_sentez["tus"] = _ton([[1500.0, 0.03]], 0.2, false, 30.0)
	_sentez["yuhalama"] = _yuhalama()
	var kt := _kayit("tribun")
	_ugultu.stream = kt if kt else _ugultu_uret()
	_ugultu.volume_db = -60.0

func _acik(tur: String) -> bool: return Ayar.ses.get("tum", true) and Ayar.ses.get(tur, true)

func cal(ad: String, guc := 1.0, tur := "efekt", perde_oynama := 0.0):
	if not _acik(tur): return
	var s: AudioStream = _kayit(ad)
	if s == null: s = _sentez.get(ad)
	if s == null: return
	var p := _bos_oynatici()
	p.stream = s; p.volume_db = linear_to_db(clampf(guc, 0.02, 1.2))
	p.pitch_scale = 1.0 + randf_range(-perde_oynama, perde_oynama)      # aynı sesin tekrarı mekanik duyulmasın
	p.play()

# Sahadaki ses (vuruş, sekme, direk): kameraya uzaklıkla kısılır, yakında daha dolgun; perde ±%5 oynar
func cal_konum(ad: String, guc: float, konum: Vector3):
	var c := get_viewport().get_camera_3d()
	var d := c.global_position.distance_to(konum) if c else 20.0
	cal(ad, guc / (1.0 + maxf(d - 12.0, 0.0) / 28.0), "efekt", 0.05)

# boşta olan oynatıcı; hepsi doluysa en eski sesi keser (önceden yeni ses hiç çalmıyordu)
var _sira := 0
func _bos_oynatici() -> AudioStreamPlayer:
	for p in _oynaticilar: if not p.playing: return p
	_sira = (_sira + 1) % _oynaticilar.size()
	return _oynaticilar[_sira]

func tus(): cal("tus", 0.5, "tus")

# Tribün uğultusu: pozisyona göre yükselir (0..1)
func ugultu(seviye: float):
	if not _acik("efekt"): _ugultu.stop(); return
	if not _ugultu.playing: _ugultu.play()
	_ugultu.volume_db = lerpf(_ugultu.volume_db, linear_to_db(0.12 + 0.5 * clampf(seviye, 0.0, 1.0)), 0.05)

func ugultu_kapat(): _ugultu.stop()

# Arka plan müziği (Z18): Yönetim Paneli → Arka plan müziği listesindeki parçalar (indirilmiş olanlar) yerine göre
# ("menu" · "mac": maç öncesi ve devre arası) sırayla ya da karışık çalar; parça bitince sıradaki. Liste boşsa menüde
# eski tek kayıt (ses_menu_muzigi) çalar.
var _muzik_yer := ""
var _muzik_sira := 0
func muzik(acik: bool, yer := "menu"):
	if not acik or not _acik("muzik"):
		_muzik.stop(); _muzik_yer = ""; return
	if _muzik.playing and _muzik_yer == yer: return
	_muzik_yer = yer
	_muzik_sonraki()

static func muzik_listesi(yer: String) -> Array:
	var ham = Ortak.ayar("muzikler", null)
	if ham is Dictionary: ham = ham.values()
	var l := []
	if not (ham is Array): return l
	for x in ham:
		if not (x is Dictionary) or x.get("acik", true) == false: continue
		var url := str(x.get("dosya", "")).strip_edges()
		if not url.begins_with("http"): continue
		var y := str(x.get("yer", "menu"))
		if y != yer and y != "hepsi": continue
		l.append(url)
	return l

static func muzik_dosyasi(url: String) -> String: return "user://muzik/%s.ses" % url.md5_text()

func _muzik_sonraki():
	if _muzik_yer == "": return
	var l := muzik_listesi(_muzik_yer).filter(func(u): return FileAccess.file_exists(muzik_dosyasi(u)))
	var s: AudioStream = null
	if not l.is_empty():
		var i := _muzik_sira % l.size()
		if str(Ortak.ayar("muzik_sirasi", "karisik")) == "karisik" and l.size() > 1:
			i = (i + randi_range(1, l.size() - 1)) % l.size()
		_muzik_sira = i + 1
		if not _yuklu.has("m:" + l[i]): _yuklu["m:" + l[i]] = SesCozucu.dosyadan(muzik_dosyasi(l[i]))
		s = _yuklu["m:" + l[i]]
		if s is AudioStreamOggVorbis or s is AudioStreamMP3: s.loop = l.size() == 1
		elif s is AudioStreamWAV and l.size() == 1: (s as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
	elif _muzik_yer == "menu":
		s = _kayit("menu_muzigi")
	if s == null: _muzik.stop(); return
	_muzik.stream = s; _muzik.volume_db = linear_to_db(Ayar.muzik_duzey * (0.6 if _muzik_yer == "mac" else 1.0)); _muzik.play()

func _kayit(ad: String) -> AudioStream:
	# önce Yönetim Paneli'nden indirilen kayıt (yönetici bir sesi değiştirdiyse o çalar), yoksa oyundaki özgün ses.
	# İndirilen kayıtların biçimi baytlardan tanınır (OGG / MP3 / WAV).
	if not _yuklu.has(ad): _yuklu[ad] = SesCozucu.dosyadan("user://ses/%s.ogg" % ad)
	if _yuklu[ad]: return _yuklu[ad]
	for uz in ["ogg", "mp3", "wav"]:
		var y := "res://varliklar/ses/%s.%s" % [ad, uz]
		if ResourceLoader.exists(y): return load(y)
	return null

# ── basit sentez (kayıt yokken) ──
func _ton(parcalar: Array, duzey: float, titresim := false, sonum := 4.0) -> AudioStreamWAV:
	var hz := 22050; var veri := PackedByteArray()
	for p in parcalar:
		var n := int(p[1] * hz)
		for i in n:
			var t := float(i) / hz
			var f: float = p[0] * (1.0 + (0.04 * sin(t * 2.0 * PI * 28.0) if titresim else 0.0))
			var v := sin(t * TAU * f) * duzey * exp(-t * sonum * (0.0 if titresim else 1.0)) if p[0] > 0.0 else 0.0
			veri.append_array(_s16(v))
	return _wav(veri, hz)

func _gurultu(sure: float, duzey: float, kesim: float) -> AudioStreamWAV:
	var hz := 22050; var veri := PackedByteArray(); var onceki := 0.0
	var a := clampf(kesim / hz * TAU, 0.0, 1.0)
	for i in int(sure * hz):
		onceki = lerpf(onceki, randf_range(-1, 1), a)
		veri.append_array(_s16(onceki * duzey * exp(-float(i) / hz * 18.0)))
	return _wav(veri, hz)

# Tribünden ıslık ve yuhalama (2026-12-20): kalabalığın "uuuu"su (birbirinden ayrık perdeli alçak sesler) + tiz ıslıklar
func _yuhalama() -> AudioStreamWAV:
	var hz := 22050; var sure := 3.2; var n := int(hz * sure)
	var veri := PackedByteArray(); veri.resize(n * 2)
	var r := RandomNumberGenerator.new(); r.seed = 77
	var sesler := []
	for i in 14: sesler.append([r.randf_range(150.0, 260.0), r.randf_range(0.0, TAU), r.randf_range(3.0, 6.0)])
	var isliklar := []
	for i in 5: isliklar.append([r.randf_range(1800.0, 2900.0), r.randf_range(0.2, 2.0), r.randf_range(0.5, 1.1)])
	var g := 0.0
	for i in n:
		var t := float(i) / hz
		var zarf := smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(sure - 0.9, sure, t))
		var x := 0.0
		for v in sesler: x += sin(TAU * v[0] * (1.0 - t * 0.03) * t + v[1] + sin(TAU * v[2] * t) * 0.6) * 0.06
		g = g * 0.96 + r.randf_range(-1.0, 1.0) * 0.04; x += g * 0.9
		for s_ in isliklar:
			if t > s_[1] and t < s_[1] + s_[2]:
				var u: float = (t - float(s_[1])) / float(s_[2])
				x += sin(TAU * s_[0] * (1.0 + 0.08 * sin(u * PI)) * t) * 0.07 * sin(u * PI)
		var o := int(clampf(x * zarf, -1.0, 1.0) * 26000.0)
		veri.encode_s16(i * 2, o)
	return _wav(veri, hz)

func _ugultu_uret() -> AudioStreamWAV:
	var hz := 22050; var veri := PackedByteArray(); var a := 0.0; var b := 0.0
	for i in hz * 4:
		a = lerpf(a, randf_range(-1, 1), 0.02); b = lerpf(b, randf_range(-1, 1), 0.2)
		var t := float(i) / hz
		veri.append_array(_s16((a * 0.8 + b * 0.15) * (0.8 + 0.2 * sin(t * 1.3))))
	var w := _wav(veri, hz); w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_end = hz * 4
	return w

func _s16(v: float) -> PackedByteArray:
	var x := clampi(int(v * 32767.0), -32768, 32767)
	return PackedByteArray([x & 0xFF, (x >> 8) & 0xFF])

func _wav(veri: PackedByteArray, hz: int) -> AudioStreamWAV:
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = hz; w.stereo = false; w.data = veri
	return w
