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
		"tunel", "dizilis", "selam", "dagil": _maca_basla()
		"devre_git": _devre_menu()
		"devre_don": _ikinci_yariya_basla()

func _maca_basla():
	_bitir()
	m.baslama_vurusu(1); m._olu_sure = 0.0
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
	var yer := m.baslama_yerleri(-1)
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
func mac_sonu():
	_kisiler = _kisiler_al()
	_baslat("son")
	kamera_kontrol = true
	var fark: int = m.skor[1] - m.skor[-1]
	for tt in [1, -1]:
		var s: int = signi(fark) * tt                     # 1 kazandı · -1 kaybetti · 0 berabere
		var l: Array = m.takim[tt].filter(func(o): return m._oyunda(o))
		for i in l.size():
			var o: Futbolcu = l[i]
			o.hiz = Vector3.ZERO; o.poz_bitir()
			var gecik := randf_range(0.05, 0.7)
			var ad: String
			if s > 0: ad = ["sevinc_1", "sevinc_2", "zipla", "alkis", "sevinc_3"][(i + randi()) % 5]
			elif s < 0: ad = ["comel", "hayir", "comel", "yerde", "hayir"][(i + randi()) % 5]
			else: ad = ["konus", "alkis", "hayir", "konus"][(i + randi()) % 4]
			_tepki(o, ad, gecik)
	if fark != 0: ana._tribun_patlama = 1.0
	# kamera: kullanıcı takımından (yoksa kazanandan) bir oyuncu
	var tt := 1 if not m.yapay_ev or fark >= 0 else -1
	var adaylar: Array = m.takim[tt].filter(func(o): return m._oyunda(o) and not m._kaleci(o))
	_odak_kisi = m.kontrol if m.kontrol and m._takim(m.kontrol) == tt else (adaylar[randi() % adaylar.size()] if adaylar.size() > 0 else null)
	if _odak_kisi:                                # kameradaki oyuncu: kazandıysa coşkulu sevinç, kaybettiyse çömelir
		var os: int = signi(fark) * m._takim(_odak_kisi)
		_tepki(_odak_kisi, "sevinc_2" if os > 0 else ("comel" if os < 0 else "konus"), 0.3)
	if ana.hakemler:
		ana.hakemler.serbest = false
		for h in ana.hakemler.hepsi: _yol(h, [Vector3(h.position.x * 0.5, 0, h.position.z * 0.6)], 0.3, 1.5)

func _tepki(o: Futbolcu, ad: String, gecik: float) -> void:
	await get_tree().create_timer(gecik, false).timeout
	if asama != "son": return
	if ad in ["comel", "yerde", "konus"]:
		if ad != "comel" or randf() < 0.5: o.poz(ad)
		else: o.eylem("hayir"); await get_tree().create_timer(1.6, false).timeout; if asama == "son": o.poz("comel")
	else:
		o.eylem(ad)
		var tekrar := ad != "sevinc_2"
		if tekrar:
			await get_tree().create_timer(minf(o.eylem_toplam, 3.6), false).timeout
			if asama == "son": o.poz("alkis" if randf() < 0.6 else "sevinc_1")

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
				asama = "dagil"; t = 0.0; _yollar.clear(); _kamerayi_devret()
				var yer := m.baslama_yerleri(1)
				for o in yer: o.poz_bitir(); _yol(o, [yer[o]], randf_range(0.0, 0.6), 4.6, Vector3(m.hy(m._takim(o)), 0, 0))
				if ana.hakemler:
					var h: Array = ana.hakemler.hepsi
					for k in h: k.poz_bitir()
					_yol(h[0], [Vector3(-4, 0, -6)], 0.3, 4.0, Vector3.LEFT)
					_yol(h[1], [Vector3(20, 0, Ayar.SAHA_Z + 0.9)], 0.3, 5.0, Vector3.FORWARD)
					_yol(h[2], [Vector3(-20, 0, -Ayar.SAHA_Z - 0.9)], 0.3, 5.0, Vector3.BACK)
		"dagil":
			if _yollari_yurut(dt) or t > 14.0: _maca_basla()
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
			_yollari_yurut(dt)
			if _odak_kisi:
				var a := t * 0.22 + 0.6
				var p := _odak_kisi.position
				_kamera_hedef(p + Vector3(sin(a) * 6.0, 2.1, cos(a) * 6.0), p + Vector3(0, 1.2, 0), 42.0, dt)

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
