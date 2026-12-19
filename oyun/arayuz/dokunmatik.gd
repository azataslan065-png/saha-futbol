# Dokunmatik kontroller (istem §7.2): sol yarıda serbest çubuk (dokunulan yerde açılır, analog), sağda düğmeler.
# Topla: ŞUT (basılı tut → güç çubuğu) · PAS (kısa dokunuş) · ORTA · KOŞ (basılı)
# Topsuz: KAY · BASKI (basılı) · DEĞİŞ · KOŞ — etiketler duruma göre değişir.
# Klavye (masaüstü denemesi): WASD/oklar, Shift koş, J pas, K şut, L orta/değiş, Space kay.
extends Control

const CUBUK_R := 90.0
var yon := Vector2.ZERO
var toplu := true                 # duruma göre etiketler
var kafa := false                 # top havada ve yakında: ŞUT = kafa vuruşu
var radar: Array = []             # [[x, z, takım(1/-1), kontrol mü]] dünya konumu; boşsa radar çizilmez
var radar_top := Vector2.ZERO
var radar_ayna := false           # misafir ekranı: saha ters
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
signal taktik_istendi
var engel_alanlari: Array = []          # bu dikdörtgenlerdeki dokunuşlar oyuna gitmez (maç içi taktik paneli)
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

var kenar := Vector4.ZERO         # güvenli alan payları (Tema.guvenli_kenar)
var _kenar_t := 0.0
# Düğme yeri/boyu: Ayarlar → Düğme yerleşimi (Ayar.dugme_yerlesim) yoksa varsayılan
var duzen_modu := false           # yerleşim düzenleyicisi: dokunuş düğmeyi taşır, oyuna girdi gitmez
var duzen_secili := ""
var _suruklenen := {}             # parmak → [düğme adı, ilk dokunuş − merkez]
func _yer(d: Array) -> Array:
	var y = Ayar.dugme_yerlesim.get(d[0])
	if y is Array and y.size() >= 3: return [Vector2(float(y[0]), float(y[1])), float(y[2])]
	return [d[3] as Vector2, 1.0]
func _yaricap(d: Array) -> float: return float(d[4]) * float(_yer(d)[1])
func _merkez(d: Array) -> Vector2:
	var s := get_viewport_rect().size
	return s - (_yer(d)[0] as Vector2) - Vector2(kenar.z, kenar.w)
func _duraklat_yeri() -> Vector2: return Vector2(get_viewport_rect().size.x - 44 - kenar.z, 40 + kenar.y)
func _taktik_yeri() -> Vector2: return _duraklat_yeri() - Vector2(70, 0)

func _duzen_girdi(e: InputEvent):
	if e is InputEventScreenTouch:
		if e.pressed:
			for d in DUGMELER:
				if e.position.distance_to(_merkez(d)) < _yaricap(d) * 1.1:
					_suruklenen[e.index] = [d[0], e.position - _merkez(d)]; duzen_secili = d[0]; queue_redraw(); return
		else: _suruklenen.erase(e.index)
	elif e is InputEventScreenDrag and _suruklenen.has(e.index):
		var ad: String = _suruklenen[e.index][0]
		var d: Array = DUGMELER.filter(func(x): return x[0] == ad)[0]
		var s := get_viewport_rect().size
		var m: Vector2 = e.position - (_suruklenen[e.index][1] as Vector2)
		var r := _yaricap(d)
		m = Vector2(clampf(m.x, s.x * 0.5 + r, s.x - r - kenar.z), clampf(m.y, 90.0 + r, s.y - r - kenar.w))
		var uz := s - m - Vector2(kenar.z, kenar.w)
		Ayar.dugme_yerlesim[ad] = [uz.x, uz.y, _yer(d)[1]]
		queue_redraw()

func duzen_olcek(ad: String, olcek: float):
	var d: Array = DUGMELER.filter(func(x): return x[0] == ad)[0]
	var y: Array = _yer(d)
	Ayar.dugme_yerlesim[ad] = [(y[0] as Vector2).x, (y[0] as Vector2).y, clampf(olcek, 0.7, 1.4)]
	queue_redraw()

func _input(e: InputEvent):
	if duzen_modu: _duzen_girdi(e); return
	_kol_girdi(e)
	if e is InputEventScreenTouch:
		if e.pressed and e.position.distance_to(_duraklat_yeri()) < 36:
			duraklat_istendi.emit(); return
		if e.pressed and e.position.distance_to(_taktik_yeri()) < 34:
			taktik_istendi.emit(); return
		if e.pressed:
			for r in engel_alanlari: if (r as Rect2).has_point(e.position): return
		if e.pressed:
			for d in DUGMELER:
				if e.position.distance_to(_merkez(d)) < _yaricap(d) * 1.15:
					_parmak[e.index] = d[0]; _bas(d[0]); queue_redraw(); return
			if e.position.x < get_viewport_rect().size.x * 0.5 and _cubuk_parmak < 0:
				_cubuk_parmak = e.index; _cubuk_merkez = e.position; _cubuk_uc = e.position
			elif e.position.x >= get_viewport_rect().size.x * 0.5:
				_iki[e.index] = [e.position, e.position, Time.get_ticks_msec(), [e.position]]       # sağ yarıda boş alana dokunuş: beceri hareketi adayı
		else:
			if _iki.has(e.index): _iki_bitti(e.index)
			if e.index == _cubuk_parmak: _cubuk_parmak = -1; yon = Vector2.ZERO
			if _parmak.has(e.index): _birak(_parmak[e.index]); _parmak.erase(e.index)
		queue_redraw()
	elif e is InputEventScreenDrag and _iki.has(e.index):
		_iki[e.index][1] = e.position
		var yol: Array = _iki[e.index][3]
		if yol.is_empty() or (yol[-1] as Vector2).distance_to(e.position) > 12.0: yol.append(e.position)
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

