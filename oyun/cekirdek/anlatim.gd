# Anlatım (autoload "Anlatim"): spiker, yorumcu, stat anonsu ve taraftar sesleri.
# Kayıtlar ekosistemin Ses Kaydı sayfasında (futbol-ligi/ses-kayit.html) alınır; oyun burada yeniden kayıt istemez:
#   · spiker / yorumcu  → [test/]sahaGorunum/ses/uzak/<rol>/<cümle id>   {url, m, sure}   (kayıt bağlantısıyla, WAV)
#   · stat anonsu       → [test/]sahaGorunum/anonsSes/<anahtar>           (_gol, _sari, n_<no>, oi_<ad>, t_<takım> …)
#   · taraftar          → [test/]sahaGorunum/taraftarSes/<takım slug>/<id> {tur: mars|tez|gol|golMuzik, url}
# Hangi cümlenin hangi maç olayında çalacağı varliklar/ses/cumleler.json'dadır (araclar/cumle_haritasi.py, Ses Kaydı'nın
# cümle listesinden üretilir). Test sürümü kendi kayıtlarını ve kök kayıtlarını birlikte kullanır (aynı kayıt varsa testteki
# geçer); kök sürüm yalnız kök kayıtlarını kullanır. Kayıt yoksa o an sessiz geçilir (oyun yapay ses üretmez).
# Dosyalar ilk ihtiyaçta indirilip user://anlatim/ altında saklanır (en çok ~80 MB, eskiler silinir). Biçim dosyanın
# ilk baytlarından tanınır: WAV, MP3, OGG Vorbis çalar; webm/mp4 (telefon kaydı) çalınamaz — Ses Kaydı yeni kayıtları
# WAV'a çevirerek yükler, eskiler için yöneticiye "oyun için dönüştür" düğmesi vardır.
extends Node

const KLASOR := "user://anlatim/"
const AZAMI_BOYUT := 80 * 1024 * 1024
const ONCELIK := {"gol": 10, "golKendi": 10, "golSonDakika": 10, "golOne": 10, "golFark": 10, "son": 10, "sonEv": 10, "sonDep": 10, "sonBer": 10,
	"basla": 9, "ikinci": 9, "devre": 9, "kirmizi": 9, "penalti": 9, "varBasGol": 8, "varGit": 8, "varGolGecerli": 9, "varGolIptal": 9,
	"penaltiOnce": 8, "direk": 7, "kurtaris": 6, "sari": 6, "uzatma": 6, "kacti": 5, "faul": 5, "ofsayt": 5, "kafa": 5, "degisiklik": 5,
	"sut": 4, "korner": 4, "serbest": 4, "avantaj": 4, "calim": 3, "kapma": 3, "kayma": 3, "kornerOnce": 3, "serbestOnce": 3,
	"tac": 2, "kale": 2, "izBekle": 2, "hava": 2, "durgun": 1, "pas": 1}

var dizin := {"spiker": {}, "yorumcu": {}, "anons": {}, "taraftar": {}, "isim": {}}   # isim: "rol/o_<ad>/ton" → kayıt
var harita := {}                         # cumleler.json
var _etiket := {"spiker": {}, "yorumcu": {}}   # etiket → [id] (yalnız kaydı olanlar)
var _diyalog := {}                       # etiket → [diyalog] (bütün satırları kayıtlı olanlar)
var _bellek := {}                        # url → AudioStream (bu oturumda yüklenmiş)
var _kazanc := {}                        # url → dB (ses seviyesi eşitleme)
var _inen := {}                          # url → true (indiriliyor)
var _iniyor_say := 0
var _son_calma := {}                     # id → zaman (aynı cümle sık tekrar etmesin)
var _son_etiket := {}                    # etiket → zaman
var hazir := false
var gunluk: Array = []                  # son çalınanlar (teşhis/test): [zaman, tür, ayrıntı]
func _gunluk(tur: String, x: String):
	gunluk.append([snappedf(_t, 0.1), tur, x])
	if gunluk.size() > 300: gunluk.pop_front()
