# Ayak senkronu kabul testi (istem §4):
#   godot --fixed-fps 60 --path . -s araclar/ayak_testi.gd -- <klasör> [--ik=kapali] [--kare]
# Hız profili: bekleme → yürüme 1,5 → hafif koşu 3,5 → koşu 5,6 → depar 7,9 → fren → bekleme.
# Ölçüm: yere basan ayağın (bilek, son poz = animasyon + IK) temas süresince zemindeki yatay kayması.
# --kare: yerden bakan yakın kameradan her 2. karede görüntü kaydeder (video için).
extends SceneTree

const PROFIL := [   # [süre sn, hedef hız m/s, ad]
	[1.0, 0.0, "bekleme"], [2.5, 1.5, "yurume"], [2.5, 3.5, "hafif_kosu"], [2.5, 5.6, "kosu"],
	[2.5, 7.9, "depar"], [1.4, 0.0, "fren"], [1.0, 0.0, "bekleme2"]]

# --yonlu: oyuncu hep +x'e bakar; geri geri ve yana hareket (yönlü karışım)
const YONLU_PROFIL := [
	[1.0, Vector3.ZERO, "bekleme"], [2.5, Vector3(-1.2, 0, 0), "geri_yuru"], [2.5, Vector3(-1.9, 0, 0), "geri_jog"],
	[1.0, Vector3.ZERO, "dur1"], [2.5, Vector3(0, 0, -1.5), "yan_sol"], [2.5, Vector3(0, 0, 2.2), "yan_sag_jog"],
	[2.5, Vector3(-1.2, 0, 1.2), "capraz_geri"], [1.2, Vector3.ZERO, "dur2"]]
var oyuncu                  # Futbolcu (load ile: araç betiğinde autoload kullanan sınıf adı derlenmiyor)
var FB
var faz := "baslangic"
var hizlaniyor := false
var onceki_faz := ""
var izler := {}            # ayak → {yerde, bas, azami}
var sonuc := {}            # faz → [kayma listesi]

func _initialize():
	create_timer(400).timeout.connect(func(): quit(1))
	var arg := OS.get_cmdline_user_args()
	var klasor: String = arg[0]
	var kare := arg.has("--kare")
	var ana: Node3D = load("res://ana.tscn").instantiate()
	root.add_child(ana)
	await process_frame
	FB = load("res://oyuncu/futbolcu.gd"); oyuncu = FB.new(); oyuncu.name = "Oyuncu"
	ana.add_child(oyuncu); oyuncu.kur()
	oyuncu.forma(Color(0.82, 0.08, 0.1), Color(0.95, 0.95, 0.95), Color(0.96, 0.96, 0.96), Color(0.82, 0.08, 0.1))
	oyuncu.position = Vector3(-30, 0, 0); oyuncu.rotation.y = PI / 2   # +x yönüne
	oyuncu.kilit.acik = not arg.has("--ik=kapali")
	ana.oyuncular = [oyuncu]
	oyuncu.iskelet.skeleton_updated.connect(_olc)
	var kam: Camera3D = ana.kamera
	kam.fov = 40.0
	await process_frame
	var n := 0
	var t := 0.0
	var yonlu := arg.has("--yonlu")
	if yonlu: oyuncu.bakis = Vector3(1, 0, 0)
	for p in (YONLU_PROFIL if yonlu else PROFIL):
		faz = p[2]
		var bitis: float = t + p[0]
		while t < bitis:
			var dt := 1.0 / 60.0
			var hedef: Vector3 = p[1] if yonlu else Vector3(p[1], 0, 0)
			hizlaniyor = absf(oyuncu.hiz.length() - hedef.length()) > 0.15
			if faz != onceki_faz: print(faz, " hiz ", oyuncu.hiz.length(), " erisilemez ", oyuncu.kilit.erisilemez, "/", oyuncu.kilit.cozum); onceki_faz = faz
			oyuncu.sur(hedef, dt)
			# yerden bakan yakın kamera (yan, 0,45 m yükseklik)
			var o: Vector3 = oyuncu.position
			kam.position = Vector3(o.x + 0.6, 0.45, o.z + 4.2); kam.look_at(Vector3(o.x, 0.55, o.z))
			ana.odak = o
			await physics_frame
			t += dt
			n += 1
			if kare and n % 2 == 0:
				await RenderingServer.frame_post_draw
				root.get_viewport().get_texture().get_image().save_jpg("%s/k_%04d.jpg" % [klasor, n / 2], 0.85)
	# rapor
	var satirlar := ["faz;adim_sayisi;ortalama_kayma_cm;en_buyuk_kayma_cm;sinir_cm"]
	for f in sonuc:
		var l: Array = sonuc[f]
		if l.is_empty(): continue
		var ort := 0.0
		for x in l: ort += x
		var sinir := 3.0 if f in ["yurume", "hafif_kosu", "kosu", "depar", "geri_yuru", "geri_jog", "yan_sol", "yan_sag_jog", "capraz_geri"] else 6.0
		satirlar.append("%s;%d;%.2f;%.2f;%.0f" % [f, l.size(), ort / l.size() * 100.0, l.max() * 100.0, sinir])
		if OS.get_cmdline_user_args().has("--ayrinti"): print(f, " ", l.map(func(x): return snappedf(x * 100.0, 0.1)))
	var dosya := FileAccess.open("%s/ayak_kaymasi%s.csv" % [klasor, "_ik_kapali" if arg.has("--ik=kapali") else ""], FileAccess.WRITE)
	dosya.store_string("\n".join(satirlar) + "\n"); dosya.close()
	print("\n".join(satirlar))
	print("IK cozum ", oyuncu.kilit.cozum, " erisilemez ", oyuncu.kilit.erisilemez)
	quit()

