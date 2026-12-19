# Tören (Y1): maç öncesi seremoni, devre arası soyunma odasına gidiş-dönüş, maç sonu skora göre tepkiler.
#  Maç öncesi (atlanabilir, ~25 sn):
#   1) tünel: hakemler önde, iki takım yan yana tek sıra tünelden çıkar (saha kenarından alçak kamera)
#   2) diziliş: orta çizgiye yakın, ana tribüne dönük sıra; kamera oyuncuların önünden kayar, alt bantta takımlar
#   3) selamlaşma: deplasman takımı ev sahibi sırasının önünden geçer (el sıkışma), ev sahibi alkışlar
#   4) dağılış: herkes başlama vuruşu yerine koşar (yayın kamerası), sonra maç başlar
#  Devre arası: oyuncular ve hakemler tünele yürür → devre arası menüsü → tünelden çıkıp ikinci yarı yerlerine koşar.
#  Maç sonu: kazanan sevinir/zıplar/alkışlar, kaybeden çömelir/başını sallar/yere yığılır, beraberlikte konuşup
#   alkışlarlar; kamera kullanıcı takımından bir oyuncunun çevresinde döner.
# Çevrimiçi maçta, yapay zekâ maçında, antrenmanda ve yarım maça devamda tören yok.
class_name Toren
extends Node

const TUNEL := Vector3(0, 0, 36.6)            # tünel ağzı (ana tribün önü, orta çizgi hizası)
const ICERI := 41.0                           # tünelin içi (görünmez olur)
const SIRA_Z := 26.0                          # diziliş sırası
var ana: Node3D
var m: Mac
var asama := ""                               # "" · tunel · dizilis · selam · dagil · devre_git · devre_bekle · devre_don · son
var t := 0.0
var _yollar := {}                             # kişi → [hedefler], [bekleme], hız
var _kisiler: Array = []
var _katman: CanvasLayer
var _atla: Button
var _bant: PanelContainer
var kamera_kontrol := false
var _k_poz := Vector3.ZERO; var _k_bak := Vector3.ZERO; var _k_fov := 45.0
var _k_ilk := true
var _odak_kisi: Futbolcu
var _sonra: Callable

func kur(a: Node3D):
	ana = a; m = a.mac
	_katman = CanvasLayer.new(); _katman.layer = 4; add_child(_katman)
	_atla = Tema.dugme("ATLA  ›", atla, false, 24)
	_atla.custom_minimum_size = Vector2(170, 64)
	_katman.add_child(_atla)
	_atla.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 28)
	_atla.visible = false

func calisiyor() -> bool: return asama != ""

static func uygun(a: Node3D) -> bool:
	# araç betikleri (sahne ana değil) törensiz çalışır; --toren ile zorlanır
	if not (a.get_tree().current_scene == a or OS.get_cmdline_user_args().has("--toren")): return false
	return a.ag == null and (not a.mac.yapay_ev or a.izleme()) and a.antrenman == null and not (str(Ayar.mac.get("tur", "")) in ["antrenman", ""])

func _kisiler_al() -> Array:
	var l := []
	for tt in [1, -1]: for o in m.takim[tt]: if m._oyunda(o): l.append(o)
	return l

func _baslat(a: String):
	asama = a; t = 0.0; _yollar.clear(); _k_ilk = true
	if ana.dokunmatik: ana.dokunmatik.visible = false
	ana.halka.visible = false; ana.ok.visible = false
	if ana.hakemler: ana.hakemler.serbest = false
	_atla.visible = a != "son"

func _bitir():
	asama = ""; kamera_kontrol = false; _atla.visible = false
	if _bant: _bant.queue_free(); _bant = null
	if ana.dokunmatik: ana.dokunmatik.visible = true
	if ana.hakemler: ana.hakemler.serbest = true
	for k in _kisiler: k.visible = true
	_kamerayi_devret()

