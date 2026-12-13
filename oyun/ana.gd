# SAHA FUTBOL — ana sahne (test sürümü): saha, kaleler, ışık, 22 futbolcu, yönetilen oyuncu, yayın kamerası.
# Top, yapay zekâ, kurallar ve menüler sonraki adımlarda (bkz. ../DEVAM.md).
extends Node3D
const Saha = preload("res://dunya/saha.gd")
const Isik = preload("res://dunya/isik.gd")
const Dokunmatik = preload("res://arayuz/dokunmatik.gd")
const Stadyum = preload("res://dunya/stadyum.gd")
const Hava = preload("res://dunya/hava.gd")
const Duraklat = preload("res://arayuz/duraklat.gd")

var DIZILIS: Array = Dizilis.LISTE["4-4-2"]      # ev takımının dizilişi (taktik menüsünden değişir)
var DIZILIS_DEP: Array = Dizilis.LISTE["4-3-3"]
var dizilis_adi := "4-4-2"
var kamera_turu := "yayin"       # yayin · genis · yakin · arka
var menu
var ok: MeshInstance3D           # pas alacak oyuncunun üstünde ok

var saha
var isik
var kamera: Camera3D
var odak := Vector3.ZERO
var golge_odak := Vector3.ZERO   # en keskin gölge diliminin odağı (kameranın baktığı yer)
var oyuncular: Array = []
var top: Node3D
var kontrol: Futbolcu
var dokunmatik
var halka: MeshInstance3D
var test_modu := false          # araclar/ betikleri sahneyi kendisi kurar
var ag: AgMac = null            # çevrimiçi arkadaş maçı
var ag_ayna := false            # misafir: kamera sahanın karşı tarafından
func ag_rol() -> String: return str(Ayar.mac.get("ag_rol", ""))
# kullanıcının takımı: tek cihazda ve ev sahibinde EV (1), çevrimiçi misafirde DEP (-1)
func biz() -> int: return -1 if ag_rol() == "dep" else 1
var stadyum
var hava
var saat := "gunduz"            # gunduz · aksam · gece
var hava_turu := "gunesli"      # gunesli · bulutlu · yagmur · kar
var _tribun_patlama := 0.0