# İki parmak beceri hareketleri (sağ yarıda, düğmelerin dışında, iki parmak birlikte):
#  · iki parmakla kaydır → topu o yöne çekip ani dönüş (kesme çalımı)
#  · iki parmakla dokun (kaydırmadan) → topu havaya kaldırma (kayan rakibin üstünden)
# Tek parmak (2026-12-19): hızlı kaydırma → ileriye rabona, yana makas, geriye topuk; daire çizme → Zidane dönüşü
# beceri: {"tur": "kes"|"kaldir"|"tek"|"zidane", "yon": Vector2 (ekran)} — maç bir sonraki karede kullanır ve temizler
var beceri := {}
var _iki := {}                    # parmak → [başlangıç, son, zaman ms]
func _iki_bitti(i: int):
	var a: Array = _iki[i]; _iki.erase(i)
	var simdi := Time.get_ticks_msec()
	# eşi hâlâ ekranda (birlikte başlamışlar) → çöz, eşi de bırak
	for j in _iki.keys():
		if absi(int(_iki[j][2]) - int(a[2])) < 350:
			var b: Array = _iki[j]; _iki.erase(j); _iki_bekleyen = []
			_iki_coz(a, b); return
	# eşi az önce kalktı → çöz
	if not _iki_bekleyen.is_empty() and simdi - int(_iki_bekleyen[3]) < 400 and absi(int(_iki_bekleyen[2]) - int(a[2])) < 350:
		var b2: Array = _iki_bekleyen; _iki_bekleyen = []
		_iki_coz(a, b2); return
	# tek parmak hareketleri (2026-12-19): daire çiz → Zidane dönüşü; hızlı kaydır → yöne göre makas / topuk / rabona
	var yol: Array = a[3] if a.size() > 3 else []
	var sure := simdi - int(a[2])
	var d: Vector2 = a[1] - a[0]
	if yol.size() >= 6 and _donus_acisi(yol) > deg_to_rad(290.0):
		beceri = {"tur": "zidane", "yon": Vector2.ZERO}
	elif d.length() > 70.0 and sure < 450:
		beceri = {"tur": "tek", "yon": d.normalized()}
	_iki_bekleyen = a + [simdi]

static func _donus_acisi(yol: Array) -> float:
	var top_ := 0.0
	for i in range(2, yol.size()):
		var u: Vector2 = yol[i - 1] - yol[i - 2]; var v: Vector2 = yol[i] - yol[i - 1]
		if u.length() > 1.0 and v.length() > 1.0: top_ += u.angle_to(v)
	return absf(top_)
func _iki_coz(a: Array, b: Array):
	var da: Vector2 = a[1] - a[0]; var db: Vector2 = b[1] - b[0]
	if da.length() > 50.0 and db.length() > 50.0 and da.normalized().dot(db.normalized()) > 0.6:
		beceri = {"tur": "kes", "yon": (da + db).normalized()}
	elif da.length() < 25.0 and db.length() < 25.0:
		beceri = {"tur": "kaldir", "yon": Vector2.ZERO}
var _iki_bekleyen: Array = []

# Oyun kolu: sol çubuk = hareket; A = PAS, X = ŞUT, B = ORTA, Y = ORTA, RB / RT = KOŞ, Start = duraklat
const KOL := {JOY_BUTTON_A: "pas", JOY_BUTTON_X: "sut", JOY_BUTTON_B: "orta", JOY_BUTTON_Y: "orta", JOY_BUTTON_RIGHT_SHOULDER: "kos"}
var _rt_onceki := false
func _kol_girdi(e: InputEvent):
	if e is InputEventJoypadButton:
		if e.button_index == JOY_BUTTON_START and e.pressed: duraklat_istendi.emit(); return
		if KOL.has(e.button_index):
			if e.pressed: _bas(KOL[e.button_index])
			else: _birak(KOL[e.button_index])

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
		if yon == Vector2.ZERO and not Input.get_connected_joypads().is_empty():
			var j := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
			if j.length() > 0.2: yon = j.limit_length(1.0)
		var rt := Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) > 0.5 if not Input.get_connected_joypads().is_empty() else false
		if rt != _rt_onceki:
			_rt_onceki = rt
			if rt: _bas("kos")
			else: _birak("kos")
	bilgi_sure = maxf(bilgi_sure - dt, 0.0)
	_kenar_t -= dt
	if _kenar_t <= 0.0: _kenar_t = 1.0; kenar = Tema.guvenli_kenar()
	queue_redraw()