# kişi bir yol izler: noktalar sırayla, gecikme sonra başlar, hız m/s; son noktada "bak" yönüne döner
func _yol(k: Futbolcu, noktalar: Array, gecikme: float, hiz: float, bak := Vector3.ZERO):
	_yollar[k] = {"n": noktalar, "g": gecikme, "h": hiz, "bak": bak}

func _yollari_yurut(dt: float) -> bool:          # true: hepsi vardı
	var hepsi := true
	for k in _yollar:
		var y: Dictionary = _yollar[k]
		y.g -= dt
		if y.g > 0.0: k.sur(Vector3.ZERO, dt); hepsi = false; continue
		var n: Array = y.n
		while n.size() > 0 and (Vector3(n[0].x, 0, n[0].z) - k.position).length() < 0.35: n.pop_front()
		if n.size() == 0:
			k.sur(Vector3.ZERO, dt)
			var b: Vector3 = y.bak
			if b != Vector3.ZERO: k.rotation.y = lerp_angle(k.rotation.y, atan2(b.x, b.z), clampf(4.0 * dt, 0.0, 1.0))
			continue
		hepsi = false
		var d: Vector3 = n[0] - k.position; d.y = 0
		var son := n.size() == 1
		var v: float = y.h if not son else minf(y.h, maxf(d.length() * 1.6, 0.9))
		k.bakis = Vector3.ZERO
		k.sur(d.normalized() * v, dt)
	return hepsi

# ═════════════ maç öncesi ═════════════
func mac_oncesi():
	_kisiler = _kisiler_al() + (ana.hakemler.hepsi if ana.hakemler else [])
	_baslat("tunel")
	m.top.position = Vector3(0, Top.R, 0); m.top.vur(Vector3.ZERO)
	var g := 0.0
	# hakemler önde: orta hakem ortada, yan hakemler iki yanında
	if ana.hakemler:
		var h: Array = ana.hakemler.hepsi
		for i in 3:
			var x: float = [0.0, -0.9, 0.9][i]
			h[i].position = Vector3(x, 0, ICERI + 0.5); h[i].rotation.y = PI
			_yol(h[i], [Vector3(x, 0, 33.0), Vector3(x, 0, SIRA_Z)], g + i * 0.15, 2.1, Vector3.BACK)
		g += 1.3
	for tt in [1, -1]:
		var l: Array = m.takim[tt].filter(func(o): return m._oyunda(o))
		for k in l.size():
			var o: Futbolcu = l[k]
			var dosya := -0.7 if tt == 1 else 0.7
			o.position = Vector3(dosya, 0, ICERI + 0.5 + k * 0.01); o.rotation.y = PI; o.hiz = Vector3.ZERO; o.poz_bitir()
			var sx := -(2.3 + k * 1.05) if tt == 1 else (2.3 + k * 1.05)
			_yol(o, [Vector3(dosya, 0, 33.0), Vector3(sx, 0, 30.0), Vector3(sx, 0, SIRA_Z)], g + k * 0.55, 2.1, Vector3.BACK)
	_bant_goster()
	ana._tribun_patlama = 1.0

func _bant_goster():
	if _bant: _bant.queue_free()
	_bant = Tema.panel()
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 18); _bant.add_child(h)
	for tt in [1, -1]:
		var r := ColorRect.new(); r.color = ana.takim_rengi(tt); r.custom_minimum_size = Vector2(12, 40)
		if tt == 1: h.add_child(r)
		h.add_child(Tema.etiket(ana.takim_adi(tt).to_upper(), 28))
		if tt == 1: h.add_child(Tema.etiket("–", 28, Tema.VURGU))
		else: h.add_child(r)
	var alt := Tema.etiket(ana.stadyum_adi() + "  ·  " + str(Ayar.mac.get("tur", "")).replace("lig", "Lig maçı").replace("serbest", "Hazırlık maçı").replace("turnuva", "Turnuva"), 20, Tema.SOLUK)
	var v := VBoxContainer.new(); _bant.remove_child(h); v.add_child(h); v.add_child(alt); _bant.add_child(v)
	_katman.add_child(_bant)
	_bant.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 36)
	_bant.modulate.a = 0.0
	create_tween().tween_property(_bant, "modulate:a", 1.0, 0.6)