var cozulemeyen := 0

var _spiker: AudioStreamPlayer
var _anons: AudioStreamPlayer
var _taraftar: Array[AudioStreamPlayer] = []
var _muzik: AudioStreamPlayer
var _kuyruk: Array = []                  # [{parcalar: [[rol, id]], oncelik, t, omur}]
var _anons_kuyruk: Array = []            # [[anahtar, ...]]
var _konusuyor := false
var _anons_suruyor := false
var _son_konusma := -99.0
var _t := 0.0
var mac_acik := false                    # maç sürüyor (anlatım açık)
var ev_takim := ""                       # stat sahibi takım (taraftar sesi)
var _tez_sayac := 0.0

# Oyuncu adı (Ses Kaydı → İsimler): adı kayıtlıysa spiker o anın tonuyla söyler (normal / heyecan / bagir).
# Kısa ve düşük öncelikli: konuşma sürerken ya da 3 sn içinde aynı ad söylendiyse atlanır.
func isim_soyle(tam_ad: String, ton := "normal", rol := "spiker"):
	if not mac_acik or not _acik(rol): return
	var an := "o_" + slug(tam_ad)
	var k := ""
	for t in [ton, "normal", "heyecan", "bagir"]:
		if dizin.isim.has("%s/%s/%s" % [rol, an, t]): k = "%s/%s/%s" % [rol, an, t]; break
	if k == "": return
	var url := str(dizin.isim[k].url)
	if not _hazir_mi(url): _indir(url); return
	if _konusuyor or not _kuyruk.is_empty() or _t - float(_son_etiket.get(an, -99.0)) < 3.0: return
	_son_etiket[an] = _t
	_kuyruk.append({"parcalar": [["isim", k]], "oncelik": 2, "t": _t, "omur": 0.8})

func isim_indir(tam_adlar: Array):
	for a in tam_adlar:
		var an := "o_" + slug(str(a))
		for k in dizin.isim:
			if k.contains("/" + an + "/"): _indir(str(dizin.isim[k].url))
		if dizin.anons.has(an): _indir(str(dizin.anons[an].url))

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(KLASOR)
	_kanallar_kur()
	_spiker = _oynatici("Anlatim"); _anons = _oynatici("Anons"); _muzik = _oynatici("StatMuzik")
	for i in 3: _taraftar.append(_oynatici("Taraftar"))
	var j = load("res://varliklar/ses/cumleler.json")
	if j is JSON: harita = j.data
	elif FileAccess.file_exists("res://varliklar/ses/cumleler.json"):
		var p = JSON.parse_string(FileAccess.get_file_as_string("res://varliklar/ses/cumleler.json"))
		if p is Dictionary: harita = p
	if FileAccess.file_exists(KLASOR + "dizin.json"):          # son bilinen dizin (çevrim dışı da çalsın)
		var d = JSON.parse_string(FileAccess.get_file_as_string(KLASOR + "dizin.json"))
		if d is Dictionary:
			for k in dizin: if d.get(k) is Dictionary: dizin[k] = d[k]
			_etiketle()

