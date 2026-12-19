# Stadyum önizleme (Z11): menüdeki "Stadyum ve tesisler" sayfasında seçilen seviyenin 3D görünümü; kamera yavaşça döner.
# Kendi 3D dünyası olan SubViewport (ana sahneyi etkilemez). Taraftarlar boş koltuk görünümü için gizlenir (hafif).
class_name StadyumOnizleme
extends SubViewportContainer

const Stadyum = preload("res://dunya/stadyum.gd")
const Saha = preload("res://dunya/saha.gd")
const Isik = preload("res://dunya/isik.gd")

var vp: SubViewport
var kok: Node3D
var kamera: Camera3D
var aci := 0.6

func _init():
	stretch = true
	custom_minimum_size = Vector2(0, 300)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	vp = SubViewport.new(); vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_2X
	add_child(vp)

func goster(sv: int, renk: Color):
	if kok: kok.queue_free()
	kok = Node3D.new(); vp.add_child(kok)
	var isik := Isik.new(); kok.add_child(isik); isik.kur("ikindi")
	var saha := Saha.new(); kok.add_child(saha); saha.kur()
	isik.zemin_mat = saha.zemin_mat
	var st := Stadyum.new(); kok.add_child(st); st.kur(renk, Color(0.2, 0.3, 0.8), sv)
	for c in st.find_children("Taraftar*", "MultiMeshInstance3D", true, false): c.visible = false
	for u in st._ust: u[0].visible = true
	kamera = Camera3D.new(); kamera.fov = 50; kamera.far = 600; kok.add_child(kamera); kamera.current = true
	_kamera()

func _kamera():
	if kamera == null: return
	kamera.position = Vector3(sin(aci) * 150.0, 70.0, cos(aci) * 130.0)
	kamera.look_at(Vector3(0, 2, 0))

func _process(dt: float):
	if not is_visible_in_tree(): return
	aci += dt * 0.12
	_kamera()
