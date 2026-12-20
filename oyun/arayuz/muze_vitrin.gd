# Kupa müzesi 3D vitrini (2026-12-20): kendi 3D dünyası olan görüntü alanı. Koyu müze salonu, kulüp renginde arka duvar,
# ahşap zemin, cam raflı vitrin. Her kupa türü için özgün biçimli, yontulmuş (döndürülmüş profil) metal kupa:
#  lig şampiyonluğu (iki kulplu büyük altın), 1. Lig (gümüş, tek gövde), Saha Kupası (kapaklı uzun kadeh),
#  Avrupa (gövdesi geniş, tepesinde yıldız halkası), hazırlık turnuvası (bronz kalkanlı küçük kupa).
# Kupaların altında sezon yazan pirinç plaka; henüz kazanılmamış türler için yarı saydam "hayalet" kupa ve "?" plakası.
# Spot ışıklar, kupalar yavaşça döner; sürükleyince kamera raf boyunca kayar.
class_name MuzeVitrin
extends SubViewportContainer

var vp: SubViewport
var kok: Node3D
var kamera: Camera3D
var _donen: Array = []
var _kay := 0.0
var _kay_hedef := 0.0
var _genislik := 6.0
var _t := 0.0

func _init():
	stretch = true
	custom_minimum_size = Vector2(0, 360)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_STOP
	vp = SubViewport.new(); vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_2X
	add_child(vp)

func _gui_input(e: InputEvent):
	if (e is InputEventScreenDrag) or (e is InputEventMouseMotion and (e.button_mask & MOUSE_BUTTON_MASK_LEFT)):
		_kay_hedef = clampf(_kay_hedef - e.relative.x * 0.012, -_genislik * 0.5, _genislik * 0.5)
		accept_event()