func _oynatici(kanal: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new(); p.bus = kanal; add_child(p); return p

# Efekt kanalları: stat hoparlörü (dar bant, hafif doyma, yankı), tribün (uzak, yankılı), anlatım (sıkıştırma)
func _kanallar_kur():
	var kur := func(ad: String, efektler: Array):
		if AudioServer.get_bus_index(ad) >= 0: return
		AudioServer.add_bus(); var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, ad); AudioServer.set_bus_send(i, "Master")
		for e in efektler: AudioServer.add_bus_effect(i, e)
	var hp := func(f: float) -> AudioEffectHighPassFilter: var e := AudioEffectHighPassFilter.new(); e.cutoff_hz = f; return e
	var lp := func(f: float) -> AudioEffectLowPassFilter: var e := AudioEffectLowPassFilter.new(); e.cutoff_hz = f; return e
	var yanki := func(oda: float, islak: float) -> AudioEffectReverb:
		var e := AudioEffectReverb.new(); e.room_size = oda; e.damping = 0.6; e.wet = islak; e.dry = 1.0 - islak * 0.5; e.spread = 0.8; return e
	var sik := AudioEffectCompressor.new(); sik.threshold = -16.0; sik.ratio = 4.0; sik.attack_us = 4000.0; sik.release_ms = 180.0
	kur.call("Anlatim", [hp.call(90.0), sik])
	var doyma := AudioEffectDistortion.new(); doyma.mode = AudioEffectDistortion.MODE_OVERDRIVE; doyma.drive = 0.18; doyma.post_gain = -3.0
	var gecikme := AudioEffectDelay.new(); gecikme.tap1_active = true; gecikme.tap1_delay_ms = 170.0; gecikme.tap1_level_db = -9.0
	gecikme.tap2_active = true; gecikme.tap2_delay_ms = 310.0; gecikme.tap2_level_db = -13.0; gecikme.feedback_active = false
	var sik2 := AudioEffectCompressor.new(); sik2.threshold = -16.0; sik2.ratio = 6.0
	kur.call("Anons", [hp.call(300.0), lp.call(4200.0), doyma, sik2, gecikme, yanki.call(0.85, 0.35)])
	kur.call("Taraftar", [hp.call(170.0), lp.call(3600.0), yanki.call(0.9, 0.45)])
	kur.call("StatMuzik", [hp.call(120.0), lp.call(6000.0), yanki.call(0.85, 0.3)])

func _acik(tur: String) -> bool: return Ayar.ses.get("tum", true) and Ayar.ses.get(tur, true)

# ───────── dizin ─────────
# Giriş/menüde çağrılır. Oturum yoksa (çevrim dışı) son bilinen dizinle devam edilir.
func dizin_yukle() -> void:
	var yollar := {"spiker": "sahaGorunum/ses/uzak/spiker", "yorumcu": "sahaGorunum/ses/uzak/yorumcu",
		"anons": "sahaGorunum/anonsSes", "taraftar": "sahaGorunum/taraftarSes", "isim": "sahaGorunum/isimSes"}
	var onekler := ["", "test/"] if Ortak.TEST else [""]          # sonraki öncekinin üzerine yazar (testte test kaydı geçer)
	var yeni := {}; var basarili := false
	for k in yollar:
		yeni[k] = {}
		for on in onekler:
			var r := await Ortak.istek_kok(on + yollar[k])
			if not r.ok: continue
			basarili = true
			if r.veri is Dictionary:
				for id in r.veri:
					if k == "isim" and r.veri[id] is Dictionary:          # isimSes/<rol>/<anahtar>/<ton> → düz anahtar
						for an in r.veri[id]:
							if not (r.veri[id][an] is Dictionary): continue
							for ton in r.veri[id][an]:
								var x = r.veri[id][an][ton]
								if x is Dictionary and str(x.get("url", "")) != "": yeni[k]["%s/%s/%s" % [id, an, ton]] = x
					elif k == "taraftar" and r.veri[id] is Dictionary:
						var eski: Dictionary = yeni[k].get(id, {})
						eski.merge(r.veri[id], true); yeni[k][id] = eski
					elif r.veri[id] is Dictionary and str(r.veri[id].get("url", "")) != "": yeni[k][id] = r.veri[id]
	if not basarili: return
	dizin = yeni
	var f := FileAccess.open(KLASOR + "dizin.json", FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(dizin)); f.close()
	_etiketle()

var _son_yukleme := -1e9
func dizin_yukle_gerekirse() -> void:
	if Time.get_ticks_msec() - _son_yukleme < 600000.0: return
	_son_yukleme = Time.get_ticks_msec()
	await dizin_yukle()

