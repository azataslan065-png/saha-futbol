# Dokunmatik kontroller (istem §7.2): sol yarıda serbest çubuk (dokunulan yerde açılır, analog), sağda düğmeler.
# Topla: ŞUT (basılı tut → güç çubuğu) · PAS (kısa dokunuş) · ORTA · KOŞ (basılı)
# Topsuz: KAY · BASKI (basılı) · DEĞİŞ · KOŞ — etiketler duruma göre değişir.
# Klavye (masaüstü denemesi): WASD/oklar, Shift koş, J pas, K şut, L orta/değiş, Space kay.
extends Control

const CUBUK_R := 90.0
var yon := Vector2.ZERO
var toplu := true                 # duruma göre etiketler
var basili := {}                  # ad → bool
var bas := {}                     # ad → bu karede basıldı (tek seferlik)
var birak := {}                   # ad → bu karede bırakıldı + basılı kalma süresi
var sure := {}                    # ad → basılı kalma süresi
var cift := {}                    # ad → çift dokunuş (ör. plase şut)
var _son_bas := {}                # ad → son basış zamanı (ms)
var _cubuk_parmak := -1
var _cubuk_merkez := Vector2.ZERO
var _cubuk_uc := Vector2.ZERO
var _parmak := {}                 # dokunma index → düğme adı
var fps_yazi := ""
var fps_gizli := false
var gizli_dugmeler := false      # tekrar sırasında
var ruzgar := Vector2.ZERO        # m/s, ekran yönünde (x sağ, y aşağı)
signal duraklat_istendi
var skor_yazi := ""
var bilgi_yazi := ""
var bilgi_sure := 0.0

# [ad, topla etiket, topsuz etiket, merkez (sağ alttan uzaklık), yarıçap, renk]
const DUGMELER := [
	["sut", "ŞUT", "KAY", Vector2(150, 150), 78.0, Color(0.9, 0.2, 0.2)],
	["pas", "PAS", "BASKI", Vector2(330, 110), 62.0, Color(0.2, 0.75, 0.35)],
	["orta", "ORTA", "DEĞİŞ", Vector2(300, 270), 54.0, Color(0.25, 0.5, 0.95)],
	["kos", "KOŞ", "KOŞ", Vector2(130, 330), 58.0, Color(0.95, 0.75, 0.1)],
]

func _ready():
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for d in DUGMELER: basili[d[0]] = false; sure[d[0]] = 0.0

func _merkez(d: Array) -> Vector2:
	var s := get_viewport_rect().size
	return s - (d[3] as Vector2)

func _input(e: InputEvent):
	if e is InputEventScreenTouch:
		if e.pressed and e.position.distance_to(Vector2(get_viewport_rect().size.x - 180, 32)) < 36:
			duraklat_istendi.emit(); return
		if e.pressed:
			for d in DUGMELER:
				if e.position.distance_to(_merkez(d)) < d[4] * 1.15:
					_parmak[e.index] = d[0]; _bas(d[0]); queue_redraw(); return
			if e.position.x < get_viewport_rect().size.x * 0.5 and _cubuk_parmak < 0:
				_cubuk_parmak = e.index; _cubuk_merkez = e.position; _cubuk_uc = e.position
		else:
			if e.index == _cubuk_parmak: _cubuk_parmak = -1; yon = Vector2.ZERO
			if _parmak.has(e.index): _birak(_parmak[e.index]); _parmak.erase(e.index)
		queue_redraw()
	elif e is InputEventScreenDrag and e.index == _cubuk_parmak:
		var d: Vector2 = e.position - _cubuk_merkez
		_cubuk_uc = _cubuk_merkez + d.limit_length(CUBUK_R)
		yon = d.limit_length(CUBUK_R) / CUBUK_R
	elif e is InputEventKey and not e.echo:
		if e.pressed and e.keycode == KEY_ESCAPE: duraklat_istendi.emit(); return
		var harita := {KEY_K: "sut", KEY_J: "pas", KEY_L: "orta", KEY_SHIFT: "kos", KEY_SPACE: "sut"}
		if harita.has(e.keycode):
			if e.pressed: _bas(harita[e.keycode])
			else: _birak(harita[e.keycode])