func atla():
	Ses.tus()
	match asama:
		"tunel", "dizilis", "selam", "yazi_tura", "dagil": _maca_basla()
		"devre_git": _devre_menu()
		"devre_don": _ikinci_yariya_basla()

func _maca_basla():
	if _para_t < 0.0 and asama in ["tunel", "dizilis", "selam", "yazi_tura"]:     # atlandı: yazı tura yine yapılmış sayılır
		_kazanan = 1 if randf() < 0.5 else -1; _secim = "santra" if randf() < 0.55 else "kale"
		m.ilk_santra = _kazanan if _secim == "santra" else -_kazanan
	_bitir()
	if _para: _para.queue_free(); _para = null
	m.baslama_vurusu(m.ilk_santra); m._olu_sure = 0.0
	if ana.hakemler: _hakemleri_yerlestir()

func _hakemleri_yerlestir():
	var h: Array = ana.hakemler.hepsi
	h[0].position = Vector3(-4, 0, -6); h[1].position = Vector3(20, 0, Ayar.SAHA_Z + 0.9); h[2].position = Vector3(-20, 0, -Ayar.SAHA_Z - 0.9)
	for k in h: k.hiz = Vector3.ZERO; k.poz_bitir(); k.visible = true

# ═════════════ devre arası ═════════════
func devre_arasi():
	_kisiler = _kisiler_al() + (ana.hakemler.hepsi if ana.hakemler else [])
	_baslat("devre_git")
	for k in _kisiler:
		k.poz_bitir()
		var yan := clampf(k.position.x * 0.04, -0.8, 0.8)
		var gecik := randf_range(0.0, 0.8)
		_yol(k, [TUNEL + Vector3(yan, 0, -3.0), TUNEL + Vector3(yan, 0, 0), Vector3(yan, 0, ICERI + 1.0)], gecik, randf_range(2.6, 3.4))

func _devre_menu():
	asama = "devre_bekle"; _atla.visible = false; kamera_kontrol = true
	for k in _kisiler: k.visible = false; k.hiz = Vector3.ZERO
	ana.menu.ac(true)

func devre_menusu_kapandi():
	if asama != "devre_bekle": return
	_baslat("devre_don")
	m.devre = 2                                   # ikinci yarı yönleri (başlama vuruşunda yine ayarlanır)
	var yer := m.baslama_yerleri(-m.ilk_santra)
	var sira := 0
	for k in _kisiler:
		k.position = Vector3(randf_range(-0.6, 0.6), 0, ICERI + 0.5); k.rotation.y = PI; k.visible = true; k.poz_bitir()
		var h: Vector3
		if yer.has(k): h = yer[k]
		elif k == ana.hakemler.orta: h = Vector3(-4, 0, -6)
		else: h = Vector3(20 if k == ana.hakemler.yanlar[0] else -20, 0, (Ayar.SAHA_Z + 0.9) * (1 if k == ana.hakemler.yanlar[0] else -1))
		_yol(k, [Vector3(k.position.x, 0, 33.0), h], sira * 0.22, 5.2)
		sira += 1

func _ikinci_yariya_basla():
	_bitir()
	if ana.hakemler: _hakemleri_yerlestir()
	m.durum_sure = 0.0                            # Mac.adim: devre=2, başlama vuruşu (yerler zaten oralar)