func _etiketle():
	_etiket = {"spiker": {}, "yorumcu": {}}
	for rol in ["spiker", "yorumcu"]:
		var h: Dictionary = harita.get(rol, {})
		for id in dizin[rol]:
			if not _calinabilir(str(dizin[rol][id].get("url", ""))): continue
			for et in h.get(id, []):
				if not _etiket[rol].has(et): _etiket[rol][et] = []
				_etiket[rol][et].append(id)
	_diyalog = {}
	for d in harita.get("diyalog", []):
		var tam := true
		for s in d.s:
			if not dizin.get(s[0], {}).has(s[1]): tam = false; break
		if not tam: continue
		for et in d.tur:
			if not _diyalog.has(et): _diyalog[et] = []
			_diyalog[et].append(d)
	hazir = true

func kayit_sayisi() -> Dictionary:
	var t := 0
	for k in dizin.taraftar: t += (dizin.taraftar[k] as Dictionary).size()
	return {"spiker": dizin.spiker.size(), "yorumcu": dizin.yorumcu.size(), "anons": dizin.anons.size(), "taraftar": t, "isim": dizin.get("isim", {}).size()}

# Eski (webm/mp4) kayıtlar çalınamaz; uzantısı bilinmeyen adres indirilip baytlarından denenir
static func _calinabilir(url: String) -> bool:
	var u := url.get_slice("?", 0).to_lower()
	return not (u.ends_with(".webm") or u.ends_with(".m4a") or u.ends_with(".mp4") or u.ends_with(".aac") or u.ends_with(".opus"))

