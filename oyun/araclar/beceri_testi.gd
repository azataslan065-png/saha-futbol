# İki parmak beceri hareketi testi: sağ yarıda iki parmakla sola kaydır → kesme çalımı; iki parmakla dokun → topu kaldırma
#   godot --headless --fixed-fps 60 --path . -s araclar/beceri_testi.gd -- --oyna
extends SceneTree
func _dokun(d, i: int, p: Vector2, bas: bool):
	var e := InputEventScreenTouch.new(); e.index = i; e.position = p; e.pressed = bas; d._input(e)
func _kaydir(d, i: int, p: Vector2):
	var e := InputEventScreenDrag.new(); e.index = i; e.position = p; d._input(e)
func _initialize():
	create_timer(120).timeout.connect(func(): quit(1))
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.mac = {"tur": "antrenman", "mod": "serbest_antrenman", "hava": "gunesli", "saat": "gunduz"}
	var a: Node3D = load("res://ana.tscn").instantiate(); root.add_child(a)
	for i in 10: await physics_frame
	var m = a.mac; var o = m.takim[1][9]; var d = a.dokunmatik
	var sonuc := []
	m.olay.connect(func(tur, v): if tur == "calim": sonuc.append(v.get("tur", "")))
	o.position = Vector3(-10, 0, 0); m.top.position = Vector3(-9.3, 0.11, 0); m.top.vur(Vector3.ZERO); m._al(o)
	for i in 40: d.yon = Vector2(1, 0); await physics_frame
	# iki parmakla sola kaydır (sağ yarı, düğmelerden uzak: üst orta-sağ)
	_dokun(d, 5, Vector2(760, 160), true); _dokun(d, 6, Vector2(820, 200), true)
	for k in 5: _kaydir(d, 5, Vector2(760 - k * 30, 160)); _kaydir(d, 6, Vector2(820 - k * 30, 200)); await process_frame
	_dokun(d, 5, Vector2(640, 160), false); _dokun(d, 6, Vector2(700, 200), false)
	print("BECERİ: kaydırma sonrası beceri=", d.beceri)
	for i in 3: await physics_frame
	print("BECERİ: çalım olayları=", sonuc, " oyuncu hız=", o.hiz.snapped(Vector3.ONE * 0.1))
	for i in 70: d.yon = Vector2(1, 0); await physics_frame
	_dokun(d, 7, Vector2(760, 160), true); _dokun(d, 8, Vector2(820, 200), true)
	await process_frame
	_dokun(d, 7, Vector2(762, 161), false); _dokun(d, 8, Vector2(821, 201), false)
	var y0: float = m.top.position.y
	for i in 12: await physics_frame
	print("BECERİ: dokunma sonrası olaylar=", sonuc, " top yüksekliği=%.2f (önce %.2f)" % [m.top.position.y, y0])
	quit()