static func _metal(renk: Color, saydam := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = renk; m.metallic = 0.6; m.roughness = 0.26; m.metallic_specular = 0.9
	m.rim_enabled = true; m.rim = 0.4; m.rim_tint = 0.8
	if saydam: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color.a = 0.16; m.metallic = 0.2; m.roughness = 0.1
	return m

static func _mat(renk: Color, puruz := 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = renk; m.roughness = puruz; return m

# profil [(yarıçap, yükseklik)...] döndürülerek kupa gövdesi
static func _torna(profil: Array, dilim := 28) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in profil.size() - 1:
		var a: Vector2 = profil[i]; var b: Vector2 = profil[i + 1]
		for j in dilim:
			var u0 := TAU * j / dilim; var u1 := TAU * (j + 1) / dilim
			var p := [Vector3(cos(u0) * a.x, a.y, sin(u0) * a.x), Vector3(cos(u1) * a.x, a.y, sin(u1) * a.x),
				Vector3(cos(u1) * b.x, b.y, sin(u1) * b.x), Vector3(cos(u0) * b.x, b.y, sin(u0) * b.x)]
			for k in [0, 2, 1, 0, 3, 2]: st.add_vertex(p[k])
	st.generate_normals()
	return st.commit()

static func _kulp(yaricap: float, kalinlik: float) -> Mesh:
	var t := TorusMesh.new(); t.inner_radius = yaricap - kalinlik; t.outer_radius = yaricap; t.rings = 24; t.ring_segments = 10
	return t

func _kupa(tur: String, renk: Color, hayalet: bool) -> Node3D:
	var n := Node3D.new()
	var m := _metal(renk, hayalet)
	var govde := MeshInstance3D.new(); govde.material_override = m; n.add_child(govde)
	var kaide := MeshInstance3D.new(); kaide.material_override = _mat(Color(0.08, 0.07, 0.06) if not hayalet else Color(1, 1, 1, 0.1), 0.35); n.add_child(kaide)
	var kb := CylinderMesh.new(); kb.top_radius = 0.2; kb.bottom_radius = 0.24; kb.height = 0.14; kaide.mesh = kb; kaide.position.y = 0.07
	if hayalet: kaide.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	match tur:
		"lig":
			govde.mesh = _torna([Vector2(0.17, 0.14), Vector2(0.15, 0.2), Vector2(0.05, 0.26), Vector2(0.04, 0.42), Vector2(0.09, 0.47), Vector2(0.2, 0.58), Vector2(0.24, 0.75), Vector2(0.23, 0.9), Vector2(0.25, 0.93), Vector2(0.21, 0.93), Vector2(0.0, 0.75)])
			for s in [-1.0, 1.0]:
				var k := MeshInstance3D.new(); k.mesh = _kulp(0.12, 0.025); k.material_override = m; n.add_child(k)
				k.position = Vector3(s * 0.27, 0.74, 0); k.rotation = Vector3(PI / 2, 0, 0)
		"bir_lig":
			govde.mesh = _torna([Vector2(0.16, 0.14), Vector2(0.06, 0.24), Vector2(0.045, 0.4), Vector2(0.12, 0.46), Vector2(0.19, 0.62), Vector2(0.2, 0.8), Vector2(0.22, 0.83), Vector2(0.0, 0.7)])
		"kupa":
			govde.mesh = _torna([Vector2(0.14, 0.14), Vector2(0.05, 0.2), Vector2(0.035, 0.5), Vector2(0.06, 0.56), Vector2(0.14, 0.7), Vector2(0.15, 0.95), Vector2(0.17, 0.98), Vector2(0.13, 1.02), Vector2(0.06, 1.08), Vector2(0.03, 1.15), Vector2(0.05, 1.19), Vector2(0.0, 1.21)])
		"avrupa":
			govde.mesh = _torna([Vector2(0.18, 0.14), Vector2(0.07, 0.24), Vector2(0.05, 0.38), Vector2(0.16, 0.48), Vector2(0.27, 0.62), Vector2(0.28, 0.72), Vector2(0.2, 0.84), Vector2(0.0, 0.86)])
			for i in 10:                              # tepede yıldız halkası
				var y := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.028; sm.height = 0.056; y.mesh = sm; y.material_override = m
				var a := TAU * i / 10.0; y.position = Vector3(cos(a) * 0.17, 0.95, sin(a) * 0.17); n.add_child(y)
			var hk := MeshInstance3D.new(); hk.mesh = _kulp(0.17, 0.012); hk.material_override = m; hk.position.y = 0.95; n.add_child(hk)
		_:
			govde.mesh = _torna([Vector2(0.12, 0.14), Vector2(0.04, 0.2), Vector2(0.035, 0.32), Vector2(0.1, 0.4), Vector2(0.13, 0.55), Vector2(0.0, 0.5)])
			var kal := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.22, 0.26, 0.02); kal.mesh = bm; kal.material_override = m
			kal.position = Vector3(0, 0.3, 0.13); n.add_child(kal)
	return n

func kur(kupalar: Array, kulup_renk: Color):
	if kok: kok.queue_free()
	_donen.clear()
	kok = Node3D.new(); vp.add_child(kok)
	var ortam := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.03, 0.03, 0.05)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.35, 0.33, 0.38); e.ambient_light_energy = 0.9
	e.glow_enabled = true; e.glow_intensity = 0.5; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	ortam.environment = e; kok.add_child(ortam)
	# sergilenecekler: kazanılanlar (en yeni önde) + kazanılmamış türler için hayalet
	var l := []
	for k in kupalar: l.append([str(k.tur), "SEZON %d" % int(k.sezon), false])
	for t in Muze.KUPA_TURLERI: if not kupalar.any(func(k): return str(k.tur) == t): l.append([t, "?", true])
	var en := 5.6
	# salon
	var zemin := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(30, 12); zemin.mesh = pm
	zemin.material_override = _mat(Color(0.22, 0.13, 0.07), 0.45); kok.add_child(zemin)
	var duvar := MeshInstance3D.new(); var dm := BoxMesh.new(); dm.size = Vector3(30, 7, 0.2); duvar.mesh = dm
	duvar.material_override = _mat(kulup_renk.darkened(0.55), 0.9); duvar.position = Vector3(0, 3.5, -1.2); kok.add_child(duvar)
	var serit := MeshInstance3D.new(); var sm2 := BoxMesh.new(); sm2.size = Vector3(30, 0.12, 0.05); serit.mesh = sm2
	var sm_ := _mat(kulup_renk, 0.4); sm_.emission_enabled = true; sm_.emission = kulup_renk; sm_.emission_energy_multiplier = 0.6
	serit.material_override = sm_; serit.position = Vector3(0, 3.55, -1.05); kok.add_child(serit)
	var yazi := Label3D.new(); yazi.text = "KUPA MÜZESİ"; yazi.font = Tema.yazi("Bold"); yazi.font_size = 120; yazi.pixel_size = 0.004
	yazi.modulate = Color(1, 0.85, 0.45); yazi.position = Vector3(0, 3.95, -1.0); kok.add_child(yazi)
	# raflar: 2 kat cam raf, her katta yan yana en çok 4 kupa (fazlası sağa doğru uzar, sürükleyerek gezilir)
	const ARA := 1.35
	var sutun := ceili(l.size() / 2.0)
	en = maxf(5.6, sutun * ARA + 0.6)
	_genislik = maxf(0.0, sutun * ARA - 5.2)
	for kat in 2:
		var y := 0.55 + kat * 1.62
		var cam := MeshInstance3D.new(); var cm := BoxMesh.new(); cm.size = Vector3(en, 0.04, 0.9); cam.mesh = cm
		var cmat := _mat(Color(0.7, 0.85, 0.95, 0.25), 0.05); cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; cmat.metallic = 0.3
		cam.material_override = cmat; cam.position = Vector3(0, y, -0.55); kok.add_child(cam)
		var on := MeshInstance3D.new(); var om := BoxMesh.new(); om.size = Vector3(en, 0.1, 0.03); on.mesh = om
		on.material_override = _mat(Color(0.12, 0.09, 0.06), 0.5); on.position = Vector3(0, y - 0.06, -0.09); kok.add_child(on)
		for sx in range(sutun):
			var isk := SpotLight3D.new(); isk.position = Vector3((sx - (sutun - 1) * 0.5) * ARA, y + 1.2, 0.0); isk.rotation = Vector3(-PI / 2.4, 0, 0)
			isk.spot_range = 2.6; isk.spot_angle = 40.0; isk.light_energy = 2.6; isk.light_color = Color(1, 0.93, 0.8); kok.add_child(isk)
	const KISA := {"lig": "SÜPER LİG", "bir_lig": "1. LİG", "kupa": "SAHA KUPASI", "avrupa": "AVRUPA KUPASI", "hazirlik": "HAZIRLIK"}
	for i in l.size():
		var kat := 1 - (i % 2); var sira := i / 2
		var x := (sira - (sutun - 1) * 0.5) * ARA
		var y := 0.57 + kat * 1.62
		var k := _kupa(l[i][0], Muze.KUPA_TURLERI[l[i][0]][1], l[i][2])
		k.position = Vector3(x, y, -0.55); k.scale = Vector3.ONE * 1.05; kok.add_child(k)
		k.rotation.y = randf() * TAU
		_donen.append(k)
		var plaka := Label3D.new(); plaka.text = "%s · %s" % [KISA[l[i][0]], l[i][1]]
		plaka.font = Tema.yazi("Bold"); plaka.font_size = 44; plaka.pixel_size = 0.0028; plaka.outline_size = 0
		plaka.modulate = Color(1, 0.86, 0.5) if not l[i][2] else Color(1, 1, 1, 0.35)
		plaka.position = Vector3(x, y - 0.06, -0.07); kok.add_child(plaka)
	var gs := OmniLight3D.new(); gs.position = Vector3(0, 3.5, 3); gs.omni_range = 12; gs.light_energy = 0.6; kok.add_child(gs)
	kamera = Camera3D.new(); kamera.fov = 50; kok.add_child(kamera); kamera.current = true
	_kay = 0.0; _kay_hedef = 0.0
	_kamera()

func _kamera():
	if kamera == null: return
	_kay = lerpf(_kay, _kay_hedef, 0.08)
	kamera.position = Vector3(_kay + sin(_t * 0.2) * 0.2, 2.15, 4.7)
	kamera.look_at(Vector3(_kay, 1.85, -0.6))

func _process(dt: float):
	if not is_visible_in_tree(): return
	_t += dt
	for k in _donen: k.rotation.y += dt * 0.4
	_kamera()