func _ready():
	var arg := OS.get_cmdline_user_args()
	test_modu = not arg.has("--oyna") and (arg.size() > 0 or get_tree().current_scene != self)
	# menüden gelen maç parametreleri
	if not test_modu:
		saat = Ayar.mac.get("saat", Ayar.saat) if Ayar.mac.get("saat", "") != "" else Ayar.saat
		var hv: String = Ayar.mac.get("hava", Ayar.hava)
		if hv == "" or hv == "rastgele": hv = ["gunesli", "gunesli", "bulutlu", "yagmur", "kar"][randi() % 5]
		hava_turu = hv
		kamera_turu = Ayar.kamera if Ayar.kamera != "dikey" else "yayin"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--saat="): saat = a.trim_prefix("--saat=")
		if a.begins_with("--hava="): hava_turu = a.trim_prefix("--hava=")
	isik = Isik.new(); isik.name = "Isik"; add_child(isik); isik.kur(saat)
	saha = Saha.new(); saha.name = "Saha"; add_child(saha); saha.kur()
	isik.zemin_mat = saha.zemin_mat
	stadyum = Stadyum.new(); stadyum.name = "Stadyum"; add_child(stadyum)
	stadyum.kur(Color(0.82, 0.08, 0.1), Color(0.1, 0.25, 0.8))
	isik.cati_golgesi_hesapla(14.9, 39.5, 58.0)
	if saat == "gece":
		stadyum.gece(true)
		isik.projektor_kur(stadyum.kule_yerleri)
	kamera = Camera3D.new(); kamera.name = "Kamera"; kamera.fov = 34.0; kamera.near = 0.2; kamera.far = 500.0
	add_child(kamera); kamera.current = true
	kamera.position = Vector3(0, 17, 40); kamera.look_at(Vector3.ZERO)
	if test_modu: return
	_takimlar()
	var cl := CanvasLayer.new(); add_child(cl)
	dokunmatik = Dokunmatik.new(); cl.add_child(dokunmatik)
	dokunmatik.duraklat_istendi.connect(func(): menu.ac(false))
	var cl2 := CanvasLayer.new(); cl2.layer = 5; cl2.process_mode = Node.PROCESS_MODE_ALWAYS; add_child(cl2)
	menu = Duraklat.new(); menu.ana = self; cl2.add_child(menu)
	menu.kapandi.connect(func(): if mac.durum == "devre_arasi": mac.durum_sure = 0.0)
	mac.olay.connect(func(tur, _v): if tur == "devre_arasi" and not mac.yapay_ev: menu.ac(true))
	if Ayar.mac.get("tur", "") == "antrenman":
		antrenman = Antrenman.new(); antrenman.name = "Antrenman"; add_child(antrenman)
		antrenman.kur(self, Ayar.mac.get("mod", "serbest_antrenman"))
	# sesler (§7.7): düdük, direk, ağ, tribün tepkisi
	mac.olay.connect(func(tur, _v):
		if tur in ["faul", "ofsayt", "devre_arasi", "mac_sonu", "sari", "kirmizi", "ikinci_sari"]: Ses.cal("duduk", 0.9)
		# spiker (yalnız kayıtlı gerçek ses varsa konuşur; sıklık Ayarlar'dan)
		var sp: String = {"gol": "spiker_gol", "faul": "spiker_faul", "sari": "spiker_kart", "kirmizi": "spiker_kart",
			"ikinci_sari": "spiker_kart", "mac_sonu": "spiker_bitti"}.get(tur, "")
		if sp != "" and not mac.yapay_ev and (tur in ["gol", "mac_sonu"] or randf() < Ayar.spiker_siklik): Ses.cal(sp, 1.0, "spiker")
		if tur == "gol" and not mac.yapay_ev: Ses.cal("gol_tezahurat", 0.9)
		if tur == "gol": Ses.cal("ag", 1.0); _tribun_patlama = 1.0; _gol_tekrari(_v)
		if tur == "mac_sonu" and not mac.yapay_ev: _mac_bitti())
	top.direge_carpti.connect(func(g): Ses.cal("direk", clampf(g / 15.0, 0.2, 1.0)); _tribun_patlama = maxf(_tribun_patlama, 0.6))
	top.yere_vurdu.connect(func(g): if g > 3.0: Ses.cal("vurus", clampf(g / 20.0, 0.1, 0.5)))

var mac: Mac
var tekrar: Tekrar
var antrenman: Antrenman

func antrenman_sonu(ad: String, sonuc: String, en_iyi: String, rekor: bool):
	var cl := CanvasLayer.new(); cl.layer = 6; add_child(cl)
	var k := ColorRect.new(); k.color = Color(0, 0, 0, 0.75); cl.add_child(k); k.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := Tema.panel(); p.custom_minimum_size = Vector2(700, 0); k.add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH; p.grow_vertical = Control.GROW_DIRECTION_BOTH
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 14); p.add_child(v)
	for e in [Tema.etiket(ad + " BİTTİ", 36, Tema.VURGU), Tema.etiket("Sonuç: " + sonuc, 30), Tema.etiket(("YENİ REKOR!  " if rekor else "") + "En iyi: " + en_iyi, 26, Tema.YESIL if rekor else Tema.SOLUK)]:
		e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(e)
	v.add_child(Tema.dugme("Tekrar dene", func(): get_tree().reload_current_scene(), true))
	v.add_child(Tema.dugme("Ana menü", ust_menu))
var _mac_sonu: MacSonu

# Duran top uzmanı (Takım → Duran top uzmanları)
func duran_top_uzmani(t: int, tur: String, _nokta: Vector3):
	if t != 1 or mac.yapay_ev: return null
	var no: int = int(Ayar.profil.get("uzman", {}).get(tur, -1))
	if no < 0: return null
	for o in mac.takim[1]:
		if int(o.bilgi.get("no", -2)) == no: return o
	return null

func kisa_ad(t: int) -> String:
	return takim_adi(t).substr(0, 3).to_upper().replace("i", "İ")

func takim_adi(t: int) -> String:
	if ag_rol() != "": return str(Ayar.mac.get("ev_ad" if t == 1 else "dep_ad", "EV" if t == 1 else "DEP"))
	if t == 1: return Ayar.profil.takim if Ayar.profil.get("takim", "") != "" else "EV"
	return Ayar.mac.get("rakip_adi", "Fehimspor FK" if Ayar.profil.get("takim", "") != "Fehimspor FK" else "Naimspor FK")

