# Saha Kupası finali: penaltı atışı, ödül töreni (madalya, kupa kaldırma, konfeti), lig sekmesinde kupa kartı
# Çalıştırma: xvfb … -s araclar/kupa_goruntu.gd -- --oyna --toren <klasör>
extends SceneTree
var k := ""
func _kaydet(ad: String):
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/" + ad + ".jpg", 0.85)
	print("KARE ", ad)
func _initialize():
	create_timer(900).timeout.connect(func(): quit(1))
	k = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "ilk_giris": false, "sl": 2500, "son_odul": ""}
	ayar.mac = {"tur": "kupa", "hava": "gunesli", "saat": "aksam", "izle": true, "ev_adi": "Fehimspor FK", "rakip_adi": "Naimspor FK", "kupa_id": "yok", "ev_sahibi": true, "final": true}
	ayar.tekrarlar = false
	var a: Node3D = load("res://ana.tscn").instantiate(); root.add_child(a)
	var m = a.mac
	for i in 5: await physics_frame
	if a.toren.calisiyor(): a.toren.atla()
	m.devre = 4; m.skor = {1: 2, -1: 2}
	m.penalti_atislari_baslat()
	var n := 0
	while not (m.durum == "duran" and not m.duran.has("hz")) and n < 1200: await physics_frame; n += 1
	for i in 20: await physics_frame
	await _kaydet("1_penalti")
	# atışları sonuçlandır: ev 4/5, dep 3/5 → bitiş
	m._ps.atis = {1: [true, true, false, true, true], -1: [true, false, true, false, true]}; m._ps.gol = {1: 4, -1: 3}
	m.durum = "penalti_ara"; m._ps.ara_t = 0.1
	n = 0
	while a.toren._son_asama != "odul" and n < 60 * 40: await physics_frame; n += 1
	print("ödül töreni ", a.toren._son_asama, " penaltı ", m.penalti)
	n = 0
	while a.toren._odul.get("i", 0) < 4 and n < 60 * 60: await physics_frame; n += 1
	for i in 50: await physics_frame
	await _kaydet("2_madalya")
	n = 0
	while not a.toren._odul.has("kalkti") and n < 60 * 90: await physics_frame; n += 1
	for i in 70: await physics_frame
	await _kaydet("3_kupa")
	quit()