# goster=false: maç olayı (GOL, FAUL, KORNER…) — ekranda yazılmaz (istek: maç içinde olay yazısı yok); metin yine
# tutulur, çünkü çevrimiçi maçta karşı cihaza ses ve anlatım için gönderilir
var bilgi_goster := true
func bilgi(y: String, s := 2.0, goster := true):
	bilgi_yazi = y; bilgi_sure = s; bilgi_goster = goster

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
		var m := _merkez(d); var c: Color = d[5]; var r: float = _yaricap(d)
		if duzen_modu and d[0] == duzen_secili: draw_arc(m, r + 10, 0, TAU, 56, Color(1, 1, 1, 0.9), 3.0, true)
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
	if duzen_modu: return
	# skorbord (sol üst, güvenli alan kadar içeride)
	draw_set_transform(Vector2(kenar.x, kenar.y))
	var yazi_g := 300.0               # üst yazı kutusunun genişliği (uzun antrenman yazısında büyür)
	if skorbord.is_empty():
		yazi_g = maxf(300.0, f.get_string_size(skor_yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 24.0)
		draw_rect(Rect2(16, 12, yazi_g, 40), Color(0.05, 0.08, 0.12, 0.75))
		draw_string(f, Vector2(28, 41), skor_yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1, 1, 1))
	else:
		_skorbord_ciz(f)
	draw_set_transform(Vector2.ZERO)
	if not radar.is_empty(): _radar_ciz(boy)
	# duraklat düğmesi
	var dk := _duraklat_yeri()
	draw_circle(dk, 28, Color(0.03, 0.05, 0.09, 0.6))
	draw_arc(dk, 28, 0, TAU, 40, Color(1, 1, 1, 0.25), 2.0, true)
	draw_rect(Rect2(dk + Vector2(-8, -10), Vector2(5, 20)), Color(1, 1, 1))
	draw_rect(Rect2(dk + Vector2(3, -10), Vector2(5, 20)), Color(1, 1, 1))
	var tk := _taktik_yeri()                               # maç içi taktik düğmesi (üç kaydırıcı simgesi)
	draw_circle(tk, 28, Color(0.03, 0.05, 0.09, 0.6))
	draw_arc(tk, 28, 0, TAU, 40, Color(1, 1, 1, 0.25), 2.0, true)
	for j in 3:
		var yy := tk.y - 9 + j * 9
		draw_line(Vector2(tk.x - 11, yy), Vector2(tk.x + 11, yy), Color(1, 1, 1), 2.0)
		draw_circle(Vector2(tk.x - 6 + j * 6, yy), 3.5, Tema.VURGU)
	if not fps_gizli: draw_string(f, Vector2(boy.x - 150 - kenar.z, 46 + kenar.y), fps_yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.75))
	if bilgi_sure > 0.0 and bilgi_goster:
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

# Radar (Ayarlar → Radar): alt ortada mini saha; ev kırmızımsı, deplasman mavi, kontrol edilen oyuncu sarı halkalı, top beyaz
func _radar_ciz(boy: Vector2):
	var w := 210.0; var h := w * 68.0 / 105.0
	var o := Vector2((boy.x - w) * 0.5, boy.y - h - 14.0 - kenar.w)
	var ol := w / 105.0
	var ay := -1.0 if radar_ayna else 1.0
	_kutu(Rect2(o - Vector2(6, 6), Vector2(w + 12, h + 12)), Color(0.02, 0.05, 0.03, 0.55), 10)
	var c := Color(1, 1, 1, 0.35)
	draw_rect(Rect2(o, Vector2(w, h)), c, false, 1.5)
	draw_line(o + Vector2(w * 0.5, 0), o + Vector2(w * 0.5, h), c, 1.5)
	draw_arc(o + Vector2(w, h) * 0.5, 9.15 * ol, 0, TAU, 24, c, 1.5)
	for s_ in [-1.0, 1.0]:
		var cx: float = w * 0.5 + s_ * w * 0.5
		var ceza := Rect2(Vector2(cx - (16.5 * ol if s_ > 0 else 0.0), h * 0.5 - 20.16 * ol), Vector2(16.5 * ol, 40.32 * ol))
		draw_rect(Rect2(o + ceza.position, ceza.size), c, false, 1.5)
	var pr := func(x: float, z: float) -> Vector2: return o + Vector2((x * ay + 52.5) * ol, (z * ay + 34.0) * ol)
	for r in radar:
		var p: Vector2 = pr.call(float(r[0]), float(r[1]))
		var renk := Color(1.0, 0.35, 0.3) if int(r[2]) == 1 else Color(0.35, 0.6, 1.0)
		draw_circle(p, 3.6, renk)
		if r[3]: draw_arc(p, 6.0, 0, TAU, 16, Color(1, 0.85, 0.1), 2.0, true)
	draw_circle(pr.call(radar_top.x, radar_top.y), 2.8, Color.WHITE)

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
