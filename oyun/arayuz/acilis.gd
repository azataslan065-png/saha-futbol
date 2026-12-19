# Açılış (2026-12-19): oyun açılınca Godot'un kendi açılış ekranı gösterilmez (project.godot: boot_splash görseli
# kapalı, zemin siyah); onun yerine Azat GAMES açılış videosu oynar, bitince (ya da 1 sn sonra dokununca) giriş ekranı.
extends Control

var _bitti := false
var _basla_ms := 0

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var zemin := ColorRect.new(); zemin.color = Color.BLACK; add_child(zemin); zemin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var ar := AspectRatioContainer.new(); ar.ratio = 16.0 / 9.0; add_child(ar)      # video oranı korunur (yanlarda siyah)
	ar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); ar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VideoStreamPlayer.new(); ar.add_child(v); v.expand = true; v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.stream = load("res://varliklar/acilis/acilis.ogv")
	v.volume_db = 0.0
	v.finished.connect(_gec)
	v.play()
	_basla_ms = Time.get_ticks_msec()
	get_tree().create_timer(12.0).timeout.connect(_gec)      # video oynamazsa takılmasın

func _gui_input(e: InputEvent):
	if (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed and Time.get_ticks_msec() - _basla_ms > 1000: _gec()

func _gec():
	if _bitti: return
	_bitti = true
	get_tree().change_scene_to_file.call_deferred("res://giris.tscn")