# ═════════════ maç sonu ═════════════
# Maç sonu (gerçek akış): bitiş düdüğü → kısa doğal tepki (kazanan kol kaldırır, kaybeden başını sallar) → oyuncular
# ve hakemler birbirini tebrik eder (en yakın rakiple buluşup el sıkışır, kaptanlar hakemlerle) → herkes tünele yürür.
func mac_sonu():
	_kisiler = _kisiler_al() + (ana.hakemler.hepsi if ana.hakemler else [])
	_baslat("son")
	kamera_kontrol = true
	var fark: int = m.skor[1] - m.skor[-1]
	for tt in [1, -1]:
		var s: int = signi(fark) * tt
		for o in m.takim[tt].filter(func(o): return m._oyunda(o)):
			o.hiz = Vector3.ZERO; o.poz_bitir()
			if s > 0: o.eylem("sevinc_1" if randf() < 0.6 else "alkis")
			elif s < 0: o.eylem("hayir")
	if fark != 0: ana._tribun_patlama = 1.0
	var tt := 1 if not m.yapay_ev or fark >= 0 else -1
	var adaylar: Array = m.takim[tt].filter(func(o): return m._oyunda(o) and not m._kaleci(o))
	_odak_kisi = m.kontrol if m.kontrol and m._takim(m.kontrol) == tt else (adaylar[randi() % adaylar.size()] if adaylar.size() > 0 else null)
	if ana.hakemler: ana.hakemler.serbest = false
	_son_asama = "tepki"

var _son_asama := ""
func _tebrik_baslat():
	_son_asama = "tebrik"; _yollar.clear()
	var ev: Array = m.takim[1].filter(func(o): return m._oyunda(o))
	var dep: Array = m.takim[-1].filter(func(o): return m._oyunda(o))
	var kullanilan := {}
	for o in ev:                                       # her ev oyuncusu en yakın boştaki rakiple ortada buluşur
		var en: Futbolcu = null; var ed := 1e9
		for r in dep:
			if kullanilan.has(r): continue
			var d: float = o.position.distance_to(r.position)
			if d < ed: ed = d; en = r
		if en == null: continue
		kullanilan[en] = true
		var orta: Vector3 = (o.position + en.position) * 0.5; orta.y = 0
		var yon: Vector3 = (en.position - o.position); yon.y = 0; yon = yon.normalized() if yon.length() > 0.1 else Vector3.RIGHT
		_yol(o, [orta - yon * 0.45], randf_range(0.0, 0.6), 2.2, yon)
		_yol(en, [orta + yon * 0.45], randf_range(0.0, 0.6), 2.2, -yon)
	if ana.hakemler:                                   # hakemler kaptanlarla tokalaşır
		var kp1 := _kaptan_bul(1); var kp2 := _kaptan_bul(-1)
		var hm: Futbolcu = ana.hakemler.orta
		var hy0 := hm.position; hy0.y = 0
		if kp1: _yol(kp1, [hy0 + Vector3(-0.8, 0, 0.4)], 2.6, 2.4, Vector3.RIGHT)
		if kp2: _yol(kp2, [hy0 + Vector3(0.8, 0, 0.4)], 2.6, 2.4, Vector3.LEFT)
		for h in ana.hakemler.yanlar: _yol(h, [hy0 + Vector3(randf_range(-1.6, 1.6), 0, -1.2)], 0.2, 3.5, Vector3.BACK)

func _cikis_baslat():
	_son_asama = "cikis"; _yollar.clear()
	for k in _kisiler:
		k.poz_bitir()
		var yan := clampf(k.position.x * 0.04, -0.8, 0.8)
		_yol(k, [TUNEL + Vector3(yan, 0, -3.0), TUNEL + Vector3(yan, 0, 0), Vector3(yan, 0, ICERI + 1.0)], randf_range(0.0, 1.2), randf_range(1.8, 2.4))