func _gol_tekrari(veri: Dictionary):
	await get_tree().create_timer(1.4).timeout
	var o = veri.get("oyuncu")
	var yazi: String = (o.bilgi.get("soyad", "") if o else "") + (" (k.k.)" if veri.get("kendi_kalesine", false) else "")
	tekrar.gol_klibi_sakla(yazi, veri.get("dakika", 0))
	if not Ayar.tekrarlar or mac.yapay_ev or ag: return       # çevrimiçi maçta oyun durmaz
	mac.bekle = true
	await tekrar.oynat(tekrar.klipler[-1].kareler, [["yayin", 1.0], ["kale", 0.5]], "TEKRAR  %d'  %s" % [veri.get("dakika", 0), yazi])
	mac.bekle = false

func ag_bitti(): _mac_bitti()

func _mac_bitti():
	await get_tree().create_timer(2.5).timeout
	var cl := CanvasLayer.new(); cl.layer = 6; add_child(cl)
	_mac_sonu = MacSonu.new(); cl.add_child(_mac_sonu); _mac_sonu.goster(self)
var pas_hedefi: Futbolcu = null   # pas alacak oyuncu (ok göstergesi)

func _takimlar():
	var renk := {1: [Color(0.82, 0.08, 0.1), Color(0.95, 0.95, 0.95), Color(0.96, 0.96, 0.96), Color(0.82, 0.08, 0.1)],
		-1: [Color(0.1, 0.25, 0.8), Color(0.95, 0.85, 0.1), Color(0.1, 0.25, 0.8), Color(0.95, 0.95, 0.95)]}
	var kaleci := {1: [Color(0.1, 0.75, 0.3), Color(0.1, 0.1, 0.1), Color(0.1, 0.1, 0.1), Color(0.1, 0.75, 0.3)],
		-1: [Color(0.95, 0.8, 0.1), Color(0.1, 0.1, 0.1), Color(0.1, 0.1, 0.1), Color(0.95, 0.8, 0.1)]}
	var pf = Ayar.profil.get("forma") if ag_rol() == "" else null
	if pf is Array and pf.size() >= 4: renk[1] = [Color(pf[0]), Color(pf[1]), Color(pf[2]), Color(pf[3])]
	var ev := []; var dep := []
	for t in [1, -1]:
		for i in DIZILIS.size():
			var o := Futbolcu.new(); o.name = "Oyuncu_%s_%d" % ["Ev" if t == 1 else "Dep", i + 1]
			add_child(o); o.kur()
			var r: Array = kaleci[t] if i == 0 else renk[t]
			o.forma(r[0], r[1], r[2], r[3])
			oyuncular.append(o)
			(ev if t == 1 else dep).append(o)
	top = Top.new(); top.name = "Top"; add_child(top); top.kaleler = saha.kaleler
	halka = MeshInstance3D.new()
	var tm := TorusMesh.new(); tm.inner_radius = 0.55; tm.outer_radius = 0.68; tm.rings = 32; tm.ring_segments = 6
	halka.mesh = tm; halka.scale = Vector3(1, 0.04, 1)
	var hm := StandardMaterial3D.new(); hm.albedo_color = Color(1, 0.85, 0.15); hm.emission_enabled = true
	hm.emission = Color(1, 0.8, 0.1); hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halka.material_override = hm; halka.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(halka)
	ok = MeshInstance3D.new()
	var kon := CylinderMesh.new(); kon.top_radius = 0.0; kon.bottom_radius = 0.22; kon.height = 0.4; ok.mesh = kon
	ok.rotation_degrees.x = 180.0
	var om := StandardMaterial3D.new(); om.albedo_color = Color(0.3, 0.9, 1.0); om.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ok.material_override = om; ok.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ok.visible = false
	add_child(ok)
	mac = Mac.new(); mac.name = "Mac"
	mac.yapay_ev = has_meta("yapay_ev")
	add_child(mac)
	if not has_meta("yapay_ev"): mac.SURE_DAKIKA_SN = float(Ortak.ayar("mac_suresi", "6")) * 60.0 / 90.0   # Admin Paneli → Oyun ayarları
	mac.kur(self, ev, dep, top)
	if ag_rol() != "":
		ag = AgMac.new(); ag.name = "AgMac"; add_child(ag)
		ag.kur(self, ag_rol(), str(Ayar.mac.get("ag_mac", "")))
	Ortak.ekran("maç" if Ayar.mac.get("tur", "") != "antrenman" else "antrenman")
	tekrar = Tekrar.new(); tekrar.name = "Tekrar"; add_child(tekrar); tekrar.kur(self, oyuncular, top)
	hava = Hava.new(); hava.name = "Hava"; add_child(hava)
	hava.kur(hava_turu, saha.zemin_mat, isik, top, kamera)

