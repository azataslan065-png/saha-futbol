# Dokunmatik kontroller (istem §7.2): sol yarıda serbest çubuk (dokunulan yerde açılır, analog), sağda düğmeler.
# Topla: ŞUT (basılı tut → güç çubuğu) · PAS (kısa dokunuş) · ORTA · KOŞ (basılı)
# Topsuz: KAY · BASKI (basılı) · DEĞİŞ · KOŞ — etiketler duruma göre değişir.
# Klavye (masaüstü denemesi): WASD/oklar, Shift koş, J pas, K şut, L orta/değiş, Space kay.
extends Control

const CUBUK_R := 90.0
var yon := Vector2.ZERO
var toplu := true                 # duruma göre etiketler
var kafa := false                 # top havada ve yakında: ŞUT = kafa vuruşu
var etiket_ezme := {}             # ad → etiket (antrenmanda düğmeye özel ad, ör. penaltı kurtarmada DAL)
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
# Ayrıntılı skorbord (maçta): {ev, dep, ev_renk, dep_renk, skor:[a,b], dk, sn, devre, uzatma, kirmizi:[a,b], son_olay, hakimiyet}
var skorbord := {}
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

# Maç içi düğmeler (yeniden tasarım): koyu cam daire + renkli halka + kalın etiket; basılıyken renkle dolar.
# ŞUT gücü düğmenin çevresinde yay olarak dolar (sarıdan kırmızıya). Çubuk: halkalı taban, yön çizgileri, parlak topuz.
func _draw():
	var f := Tema.yazi("Bold")
	var boy := get_viewport_rect().size
	if _cubuk_parmak >= 0 and not gizli_dugmeler:
		draw_circle(_cubuk_merkez, CUBUK_R + 8, Color(0, 0, 0, 0.18))
		draw_circle(_cubuk_merkez, CUBUK_R, Color(0.04, 0.06, 0.1, 0.35))
		draw_arc(_cubuk_merkez, CUBUK_R, 0, TAU, 64, Color(1, 1, 1, 0.5), 3.0, true)
		for i in 4:
			var a := Vector2.from_angle(TAU * i / 4.0)
			draw_line(_cubuk_merkez + a * (CUBUK_R - 16), _cubuk_merkez + a * (CUBUK_R - 6), Color(1, 1, 1, 0.45), 3.0, true)
		var yon_v := _cubuk_uc - _cubuk_merkez
		if yon_v.length() > 8.0:
			var ac := yon_v.angle()
			draw_arc(_cubuk_merkez, CUBUK_R, ac - 0.45, ac + 0.45, 16, Color(Tema.VURGU, 0.95), 6.0, true)
		draw_circle(_cubuk_uc + Vector2(0, 3), 36.0, Color(0, 0, 0, 0.25))
		draw_circle(_cubuk_uc, 34.0, Color(0.95, 0.96, 0.98, 0.9))
		draw_arc(_cubuk_uc, 34.0, 0, TAU, 40, Color(Tema.VURGU, 0.9), 3.0, true)
	for d in (DUGMELER if not gizli_dugmeler else []):
		var m := _merkez(d); var c: Color = d[5]; var r: float = d[4]
		var b: bool = basili[d[0]]
		draw_circle(m + Vector2(0, 4), r + 3, Color(0, 0, 0, 0.22))
		draw_circle(m, r, Color(c.darkened(0.35), 0.72) if b else Color(0.03, 0.05, 0.09, 0.5))
		draw_circle(m, r * 0.78, Color(c, 0.16 if not b else 0.3))
		draw_arc(m, r - 2.0, 0, TAU, 56, Color(c.lightened(0.25), 0.95), 4.0, true)
		var et: String = d[1] if toplu else d[2]
		if d[0] == "sut" and not toplu and kafa: et = "KAFA"
		if etiket_ezme.has(d[0]): et = etiket_ezme[d[0]]
		var fs := 30 if r > 70 else 26
		var g := f.get_string_size(et, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string_outline(f, m + Vector2(-g * 0.5, fs * 0.36), et, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0, 0, 0, 0.35))
		draw_string(f, m + Vector2(-g * 0.5, fs * 0.36), et, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1))
		# şut gücü: düğmenin çevresinde yay
		if d[0] == "sut" and basili["sut"] and toplu:
			var guc := clampf(sure["sut"] / 0.9, 0.0, 1.0)
			draw_arc(m, r + 12, -PI * 0.5, -PI * 0.5 + TAU, 64, Color(0, 0, 0, 0.45), 10.0, true)
			draw_arc(m, r + 12, -PI * 0.5, -PI * 0.5 + TAU * guc, 64, Color(1, 0.85 - guc * 0.65, 0.1), 10.0, true)
	# skorbord
	var yazi_g := 300.0               # üst yazı kutusunun genişliği (uzun antrenman yazısında büyür; rüzgâr hapı yanına kayar)
	if skorbord.is_empty():
		yazi_g = maxf(300.0, f.get_string_size(skor_yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 24.0)
		draw_rect(Rect2(16, 12, yazi_g, 40), Color(0.05, 0.08, 0.12, 0.75))
		draw_string(f, Vector2(28, 41), skor_yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1, 1, 1))
	else:
		_skorbord_ciz(f)
	# rüzgâr oku (yön + km/sa): cam hap
	if ruzgar.length() > 0.3:
		var rm := Vector2(42, 140) if not skorbord.is_empty() else Vector2(16.0 + yazi_g + 29.0, 32); var ry := ruzgar.normalized()
		_kutu(Rect2(rm.x - 24, rm.y - 22, 132, 44), Color(0.03, 0.05, 0.09, 0.7), 22)
		draw_line(rm - ry * 12, rm + ry * 12, Color(0.6, 0.85, 1.0), 3.0, true)
		draw_colored_polygon(PackedVector2Array([rm + ry * 16, rm + ry * 6 + ry.orthogonal() * 7, rm + ry * 6 - ry.orthogonal() * 7]), Color(0.6, 0.85, 1.0))
		draw_string(f, rm + Vector2(24, 7), "%d km/sa" % roundi(ruzgar.length() * 3.6), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 1, 1, 0.9))
	# duraklat düğmesi
	var dk := Vector2(boy.x - 180, 32)
	draw_circle(dk, 28, Color(0.03, 0.05, 0.09, 0.6))
	draw_arc(dk, 28, 0, TAU, 40, Color(1, 1, 1, 0.25), 2.0, true)
	draw_rect(Rect2(dk + Vector2(-8, -10), Vector2(5, 20)), Color(1, 1, 1))
	draw_rect(Rect2(dk + Vector2(3, -10), Vector2(5, 20)), Color(1, 1, 1))
	if not fps_gizli: draw_string(f, Vector2(boy.x - 120, 34), fps_yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.75))
	if bilgi_sure > 0.0:
		var g2 := f.get_string_size(bilgi_yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x
		draw_string(f, Vector2((boy.x - g2) * 0.5, boy.y * 0.3), bilgi_yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color(1, 1, 1, minf(bilgi_sure, 1.0)))

# TV tarzı skorbord: [renk şeridi | kısa ad | skor kutusu | kısa ad | renk şeridi] [süre + devre] [uzatma]
# altında: kırmızı kartlar ve son olay şeridi (gol, kart…), ince topla oynama çubuğu
func _skorbord_ciz(f: Font):
	var sb := skorbord
	var x := 16.0; var y := 12.0; var h := 46.0
	var koyu := Color(0.04, 0.06, 0.1, 0.92); var acik := Color(0.97, 0.97, 0.98)
	var ad_g := 74.0; var skor_g := 92.0; var sure_g := 104.0
	var top_g := 10 + ad_g + skor_g + ad_g + 10
	f = Tema.yazi("Bold")
	# gölge
	_kutu(Rect2(x + 2, y + 4, top_g + sure_g, h), Color(0, 0, 0, 0.35), 8)
	_kutu(Rect2(x, y, top_g + 8, h), koyu, 8)
	# takım renk şeritleri
	draw_rect(Rect2(x, y, 8, h), sb.get("ev_renk", Color.RED))
	draw_rect(Rect2(x + top_g - 8, y, 8, h), sb.get("dep_renk", Color.BLUE))
	var ev: String = sb.get("ev", "EV"); var dep: String = sb.get("dep", "DEP")
	_orta(f, ev, Vector2(x + 10 + ad_g * 0.5, y + 32), 24, acik)
	# skor kutusu (açık zemin)
	var sx := x + 10 + ad_g
	draw_rect(Rect2(sx, y + 4, skor_g, h - 8), acik)
	var skor: Array = sb.get("skor", [0, 0])
	_orta(f, "%d - %d" % [skor[0], skor[1]], Vector2(sx + skor_g * 0.5, y + 33), 28, Color(0.05, 0.06, 0.1))
	_orta(f, dep, Vector2(sx + skor_g + ad_g * 0.5, y + 32), 24, acik)
	# süre
	var tx := x + top_g
	_kutu(Rect2(tx, y, sure_g, h), Tema.VURGU, 8, true)
	var dk: int = sb.get("dk", 0); var sn: int = sb.get("sn", 0)
	_orta(f, "%02d:%02d" % [dk, sn], Vector2(tx + sure_g * 0.5, y + 26), 24, Color(0.05, 0.05, 0.07))
	_orta(f, str(sb.get("devre_yazi", "1. YARI")), Vector2(tx + sure_g * 0.5, y + 42), 13, Color(0.15, 0.12, 0.05))
	var uz: int = sb.get("uzatma", 0)
	if uz > 0:
		draw_rect(Rect2(tx + sure_g, y, 46, h), Color(0.85, 0.15, 0.15))
		_orta(f, "+%d" % uz, Vector2(tx + sure_g + 23, y + 31), 22, Color.WHITE)
	# kırmızı kartlar (takım adının altında küçük kartlar)
	var kr: Array = sb.get("kirmizi", [0, 0])
	for k in int(kr[0]): draw_rect(Rect2(x + 14 + k * 12, y + h + 4, 9, 13), Color(0.9, 0.1, 0.1))
	for k in int(kr[1]): draw_rect(Rect2(sx + skor_g + ad_g - 14 - k * 12, y + h + 4, 9, 13), Color(0.9, 0.1, 0.1))
	# topla oynama çubuğu
	var hk: float = sb.get("hakimiyet", 0.5)
	var cy := y + h + (20.0 if int(kr[0]) + int(kr[1]) > 0 else 2.0)
	draw_rect(Rect2(x, cy, top_g * hk, 4), sb.get("ev_renk", Color.RED))
	draw_rect(Rect2(x + top_g * hk, cy, top_g * (1.0 - hk), 4), sb.get("dep_renk", Color.BLUE))
	# son olay şeridi
	var so: String = sb.get("son_olay", "")
	if so != "":
		var gw := f.get_string_size(so, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 54
		_kutu(Rect2(x, cy + 8, gw, 32), Color(0.04, 0.06, 0.1, 0.82), 6)
		var tur: String = sb.get("son_tur", "")
		var ix := Vector2(x + 20, cy + 24)
		if tur == "gol": Simge.ciz(self, "top", Rect2(ix - Vector2(11, 11), Vector2(22, 22)), Color.WHITE, 2.0)
		elif tur in ["sari", "kirmizi"]: draw_rect(Rect2(ix - Vector2(6, 9), Vector2(12, 18)), Color(1, 0.85, 0.1) if tur == "sari" else Color(0.9, 0.12, 0.12))
		else: draw_rect(Rect2(ix - Vector2(9, 9), Vector2(18, 18)), Color(0.3, 0.6, 1.0))
		draw_string(f, Vector2(x + 40, cy + 31), so, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 1, 1, 0.95))

func _orta(f: Font, t: String, merkez: Vector2, boy: int, renk: Color):
	var g := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
	draw_string(f, Vector2(merkez.x - g * 0.5, merkez.y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, renk)

var _stil_onbellek := {}
func _kutu(r: Rect2, renk: Color, yaricap: int, sadece_sag := false):
	var k := "%s|%d|%s" % [renk.to_html(), yaricap, sadece_sag]
	if not _stil_onbellek.has(k):
		var st := StyleBoxFlat.new(); st.bg_color = renk; st.anti_aliasing = true
		st.corner_radius_top_right = yaricap; st.corner_radius_bottom_right = yaricap
		if not sadece_sag: st.corner_radius_top_left = yaricap; st.corner_radius_bottom_left = yaricap
		_stil_onbellek[k] = st
	draw_style_box(_stil_onbellek[k], r)
