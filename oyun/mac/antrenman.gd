# Antrenman modları (istem §6.4): boş stadyumda (taraftarsız), süre işlemez, faul/ofsayt yok.
#  serbest_antrenman · sut (10 deneme, ceza sahası çevresinden) · serbest_vurus (10 deneme, baraj + kaleci)
#  penalti (10 deneme) · pas (60 sn, 4 takım arkadaşı, isabetli pas sayısı) · surme (koni slalomu, süre)
# En iyi derece cihazda tutulur (user://antrenman.json).
class_name Antrenman
extends Node

const DENEME := 10
var ana: Node3D
var mac: Mac
var mod := "serbest_antrenman"
var deneme := 0
var puan := 0
var sure := 0.0
var _bekle := -1.0                   # >0: sonraki denemeye geçiş
var _vurus_sonra := -1.0             # denemede top vurulduktan sonra geçen süre
var _koniler: Array = []
var _koni_i := 0
var bitti := false

func kur(a: Node3D, m: String):
	ana = a; mac = ana.mac; mod = m
	mac.antrenman = true
	var ev: Array = mac.takim[1]; var dep: Array = mac.takim[-1]
	# kimler kalır: kullanıcı (forvet, 9), pas modunda 4 arkadaş, serbest vuruşta baraj için 4 savunmacı, rakip kaleci
	var kalan_ev := [9]
	if mod == "pas": kalan_ev = [5, 6, 7, 8, 9]
	if mod == "serbest_antrenman": kalan_ev = [0, 9]
	var kalan_dep := [0]
	if mod == "serbest_vurus": kalan_dep = [0, 1, 2, 3, 4]
	if mod in ["pas", "surme"]: kalan_dep = []
	for i in ev.size(): if not kalan_ev.has(i): mac._oyundan_cik(ev[i])
	for i in dep.size(): if not kalan_dep.has(i): mac._oyundan_cik(dep[i])
	mac.kontrol = ev[9]
	if ana.stadyum and ana.stadyum.has_method("bos"): ana.stadyum.bos()
	if mod == "surme": _koni_kur()
	_sonraki()

func _kul() -> Futbolcu: return mac.takim[1][9]

func _sonraki():
	_vurus_sonra = -1.0; _bekle = -1.0
	var o := _kul()
	match mod:
		"sut":
			var p := Vector3(randf_range(Ayar.SAHA_X - 30.0, Ayar.SAHA_X - 17.0), 0, randf_range(-16.0, 16.0))
			mac.durum = "oyun"; mac.surucu = null
			o.position = p - Vector3(1.0, 0, 0); o.rotation.y = PI / 2; o.hiz = Vector3.ZERO
			mac.top.position = p + Vector3(0, Top.R, 0); mac.top.vur(Vector3.ZERO)
			mac._al(o)
			mac.takim[-1][0].position = Vector3(Ayar.SAHA_X - 0.8, 0, 0)
		"serbest_vurus":
			var p := Vector3(randf_range(Ayar.SAHA_X - 30.0, Ayar.SAHA_X - 19.0), 0, randf_range(-14.0, 14.0))
			mac._duran_baslat("serbest", 1, p)
		"penalti":
			mac._duran_baslat("penalti", 1, Vector3(Ayar.SAHA_X - 11.0, 0, 0))
		"surme":
			_koni_i = 0; sure = 0.0
			o.position = Vector3(-30.0, 0, 0); o.rotation.y = PI / 2; o.hiz = Vector3.ZERO
			mac.durum = "oyun"; mac.top.position = Vector3(-29.0, Top.R, 0); mac.top.vur(Vector3.ZERO); mac._al(o)
			_koni_renk()
		_:
			mac.durum = "oyun"; mac.surucu = null
			o.position = Vector3(-2.0, 0, 0); o.hiz = Vector3.ZERO
			mac.top.position = Vector3(0, Top.R, 0); mac.top.vur(Vector3.ZERO)
			if mod == "pas": sure = 0.0; mac._al(o)

func top_cikti(gol: bool):
	if bitti: return
	if mod in ["sut", "serbest_vurus", "penalti"]:
		if gol: puan += 1
		_deneme_bitti()
	else:
		_bekle = 0.8

func _deneme_bitti():
	deneme += 1
	if deneme >= DENEME: _bitir(); return
	_bekle = 1.2
	mac.durum = "duran"; mac.duran = {"tur": "bekle", "takim": 1, "nokta": mac.top.position, "vurucu": _kul(), "sure": 0.0}

