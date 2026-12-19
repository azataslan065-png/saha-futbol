# Avrupa Kupası amblemi (menü kartları): gece mavisi daire, gümüş 12 yıldız halkası, ortada top
class_name AvrupaAmblem
extends Control

static func yeni(boy: float) -> AvrupaAmblem:
	var a := AvrupaAmblem.new(); a.custom_minimum_size = Vector2(boy, boy); a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	a.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return a

func _draw():
	var r := minf(size.x, size.y) * 0.5
	var m := size * 0.5
	draw_circle(m, r, Avrupa.RENK)
	draw_arc(m, r - 1.5, 0, TAU, 64, Avrupa.RENK2, 2.0, true)
	for i in 12:
		var p := m + Vector2.from_angle(i * TAU / 12 - PI / 2) * r * 0.7
		var y := PackedVector2Array()
		for j in 10: y.append(p + Vector2.from_angle(-PI / 2 + j * PI / 5) * (r * 0.11 if j % 2 == 0 else r * 0.045))
		draw_colored_polygon(y, Avrupa.RENK2)
	draw_circle(m, r * 0.3, Avrupa.RENK2)
	var b := PackedVector2Array()
	for j in 5: b.append(m + Vector2.from_angle(-PI / 2 + j * TAU / 5) * r * 0.12)
	draw_colored_polygon(b, Avrupa.RENK)
