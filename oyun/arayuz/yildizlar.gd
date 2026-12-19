# Yetenek yıldızları (1–5): yazı tipinde ★ olmadığı için çizilir
class_name Yildizlar
extends Control
var sayi := 3
var boy := 14.0
func _init(s: int = 3, b: float = 14.0):
	sayi = s; boy = b
	custom_minimum_size = Vector2(b * 5 + 12, b + 4)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
func _draw():
	var bas := (size.x - (boy * 5 + 12)) * 0.5
	for i in 5:
		var m := Vector2(bas + boy * 0.5 + i * (boy + 3), size.y * 0.5)
		var nk := PackedVector2Array()
		for k in 10:
			var a := -PI / 2 + k * PI / 5
			nk.append(m + Vector2(cos(a), sin(a)) * (boy * 0.5 if k % 2 == 0 else boy * 0.22))
		draw_colored_polygon(nk, Color(1, 0.78, 0.15) if i < sayi else Color(1, 1, 1, 0.16))
