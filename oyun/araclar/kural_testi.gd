# Kural testi: taç elle (ŞUT'a basılsa bile ayakla vuruş yok, top baş üstünden, ≤14 m/sn), taçtan doğrudan gol olmaz,
# geri pas: takım arkadaşının pasını kaleci elle almaz.
#   godot --headless --fixed-fps 60 --path . -s araclar/kural_testi.gd -- --oyna
extends SceneTree
func _initialize():
	create_timer(120).timeout.connect(func(): quit(1))
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.mac = {"tur": "serbest", "hava": "gunesli", "saat": "gunduz", "rakip_adi": "DEP"}
	var a: Node3D = load("res://ana.tscn").instantiate(); root.add_child(a)
	for i in 30: await physics_frame
	var m = a.mac; var d = a.dokunmatik
	m.bekle = false
	for i in 30: await physics_frame
	# 1) taç: kullanıcı ŞUT'a basar
	m._duran_baslat("tac", 1, Vector3(5, 0, 34.3))
	var hz_n := 0
	while m.duran.has("hz") and hz_n < 900: await physics_frame; hz_n += 1      # vurucu topu getirip yerleşir (hazırlık)
	for i in 70: await physics_frame
	var y0: float = m.top.position.y
	d._bas("sut"); for i in 20: await physics_frame
	d._birak("sut")
	var ilk := Vector3.ZERO; var en_yuk := 0.0
	for i in 40:
		await physics_frame
		if ilk == Vector3.ZERO and m.top.hiz.length() > 1.0: ilk = m.top.hiz
		en_yuk = maxf(en_yuk, m.top.position.y)
	print("KURAL: taç bekleyişte top yüksekliği=%.2f · atış hızı yatay=%.1f dikey=%.1f · son şut türü='%s' · ŞUT sayısı=%d" % [y0, Vector2(ilk.x, ilk.z).length(), ilk.y, m.son_sut_tur, m.ist[1].sut])
	# 2) taçtan doğrudan gol: atan işaretliyken top kaleye girer
	var atan = m.takim[1][7]
	m.durum = "oyun"; m._tac_atan = atan; m._son_dokunan = atan; m.surucu = null
	var skor0: int = m.skor[1]
	m.top.position = Vector3(m.hy(1) * 53.0, 1.0, 0.0); m.top.vur(Vector3(m.hy(1) * 5.0, 0, 0))
	for i in 5: await physics_frame
	print("KURAL: taçtan doğrudan kaleye → gol sayıldı=%s · sonraki durum=%s/%s" % [m.skor[1] != skor0, m.durum, m.duran.get("tur", "")])
	# 3) geri pas: arkadaş pası kaleciye
	m.durum = "oyun"; m.bekle = false; m.kaleci_elde = null; m._tac_atan = null
	var kl = m.takim[1][0]; var sv = m.takim[1][3]
	var kx: float = -m.hy(1) * 49.0
	kl.position = Vector3(kx, 0, 0); sv.position = Vector3(kx + m.hy(1) * 12.0, 0, 0)
	m.top.position = sv.position + Vector3(-m.hy(1) * 0.7, 0.11, 0); m.top.vur(Vector3.ZERO); m._al(sv)
	m._pas(sv, (kl.position - sv.position).normalized(), "yer")
	var tuttu := false
	for i in 150:
		await physics_frame
		if m.kaleci_elde == kl: tuttu = true
	print("KURAL: geri pas → kaleci elle tuttu=%s (beklenen false) · top kalecide=%s" % [tuttu, m.surucu == kl])
	quit()
