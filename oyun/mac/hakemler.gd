# Hakemler (Y6): orta hakem ve iki yan hakem. Aynı futbolcu modeli, siyah hakem forması, numara yok.
#  · Orta hakem çapraz sistemle koşar: topun 9–13 m gerisinde ve kameranın karşı tarafında (oyunu kapatmaz), topun
#    yoluna girmez, topa bakar; mesafeye göre yürür / koşar / depar atar.
#  · Yan hakemler çaprazda: biri yakın taç çizgisinde sağ yarıyı, diğeri uzak taç çizgisinde sol yarıyı izler; savunmanın
#    sondan ikinci oyuncusunun (ya da daha ilerideyse topun) hizasında, sahaya dönük yana kayarak koşar.
#  · Ofsaytta yan hakem bayrağı kaldırır, faulde orta hakem eliyle gösterir, kartta kartı başının üstüne kaldırır.
# Futbolcu değiller: takım dizilerinde yoklar, topla temas etmezler. Çevrimiçi maçta her cihaz kendi hakemini topa göre
# yürütür (veri gönderilmez; hepsi aynı topu izlediği için görüntü aynıdır).
class_name Hakemler
extends Node

var ana: Node3D
var orta: Futbolcu
var yanlar: Array[Futbolcu] = []           # [0] yakın taç (z +), sağ yarı (x +) · [1] uzak taç (z −), sol yarı (x −)
var hepsi: Array[Futbolcu] = []
var serbest := true                         # false: tören yönetiyor (konum ve animasyon dışarıdan)
var _bayrak: Array[Node3D] = []
var _bayrak_sure := [0.0, 0.0]
var _kart: MeshInstance3D
var _kart_sure := 0.0

const FORMA := [Color(0.07, 0.07, 0.08), Color(0.85, 0.85, 0.2), Color(0.07, 0.07, 0.08), Color(0.07, 0.07, 0.08)]

func kur(a: Node3D):
	ana = a
	for i in 3:
		var h := Futbolcu.new(); h.name = ["OrtaHakem", "YanHakem_1", "YanHakem_2"][i]
		ana.add_child(h); h.kur()
		h.forma(FORMA[0], FORMA[1], FORMA[2], FORMA[3])
		h.bilgi = {"ad": "Hakem", "soyad": ["Orta hakem", "Yan hakem", "Yan hakem"][i], "hiz": 70}
		h.gorunum_uygula()
		h.set_meta("hakem", true)
		hepsi.append(h)
	orta = hepsi[0]; yanlar = [hepsi[1], hepsi[2]]
	orta.position = Vector3(-4, 0, -6)
	yanlar[0].position = Vector3(20, 0, Ayar.SAHA_Z + 0.9)
	yanlar[1].position = Vector3(-20, 0, -Ayar.SAHA_Z - 0.9)
	for i in 2:
		var b := _bayrak_yap(i == 0)
		var bag := BoneAttachment3D.new(); bag.bone_name = Futbolcu.P + "RightHand"
		yanlar[i].iskelet.add_child(bag); bag.add_child(b)
		_bayrak.append(b)
	_kart = MeshInstance3D.new(); var km := BoxMesh.new(); km.size = Vector3(0.09, 0.12, 0.01); _kart.mesh = km
	var kmat := StandardMaterial3D.new(); kmat.albedo_color = Color(1, 0.85, 0.05); kmat.emission_enabled = true
	kmat.emission = Color(0.4, 0.33, 0.0); _kart.material_override = kmat; _kart.visible = false
	_kart.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	orta.add_child(_kart)
	ana.mac.olay.connect(_olay)

# kırmızı-sarı damalı bayrak, sopasıyla elde
func _bayrak_yap(_yakin: bool) -> Node3D:
	var n := Node3D.new()
	var sopa := MeshInstance3D.new(); var sm := CylinderMesh.new(); sm.top_radius = 0.008; sm.bottom_radius = 0.008; sm.height = 0.5
	sopa.mesh = sm; sopa.position = Vector3(0, 0.2, 0)
	var sm_mat := StandardMaterial3D.new(); sm_mat.albedo_color = Color(0.15, 0.15, 0.15); sopa.material_override = sm_mat
	n.add_child(sopa)
	var bez := MeshInstance3D.new(); var bm := QuadMesh.new(); bm.size = Vector2(0.3, 0.24); bez.mesh = bm
	bez.position = Vector3(0, 0.33, 0.15); bez.rotation_degrees = Vector3(0, 90, 0)
	var sh := Shader.new()
	sh.code = """shader_type spatial; render_mode cull_disabled;
void fragment(){ vec2 k = floor(UV * vec2(4.0, 3.0)); float d = mod(k.x + k.y, 2.0);
	ALBEDO = mix(vec3(0.95, 0.75, 0.05), vec3(0.85, 0.08, 0.06), d); ROUGHNESS = 0.8; }"""
	var bmat := ShaderMaterial.new(); bmat.shader = sh; bez.material_override = bmat
	bez.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(bez)
	n.set_meta("bez", bez)
	return n

