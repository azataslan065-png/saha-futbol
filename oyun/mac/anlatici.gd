# Maç anlatıcısı: maç olaylarını Ses Kaydı cümle etiketlerine, stat anonslarına ve taraftar seslerine çevirir.
# Sesi çalan ve kayıtları yöneten Anlatim'dır (cekirdek/anlatim.gd); burası yalnız "ne zaman, ne söylenir" kararını verir.
# Eşleme (cümle listesindeki "tur" etiketleri):
#   gol → golKendi | golSonDakika (88'+) | golOne (öne geçiren) | golFark (fark 2+) | gol; eşitlikte yorumcu golEsitlikY
#   şut/kafa/kurtarış/kaçtı/direk/faul/kart/ofsayt/korner/taç/kale/serbest/penaltı/avantaj/çalım/kapma/kayma/değişiklik
#   basla, ikinci, devre, uzatma; son → sonEv / sonDep / sonBer (stat sahibine göre); VAR → varBasGol, varGolIptal
#   sessiz anlarda (25 sn konuşulmadıysa) hava_<saat>, hava_<hava> (yorumcu), durgun
# Stat anonsu: _bas (açılış), _golBagir/_gol + n_<forma> + oi_<ad>, _kk, _sari/_kirmizi/_ikisari + n_<forma>,
#   _cikan n_<no> _giren n_<no>, _ikinci, _son. Taraftar (stat sahibi takım): mars (açılış, galibiyet), tez (arada bir),
#   gol + golMuzik + soyadı bağırışı (os_<ad>) ev sahibi golünde.
class_name Anlatici
extends Node

var ana
var mac: Mac
var ev := 1                  # stat sahibi takım (taraftar sesi onun)
var _skor_once := {1: 0, -1: 0}

func kur(a):
	ana = a; mac = a.mac
	if mac.yapay_ev or Ayar.mac.get("tur", "") == "antrenman": return
	ev = 1 if Ayar.mac.get("ev_sahibi", true) else -1
	if ana.ag_rol() != "": ev = 1                                   # arkadaş maçı: davet edenin statı
	var numaralar := []
	for t in [1, -1]:
		for o in mac.takim[t]:
			if o.bilgi and o.bilgi.has("no"): numaralar.append(int(o.bilgi.no))
	Anlatim.mac_basla(ana.takim_adi(ev), numaralar)
	mac.olay.connect(_olay)
	mac.anlatim.connect(_isim_olayi)          # ad önce ("Arda…"), sonra olay cümlesi ("…vurdu!")
	mac.anlatim.connect(_anlatim)
	ana.top.direge_carpti.connect(_direk)
	tree_exiting.connect(Anlatim.mac_bitti)
	var adlar := []
	for t in [1, -1]:
		for o in mac.takim[t]: if o.bilgi: adlar.append("%s %s" % [o.bilgi.get("ad", ""), o.bilgi.get("soyad", "")])
	Anlatim.isim_indir(adlar)
	_mac_onu()

# MAÇ ÖNÜ (istem §7.7): kayıt varsa santradan önce maç durur; stat spikeri ilk 11'leri okur ("Takımların ilk on birlerini
# açıklıyoruz", takım adı, forma numaraları ve kayıtlıysa adlar), spiker–yorumcu maç önü diyaloğu ya da bekleme cümlesi
# çalar, taraftar marşı söyler. Ekrana dokunulunca ya da sesler bitince (en çok 40 sn) maç başlar.
var _on_suruyor := false
func _mac_onu() -> void:
	var anons_var: bool = Anlatim.dizin.anons.has("_ilk11") or Anlatim.dizin.anons.has("_bas")
	var anlatim_var: bool = Anlatim._etiket.spiker.has("izBekle") or Anlatim._diyalog.has("macOnu") or Anlatim._diyalog.has("izBekleDlg")
	Anlatim.taraftar("mars", 0.75)
	if not (anons_var or anlatim_var) or not Ayar.ses.get("tum", true) or ana.ag != null:
		Anlatim.anons(["_bas"]); return
	_on_suruyor = true; mac.bekle = true
	if ana.dokunmatik: ana.dokunmatik.bilgi("MAÇ ÖNÜ · başlamak için dokun", 40.0)
	await get_tree().create_timer(1.5, false).timeout             # ilk indirmeler
	if not _on_suruyor: return
	var ilk := ["_ilk11"]
	for t in [ev, -ev]:
		ilk.append("t_" + Anlatim.slug(ana.takim_adi(t)))
		for o in mac.takim[t]:
			if not o.bilgi: continue
			ilk.append("n_%d" % int(o.bilgi.get("no", 0)))
			ilk.append("o_" + Anlatim.slug("%s %s" % [o.bilgi.get("ad", ""), o.bilgi.get("soyad", "")]))
	if Anlatim.dizin.anons.has("_ilk11"): Anlatim.anons(ilk)
	var et := "izBekle_" + str(Ayar.mac.get("saat", "aksam"))
	if not Anlatim.diyalog("macOnu", 0.7, 8) and not Anlatim.diyalog("izBekleDlg", 0.5, 8):
		Anlatim.soyle(et, ["izBekle"], 0.8, 8)
	var gecen := 0.0
	while _on_suruyor and gecen < 40.0:
		await get_tree().create_timer(0.5, false).timeout; gecen += 0.5
		if gecen > 3.0 and not Anlatim.konusuyor_mu() and not Anlatim._anons_suruyor: break
	_on_bitir()