# ═════════════ kare ═════════════
func adim(dt: float):
	if asama == "": return
	t += dt
	for k in _kisiler + m.takim[1] + m.takim[-1]:            # yolu olmayan herkes yerinde durur (koşu döngüsü kalmasın)
		if not _yollar.has(k) and k.is_inside_tree(): k.sur(Vector3.ZERO, dt)
	match asama:
		"tunel":
			for k in _kisiler: k.visible = k.position.z < ICERI - 0.3
			var vardi := _yollari_yurut(dt)
			_kamera_hedef(Vector3(7.5, 1.9, 27.5), Vector3(0, 1.3, 36.5), 48.0, dt) if t < 6.5 else \
				_kamera_hedef(Vector3(0, 5.0, 37.5), Vector3(0, 1.1, SIRA_Z), 52.0, dt)
			if vardi or t > 24.0:
				asama = "dizilis"; t = 0.0
				for k in _kisiler: k.visible = true
		"dizilis":
			_yollari_yurut(dt)
			var x := lerpf(-14.0, 14.0, smoothstep(0.0, 6.0, t))
			_kamera_hedef(Vector3(x, 1.75, SIRA_Z + 4.6), Vector3(x * 1.05, 1.45, SIRA_Z), 40.0, dt)
			if t > 6.5:
				asama = "selam"; t = 0.0; _yollar.clear()
				var ev: Array = m.takim[1].filter(func(o): return m._oyunda(o))
				for o in ev: o.poz("alkis"); o.hiz = Vector3.ZERO
				var dep: Array = m.takim[-1].filter(func(o): return m._oyunda(o))
				for i in dep.size():
					var o: Futbolcu = dep[i]
					_yol(o, [Vector3(o.position.x, 0, SIRA_Z + 1.2), Vector3(-15.0, 0, SIRA_Z + 1.2)], i * 0.35, 1.9)
				if ana.hakemler:
					for h in ana.hakemler.hepsi: h.poz("kollar_bagli")
				if _bant: create_tween().tween_property(_bant, "modulate:a", 0.0, 0.5)
		"selam":
			_yollari_yurut(dt)
			_kamera_hedef(Vector3(-4.0, 3.2, SIRA_Z + 9.5), Vector3(-4.0, 1.2, SIRA_Z), 52.0, dt)
			if t > 8.5:
				# yazı tura: iki kaptan ve orta hakem orta noktada buluşur; diğerleri kendi yarı sahalarına geçer
				asama = "yazi_tura"; t = 0.0; _yollar.clear(); _para_t = -1.0
				_kaptan = {1: _kaptan_bul(1), -1: _kaptan_bul(-1)}
				var yer := m.baslama_yerleri(1)
				for o in yer:
					o.poz_bitir()
					if o == _kaptan[1] or o == _kaptan[-1]: continue
					_yol(o, [yer[o]], randf_range(0.0, 0.8), 4.2, Vector3(m.hy(m._takim(o)), 0, 0))
				for tt in [1, -1]:
					var kp: Futbolcu = _kaptan[tt]
					if kp: _yol(kp, [Vector3(-m.hy(tt) * 1.1, 0, 0.0)], 0.2, 3.2, Vector3(m.hy(tt), 0, 0))
				if ana.hakemler:
					var h: Array = ana.hakemler.hepsi
					for k in h: k.poz_bitir()
					_yol(h[0], [Vector3(0, 0, -1.0)], 0.2, 3.0, Vector3.BACK)
					_yol(h[1], [Vector3(20, 0, Ayar.SAHA_Z + 0.9)], 0.3, 5.0, Vector3.FORWARD)
					_yol(h[2], [Vector3(-20, 0, -Ayar.SAHA_Z - 0.9)], 0.3, 5.0, Vector3.BACK)
		"yazi_tura":
			_yollari_yurut(dt)
			_kamera_hedef(Vector3(3.6, 2.2, 5.5), Vector3(0, 1.1, -0.3), 40.0, dt)
			var hazir := true
			for k in [_kaptan[1], _kaptan[-1], ana.hakemler.orta if ana.hakemler else null]:
				if k and Vector2(k.position.x, k.position.z).length() > 1.8: hazir = false
			if _para_t < 0.0 and (hazir or t > 9.0): _para_at()
			if _para_t >= 0.0:
				_para_t += dt
				var p := clampf(_para_t / 1.1, 0.0, 1.0)
				var h0: Vector3 = (ana.hakemler.orta.position if ana.hakemler else Vector3.ZERO) + Vector3(0, 1.25, 0.25)
				_para.position = h0 + Vector3(0, 4.0 * p * (1.0 - p) * 1.6, 0)
				_para.rotation.x = _para_t * 22.0 if p < 1.0 else (0.0 if _yazi else PI)
				if _para_t > 1.4 and not _bant_kuruldu:
					_bant_kuruldu = true
					_bant_yazisi("Yazı tura: %s kazandı · %s seçti" % [ana.takim_adi(_kazanan), "santrayı" if _secim == "santra" else "kaleyi"])
					for tt in [1, -1]: if _kaptan[tt]: _kaptan[tt].poz("konus")
				if _para_t > 3.8:                          # kaptanlar el sıkıştı → yerlerine; hakem başlama yerine
					asama = "dagil"; t = 0.0; _kamerayi_devret()
					var yer := m.baslama_yerleri(m.ilk_santra)
					for tt in [1, -1]:
						var kp: Futbolcu = _kaptan[tt]
						if kp: kp.poz_bitir(); _yol(kp, [yer.get(kp, kp.position)], 0.0, 4.6, Vector3(m.hy(tt), 0, 0))
					for o in yer: if not _yollar.has(o): _yol(o, [yer[o]], 0.0, 4.6, Vector3(m.hy(m._takim(o)), 0, 0))
					if ana.hakemler: _yol(ana.hakemler.orta, [Vector3(-4, 0, -6)], 0.3, 4.0, Vector3.LEFT)
					if _para: _para.queue_free(); _para = null
		"dagil":
			if _yollari_yurut(dt) or t > 12.0: _maca_basla()
		"devre_git":
			for k in _kisiler: k.visible = k.position.z < ICERI - 0.3
			_yollari_yurut(dt)
			# kamera grubu izler: oyuncuların ortası ile tünel arası, tünele yaklaştıkça tünele döner
			var gorunen := _kisiler.filter(func(k): return k.visible)
			var orta := TUNEL
			if gorunen.size() > 0:
				orta = Vector3.ZERO
				for k in gorunen: orta += k.position
				orta /= gorunen.size()
			var bak := orta.lerp(TUNEL, 0.45); bak.y = 1.2
			_kamera_hedef(bak + Vector3(12.0, 6.0, -10.0), bak, 50.0, dt)
			var iceride := _kisiler.filter(func(k): return k.visible).size() == 0
			if iceride or t > 9.0: _devre_menu()
		"devre_don":
			for k in _kisiler: k.visible = k.position.z < ICERI - 0.3
			if t < 4.0: _kamera_hedef(Vector3(7.5, 1.9, 27.5), Vector3(0, 1.3, 36.0), 48.0, dt)
			elif kamera_kontrol: _kamerayi_devret()
			if _yollari_yurut(dt) or t > 16.0: _ikinci_yariya_basla()
		"son":
			var hepsi_vardi := _yollari_yurut(dt)
			match _son_asama:
				"tepki":
					if t > 2.6: _tebrik_baslat()
				"tebrik":
					for k in _yollar:                    # buluşanlar el sıkışır / konuşur
						if k.eylem_suresi <= 0.0 and (_yollar[k].n as Array).is_empty(): k.poz("konus")
					if hepsi_vardi and t > 5.5 or t > 9.0: _cikis_baslat()
				"cikis":
					for k in _kisiler: k.visible = k.position.z < ICERI - 0.3
			var odak := _odak_kisi.position if _odak_kisi else Vector3.ZERO
			if _son_asama == "cikis":
				var gorunen := _kisiler.filter(func(k): return k.visible)
				var orta := TUNEL
				if gorunen.size() > 0:
					orta = Vector3.ZERO
					for k in gorunen: orta += k.position
					orta /= gorunen.size()
				odak = orta.lerp(TUNEL, 0.4)
				_kamera_hedef(odak + Vector3(11.0, 6.0, -9.0), odak + Vector3(0, 1.0, 0), 50.0, dt)
			else:
				var a := t * 0.18 + 0.6
				_kamera_hedef(odak + Vector3(sin(a) * 7.0, 2.4, cos(a) * 7.0), odak + Vector3(0, 1.2, 0), 44.0, dt)