# Son poz (IK sonrası) üzerinden. Yere basan nokta: topuk yerdeyse bilek, topuk kalkıp parmak yerdeyse parmak ucu.
# Her noktanın kendi temas süresindeki yatay kayması ölçülür; adım başına en büyüğü yazılır.
func _olc():
	var sk: Skeleton3D = oyuncu.iskelet
	var d := sk.global_transform
	var bilek_y := float(FB._olcum["bekle"]["bilek_min"])
	var parmak_y := float(FB._olcum["bekle"]["parmak_min"])
	for yan in ["L", "R"]:
		var A0 := 0
		var A := d * sk.get_bone_global_pose(sk.find_bone("mixamorig5_%sFoot" % ("Left" if yan == "L" else "Right"))).origin
		var U := d * sk.get_bone_global_pose(sk.find_bone("mixamorig5_%sToeBase" % ("Left" if yan == "L" else "Right"))).origin
		var topuk := A.y - bilek_y < 0.015
		var uc := U.y - parmak_y < 0.015
		var iz: Dictionary = izler.get(yan, {"adim": false})
		if OS.get_cmdline_user_args().has("--iz") and (faz == "dur2" or faz == "yurume"):
			var bk = oyuncu.kilit.bacaklar[0 if yan == "L" else 1]
			print(faz, " v%.2f a%.2f kalca %.3f " % [oyuncu.hiz.length(), bk.adimda, (sk.global_transform * sk.get_bone_global_pose(0)).origin.y], yan, " evre %d w%.2f kilit(%.3f %.3f) A(%.3f %.3f %.3f) U(%.3f %.3f %.3f) topuk%s uc%s" % [bk.evre, bk.agirlik, bk.kilit.x, bk.kilit.z, A.x, A.y, A.z, U.x, U.y, U.z, topuk, uc])
		if OS.get_cmdline_user_args().has("--neden") and faz.begins_with("fren") and (topuk or uc):
			var bk = oyuncu.kilit.bacaklar[0 if yan == "L" else 1]
			print("F ", yan, " evre=%d A=(%.3f %.3f) U.y=%.3f dusus=%.3f w=%.2f v=%.2f" % [bk.evre, A.x, A.y, U.y, oyuncu.kilit._dusus, bk.agirlik, oyuncu.hiz.length()])
		if (topuk or uc) and not iz["adim"]:
			iz = {"adim": true, "faz": faz + ("_ivme" if hizlaniyor else ""), "azami": 0.0, "t0": null, "u0": null}
		if iz["adim"]:
			if topuk:
				if iz["t0"] == null: iz["t0"] = Vector2(A.x, A.z)
				iz["azami"] = maxf(iz["azami"], Vector2(A.x, A.z).distance_to(iz["t0"]))
			elif uc:
				if iz["u0"] == null: iz["u0"] = Vector2(U.x, U.z)
				iz["azami"] = maxf(iz["azami"], Vector2(U.x, U.z).distance_to(iz["u0"]))
			else:
				iz["adim"] = false
				var f: String = iz["faz"]
				if not sonuc.has(f): sonuc[f] = []
				sonuc[f].append(iz["azami"])
				if OS.get_cmdline_user_args().has("--dok") and f.begins_with("capraz"): print("adim ", yan, " %.1f cm" % (iz["azami"] * 100.0), " hiz %.2f" % oyuncu.hiz.length())
		izler[yan] = iz