func _physics_process(dt: float):
	if test_modu or mac == null: return
	if tekrar.oynuyor: return
	if ag and ag.rol == "dep":
		ag.misafir_adim(dt)
		kontrol = mac.kontrol
		halka.visible = kontrol != null
		if kontrol: halka.position = Vector3(kontrol.position.x, 0.02, kontrol.position.z)
		_kamera(dt)
		return
	mac.adim(dt, dokunmatik)
	if ag: ag.ev_adim(dt)
	if not mac.bekle: tekrar.kaydet()
	if antrenman: antrenman.adim(dt)
	for o in oyuncular:
		var p: Vector3 = o.position
		o.position = Vector3(clampf(p.x, -57.0, 57.0), 0.0, clampf(p.z, -39.0, 39.0))
	kontrol = mac.kontrol
	halka.visible = kontrol != null
	var p := kontrol.position if kontrol else top.position
	halka.position = Vector3(p.x, 0.02, p.z)
	_kamera(dt)
	# pas alacak oyuncuda ok
	var alici: Futbolcu = mac._alici
	ok.visible = alici != null and mac._takim(alici) == 1
	if ok.visible: ok.position = alici.position + Vector3(0, 2.35 + sin(Time.get_ticks_msec() * 0.008) * 0.08, 0)

# Kamera (istem §7.1): yayın kamerası sahanın yanından 16–18 m yükseklikten, topu yumuşak takip eder, hücum yönünde
# önden boşluk bırakır; top kameraya yakın taç çizgisine gelince geri çekilip yükselir (top ve oyuncular görünür kalır).
# Duran toplarda (serbest vuruş, korner, penaltı) topun arkasından kaleye bakan ayrı açı. Sarsıntı yok.
func _kamera(dt: float):
	var b := top.position
	var thx: float = top.hiz.x
	if ag_ayna: b = Vector3(-b.x, b.y, -b.z); thx = -thx
	var yer: Vector3; var bak: Vector3
	var d: Dictionary = mac.duran if mac.durum == "duran" else {}
	if d.has("tur") and d.tur in ["serbest", "korner", "penalti"]:
		b = top.position
		var kale: Vector3 = mac._kale(d.takim)
		var yon := (kale - b); yon.y = 0; yon = yon.normalized()
		yer = b - yon * (11.0 if d.tur != "korner" else 8.0) + Vector3(0, 4.5, 0) + yon.cross(Vector3.UP) * 2.0
		bak = b + yon * 12.0
		kamera.fov = lerpf(kamera.fov, 48.0, clampf(2.0 * dt, 0.0, 1.0))
	elif kamera_turu == "arka" and kontrol:
		var ileri := kontrol.global_transform.basis.z
		yer = kontrol.position - ileri * 7.5 + Vector3(0, 3.6, 0)
		bak = kontrol.position + ileri * 6.0
		kamera.fov = lerpf(kamera.fov, 55.0, clampf(2.0 * dt, 0.0, 1.0))
	else:
		var yuk: float = {"yayin": 17.0, "genis": 24.0, "yakin": 11.5}.get(kamera_turu, 17.0) * (1.0 + 0.3 * Ayar.kamera_yukseklik) * (1.0 - 0.25 * Ayar.kamera_yakinlik)
		var aci: float = {"yayin": 34.0, "genis": 42.0, "yakin": 30.0}.get(kamera_turu, 34.0)
		var onden := clampf(thx * 0.35, -6.0, 6.0)
		odak = odak.lerp(Vector3(clampf(b.x + onden, -44.0, 44.0), 0, clampf(b.z, -30.0, 30.0) * 0.6), clampf(2.2 * dt, 0.0, 1.0))
		var geri := clampf((b.z - 16.0) * 0.5, 0.0, 9.0)
		yer = Vector3(odak.x * 0.95, yuk + geri * 0.6, minf(34.0 + odak.z * 0.25 + geri * 0.4 - (17.0 - yuk) * 0.4, 41.0))
		bak = Vector3(odak.x, 0.0, lerpf(odak.z - 2.0, b.z - 4.0, geri / 9.0))
		kamera.fov = lerpf(kamera.fov, aci + geri * 0.9, clampf(2.0 * dt, 0.0, 1.0))
	if ag_ayna and not (d.has("tur") and d.tur in ["serbest", "korner", "penalti"]) and kamera_turu != "arka":
		yer = Vector3(-yer.x, yer.y, -yer.z); bak = Vector3(-bak.x, bak.y, -bak.z)
	kamera.position = kamera.position.lerp(yer, clampf(3.0 * dt, 0.0, 1.0))
	var hedef_t := kamera.global_transform.looking_at(bak, Vector3.UP)
	kamera.global_transform.basis = kamera.global_transform.basis.slerp(hedef_t.basis, clampf(4.0 * dt, 0.0, 1.0)).orthonormalized()
	golge_odak = Vector3(bak.x, 0, bak.z)

