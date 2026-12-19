# Kol pozu (Z12 VAR): animasyonun üstüne iki kemikli IK ile el hedefi — hakemin "kulaklık" (sağ el kulakta), "tv" (iki
# elle ekran dikdörtgeni çizme), "isaret" (sağ kol uzanıp bir yönü gösterir: penaltı noktası, orta yuvarlak).
# Hedefler iskelet uzayında; model +z'ye bakar, solu +x. Geçiş 0,25 sn'de yumuşar.
class_name KolPoz
extends SkeletonModifier3D

var mod := ""
var sure := 0.0
var gecen := 0.0
var yon := Vector3(0, 0, 1)       # "isaret": iskelet uzayında yön
var _agirlik := 0.0
var _k := {}                       # kemik numaraları

func kur(sk: Skeleton3D, p: String):
	for ad in ["LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand", "Head", "Spine2"]:
		_k[ad] = sk.find_bone(p + ad)

func baslat(m: String, s: float, y := Vector3(0, 0, 1)):
	mod = m; sure = s; gecen = 0.0; yon = y.normalized()

func _process_modification_with_delta(dt: float):
	var sk := get_skeleton()
	if sk == null or _k.is_empty() or _k.RightArm < 0: return
	gecen += dt
	var aktif := mod != "" and gecen < sure
	_agirlik = move_toward(_agirlik, 1.0 if aktif else 0.0, dt * 4.0)
	if not aktif and _agirlik <= 0.0: mod = ""; return
	var kafa: Vector3 = sk.get_bone_global_pose(_k.Head).origin
	var gogus: Vector3 = sk.get_bone_global_pose(_k.Spine2).origin
	match mod:
		"kulak":
			_ik(sk, "Right", kafa + Vector3(-0.11, 0.0, 0.03), Vector3(-1, -0.4, 0))
		"tv":
			# dikdörtgen: üst kenar (eller ortadan dışa), yanlar (aşağı), alt kenar (içe); 1,6 sn'de bir çizim, sonra bekler
			var f := clampf(gecen / 1.6, 0.0, 1.0)
			var gen := 0.34; var yuk := 0.22
			var ort := gogus + Vector3(0, 0.12, 0.42)
			var x := 0.0; var y := yuk
			if f < 0.33: x = lerpf(0.04, gen, f / 0.33)
			elif f < 0.66: x = gen; y = lerpf(yuk, -yuk, (f - 0.33) / 0.33)
			else: x = lerpf(gen, 0.04, (f - 0.66) / 0.34); y = -yuk
			_ik(sk, "Left", ort + Vector3(x, y, 0), Vector3(1, -0.6, -0.2))
			_ik(sk, "Right", ort + Vector3(-x, y, 0), Vector3(-1, -0.6, -0.2))
		"isaret":
			var omuz: Vector3 = sk.get_bone_global_pose(_k.RightArm).origin
			_ik(sk, "Right", omuz + yon * 0.8, Vector3(0, -1, 0))

# iki kemikli IK: omuz S, hedef T; dirsek kutup ipucu yönünde
func _ik(sk: Skeleton3D, yan: String, hedef: Vector3, kutup: Vector3):
	var ust: int = _k[yan + "Arm"]; var alt: int = _k[yan + "ForeArm"]; var el: int = _k[yan + "Hand"]
	var gu := sk.get_bone_global_pose(ust); var ga := sk.get_bone_global_pose(alt); var ge := sk.get_bone_global_pose(el)
	var S := gu.origin
	var a := (ga.origin - S).length(); var b := (ge.origin - ga.origin).length()
	if a < 0.001 or b < 0.001: return
	var d := hedef - S
	var c := clampf(d.length(), absf(a - b) + 0.01, a + b - 0.01)
	var dir := d.normalized()
	var kp := (kutup - dir * kutup.dot(dir))
	if kp.length() < 0.01: kp = Vector3.DOWN - dir * Vector3.DOWN.dot(dir)
	kp = kp.normalized()
	var ca := clampf((a * a + c * c - b * b) / (2.0 * a * c), -1.0, 1.0)
	var al := acos(ca)
	var E := S + (dir * cos(al) + kp * sin(al)) * a
	var T := S + dir * c
	_yonelt(sk, ust, (E - S).normalized())
	ga = sk.get_bone_global_pose(alt)
	_yonelt(sk, alt, (T - ga.origin).normalized())

func _yonelt(sk: Skeleton3D, k: int, d: Vector3):
	var g := sk.get_bone_global_pose(k)
	var sc := g.basis.get_scale()
	var b0 := g.basis.orthonormalized()
	var y := b0.y
	var q := Quaternion(y, d) if y.dot(d) > -0.999 else Quaternion(b0.x, PI)
	var hedef := (Basis(q) * b0).orthonormalized()
	var yeni := Transform3D(b0.slerp(hedef, _agirlik).scaled_local(sc), g.origin)
	sk.set_bone_global_pose(k, yeni)
