# Tören görüntüleri: tünelden çıkış, diziliş, selamlaşma, dağılış; devre arası gidiş/dönüş; maç sonu tepkileri
# Çalıştırma: xvfb … -s araclar/toren_goruntu.gd -- --oyna --toren [--hizli] <klasör>
extends SceneTree
var k := ""
func _kaydet(ad: String):
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(k + "/" + ad + ".jpg", 0.85)
	print("KARE ", ad)
func _bekle_asama(a: Node3D, asama: String, sn: float):
	var n := 0
	while not (a.toren.asama == asama and a.toren.t >= sn):
		await physics_frame; n += 1
		if n > 60 * 60: print("ZAMAN AŞIMI ", asama); return
func _initialize():
	create_timer(900).timeout.connect(func(): quit(1))
	k = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().size() - 1]
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "ilk_giris": false, "sl": 2500, "son_odul": ""}
	ayar.mac = {"tur": "serbest", "hava": "gunesli", "saat": "gunduz", "rakip_adi": "Fehimspor FK"}
	ayar.tekrarlar = false
	var a: Node3D = load("res://ana.tscn").instantiate(); root.add_child(a)
	await physics_frame
	print("asama ", a.toren.asama)
	var hizli := OS.get_cmdline_user_args().has("--hizli")
	for x in ([] if hizli else [["tunel", 3.0, "1_tunel"], ["tunel", 9.0, "2_tunel_cikis"], ["dizilis", 2.5, "3_dizilis"], ["selam", 4.0, "4_selam"], ["dagil", 2.0, "5_dagil"]]):
		await _bekle_asama(a, x[0], x[1]); await _kaydet(x[2])
	if hizli: await _bekle_asama(a, "tunel", 6.0); await _kaydet("1_tunel"); a.toren.atla()
	while a.toren.calisiyor(): await physics_frame
	print("mac durum ", a.mac.durum, " hakem ", a.hakemler.orta.position)
	for i in 240: await physics_frame
	await _kaydet("6_mac_hakem")
	# devre arası
	a.mac.sure = a.mac.SURE_DAKIKA_SN * 44.9; a.mac.uzatma[1] = 1
	a.mac.sure = a.mac.SURE_DAKIKA_SN * 46.5
	await _bekle_asama(a, "devre_git", 2.5); await _kaydet("7_devre_git")
	while a.toren.asama != "devre_bekle": await physics_frame
	print("menü açık ", a.menu.visible)
	a.menu.kapat()
	await _bekle_asama(a, "devre_don", 2.5); await _kaydet("8_devre_don")
	while a.toren.calisiyor(): await physics_frame
	for i in 10: await physics_frame
	print("2. yarı devre=", a.mac.devre, " durum=", a.mac.durum)
	# maç sonu
	a.mac.skor[1] = 2; a.mac.skor[-1] = 1
	a.mac.uzatma[2] = 1; a.mac.sure = a.mac.SURE_DAKIKA_SN * 46.5
	await _bekle_asama(a, "son", 3.5); await _kaydet("9_mac_sonu")
	await _bekle_asama(a, "son", 5.2); await _kaydet("10_mac_sonu_2")
	quit()
