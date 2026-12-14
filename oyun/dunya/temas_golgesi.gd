# Temas gölgesi (istem §3 "ek gölgeler"): oyuncu ayaklarının ve topun altında ucuz, yumuşak kararma. Gerçek gölgeyle
# çakışınca çift kararma olmasın diye hafif (en çok %30) ve yalnız temas bölgesinde; top yükseldikçe solar ve büyür.
class_name TemasGolgesi
extends MeshInstance3D

static var _mat: ShaderMaterial
var yaricap := 0.45
var koyu := 0.3
var top_mu := false

static func yeni(r: float, k: float, top := false) -> TemasGolgesi:
	var g := TemasGolgesi.new(); g.yaricap = r; g.koyu = k; g.top_mu = top
	return g

func _ready():
	top_level = true
	var q := QuadMesh.new(); q.size = Vector2(2, 2); q.orientation = PlaneMesh.FACE_Y
	mesh = q
	if _mat == null:
		_mat = ShaderMaterial.new()
		var s := Shader.new()
		s.code = """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
instance uniform float koyu = 0.3;
void fragment() {
	float d = length(UV * 2.0 - 1.0);
	ALBEDO = vec3(0.0);
	ALPHA = koyu * (1.0 - smoothstep(0.15, 1.0, d));
}"""
		_mat.shader = s
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _process(_dt: float):
	var p := get_parent() as Node3D
	if p == null: return
	var gp := p.global_position
	var r := yaricap; var k := koyu
	if top_mu:
		var h := maxf(gp.y - 0.11, 0.0)
		r = yaricap * (1.0 + h * 0.35); k = koyu * clampf(1.0 - h / 4.0, 0.0, 1.0)
	visible = k > 0.01 and p.is_visible_in_tree()
	global_transform = Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(gp.x, 0.012, gp.z))
	set_instance_shader_parameter("koyu", k)
