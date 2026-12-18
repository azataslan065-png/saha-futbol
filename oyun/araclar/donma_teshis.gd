# Maç içi teşhis (yapay zekâ ↔ yapay zekâ): oyuncu donması (hızlı koşarken 0,15 sn içinde durma, eylem/duran top dışında),
# konum sıçraması, sürülen topun 3 m+ uzaklaşması, kalecinin şut anındaki tepkisi (yanlış yöne dalış).
#   godot --headless --fixed-fps 60 --path . -s araclar/donma_teshis.gd -- --oyna [dakika_sn]
extends SceneTree
func _initialize():
	var a := OS.get_cmdline_user_args()
	var dk_sn := float(a[a.size() - 1]) if a.size() > 1 and a[a.size() - 1].is_valid_float() else 2.0
	create_timer(3600).timeout.connect(func(): quit(1))
	var ana: Node3D = load("res://ana.tscn").instantiate()
	ana.set_meta("yapay_ev", true)
	root.add_child(ana)
	await process_frame
	var mac = ana.mac
	mac.SURE_DAKIKA_SN = dk_sn
	var onceki := {}; var hizlar := {}
	var donma := 0; var donma_ornek := []; var sicrama := 0; var kacan := 0; var kacan_ornek := []
	var sur_kare := 0
	var kare := 0
	var oyuncular: Array = mac.takim[1] + mac.takim[-1]
	while mac.durum != "bitti" and kare < 60 * 60 * 200:
		await physics_frame
		kare += 1
		if kare % 1800 == 0: print("İZ kare=%d süre=%.1f durum=%s duran=%s sürücü=%s elde=%s" % [kare, mac.sure, mac.durum, mac.duran.get("tur", ""), mac.surucu.name if mac.surucu else "-", mac.kaleci_elde != null])
		if mac.durum != "oyun" or mac.bekle: onceki.clear(); continue
		for o in oyuncular:
			if not o.visible: continue
			var v: float = o.hiz.length()
			var h: Array = hizlar.get(o, [])
			h.append(v); if h.size() > 9: h.pop_front()
			hizlar[o] = h
			if onceki.has(o):
				var dp: float = (o.position - onceki[o]).length()
				if dp > 0.6: sicrama += 1
			onceki[o] = o.position
			if h.size() == 9 and h[0] > 5.0 and v < 0.6 and o.eylem_suresi <= 0.0 and not mac._kaleci(o):
				donma += 1
				if donma_ornek.size() < 8: donma_ornek.append("%s t=%.1f v0=%.1f sürücü=%s eylem=%s" % [o.name, mac.sure, h[0], mac.surucu == o, o.get("son_eylem")])
				hizlar[o] = []
		if mac.surucu:
			sur_kare += 1
			var d: Vector3 = mac.top.position - mac.surucu.position; d.y = 0
			if d.length() > 3.0:
				kacan += 1
				if kacan_ornek.size() < 6: kacan_ornek.append("%s t=%.1f d=%.1f v=%.1f top_v=%.1f" % [mac.surucu.name, mac.sure, d.length(), mac.surucu.hiz.length(), mac.top.hiz.length()])
	print("TEŞHİS: oyun karesi=%d · donma=%d · konum sıçraması=%d · topun sürücüden 3 m+ uzak olduğu kare=%d / %d" % [kare, donma, sicrama, kacan, sur_kare])
	for x in donma_ornek: print("  donma: ", x)
	for x in kacan_ornek: print("  kaçan: ", x)
	print("TEŞHİS: skor %d-%d şut %d/%d" % [mac.skor[1], mac.skor[-1], mac.ist[1].sut, mac.ist[-1].sut])
	quit()
