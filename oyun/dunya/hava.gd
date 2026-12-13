# Hava (istem §2, §7.6): güneşli, bulutlu, yağmur (ıslak zemin parlaması, yağmur parçacıkları, su sıçraması),
# kar (beyaz zemin, karla örtülen çizgiler), rüzgâr. Parçacıklar kamerayı izleyen bir kutuda üretilir (ucuz).
# Bilgi paneli gösterilmez (istem); rüzgâr skorbordda okla gösterilir, spiker havadan söz eder.
extends Node3D

var tur := "gunesli"       # gunesli · bulutlu · yagmur · kar
var ruzgar := Vector3.ZERO
var _parcacik: GPUParticles3D
var _sicrama: GPUParticles3D
var kamera: Camera3D

func kur(t: String, zemin_mat: ShaderMaterial, isik, top: Top, kam: Camera3D):
	tur = t; kamera = kam
	# rüzgâr: yön ve güç maç başında belirlenir
	var aci := randf() * TAU
	var guc := randf_range(0.0, 6.0) if tur != "kar" else randf_range(0.0, 3.0)
	ruzgar = Vector3(cos(aci), 0, sin(aci)) * guc
	if top: top.ruzgar = ruzgar
	zemin_mat.set_shader_parameter("islak", 0.85 if tur == "yagmur" else 0.0)
	zemin_mat.set_shader_parameter("kar", 0.9 if tur == "kar" else 0.0)
	if top: top.zemin = {"yagmur": "islak", "kar": "kar"}.get(tur, "kuru")
	Futbolcu.zemin = {"yagmur": "islak", "kar": "kar"}.get(tur, "kuru")
	if tur == "bulutlu" or tur == "yagmur" or tur == "kar":
		isik.bulut(0.55 if tur == "bulutlu" else 0.35)
	var adet := 0
	if tur == "yagmur": adet = 6000 if Ayar.kalite != "dusuk" else 2000
	if tur == "kar": adet = 4000 if Ayar.kalite != "dusuk" else 1500
	if adet > 0: _yagis(adet)

func _yagis(adet: int):
	var p := GPUParticles3D.new(); p.name = "Yagis"
	p.amount = adet; p.lifetime = 1.2 if tur == "yagmur" else 5.0
	p.visibility_aabb = AABB(Vector3(-40, -30, -40), Vector3(80, 60, 80))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(35, 1, 30)
	m.direction = Vector3(ruzgar.x * 0.05, -1, ruzgar.z * 0.05)
	m.spread = 3.0 if tur == "yagmur" else 25.0
	m.initial_velocity_min = 22.0 if tur == "yagmur" else 1.0
	m.initial_velocity_max = 26.0 if tur == "yagmur" else 2.0
	m.gravity = Vector3(ruzgar.x * 0.6, -9.8 if tur == "yagmur" else -0.6, ruzgar.z * 0.6)
	if tur == "kar": m.turbulence_enabled = true; m.turbulence_noise_strength = 1.5
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(0.015, 0.7) if tur == "yagmur" else Vector2(0.06, 0.06)
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.albedo_color = Color(0.8, 0.85, 0.95, 0.35) if tur == "yagmur" else Color(1, 1, 1, 0.9)
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y if tur == "yagmur" else BaseMaterial3D.BILLBOARD_ENABLED
	q.material = mt
	p.draw_pass_1 = q
	add_child(p); _parcacik = p
	if tur == "yagmur":
		# su sıçraması: zeminde kısa ömürlü küçük halkalar
		var s := GPUParticles3D.new(); s.amount = adet / 4; s.lifetime = 0.25
		s.visibility_aabb = AABB(Vector3(-40, -2, -40), Vector3(80, 4, 80))
		var sm := ParticleProcessMaterial.new()
		sm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; sm.emission_box_extents = Vector3(35, 0, 30)
		sm.direction = Vector3.UP; sm.spread = 60.0; sm.initial_velocity_min = 0.6; sm.initial_velocity_max = 1.2
		sm.gravity = Vector3(0, -6, 0); sm.scale_min = 0.5; sm.scale_max = 1.0
		s.process_material = sm
		var sq := QuadMesh.new(); sq.size = Vector2(0.04, 0.04); sq.material = mt
		s.draw_pass_1 = sq
		add_child(s); _sicrama = s

func _process(_dt):
	if kamera == null: return
	var c := kamera.global_position
	var hedef := Vector3(c.x * 0.6, 22.0, c.z * 0.3 - 10.0)
	if _parcacik: _parcacik.global_position = hedef
	if _sicrama: _sicrama.global_position = Vector3(hedef.x, 0.02, hedef.z)