func _process(_dt: float):
	if tekrar and tekrar.oynuyor: golge_odak = Vector3(tekrar.kamera_bak.x, 0, tekrar.kamera_bak.z)
	isik.odakla(kamera, golge_odak if mac else odak)
	if mac and not test_modu:
		_tribun_patlama = maxf(0.0, _tribun_patlama - _dt * 0.25)
		Ses.ugultu(maxf(smoothstep(25.0, 50.0, absf(top.position.x)) * 0.6, _tribun_patlama))
	if dokunmatik:
		dokunmatik.fps_gizli = not Ayar.fps_goster
		# rüzgâr: dünya yönünü kameraya göre ekrana çevir
		var r: Vector3 = top.ruzgar if top else Vector3.ZERO
		var sag := kamera.global_transform.basis.x; sag.y = 0; var ileri := -kamera.global_transform.basis.z; ileri.y = 0
		dokunmatik.ruzgar = Vector2(r.dot(sag.normalized()), -r.dot(ileri.normalized()))
	isik.temas_guncelle(oyuncular, top)
	if dokunmatik: dokunmatik.fps_yazi = "%d FPS" % Engine.get_frames_per_second()
	if mac and stadyum:
		# tribün uğultusu / coşku pozisyona göre: top kalelere yaklaştıkça artar; gol anında gol atanın taraftarı
		var c := 0.25 + 0.75 * smoothstep(30.0, 50.0, absf(top.position.x))
		var gol: bool = mac.durum == "gol"
		stadyum.cosku(c, 1.0 if gol and mac._gol_atan == 1 else 0.0, 1.0 if gol and mac._gol_atan == -1 else 0.0)

# Üç adlandırılabilir taktik ön ayarı (istem §6.3): varsa yükler, yoksa şimdiki taktiği kaydeder.
func taktik_on_ayar(i: int):
	var yol := "user://taktik_%d.json" % i
	if FileAccess.file_exists(yol):
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(yol))
		dizilis_adi = d.dizilis; DIZILIS = Dizilis.LISTE[dizilis_adi]
		mac.agirlik[1] = d.agirlik; mac.baski[1] = d.baski
		dokunmatik.bilgi("TAKTİK %d YÜKLENDİ" % (i + 1), 1.5)
	else:
		var f := FileAccess.open(yol, FileAccess.WRITE)
		f.store_string(JSON.stringify({"ad": "Taktik %d" % (i + 1), "dizilis": dizilis_adi, "agirlik": mac.agirlik[1], "baski": mac.baski[1]}))
		dokunmatik.bilgi("TAKTİK %d KAYDEDİLDİ" % (i + 1), 1.5)

func ust_menu():
	get_tree().paused = false
	Ses.ugultu_kapat()
	get_tree().change_scene_to_file("res://menu.tscn")