func adim(dt: float):
	if bitti: return
	if _bekle > 0.0:
		_bekle -= dt
		if _bekle <= 0.0: _sonraki()
		return
	match mod:
		"sut", "serbest_vurus", "penalti":
			if mac.durum == "oyun" and (mac.top.hiz.length() > 8.0 or _vurus_sonra >= 0.0) and mac.surucu != _kul():
				if _vurus_sonra < 0.0: _vurus_sonra = 0.0
				_vurus_sonra += dt
				# kaleci tuttu ya da top durdu → deneme biter
				if mac.kaleci_elde or _vurus_sonra > 5.0 or (mac.top.hiz.length() < 0.5 and _vurus_sonra > 1.0): _deneme_bitti()
		"pas":
			sure += dt
			puan = mac.ist[1].pas_isabet
			if sure >= 60.0: _bitir()
		"surme":
			if _koni_i < _koniler.size():
				sure += dt
				var k: Node3D = _koniler[_koni_i]
				var o := _kul()
				# koninin doğru yanından geçince (sırayla üst/alt) sıradaki koni
				if o.position.x > k.position.x:
					var dogru := signf(o.position.z - k.position.z) == (1.0 if _koni_i % 2 == 0 else -1.0)
					if not dogru: sure += 2.0; ana.dokunmatik.bilgi("+2 sn", 0.8)
					_koni_i += 1; _koni_renk()
					if _koni_i >= _koniler.size(): puan = roundi(sure * 10.0); _bitir()
	_yazi()

func _yazi():
	if not ana.dokunmatik: return
	var y := ""
	match mod:
		"sut", "serbest_vurus", "penalti": y = "%s  %d / %d  ·  GOL %d" % [AD[mod], mini(deneme + 1, DENEME), DENEME, puan]
		"pas": y = "PAS  %d sn  ·  İSABETLİ %d" % [maxi(0, 60 - int(sure)), puan]
		"surme": y = "KONİ  %d / %d  ·  %.1f sn" % [_koni_i, _koniler.size(), sure]
		_: y = "SERBEST ANTRENMAN  ·  GOL %d" % mac.skor[1]
	ana.dokunmatik.skor_yazi = y
	ana.dokunmatik.skorbord = {}

const AD := {"sut": "ŞUT", "serbest_vurus": "SERBEST VURUŞ", "penalti": "PENALTI", "pas": "PAS", "surme": "TOP SÜRME", "serbest_antrenman": "SERBEST"}

func _bitir():
	bitti = true
	var yol := "user://antrenman.json"
	var kayit: Dictionary = {}
	if FileAccess.file_exists(yol):
		var j = JSON.parse_string(FileAccess.get_file_as_string(yol))
		if j is Dictionary: kayit = j
	var dusuk_iyi := mod == "surme"
	var onceki = kayit.get(mod)
	var rekor: bool = onceki == null or (puan < onceki if dusuk_iyi else puan > onceki)
	if rekor: kayit[mod] = puan
	var f := FileAccess.open(yol, FileAccess.WRITE); f.store_string(JSON.stringify(kayit))
	var sonuc := ("%.1f sn" % (puan / 10.0)) if dusuk_iyi else str(puan)
	var en := ("%.1f sn" % (float(kayit[mod]) / 10.0)) if dusuk_iyi else str(kayit[mod])
	ana.antrenman_sonu(AD.get(mod, mod), sonuc, en, rekor)

func _koni_kur():
	var m := CylinderMesh.new(); m.top_radius = 0.02; m.bottom_radius = 0.16; m.height = 0.45
	for i in 8:
		var k := MeshInstance3D.new(); k.mesh = m
		var mt := StandardMaterial3D.new(); mt.albedo_color = Color(1, 0.45, 0.05); k.material_override = mt
		k.position = Vector3(-22.0 + i * 6.0, 0.225, 0.0)
		ana.add_child(k); _koniler.append(k)

func _koni_renk():
	for i in _koniler.size():
		var mt: StandardMaterial3D = _koniler[i].material_override
		mt.albedo_color = Color(0.2, 0.9, 0.3) if i == _koni_i else (Color(0.4, 0.4, 0.4) if i < _koni_i else Color(1, 0.45, 0.05))
		mt.emission_enabled = i == _koni_i; mt.emission = Color(0.2, 0.9, 0.3)