func _olay(tur: String, veri: Dictionary):
	match tur:
		"ofsayt":
			var p: Vector3 = veri.get("nokta", Vector3.ZERO)
			var i := 0 if p.x > 0.0 else 1
			_bayrak_sure[i] = 2.2
			yanlar[i].eylem("kl_yonlendir_2", 1.6)
		"faul", "korner", "penalti":
			orta.eylem("kl_yonlendir", 1.8)
		"sari", "kirmizi", "ikinci_sari":
			var m: StandardMaterial3D = _kart.material_override
			m.albedo_color = Color(1, 0.85, 0.05) if tur == "sari" else Color(0.9, 0.05, 0.05)
			m.emission = m.albedo_color * 0.4
			_kart_sure = 2.4
			var o = veri.get("oyuncu")
			if o: orta.position = o.position + (orta.position - o.position).normalized() * 2.2
			orta.eylem("kl_yonlendir_2", 1.2)

func adim(dt: float):
	var top: Top = ana.top
	var m: Mac = ana.mac
	for i in 2:
		_bayrak_sure[i] = maxf(_bayrak_sure[i] - dt, 0.0)
		var b := _bayrak[i]
		# kalkık bayrak: başın üstünde sallanır; inikte sopa aşağı bakar
		var hedef_x := 0.0 if _bayrak_sure[i] > 0.0 else 180.0
		b.rotation_degrees.x = lerpf(b.rotation_degrees.x, hedef_x + (sin(Time.get_ticks_msec() * 0.02) * 12.0 if _bayrak_sure[i] > 0.0 else 0.0), clampf(dt * 10.0, 0.0, 1.0))
	_kart_sure = maxf(_kart_sure - dt, 0.0)
	_kart.visible = _kart_sure > 0.0
	if _kart.visible: _kart.position = Vector3(0.15, 2.25, 0.2)
	if not serbest: return
	var tp := top.position; tp.y = 0
	# ── orta hakem ──
	var yon := signf(top.hiz.x) if absf(top.hiz.x) > 1.0 else (signf(tp.x) if absf(tp.x) > 1.0 else 1.0)
	var hedef := tp + Vector3(-yon * 7.0, 0, -9.0)
	if tp.z < -18.0: hedef.z = tp.z + 9.0                    # top uzak kenardaysa sahanın içine geçer
	hedef.x = clampf(hedef.x, -Ayar.SAHA_X + 6.0, Ayar.SAHA_X - 6.0)
	hedef.z = clampf(hedef.z, -Ayar.SAHA_Z + 2.0, Ayar.SAHA_Z - 2.0)
	if m.durum in ["gol", "devre_arasi", "bitti"]: hedef = Vector3(0, 0, -6) if m.durum != "gol" else orta.position
	_sur(orta, hedef, tp, dt, 2.0)
	# ── yan hakemler: ofsayt çizgisi ──
	for i in 2:
		var h := yanlar[i]
		var isaret := 1.0 if i == 0 else -1.0                   # izlediği yarı (x işareti)
		var z := (Ayar.SAHA_Z + 0.9) * isaret
		# bu yarıdaki kaleyi savunan takım: kalesi x işareti = isaret olan
		var sav := 1 if signf(m._kendi_kale(1).x) == isaret else -1
		var xs: Array = []
		for o in m.takim[sav]: if m._oyunda(o): xs.append(o.position.x * isaret)
		xs.sort()
		var cizgi: float = xs[xs.size() - 2] if xs.size() >= 2 else 0.0
		cizgi = maxf(cizgi, tp.x * isaret)                       # top daha ilerideyse topun hizası
		cizgi = clampf(cizgi, 0.0, Ayar.SAHA_X)
		_sur(h, Vector3(cizgi * isaret, 0, z), Vector3(cizgi * isaret, 0, 0), dt, 0.6)

# hedefe git (mesafeye göre hız), bakış: odak noktası (yakınken yana/geri kayar)
func _sur(h: Futbolcu, hedef: Vector3, odak: Vector3, dt: float, olu: float):
	var d := hedef - h.position; d.y = 0
	var b := odak - h.position; b.y = 0
	h.bakis = b.normalized() if b.length() > 0.5 else Vector3.ZERO
	var v := Vector3.ZERO
	if d.length() > olu:
		v = d.normalized() * clampf((d.length() - olu) * 0.9, 0.8, 7.2)
	h.sur(v, dt)
	if v == Vector3.ZERO and b.length() > 0.5:
		h.rotation.y = lerp_angle(h.rotation.y, atan2(b.x, b.z), clampf(3.0 * dt, 0.0, 1.0))
