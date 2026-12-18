# Antrenman modlarını sanal oyuncuyla (dokunmatik girişi taklit) baştan sona oynatır; her mod için deneme/puan/süre ve
# betik hatası olup olmadığını yazar.
#   godot --headless --fixed-fps 60 --path . -s araclar/antrenman_testi.gd -- --oyna [mod]
extends SceneTree

const MODLAR := ["kontrol", "sut_hareketli", "sut", "serbest_vurus", "korner", "penalti", "penalti_kurtarma", "kafa",
	"savunma", "pas", "surme", "kapi_avi", "hizli_surme", "topu_koru", "serbest_antrenman"]

var ana
var _tus := {}          # ad → kalan basılı süre

func _initialize():
	create_timer(3000).timeout.connect(func(): quit(1))
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil["ilk_giris"] = false
	var args := OS.get_cmdline_user_args()
	var liste: Array = MODLAR.filter(func(m): return args.has(m))
	if liste.is_empty(): liste = MODLAR
	for m in liste:
		ayar.mac = {"tur": "antrenman", "mod": m, "hava": "gunesli", "saat": "gunduz"}
		ana = load("res://ana.tscn").instantiate(); root.add_child(ana)
		await physics_frame; await physics_frame
		var a = ana.antrenman
		var t := 0.0
		var sinir := 60.0 if m == "serbest_antrenman" else 420.0
		while not a.bitti and t < sinir:
			_bot(m, a)
			await physics_frame
			t += 1.0 / 60.0
		if m == "kontrol": print("  adım=", a._adim, " değer=", a._adim_deger, " durum=", ana.mac.durum, " şut=", ana.mac.ist[1].sut, " pas_is=", ana.mac.ist[1].pas_isabet)
		if m in ["korner", "kafa"]: print("  şut=", ana.mac.ist[1].sut, " isabetli=", ana.mac.ist[1].isabetli)
		print("MOD %-18s bitti=%s deneme=%d puan=%d süre=%.1f oyun_sn=%.0f  %s" % [m, a.bitti, a.deneme, a.puan, a.sure, t, a.AD.get(m, m)])
		ana.queue_free()
		for o in root.get_children():
			if o is CanvasLayer: o.queue_free()
		await process_frame; await process_frame
	quit()

func _bas(ad: String, s: float):
	var g = ana.dokunmatik
	if _tus.has(ad): return
	g._bas(ad); _tus[ad] = s

func _tuslari_isle():
	var g = ana.dokunmatik
	for ad in _tus.keys():
		_tus[ad] -= 1.0 / 60.0
		g.sure[ad] = g.sure.get(ad, 0.0) + 1.0 / 60.0
		if _tus[ad] <= 0.0: g._birak(ad); _tus.erase(ad)

func _yon_dunya(w: Vector3) -> Vector2:
	return Vector2(w.x, w.z).normalized() if w.length() > 0.01 else Vector2.ZERO

func _bot(m: String, a):
	var mac = ana.mac; var g = ana.dokunmatik
	_tuslari_isle()
	var k = mac.kontrol
	var kx: float = mac.hy(1) * 52.5
	g.yon = Vector2.ZERO
	if k == null:
		if m == "penalti_kurtarma" and mac.durum == "oyun" and a._vurus_sonra < 0.0 and randf() < 0.2:
			g.yon = Vector2(0, [-1.0, 1.0, 0.0][randi() % 3]); _bas("pas", 0.1)
		return
	var toplu: bool = mac.surucu == k or (mac.durum == "duran" and mac.duran.get("vurucu") == k)
	match m:
		"kontrol":
			var ad: String = a.KONTROL_ADIM[a._adim][0]
			match ad:
				"yuru": g.yon = Vector2(0.5, 0)
				"kos": g.yon = Vector2(1, 0); _bas("kos", 1.5)
				"pas": if toplu: g.yon = _yon_dunya(mac.takim[1][5].position - k.position); _bas("pas", 0.1)
				"calim":
					var faz := int(a._deneme_t * 1.5) % 2
					g.yon = Vector2(1, 0) if faz == 0 else Vector2(-1, 0)
				"sut": if toplu: g.yon = Vector2(mac.hy(1), 0); _bas("sut", 0.4)
				"asirt": if toplu: g.yon = Vector2(mac.hy(1), 0); _bas("kos", 0.6); _bas("sut", 0.3)
				"duran": if toplu and mac.duran.get("sure", 0.0) > 0.5: _bas("sut", 0.5)
		"sut", "sut_hareketli", "serbest_vurus", "penalti":
			if toplu and (mac.durum == "duran" and mac.duran.get("sure", 0.0) > 0.5 or mac.durum == "oyun"):
				g.yon = Vector2(mac.hy(1), randf_range(-0.6, 0.6)); _bas("sut", 0.45)
			elif mac.surucu == null and mac.top.hiz.length() > 1.0:
				g.yon = _yon_dunya(mac.top.position - k.position)
		"korner":
			if toplu and mac.durum == "duran" and mac.duran.get("sure", 0.0) > 0.5: _bas("orta", 0.3)
			elif toplu and mac.durum == "oyun": g.yon = Vector2(mac.hy(1), 0); _bas("sut", 0.4)
		"kafa":
			var tp: Vector3 = mac.top.tahmin(0.5) - k.position; tp.y = 0
			if tp.length() > 1.0 and tp.length() < 5.0: g.yon = _yon_dunya(tp) * 0.5
		"savunma":
			g.yon = _yon_dunya(mac.top.position - k.position); _bas("pas", 0.5)
		"pas":
			if toplu: g.yon = _yon_dunya(Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))); _bas("pas", 0.1)
		"surme":
			var i: int = a._koni_i
			if i < a._koniler.size():
				var kn: Vector3 = a._koniler[i].position
				var hedef := kn + Vector3(1.0, 0, 2.2 if i % 2 == 0 else -2.2)
				g.yon = _yon_dunya(hedef - k.position) * 0.75
		"kapi_avi":
			var kp: Array = a._kapilar[a._kapi_i]
			var n: Vector3 = kp[2]
			var c0: Vector3 = kp[0]; var on: Vector3 = c0 - n * 1.5; var arka: Vector3 = c0 + n * 2.0
			var hedef: Vector3 = on if (k.position - c0).dot(n) < -1.0 and (k.position - on).length() > 1.2 else arka
			g.yon = _yon_dunya(hedef - k.position) * 0.7
		"hizli_surme":
			g.yon = Vector2(1, 0); _bas("kos", 0.5)
		"topu_koru":
			var kac := Vector3.ZERO
			for r in [mac.takim[-1][6], mac.takim[-1][7]]:
				var d: Vector3 = k.position - r.position; d.y = 0
				kac += d.normalized() / maxf(d.length(), 1.0)
			kac -= k.position * 0.02
			g.yon = _yon_dunya(kac) * 0.8