# ═════════════ yazı tura ═════════════
var _kaptan := {}
var _para: MeshInstance3D
var _para_t := -1.0
var _yazi := true
var _kazanan := 1
var _secim := "santra"
var _bant_kuruldu := false
func _kaptan_bul(tt: int) -> Futbolcu:
	var l: Array = m.takim[tt].filter(func(o): return m._oyunda(o) and not m._kaleci(o))
	for o in l: if o.bilgi.get("kaptan", false): return o
	return l[mini(5, l.size() - 1)] if l.size() > 0 else null

func _para_at():
	_para_t = 0.0; _bant_kuruldu = false
	_para = MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.06; cm.bottom_radius = 0.06; cm.height = 0.01
	_para.mesh = cm
	var mt := StandardMaterial3D.new(); mt.albedo_color = Color(0.95, 0.78, 0.25); mt.metallic = 0.9; mt.roughness = 0.25
	_para.material_override = mt; _para.scale = Vector3.ONE * 1.6
	ana.add_child(_para)
	_yazi = randf() < 0.5
	_kazanan = 1 if randf() < 0.5 else -1
	_secim = "santra" if randf() < 0.55 else "kale"
	m.ilk_santra = _kazanan if _secim == "santra" else -_kazanan        # kaleyi seçen takımın rakibi başlar
	if ana.hakemler: ana.hakemler.orta.eylem("kl_yonlendir_2", 1.4)
	Ses.cal("tus", 0.6)