func _on_bitir():
	if not _on_suruyor: return
	_on_suruyor = false; mac.bekle = false
	Anlatim.anons_iptal(); Anlatim.anons(["_bas"])
	if ana.dokunmatik: ana.dokunmatik.bilgi("", 0.0)

func _input(e: InputEvent):
	if _on_suruyor and ((e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.pressed)):
		_on_bitir(); get_viewport().set_input_as_handled()

# Oyuncu adı: topu alan / şut atan oyuncunun adı kayıtlıysa söylenir (ton: normal, ceza sahası yakınında heyecan, şutta bağır)
func _isim_olayi(tur: String, v: Dictionary):
	var o = v.get("oyuncu")
	if o == null or not o.bilgi: return
	var ad := "%s %s" % [o.bilgi.get("ad", ""), o.bilgi.get("soyad", "")]
	match tur:
		"dokunus":
			var yakin: bool = absf(o.position.x - mac._kale(mac._takim(o)).x) < 25.0
			Anlatim.isim_soyle(ad, "heyecan" if yakin else "normal")
		"sut": Anlatim.isim_soyle(ad, "bagir")

func _direk(_g):
	if mac.durum != "oyun": return
	if not Anlatim.diyalog("direk", 0.15, 7): Anlatim.soyle("direk")

# Arkadaş maçında misafir cihaz maçı yönetmez; olayları ev sahibinin ekran yazısından anlatır
func uzak_yazi(yz: String):
	if not Anlatim.mac_acik: return
	if yz.begins_with("GO"): Anlatim.soyle("gol", [], 0.6); Anlatim.taraftar("gol", 0.9)
	else:
		var et: String = {"FAUL": "faul", "OFSAYT": "ofsayt", "SARI KART": "sari", "KIRMIZI KART": "kirmizi", "KORNER": "korner",
			"TAÇ": "tac", "KALE VURUŞU": "kale", "SERBEST VURUŞ": "serbest", "PENALTI": "penalti", "DEVRE ARASI": "devre",
			"MAÇ SONU": "son", "AVANTAJ": "avantaj", "VAR İNCELEMESİ": "varBasGol"}.get(yz, "")
		if et != "": Anlatim.soyle(et)

var _sessiz := 0.0
func _process(dt: float):
	if mac == null or not Anlatim.mac_acik: return
	if mac.durum != "oyun" or Anlatim.konusuyor_mu(): _sessiz = 0.0; return
	_sessiz += dt
	if _sessiz > 25.0:
		_sessiz = -randf_range(5.0, 15.0)
		var r := randf()
		if r < 0.3: Anlatim.soyle("hava_" + str(Ayar.mac.get("saat", "aksam")), ["durgun"])
		elif r < 0.5: Anlatim.yorum("hava_" + preload("res://dunya/hava.gd").anlatim_turu(str(Ayar.mac.get("hava_gercek", "acik"))) + "Y")
		elif r < 0.6 and Anlatim.diyalog("durgun", 1.0, 2): pass
		else: Anlatim.soyle("durgun")

func _sonra(sn: float, f: Callable):
	get_tree().create_timer(sn, false).timeout.connect(f)

func _no(o) -> String: return "n_%d" % int(o.bilgi.get("no", 0)) if o and o.bilgi else ""
func _ad(o) -> String: return Anlatim.slug("%s %s" % [o.bilgi.get("ad", ""), o.bilgi.get("soyad", "")]) if o and o.bilgi else ""

