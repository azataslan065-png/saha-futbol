# SAHA FUTBOL — ana sahne (test sürümü): saha, kaleler, ışık, 22 futbolcu, yönetilen oyuncu, yayın kamerası.
# Top, yapay zekâ, kurallar ve menüler sonraki adımlarda (bkz. ../DEVAM.md).
extends Node3D
const Saha = preload("res://dunya/saha.gd")
const Isik = preload("res://dunya/isik.gd")
const Dokunmatik = preload("res://arayuz/dokunmatik.gd")
const Stadyum = preload("res://dunya/stadyum.gd")
const Hava = preload("res://dunya/hava.gd")

# 4-4-2, kendi kalesi x = -52.5 olan takım için (hücum +x)
const DIZILIS := [Vector3(-50, 0, 0), Vector3(-36, 0, -20), Vector3(-38, 0, -7), Vector3(-38, 0, 7), Vector3(-36, 0, 20),
	Vector3(-20, 0, -22), Vector3(-22, 0, -7), Vector3(-22, 0, 7), Vector3(-20, 0, 22), Vector3(-6, 0, -6), Vector3(-6, 0, 6)]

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
var stadyum
var hava
var saat := "gunduz"            # gunduz · aksam · gece
var hava_turu := "gunesli"      # gunesli · bulutlu · yagmur · kar

func _ready():
	var arg := OS.get_cmdline_user_args()
	test_modu = not arg.has("--oyna") and (arg.size() > 0 or get_tree().current_scene != self)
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

var mac: Mac
var pas_hedefi: Futbolcu = null   # pas alacak oyuncu (ok göstergesi)

func _takimlar():
	var renk := {1: [Color(0.82, 0.08, 0.1), Color(0.95, 0.95, 0.95), Color(0.96, 0.96, 0.96), Color(0.82, 0.08, 0.1)],
		-1: [Color(0.1, 0.25, 0.8), Color(0.95, 0.85, 0.1), Color(0.1, 0.25, 0.8), Color(0.95, 0.95, 0.95)]}
	var kaleci := {1: [Color(0.1, 0.75, 0.3), Color(0.1, 0.1, 0.1), Color(0.1, 0.1, 0.1), Color(0.1, 0.75, 0.3)],
		-1: [Color(0.95, 0.8, 0.1), Color(0.1, 0.1, 0.1), Color(0.1, 0.1, 0.1), Color(0.95, 0.8, 0.1)]}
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
	mac = Mac.new(); mac.name = "Mac"
	mac.yapay_ev = has_meta("yapay_ev")
	add_child(mac)
	mac.kur(self, ev, dep, top)
	hava = Hava.new(); hava.name = "Hava"; add_child(hava)
	hava.kur(hava_turu, saha.zemin_mat, isik, top, kamera)

func _physics_process(dt: float):
	if test_modu or mac == null: return
	mac.adim(dt, dokunmatik)
	for o in oyuncular:
		var p: Vector3 = o.position
		o.position = Vector3(clampf(p.x, -57.0, 57.0), 0.0, clampf(p.z, -39.0, 39.0))
	kontrol = mac.kontrol
	halka.visible = kontrol != null
	var p := kontrol.position if kontrol else top.position
	halka.position = Vector3(p.x, 0.02, p.z)
	_kamera(dt)

# Kamera (istem §7.1): yayın kamerası sahanın yanından 16–18 m yükseklikten, topu yumuşak takip eder, hücum yönünde
# önden boşluk bırakır; top kameraya yakın taç çizgisine gelince geri çekilip yükselir (top ve oyuncular görünür kalır).
# Duran toplarda (serbest vuruş, korner, penaltı) topun arkasından kaleye bakan ayrı açı. Sarsıntı yok.
func _kamera(dt: float):
	var b := top.position
	var yer: Vector3; var bak: Vector3
	var d: Dictionary = mac.duran if mac.durum == "duran" else {}
	if d.has("tur") and d.tur in ["serbest", "korner", "penalti"]:
		var kale: Vector3 = mac._kale(d.takim)
		var yon := (kale - b); yon.y = 0; yon = yon.normalized()
		yer = b - yon * (11.0 if d.tur != "korner" else 8.0) + Vector3(0, 4.5, 0) + yon.cross(Vector3.UP) * 2.0
		bak = b + yon * 12.0
		kamera.fov = lerpf(kamera.fov, 48.0, clampf(2.0 * dt, 0.0, 1.0))
	else:
		var onden := clampf(top.hiz.x * 0.35, -6.0, 6.0)
		odak = odak.lerp(Vector3(clampf(b.x + onden, -44.0, 44.0), 0, clampf(b.z, -30.0, 30.0) * 0.6), clampf(2.2 * dt, 0.0, 1.0))
		var geri := clampf((b.z - 16.0) * 0.5, 0.0, 9.0)
		yer = Vector3(odak.x * 0.95, 17.0 + geri * 0.6, minf(34.0 + odak.z * 0.25 + geri * 0.4, 41.0))
		bak = Vector3(odak.x, 0.0, lerpf(odak.z - 2.0, b.z - 4.0, geri / 9.0))
		kamera.fov = lerpf(kamera.fov, 34.0 + geri * 0.9, clampf(2.0 * dt, 0.0, 1.0))
	kamera.position = kamera.position.lerp(yer, clampf(3.0 * dt, 0.0, 1.0))
	var hedef_t := kamera.global_transform.looking_at(bak, Vector3.UP)
	kamera.global_transform.basis = kamera.global_transform.basis.slerp(hedef_t.basis, clampf(4.0 * dt, 0.0, 1.0)).orthonormalized()
	golge_odak = Vector3(bak.x, 0, bak.z)

func _process(_dt: float):
	isik.odakla(kamera, golge_odak if mac else odak)
	isik.temas_guncelle(oyuncular, top)
	if dokunmatik: dokunmatik.fps_yazi = "%d FPS" % Engine.get_frames_per_second()
	if mac and stadyum:
		# tribün uğultusu / coşku pozisyona göre: top kalelere yaklaştıkça artar; gol anında gol atanın taraftarı
		var c := 0.25 + 0.75 * smoothstep(30.0, 50.0, absf(top.position.x))
		var gol: bool = mac.durum == "gol"
		stadyum.cosku(c, 1.0 if gol and mac._gol_atan == 1 else 0.0, 1.0 if gol and mac._gol_atan == -1 else 0.0)
