# Sahada sürükle-bırak kadro (2026-12-19): ilk 11 seçilen dizilişe göre sahada (kendi kalen solda), yedekler sağda.
# Bir oyuncuyu sürükleyip başka bir oyuncunun üstüne bırakınca yerleri değişir (ilk 11 ↔ yedek de olur). Dokununca
# seçilir, ikinci dokunuşla da değiştirilebilir (sürüklemesi zor olan için). Kadro sırası = ilk 11 + yedek.
class_name KadroSaha
extends HBoxContainer

signal degisti(i: int, j: int)

var kadro: Array = []
var dizilis := "4-4-2"
var _saha: Control
var _yedek: VBoxContainer
var _secili := -1

# dizilişteki her yerin rolü (öneri için)
const ROLLER := {
	"4-4-2": ["K", "SĞB", "STP", "STP", "SLB", "SĞK", "MO", "MO", "SLK", "SF", "SF"],
	"5-3-2": ["K", "SĞB", "STP", "STP", "STP", "SLB", "MO", "MO", "MO", "SF", "SF"],
	"4-3-3": ["K", "SĞB", "STP", "STP", "SLB", "MO", "MO", "MO", "SĞK", "SF", "SLK"],
	"4-2-3-1": ["K", "SĞB", "STP", "STP", "SLB", "MO", "MO", "SĞK", "MO", "SLK", "SF"],
	"4-3-2-1": ["K", "SĞB", "STP", "STP", "SLB", "MO", "MO", "MO", "SĞK", "SLK", "SF"],
}
const BENZER := {"SĞB": ["SLB", "STP"], "SLB": ["SĞB", "STP"], "STP": ["SĞB", "SLB", "MO"], "MO": ["SĞK", "SLK", "STP"],
	"SĞK": ["SLK", "MO", "SF"], "SLK": ["SĞK", "MO", "SF"], "SF": ["SĞK", "SLK", "MO"], "K": []}

func kur(k: Array, d: String):
	kadro = k; dizilis = d
	add_theme_constant_override("separation", 14)
	for c in get_children(): c.queue_free()
	_saha = Control.new(); _saha.custom_minimum_size = Vector2(520, 440); _saha.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_saha.draw.connect(_saha_ciz); add_child(_saha)
	_yedek = VBoxContainer.new(); _yedek.add_theme_constant_override("separation", 6); _yedek.custom_minimum_size = Vector2(230, 0); add_child(_yedek)
	_yedek.add_child(Tema.ust_yazi("Yedekler", Tema.VURGU))
	_yerlestir.call_deferred()

func _yerlestir():
	for c in _saha.get_children(): c.queue_free()
	var yer: Array = Dizilis.LISTE[dizilis]
	var s := _saha.size
	for i in mini(11, kadro.size()):
		var p: Vector3 = yer[i]
		var u := Vector2((p.x + 52.5) / 52.5 * 0.92 + 0.04, (p.z + 30.0) / 60.0)        # kendi yarı sahası soldan sağa tam genişlik
		var j := _jeton(i, true)
		_saha.add_child(j)
		j.position = Vector2(u.x * s.x, u.y * s.y) - j.custom_minimum_size * 0.5
	for c in _yedek.get_children(): if c is Jeton: c.queue_free()
	for i in range(11, kadro.size()):
		_yedek.add_child(_jeton(i, false))

func _jeton(i: int, sahada: bool) -> Jeton:
	var j := Jeton.new(); j.i = i; j.o = kadro[i]; j.sahada = sahada; j.ust = self; j.secili = _secili == i
	j.custom_minimum_size = Vector2(96, 78) if sahada else Vector2(230, 44)
	return j

func _saha_ciz():
	var c := _saha; var s := c.size
	c.draw_rect(Rect2(Vector2.ZERO, s), Color(0.13, 0.42, 0.2))
	for i in 8: if i % 2 == 0: c.draw_rect(Rect2(s.x * i / 8.0, 0, s.x / 8.0, s.y), Color(0.15, 0.46, 0.22))
	var b := Color(1, 1, 1, 0.65)
	c.draw_rect(Rect2(Vector2(4, 4), s - Vector2(8, 8)), b, false, 2.0)
	c.draw_rect(Rect2(4, s.y * 0.21, s.x * 0.16, s.y * 0.58), b, false, 2.0)        # ceza sahası
	c.draw_rect(Rect2(4, s.y * 0.37, s.x * 0.055, s.y * 0.26), b, false, 2.0)
	c.draw_line(Vector2(s.x - 4, 4), Vector2(s.x - 4, s.y - 4), b, 3.0)             # orta çizgi (sağ kenar)
	c.draw_arc(Vector2(s.x - 4, s.y * 0.5), s.y * 0.17, PI * 0.5, PI * 1.5, 32, b, 2.0)