func _olay(tur: String, v: Dictionary):
	var o = v.get("oyuncu")
	var t: int = v.get("takim", 0)
	match tur:
		"gol":
			var s1: int = mac.skor[t] if t != 0 else 0; var s2: int = mac.skor[-t] if t != 0 else 0
			var et := "gol"; var yedek := ["gol"]
			if v.get("kendi_kalesine", false): et = "golKendi"
			elif int(v.get("dakika", 0)) >= 88: et = "golSonDakika"
			elif s1 - s2 >= 2: et = "golFark"
			elif s1 - s2 == 1 and s1 - 1 == s2: et = "golOne"
			if s1 == s2 and not v.get("kendi_kalesine", false):
				Anlatim.soyle("gol", [], 0.0); Anlatim.yorum("golEsitlikY")
			elif int(v.get("dakika", 0)) <= 10 and Anlatim.diyalog("gol", 0.5, 10): pass    # "erken gol" diyaloğu
			else: Anlatim.soyle(et, yedek, 0.85)
			# stat anonsu ve taraftar
			var atan_takim: int = -t if v.get("kendi_kalesine", false) else t
			# stat spikeri gol sevincinden ~3 sn sonra konuşur (maç anlatımıyla üst üste binmesin)
			var parca: Array = ["_kk", _no(o)] if v.get("kendi_kalesine", false) else \
				["_golBagir" if Anlatim.dizin.anons.has("_golBagir") else "_gol", _no(o), "oi_" + _ad(o)]
			_sonra(3.0, func(): Anlatim.anons(parca))
			if atan_takim == ev:
				Anlatim.taraftar("gol", 1.0); Anlatim.taraftar("golMuzik", 0.8)
				if not v.get("kendi_kalesine", false) and o: Anlatim.taraftar_anahtar("os_" + _ad(o), 0.9)
		"faul":
			Anlatim.soyle("faul"); Anlatim.diyalog("faul", 0.06, 4)
		"sari":
			Anlatim.soyle("sari"); var p1 := ["_sari", _no(o)]; _sonra(1.5, func(): Anlatim.anons(p1))
		"kirmizi":
			Anlatim.soyle("kirmizi"); var p2 := ["_kirmizi", _no(o)]; _sonra(1.5, func(): Anlatim.anons(p2))
		"ikinci_sari":
			Anlatim.soyle("kirmizi", ["sari"]); var p3 := ["_ikisari", _no(o)]; _sonra(1.5, func(): Anlatim.anons(p3))
		"ofsayt":
			Anlatim.soyle("ofsayt")
		"var":
			Anlatim.soyle("varBasGol", ["varGit"], 0.5)
			Anlatim.yorum("varIzle")
		"gol_iptal":
			if not Anlatim.diyalog("varGolIptal", 0.3, 9): Anlatim.soyle("varGolIptal", [], 0.7)
		"degisiklik":
			Anlatim.soyle("degisiklik", [], 0.3)
			var c: Dictionary = v.get("cikan", {}); var g: Dictionary = v.get("giren", {})
			Anlatim.anons(["_cikan", "n_%d" % int(c.get("no", 0)), "_giren", "n_%d" % int(g.get("no", 0))])
		"calim":
			Anlatim.soyle("calim")
		"devre_arasi":
			var fark: int = mac.skor[ev] - mac.skor[-ev]
			if not (fark > 0 and Anlatim.diyalog("devreEvUstun", 0.3, 9)): Anlatim.soyle("devre", [], 0.8)
		"mac_sonu":
			var fark: int = mac.skor[ev] - mac.skor[-ev]
			var et := "sonBer" if fark == 0 else ("sonEv" if fark > 0 else "sonDep")
			Anlatim.soyle(et, ["son"], 0.9)
			Anlatim.anons(["_son"])
			if fark > 0: Anlatim.taraftar("mars", 0.9)

func _anlatim(tur: String, v: Dictionary):
	match tur:
		"basla":
			Anlatim.soyle("basla", [], 0.4)
			_baglam()
		"ikinci":
			if not Anlatim.diyalog("ikinci", 0.2, 9): Anlatim.soyle("ikinci", [], 0.4)
			Anlatim.anons(["_ikinci"])
		"uzatma":
			if not Anlatim.diyalog("uzatma", 0.2, 6): Anlatim.soyle("uzatma")
		"sut", "kafa", "kacti", "korner", "kornerOnce", "serbest", "serbestOnce", "tac", "kale", "kapma", "kayma", "avantaj":
			Anlatim.soyle(tur)
		"kurtaris":
			Anlatim.soyle("kurtaris"); Anlatim.diyalog("kurtaris", 0.08, 6)
		"penalti":
			Anlatim.soyle("penalti", [], 0.6)
		"penaltiOnce":
			Anlatim.soyle("penaltiOnce")

# Santradan sonra bağlam cümlesi (lig haftası, zirve, lider) ya da gece/akşam havası
func _baglam():
	var et := ""
	if Ayar.mac.get("tur", "") == "lig":
		var tablo := Lig.tablo()
		var adlar: Array = tablo.map(func(r): return r[0])
		var a := adlar.find(ana.takim_adi(1)); var b := adlar.find(ana.takim_adi(-1))
		var f := Lig.fikstur(); var haftalar := f.map(func(x): return int(x.hafta))
		var hafta := int(Lig.siradaki(ana.takim_adi(1)).get("hafta", 0)) if not Lig.siradaki(ana.takim_adi(1)).is_empty() else 0
		if hafta == 1: et = "onLigAcilis"
		elif not haftalar.is_empty() and hafta == haftalar.max(): et = "onSezonFinali"
		elif a >= 0 and b >= 0 and a <= 1 and b <= 1: et = "onZirve"
		elif a == 0 or b == 0: et = "onLider"
	if et != "": Anlatim.soyle(et, [], 0.5, 7)
	else: Anlatim.soyle("hava_" + str(Ayar.mac.get("saat", "aksam")), [], 0.4, 6)