func _bas(ad: String):
	var simdi := Time.get_ticks_msec()
	cift[ad] = simdi - _son_bas.get(ad, -9999) < 300
	_son_bas[ad] = simdi
	basili[ad] = true; bas[ad] = true; sure[ad] = 0.0
func _birak(ad: String):
	basili[ad] = false; birak[ad] = sure[ad]

# Oyun her fizik karesinin sonunda çağırır: tek seferlik olaylar temizlenir.
func kare_bitti():
	if not birak.is_empty(): cift.clear()
	bas.clear(); birak.clear()

func _process(dt):
	for k in basili:
		if basili[k]: sure[k] += dt
	if _cubuk_parmak < 0:
		var k := Vector2(float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
			float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
		yon = k.normalized()
	bilgi_sure = maxf(bilgi_sure - dt, 0.0)
	queue_redraw()

func bilgi(y: String, s := 2.0):
	bilgi_yazi = y; bilgi_sure = s

func _draw():
	var f := ThemeDB.fallback_font
	var boy := get_viewport_rect().size
	if _cubuk_parmak >= 0 and not gizli_dugmeler:
		draw_circle(_cubuk_merkez, CUBUK_R, Color(1, 1, 1, 0.1))
		draw_arc(_cubuk_merkez, CUBUK_R, 0, TAU, 48, Color(1, 1, 1, 0.45), 3.0, true)
		draw_circle(_cubuk_uc, 34.0, Color(1, 1, 1, 0.5))
	for d in (DUGMELER if not gizli_dugmeler else []):
		var m := _merkez(d); var c: Color = d[5]
		draw_circle(m, d[4], Color(c, 0.55 if basili[d[0]] else 0.28))
		draw_arc(m, d[4], 0, TAU, 48, Color(c.lightened(0.3), 0.9), 3.5, true)
		var et: String = d[1] if toplu else d[2]
		var g := f.get_string_size(et, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		draw_string(f, m + Vector2(-g * 0.5, 9), et, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1, 1, 1))
		# şut gücü çubuğu
		if d[0] == "sut" and basili["sut"] and toplu:
			var guc := clampf(sure["sut"] / 0.9, 0.0, 1.0)
			draw_rect(Rect2(m + Vector2(-70, -d[4] - 30), Vector2(140, 14)), Color(0, 0, 0, 0.5))
			draw_rect(Rect2(m + Vector2(-70, -d[4] - 30), Vector2(140 * guc, 14)), Color(1, 0.85 - guc * 0.6, 0.1))
	# skorbord
	draw_rect(Rect2(16, 12, 300, 40), Color(0.05, 0.08, 0.12, 0.75))
	draw_string(f, Vector2(28, 41), skor_yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1, 1, 1))
	# rüzgâr oku (yön + km/sa)
	if ruzgar.length() > 0.3:
		var rm := Vector2(345, 32); var ry := ruzgar.normalized()
		draw_circle(rm, 22, Color(0.05, 0.08, 0.12, 0.75))
		draw_line(rm - ry * 13, rm + ry * 13, Color(0.6, 0.85, 1.0), 3.0, true)
		draw_colored_polygon(PackedVector2Array([rm + ry * 16, rm + ry * 6 + ry.orthogonal() * 7, rm + ry * 6 - ry.orthogonal() * 7]), Color(0.6, 0.85, 1.0))
		draw_string(f, rm + Vector2(28, 7), "%d km/sa" % roundi(ruzgar.length() * 3.6), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.85))
	# duraklat düğmesi
	var dk := Vector2(boy.x - 180, 32)
	draw_circle(dk, 26, Color(0, 0, 0, 0.45))
	draw_rect(Rect2(dk + Vector2(-9, -11), Vector2(6, 22)), Color(1, 1, 1))
	draw_rect(Rect2(dk + Vector2(3, -11), Vector2(6, 22)), Color(1, 1, 1))
	if not fps_gizli: draw_string(f, Vector2(boy.x - 120, 34), fps_yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.75))
	if bilgi_sure > 0.0:
		var g2 := f.get_string_size(bilgi_yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x
		draw_string(f, Vector2((boy.x - g2) * 0.5, boy.y * 0.3), bilgi_yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color(1, 1, 1, minf(bilgi_sure, 1.0)))