static func slug(ad: String) -> String:
	var s := ad.to_lower().replace("İ", "i").replace("I", "ı")
	for p in [["ç", "c"], ["ğ", "g"], ["ı", "i"], ["ö", "o"], ["ş", "s"], ["ü", "u"], ["i̇", "i"]]: s = s.replace(p[0], p[1])
	var r := ""; var alt := false
	for ch in s:
		var ok := (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9")
		if ok: r += ch; alt = false
		elif not alt: r += "_"; alt = true
	return r.trim_prefix("_").trim_suffix("_").substr(0, 40)

# ───────── dosya: indir, tanı, kırp ─────────
func _dosya(url: String) -> String:
	var u := url.get_slice("?", 0)
	var uz := u.get_extension().to_lower()
	if not uz in ["wav", "mp3", "ogg"]: uz = "ses"
	return KLASOR + url.md5_text() + "." + uz

func _hazir_mi(url: String) -> bool: return _bellek.has(url) or FileAccess.file_exists(_dosya(url))

func _indir(url: String) -> void:
	if url == "" or _inen.has(url) or _hazir_mi(url) or not _calinabilir(url): return
	_inen[url] = true
	while _iniyor_say >= 3: await get_tree().create_timer(0.2).timeout
	_iniyor_say += 1
	var h := HTTPRequest.new(); add_child(h); h.timeout = 40.0
	var gecici := _dosya(url) + ".yarim"
	h.download_file = gecici
	if h.request(url) == OK:
		var r: Array = await h.request_completed
		if r[0] == HTTPRequest.RESULT_SUCCESS and r[1] < 400: DirAccess.rename_absolute(gecici, _dosya(url))
		else: DirAccess.remove_absolute(gecici)
	h.queue_free(); _iniyor_say -= 1; _inen.erase(url)

# Baytlardan biçim tanıma + yükleme. WAV'da baştaki/sondaki sessizlik kırpılır (ardışık parçalar arasında boşluk kalmasın)
# ve ortalama güce göre seviye eşitlenir (sessiz kayıt yükseltilir, bağırış patlamaz).
func _akis(url: String, kirp := true) -> AudioStream:
	if _bellek.has(url): return _bellek[url]
	var y := _dosya(url)
	if not FileAccess.file_exists(y): return null
	var b := FileAccess.get_file_as_bytes(y)
	var s: AudioStream = SesCozucu.bayttan(b)
	if s == null:
		cozulemeyen += 1; DirAccess.remove_absolute(y); return null
	if s is AudioStreamWAV and kirp: _kirp(s as AudioStreamWAV)
	_kazanc[url] = _seviye(s) if s is AudioStreamWAV else 0.0
	_bellek[url] = s
	if _bellek.size() > 120: _bellek.erase(_bellek.keys()[0])
	return s

static func _kirp(w: AudioStreamWAV):
	if w.format != AudioStreamWAV.FORMAT_16_BITS: return
	var kanal := 2 if w.stereo else 1
	var d := w.data; var n := d.size() / (2 * kanal)
	if n < 2000: return
	var tepe := 0
	for i in range(0, n, 16): tepe = maxi(tepe, absi(d.decode_s16(i * 2 * kanal)))
	var esik := maxi(400, int(tepe * 0.06)); var adim := maxi(1, w.mix_rate / 100)
	var bas := 0; var son := n - 1
	while bas < n and absi(d.decode_s16(bas * 2 * kanal)) < esik: bas += adim
	while son > bas and absi(d.decode_s16(son * 2 * kanal)) < esik: son -= adim
	var pay := int(w.mix_rate * 0.04)
	bas = maxi(0, bas - pay); son = mini(n - 1, son + pay * 2)
	if son - bas < w.mix_rate * 0.05: return
	w.data = d.slice(bas * 2 * kanal, (son + 1) * 2 * kanal)

static func _seviye(w: AudioStreamWAV) -> float:
	if w.format != AudioStreamWAV.FORMAT_16_BITS: return 0.0
	var d := w.data; var n := d.size() / 2; var t := 0.0; var k := 0
	for i in range(0, n, 64):
		var v := d.decode_s16(i * 2) / 32768.0; t += v * v; k += 1
	var rms := sqrt(t / maxf(k, 1)) if k > 0 else 0.05
	return clampf(linear_to_db(0.16 / maxf(rms, 0.005)), -6.0, 12.0)

# Önbellek sınırı: en eski dosyalar silinir
func _temizle():
	var da := DirAccess.open(KLASOR)
	if da == null: return
	var l := []; var top := 0
	for f in da.get_files():
		if f == "dizin.json": continue
		var y := KLASOR + f; var bo := _boyut(y)
		top += bo; l.append([FileAccess.get_modified_time(y), y, bo])
	if top <= AZAMI_BOYUT: return
	l.sort_custom(func(a, b): return a[0] < b[0])
	for x in l:
		if top <= AZAMI_BOYUT * 0.8: break
		DirAccess.remove_absolute(x[1]); top -= x[2]

static func _boyut(y: String) -> int:
	var f := FileAccess.open(y, FileAccess.READ)
	if f == null: return 0
	var n := f.get_length(); f.close(); return n

# ───────── maç ─────────
# Maç açılırken: önceden indirme (her etiketten birkaç cümle, anonsun sabit parçaları ve formalar, stat sahibinin taraftar sesleri)
func mac_basla(ev_ad: String, numaralar: Array):
	_son_etiket.clear(); gunluk.clear()
	mac_acik = true; ev_takim = slug(ev_ad); _kuyruk.clear(); _anons_kuyruk.clear(); _tez_sayac = randf_range(25.0, 40.0)
	_son_konusma = _t
	_temizle()
	var istek := []
	for rol in ["spiker", "yorumcu"]:
		for et in _etiket[rol]:
			var l: Array = _etiket[rol][et].duplicate(); l.shuffle()
			var var_olan := 0
			for id in l:
				if _hazir_mi(dizin[rol][id].url): var_olan += 1
			for id in l.slice(0, maxi(0, 3 - var_olan)): istek.append(dizin[rol][id].url)
	for d in harita.get("diyalog", []):
		var tam := true
		for s_ in d.s: if not dizin.get(s_[0], {}).has(s_[1]): tam = false
		if tam and randf() < 0.35:
			for s_ in d.s: istek.append(str(dizin[s_[0]][s_[1]].url))
	for a in ["_bas", "_ikinci", "_son", "_gol", "_golBagir", "_kk", "_sari", "_kirmizi", "_ikisari", "_cikan", "_giren"]:
		if dizin.anons.has(a): istek.append(dizin.anons[a].url)
	for n in numaralar:
		if dizin.anons.has("n_%d" % int(n)): istek.append(dizin.anons["n_%d" % int(n)].url)
	for id in dizin.taraftar.get(ev_takim, {}): istek.append(str(dizin.taraftar[ev_takim][id].get("url", "")))
	for u in istek: _indir(u)

func mac_bitti():
	mac_acik = false; _kuyruk.clear(); _anons_kuyruk.clear(); _spiker.stop(); _anons.stop()
	for p in _taraftar: p.stop()
	_muzik.stop()

# Olay: etiket (cümle haritasındaki "tur"); yorumcu eklemesi etiket+"Y" (yoksa yedek etiket)
# yedek: kayıt bulunmazsa denenecek etiketler. Öncelik düşükse ve az önce konuşulduysa atlanır.
func soyle(etiket: String, yedek := [], yorumcu_olasilik := -1.0, oncelik := -1):
	if not mac_acik or not _acik("spiker"): return
	var on: int = oncelik if oncelik >= 0 else ONCELIK.get(etiket, ONCELIK.get(etiket.get_slice("_", 0), 3))
	if on <= 5 and randf() > Ayar.spiker_siklik: return
	# aynı pozisyon için üst üste cümle olmasın (faul → serbest vuruş → kullanıldı): önemsiz olay, konuşma sürerken ya da
	# sırada bekleyen varken atlanır; aynı tür cümle 15 sn içinde tekrarlanmaz
	if on <= 4 and (_konusuyor or not _kuyruk.is_empty() or _t - _son_konusma < 3.0): return
	if on == 5 and not _kuyruk.is_empty(): return
	if on <= 5 and _t - float(_son_etiket.get(etiket, -99.0)) < 15.0: return
	if on <= 8 and _t - float(_son_etiket.get(etiket, -99.0)) < 6.0: return
	_son_etiket[etiket] = _t
	var et := etiket
	if not _etiket.spiker.has(et):
		et = ""
		for y in yedek:
			if _etiket.spiker.has(y): et = y; break
	if et == "": return
	var parcalar := []
	var id := _sec("spiker", et)
	if id == "": return
	parcalar.append(["spiker", id])
	var yo := yorumcu_olasilik if yorumcu_olasilik >= 0.0 else (0.75 if on >= 9 else (0.35 if on >= 5 else 0.12))
	if _acik("yorumcu") and randf() < yo * clampf(Ayar.spiker_siklik + 0.3, 0.0, 1.0):
		var yid := ""
		for y in [etiket + "Y", et + "Y"] + yedek.map(func(x): return str(x) + "Y"):
			yid = _sec("yorumcu", y)
			if yid != "": break
		if yid != "": parcalar.append(["yorumcu", yid])
	# daha önemli olay gelince bekleyen önemsizler düşer; aynı anda en çok 2 bekleyen
	_kuyruk = _kuyruk.filter(func(k): return k.oncelik > on - 3)
	_kuyruk.append({"parcalar": parcalar, "oncelik": on, "t": _t, "omur": 7.0 if on >= 6 else 1.6})
	_kuyruk.sort_custom(func(a, b): return a.oncelik > b.oncelik)
	if _kuyruk.size() > 2: _kuyruk.resize(2)
	if on >= 9 and _konusuyor and _simdiki_oncelik < on - 2: _kes = true   # gol konuşmayı keser

# Diyalog (spiker–yorumcu karşılıklı): yalnız anlamı kesin bağlamlarda çağrılır (cümle listesindeki diyalog etiketleri
# bağlama özeldir; ör. "gol" diyaloğu erken gol içindir). Bütün satırları kayıtlı ve indirilmiş değilse false döner.
func diyalog(etiket: String, olasilik := 1.0, oncelik := 7) -> bool:
	if not mac_acik or not _acik("spiker") or not _acik("yorumcu") or not _diyalog.has(etiket) or randf() > olasilik: return false
	var d: Dictionary = _diyalog[etiket].pick_random()
	var tam := true
	for s_ in d.s:
		var u := str(dizin[s_[0]][s_[1]].url)
		if not _hazir_mi(u): _indir(u); tam = false
	if not tam: return false
	_kuyruk.append({"parcalar": d.s.duplicate(), "oncelik": oncelik, "t": _t, "omur": 3.0})
	_kuyruk.sort_custom(func(a, b): return a.oncelik > b.oncelik)
	return true

func konusuyor_mu() -> bool: return _konusuyor or not _kuyruk.is_empty()
func sessiz_sure() -> float: return 0.0 if _konusuyor else _t - _son_konusma

# Yalnız yorumcu (ör. eşitlik golü, VAR izleme)
func yorum(etiket: String):
	if not mac_acik or not _acik("yorumcu"): return
	var id := _sec("yorumcu", etiket)
	if id == "": return
	_kuyruk.append({"parcalar": [["yorumcu", id]], "oncelik": 5, "t": _t, "omur": 3.0})

func _sec(rol: String, et: String) -> String:
	var l: Array = _etiket[rol].get(et, [])
	if l.is_empty(): return ""
	# indirilmiş olanlar arasından en uzun süredir çalmayan; hiçbiri inmediyse birini indirmeye başla
	var inmis := l.filter(func(id): return _hazir_mi(dizin[rol][id].url))
	for id in l.slice(0, 4): if not _hazir_mi(dizin[rol][id].url): _indir(dizin[rol][id].url)
	var aday := inmis if not inmis.is_empty() else []
	if aday.is_empty(): return ""
	aday.shuffle()
	aday.sort_custom(func(a, b): return _son_calma.get(a, -999.0) < _son_calma.get(b, -999.0))
	var id: String = aday[0]
	# çeşitlilik: çalınan cümlenin yerine yenisini indir
	var inmemis := l.filter(func(x): return not _hazir_mi(dizin[rol][x].url))
	if not inmemis.is_empty(): _indir(dizin[rol][inmemis.pick_random()].url)
	return id

var _simdiki_oncelik := 0
func _process(dt: float):
	_t += dt
	if not mac_acik: return
	# anlatım kuyruğu
	if not _konusuyor and not _kuyruk.is_empty():
		var k: Dictionary = _kuyruk.pop_front()
		if _t - k.t <= k.omur: _konus(k)
	# taraftar: arada bir stat sahibinin tezahüratı
	_tez_sayac -= dt
	if _tez_sayac <= 0.0:
		_tez_sayac = randf_range(30.0, 50.0)
		taraftar("tez", 0.55)

var _kes := false
func _konus(k: Dictionary) -> void:
	_konusuyor = true; _simdiki_oncelik = k.oncelik; _kes = false
	for p in k.parcalar:
		if not mac_acik: break
		var url: String = str(dizin.get(p[0], {}).get(p[1], {}).get("url", ""))
		var s := _akis(url)
		if s == null: continue
		_son_calma[p[1]] = _t; _gunluk(p[0], p[1])
		_spiker.stream = s; _spiker.volume_db = _kazanc.get(url, 0.0) + (0.0 if p[0] == "spiker" else -1.5)
		_spiker.play()
		# bitişi kare kare izle: durdurulan oynatıcı "finished" vermez (önceden kesilen konuşma kuyruğu sonsuza dek kilitliyordu)
		while _spiker.playing and not _kes and mac_acik: await get_tree().process_frame
		if _kes: _spiker.stop(); break
		await get_tree().create_timer(0.3).timeout
	_son_konusma = _t; _konusuyor = false; _simdiki_oncelik = 0; _kes = false

# ───────── stat anonsu ─────────
# parcalar: anahtar listesi (kaydı olmayan atlanır). Anons sürerken tribün sesi kısılır.
func anons(parcalar: Array):
	if not mac_acik or not _acik("anons"): return
	var l := parcalar.filter(func(a): return dizin.anons.has(a) and _calinabilir(str(dizin.anons[a].get("url", ""))))
	if l.is_empty(): return
	for a in l: _indir(str(dizin.anons[a].url))
	_anons_kuyruk.append(l)
	if not _anons_suruyor: _anons_calistir()

func _anons_calistir() -> void:
	_anons_suruyor = true
	while not _anons_kuyruk.is_empty() and mac_acik:
		var l: Array = _anons_kuyruk.pop_front()
		var nesil := _anons_nesil
		# parçaların inmesini en çok 4 sn bekle
		var bekle := 0.0
		while bekle < 4.0 and l.any(func(a): return not _hazir_mi(str(dizin.anons[a].url))):
			await get_tree().create_timer(0.25).timeout; bekle += 0.25
		_tribun_kis(true)
		for a in l:
			if nesil != _anons_nesil: break
			var url := str(dizin.anons[a].url)
			var s := _akis(url)
			if s == null: continue
			_gunluk("anons", a)
			_anons.stream = s; _anons.volume_db = _kazanc.get(url, 0.0) - 2.0; _anons.play()
			while _anons.playing and mac_acik: await get_tree().process_frame
			await get_tree().create_timer(0.12).timeout
		_tribun_kis(false)
		await get_tree().create_timer(0.6).timeout
	_anons_suruyor = false

var _anons_nesil := 0
func anons_iptal():
	_anons_nesil += 1; _anons_kuyruk.clear(); _anons.stop()

func _tribun_kis(kis: bool):
	var tw := create_tween(); tw.set_parallel(true)
	for p in _taraftar: tw.tween_property(p, "volume_db", p.get_meta("duzey", -6.0) - (9.0 if kis else 0.0), 0.3 if kis else 0.9)

# ───────── taraftar ─────────
# tur: mars | tez | gol | golMuzik. Kalabalık etkisi: aynı kayıt üç ses olarak, az farklı hız ve gecikmeyle çalınır.
func taraftar(tur: String, duzey := 0.8, takim_slug := ""):
	if not mac_acik or not _acik("efekt"): return
	var sl := takim_slug if takim_slug != "" else ev_takim
	var kl: Dictionary = dizin.taraftar.get(sl, {})
	var aday := []
	for id in kl:
		if str(kl[id].get("tur", "")) == tur and _calinabilir(str(kl[id].get("url", ""))): aday.append(str(kl[id].url))
	if aday.is_empty(): return
	var hazirlar := aday.filter(func(u): return _hazir_mi(u))
	for u in aday: _indir(u)
	if hazirlar.is_empty(): return
	var url: String = hazirlar.pick_random()
	var s := _akis(url, false)
	if s == null: return
	_gunluk("taraftar", tur)
	if tur == "golMuzik":
		_muzik.stream = s; _muzik.volume_db = linear_to_db(0.6 * duzey); _muzik.play(); return
	var hiz := [1.0, 0.97, 1.03]; var gec := [0.0, 0.05, 0.11]
	for i in _taraftar.size():
		var p := _taraftar[i]
		var d: float = linear_to_db(duzey * 0.55) + float(_kazanc.get(url, 0.0)) * 0.5
		p.set_meta("duzey", d)
		p.stream = s; p.pitch_scale = hiz[i]; p.volume_db = d
		get_tree().create_timer(gec[i]).timeout.connect(func(): if mac_acik: p.play())

# Stat anonsu kayıtlarından taraftar bağırışı (os_<oyuncu>: soyadını tribün gibi bağırma) — kalabalık olarak çalınır
func taraftar_anahtar(anahtar: String, duzey := 0.8):
	if not mac_acik or not _acik("efekt") or not dizin.anons.has(anahtar): return
	var url := str(dizin.anons[anahtar].get("url", ""))
	if not _hazir_mi(url): _indir(url); return
	var s := _akis(url, false)
	if s == null: return
	for i in _taraftar.size():
		var p := _taraftar[i]; var d := linear_to_db(duzey * 0.55)
		p.set_meta("duzey", d); p.stream = s; p.pitch_scale = [1.0, 0.96, 1.04][i]; p.volume_db = d
		get_tree().create_timer([0.0, 0.06, 0.13][i]).timeout.connect(func(): if mac_acik: p.play())

func taraftar_sustur():
	for p in _taraftar:
		var tw := create_tween(); tw.tween_property(p, "volume_db", -40.0, 1.2); tw.tween_callback(p.stop)
