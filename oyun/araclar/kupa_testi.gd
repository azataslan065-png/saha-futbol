# Saha Kupası: kura/turlar, simülasyon, uzatma ve penaltı atışları (izleme modunda yapay zekâlar) — başsız
# Çalıştırma: godot --headless --fixed-fps 60 -s araclar/kupa_testi.gd -- --oyna --toren
extends SceneTree
func _initialize():
	create_timer(900).timeout.connect(func(): quit(1))
	await process_frame
	var ayar = root.get_node("Ayar")
	ayar.profil = {"ad": "AZAT", "kimlik": "", "google": false, "takim": "Azatspor FK", "ilk_giris": false, "sl": 2500, "son_odul": ""}
	var lig = load("res://cekirdek/lig.gd"); var kupa = load("res://cekirdek/kupa.gd")
	lig.yaz("sonuclar", {}); lig.yaz("bekleyen", {}); lig.yaz("kupa", {})
	var v = kupa.veri()
	print("KUPA turlar: ", v.turlar.map(func(t): return "%s(%d maç, %d bay)" % [t.ad, t.maclar.size(), t.get("bay", []).size()]))
	# kullanıcı 4. haftaya kadar oynamış olsun → ön eleme açılır
	var s := {}
	for f in lig.fikstur(): if int(f.hafta) <= 4 and (f.ev == "Azatspor FK" or f.dep == "Azatspor FK"): s[f.id] = {"ev": f.ev, "dep": f.dep, "skor": [1, 0]}
	lig.yaz("sonuclar", s)
	print("KUPA açık turlar: ", kupa.acik_turlar("Azatspor FK").size(), " sıradaki: ", kupa.siradaki("Azatspor FK"), " diğer: ", kupa.diger_maclar("Azatspor FK").size())
	var rng := RandomNumberGenerator.new(); rng.seed = 3
	for m in kupa.diger_maclar("Azatspor FK") + ([kupa.siradaki("Azatspor FK")] if not kupa.siradaki("Azatspor FK").is_empty() else []): print("  sim ", m.ev, "-", m.dep, " → ", kupa.simule_et(m, rng))
	v = kupa.veri()
	print("KUPA son 16 kurası: ", v.turlar[1].maclar.size(), " maç")
	# bütün turları simüle et (haftaları aç)
	for f in lig.fikstur(): if (f.ev == "Azatspor FK" or f.dep == "Azatspor FK"): s[f.id] = {"ev": f.ev, "dep": f.dep, "skor": [1, 0]}
	lig.yaz("sonuclar", s)
	for i in 6:
		for m in kupa.diger_maclar("Azatspor FK") + ([kupa.siradaki("Azatspor FK")] if not kupa.siradaki("Azatspor FK").is_empty() else []): kupa.simule_et(m, rng)
	print("KUPA şampiyon: ", kupa.sampiyon())
	# maçta uzatma + penaltılar (izleme modu: iki takım da yapay zekâ)
	ayar.mac = {"tur": "kupa", "hava": "gunesli", "saat": "gunduz", "izle": true, "ev_adi": "Fehimspor FK", "rakip_adi": "Naimspor FK", "kupa_id": "yok", "ev_sahibi": true, "final": true}
	var a: Node3D = load("res://ana.tscn").instantiate(); root.add_child(a)
	var mc = a.mac
	mc.SURE_DAKIKA_SN = 0.3
	if a.toren.calisiyor(): a.toren.atla()
	mc.devre = 2; mc.sure = mc.SURE_DAKIKA_SN * 43.0; mc.skor = {1: 1, -1: 1}
	var n := 0; var gordu := {}
	while mc.durum != "bitti" and n < 60 * 600:
		await physics_frame; n += 1
		mc.skor[1] = mini(mc.skor[1], 1); mc.skor[-1] = mini(mc.skor[-1], 1)     # uzatmada gol olmasın (penaltılara gitsin)
		var k := "%s/%d" % [mc.durum, mc.devre]
		if not gordu.has(k): gordu[k] = n / 60.0; print("  durum ", k, " t=%.1f" % (n / 60.0))
		if not mc._ps.is_empty() and mc._ps.atis[1].size() + mc._ps.atis[-1].size() != gordu.get("atis", -1):
			gordu["atis"] = mc._ps.atis[1].size() + mc._ps.atis[-1].size()
			print("  penaltı ", mc._ps.atis[1], " ", mc._ps.atis[-1])
	print("KUPA MAÇ sonu skor ", mc.skor, " penaltı ", mc.penalti, " süre %.0f sn" % (n / 60.0))
	for i in 60 * 30:
		await physics_frame
		if a.toren._son_asama == "odul" and not gordu.has("odul"): gordu["odul"] = 1; print("  ödül töreni başladı")
		if a.toren._son_asama == "bitti": print("  tören bitti"); break
	quit()