func birak(i: int, j: int):
	if i == j or i < 0 or j < 0: return
	_secili = -1
	degisti.emit(i, j)

func dokun(i: int):
	if _secili < 0: _secili = i; _yerlestir(); return
	var a := _secili; _secili = -1
	if a == i: _yerlestir(); return
	degisti.emit(a, i)

# Öneri: dizilişin rollerine göre müsait oyunculardan en iyi 11 (rol → aynı mevki, yoksa benzer mevki)
static func en_iyi_sira(k: Array, d: String) -> Array:
	var kalan := range(k.size()).filter(func(i): return Kadro.musait(k[i]))
	var secim := []
	for rol in ROLLER[d]:
		var en := -1
		for adim in [[rol], BENZER.get(rol, []), ["*"]]:
			for i in kalan:
				var mv := str(k[i].mevki)
				if (adim.has(mv) or adim.has("*")) and (rol != "K" or mv == "K" or adim.has("*")) and (en < 0 or int(k[i].guc) > int(k[en].guc)): en = i
			if en >= 0: break
		if en < 0: break
		secim.append(en); kalan.erase(en)
	var yedek := range(k.size()).filter(func(i): return not secim.has(i))
	yedek.sort_custom(func(a, b): return int(k[a].guc) > int(k[b].guc))
	return secim + yedek

class Jeton extends Control:
	var i := 0; var o: Dictionary; var sahada := true; var ust; var secili := false
	func _ready(): mouse_filter = Control.MOUSE_FILTER_STOP
	func _get_drag_data(_p: Vector2):
		var on := Jeton.new(); on.o = o; on.sahada = sahada; on.custom_minimum_size = custom_minimum_size; on.size = custom_minimum_size
		on.modulate = Color(1, 1, 1, 0.8)
		var kap := Control.new(); kap.add_child(on); on.position = -custom_minimum_size * 0.5
		set_drag_preview(kap)
		return {"jeton": i}
	func _can_drop_data(_p: Vector2, d) -> bool: return d is Dictionary and d.has("jeton")
	func _drop_data(_p: Vector2, d): ust.birak(int(d.jeton), i)
	func _gui_input(e: InputEvent):
		if e is InputEventMouseButton and not e.pressed and e.button_index == MOUSE_BUTTON_LEFT and not get_viewport().gui_is_dragging(): ust.dokun(i)
	func _draw():
		var mv := str(o.get("mevki", ""))
		var r: Color = Tema.mevki_rengi(mv)
		var musait := Kadro.musait(o)
		var f := Tema.yazi("Bold")
		if sahada:
			var m := Vector2(size.x * 0.5, 24)
			if secili: draw_circle(m, 26, Tema.VURGU)
			draw_circle(m, 22, r if musait else Color(0.4, 0.4, 0.42))
			draw_arc(m, 22, 0, TAU, 32, Color(1, 1, 1, 0.9), 2.0, true)
			var no := str(o.get("no", ""))
			var w := f.get_string_size(no, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
			draw_string(f, m + Vector2(-w * 0.5, 7), no, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.05, 0.05, 0.08))
			var ad := str(o.get("soyad", ""))
			var fs := 16
			while fs > 11 and f.get_string_size(ad, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > size.x: fs -= 1
			var aw := f.get_string_size(ad, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_rect(Rect2(size.x * 0.5 - aw * 0.5 - 4, 50, aw + 8, 22), Color(0, 0, 0, 0.55))
			draw_string(f, Vector2(size.x * 0.5 - aw * 0.5, 66), ad, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
			if o.get("kaptan", false): draw_string(f, m + Vector2(16, -10), "K", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Tema.VURGU)
		else:
			draw_rect(Rect2(Vector2.ZERO, size), Tema.VURGU if secili else Color(1, 1, 1, 0.06))
			draw_rect(Rect2(6, 8, 46, 28), r)
			draw_string(f, Vector2(10, 29), mv, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.05, 0.05, 0.08))
			draw_string(f, Vector2(60, 29), "%s. %s" % [str(o.get("ad", "")).substr(0, 1), str(o.get("soyad", ""))], HORIZONTAL_ALIGNMENT_LEFT, 150, 18, Color.WHITE if musait else Tema.SOLUK)
			draw_string(f, Vector2(size.x - 36, 29), str(o.get("guc", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Tema.guc_rengi(int(o.get("guc", 50))))
