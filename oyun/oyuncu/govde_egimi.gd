# Gövde eğimi: ivmelenirken öne, frende geriye, dönüşte içe. Yalnız omurga kemikleri döner (bacaklar ve ayak kilidi
# etkilenmez; bütün modeli eğmek ayakları temas bandından çıkarıp kaydırıyordu).
class_name GovdeEgimi
extends SkeletonModifier3D

var egim := Vector2.ZERO          # x: öne (+) · y: yana (sola +), radyan
var _kemikler: Array[int] = []
const PAY := [0.35, 0.35, 0.3]    # Spine · Spine1 · Spine2 arasında paylaştırma

func kur(sk: Skeleton3D, adlar: Array):
	for a in adlar: _kemikler.append(sk.find_bone(a))

func _process_modification_with_delta(_dt: float):
	var sk := get_skeleton()
	if sk == null or egim.length_squared() < 1e-6: return
	# model uzayında: ileri +z, sol +x → öne eğilme x ekseni etrafında (+), yana eğilme z ekseni etrafında
	for i in _kemikler.size():
		var k := _kemikler[i]
		if k < 0: continue
		var g := sk.get_bone_global_pose(k)
		var r := Basis(Vector3.RIGHT, egim.x * PAY[i]) * Basis(Vector3.BACK, egim.y * PAY[i])
		sk.set_bone_global_pose(k, Transform3D(r * g.basis, g.origin))
