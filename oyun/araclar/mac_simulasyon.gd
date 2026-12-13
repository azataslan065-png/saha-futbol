# Yapay zekâya karşı tam maç simülasyonu (istem §10): iki takımı da yapay zekâ oynar, görüntü yok, hızlandırılmış.
#   godot --headless --fixed-fps 60 --path . -s araclar/mac_simulasyon.gd -- --oyna [dakika_sn]
# Rapor: pas, isabetli pas, şut, isabetli şut, kurtarış, gol, faul, kart, ofsayt, korner, topa sahip olma.
extends SceneTree
func _initialize():
	var a := OS.get_cmdline_user_args()
	var dk_sn := float(a[a.size() - 1]) if a.size() > 1 and a[a.size() - 1].is_valid_float() else 1.0
	create_timer(3600).timeout.connect(func(): quit(1))
	var ana: Node3D = load("res://ana.tscn").instantiate()
	ana.set_meta("yapay_ev", true)
	root.add_child(ana)
	await process_frame
	var mac = ana.mac
	if mac == null: print("mac yok"); quit(1); return
	mac.SURE_DAKIKA_SN = dk_sn
	mac._pas_teshis = {"_": 0}
	if a.has("--ters"): mac.ters = true; mac.baslama_vurusu(1)
	var kare := 0
	var yari := {1: [0, 0], 2: [0, 0]}
	while mac.durum != "bitti" and kare < 60 * 60 * 200:
		await physics_frame
		kare += 1
		if mac.surucu: yari[mac.devre][0 if mac._takim(mac.surucu) == 1 else 1] += 1
		if kare % 30 == 0 and mac.surucu and mac.durum == "oyun":
			var tt: int = mac._takim(mac.surucu)
			for i in [9, 10]:
				var f = mac.takim[tt][i]
				mac._pas_teshis["ornek"] = mac._pas_teshis.get("ornek", 0) + 1
				if mac._ofsayt_konumu(f): mac._pas_teshis["forvet_ofsaytta"] = mac._pas_teshis.get("forvet_ofsaytta", 0) + 1
	var r := []
	r.append("Tam maç simülasyonu (1 oyun dakikası = %.1f sn, %d kare)" % [dk_sn, kare])
	r.append("Skor: EV %d - %d DEP" % [mac.skor[1], mac.skor[-1]])
	r.append("Pas teşhisi: %s" % str(mac._pas_teshis))
	var top_h: float = mac.ist[1]["hakimiyet"] + mac.ist[-1]["hakimiyet"]
	for k in ["pas", "pas_isabet", "sut", "isabetli", "kurtaris", "gol", "faul", "sari", "kirmizi", "ofsayt", "korner"]:
		r.append("%-11s EV %3d   DEP %3d" % [k, mac.ist[1][k], mac.ist[-1][k]])
	r.append("hakimiyet   EV %3d%%  DEP %3d%%" % [int(100.0 * mac.ist[1]["hakimiyet"] / maxf(top_h, 1.0)), int(100.0 * mac.ist[-1]["hakimiyet"] / maxf(top_h, 1.0))])
	r.append("1. devre sahiplik EV/DEP kare: %s · 2. devre: %s" % [yari[1], yari[2]])
	r.append("Olaylar:")
	for o in mac.olaylar: r.append("  %d' %s %s %s" % [o[0], o[1], {1: "EV", -1: "DEP", 0: ""}[o[2]], o[3]])
	print("\n".join(r))
	var f := FileAccess.open("res://araclar/raporlar/mac_simulasyonu.txt", FileAccess.WRITE); f.store_string("\n".join(r) + "\n"); f.close()
	quit()