func _bant_yazisi(y: String):
	if _bant: _bant.queue_free()
	_bant = Tema.panel()
	_bant.add_child(Tema.etiket(y, 24))
	_katman.add_child(_bant)
	_bant.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 36)
	_bant.modulate.a = 0.0
	var tw := create_tween(); tw.tween_property(_bant, "modulate:a", 1.0, 0.4); tw.tween_interval(2.0); tw.tween_property(_bant, "modulate:a", 0.0, 0.5)

func _kamera_hedef(poz: Vector3, bak: Vector3, fov: float, dt: float):
	kamera_kontrol = true
	if _k_ilk: _k_poz = poz; _k_bak = bak; _k_fov = fov; _k_ilk = false
	var w := 1.0 - exp(-dt * 2.2)
	_k_poz = _k_poz.lerp(poz, w); _k_bak = _k_bak.lerp(bak, w); _k_fov = lerpf(_k_fov, fov, w)
	var c: Camera3D = ana.kamera
	c.global_position = _k_poz; c.look_at(_k_bak, Vector3.UP); c.fov = _k_fov
	ana.golge_odak = Vector3(_k_bak.x, 0, _k_bak.z)

# kamerayı yayın kamerasına yumuşak devret (ana kamera bulunduğu yerden kendi hedefine kayar)
func _kamerayi_devret():
	if not kamera_kontrol: return
	kamera_kontrol = false
	ana._k_poz = ana.kamera.global_position; ana._k_bak = _k_bak
	ana._k_poz_h = Vector3.ZERO; ana._k_bak_h = Vector3.ZERO
	ana._odak_f = m.top.position; ana._odak_h = Vector3.ZERO
