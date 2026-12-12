extends SceneTree
# Bütün betikleri derler (autoload'lar yüklendikten sonra); hata varsa çıktıda görünür.
func _initialize():
	await process_frame
	for d in ["res://cekirdek", "res://dunya", "res://oyuncu", "res://mac", "res://arayuz", "res://"]:
		for f in DirAccess.get_files_at(d):
			if f.ends_with(".gd"):
				var s = load(d.path_join(f))
				if s == null: print("HATA: ", f)
	print("derleme bitti")
	quit()
