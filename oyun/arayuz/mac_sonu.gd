# Maç sonu ekranı (istem §7.8): skor, goller (dakika + soyadı), kartlar, istatistik çubukları, maçın adamı,
# kazanılan SL; "Golleri izle", "Tekrar oyna", "Ana menü". Lig maçıysa sonuç cihazdaki tabloya işlenir ve
# çevrimiçiyken test/lig/sonuclar'a gönderilir.
class_name MacSonu
extends Control

var ana: Node3D
var _panel: PanelContainer

func goster(a: Node3D):
	ana = a
	var m: Mac = ana.mac
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var arka := ColorRect.new(); arka.color = Color(0.02, 0.03, 0.05, 0.82); add_child(arka)
	arka.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel = Tema.panel(); add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for k in ["left", "right"]: _panel.offset_left = 90; _panel.offset_right = -90
	_panel.offset_top = 30; _panel.offset_bottom = -30
	var kay := ScrollContainer.new(); kay.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; _panel.add_child(kay)
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 10)
	kay.add_child(v)
	var ust := Tema.etiket("MAÇ SONU", 26, Tema.SOLUK); ust.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(ust)
	# skor
	var sk := HBoxContainer.new(); sk.alignment = BoxContainer.ALIGNMENT_CENTER; sk.add_theme_constant_override("separation", 40)
	var ev_ad: String = ana.takim_adi(1); var dep_ad: String = ana.takim_adi(-1)
	sk.add_child(Tema.etiket(ev_ad, 34)); sk.add_child(Tema.etiket("%d  –  %d" % [m.skor[1], m.skor[-1]], 56, Tema.VURGU)); sk.add_child(Tema.etiket(dep_ad, 34))
	v.add_child(sk)
	# goller ve kartlar (iki sütun)
	var gk := HBoxContainer.new(); gk.add_theme_constant_override("separation", 30); v.add_child(gk)
	for t in [1, -1]:
		var s := VBoxContainer.new(); s.size_flags_horizontal = Control.SIZE_EXPAND_FILL; gk.add_child(s)
		for o in m.olaylar:
			if o[2] != t: continue
			var simge: String = {"gol": "⚽", "sari": "🟨", "kirmizi": "🟥", "ikinci_sari": "🟨🟥"}.get(o[1], "")
			if simge == "": continue
			var l := Tema.etiket("%s  %d'  %s" % [simge, o[0], o[3]], 22)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if t == 1 else HORIZONTAL_ALIGNMENT_LEFT
			s.add_child(l)
	# istatistikler
	var top_hak: int = maxi(1, m.ist[1].hakimiyet + m.ist[-1].hakimiyet)
	var satirlar := [
		["Topla oynama", roundi(100.0 * m.ist[1].hakimiyet / top_hak), roundi(100.0 * m.ist[-1].hakimiyet / top_hak), "%"],
		["Şut", m.ist[1].sut, m.ist[-1].sut, ""], ["İsabetli şut", m.ist[1].isabetli, m.ist[-1].isabetli, ""],
		["Pas", m.ist[1].pas, m.ist[-1].pas, ""],
		["Pas isabeti", _yuzde(m.ist[1]), _yuzde(m.ist[-1]), "%"],
		["Kurtarış", m.ist[1].kurtaris, m.ist[-1].kurtaris, ""], ["Korner", m.ist[1].korner, m.ist[-1].korner, ""],
		["Faul", m.ist[1].faul, m.ist[-1].faul, ""], ["Ofsayt", m.ist[1].ofsayt, m.ist[-1].ofsayt, ""],
		["Sarı kart", m.ist[1].sari, m.ist[-1].sari, ""], ["Kırmızı kart", m.ist[1].kirmizi, m.ist[-1].kirmizi, ""]]
	for r in satirlar: v.add_child(_cubuk(r[0], r[1], r[2], r[3]))
	# maçın adamı + ödül
	var adam := _macin_adami(m)
	v.add_child(Tema.etiket("Maçın adamı: %s" % adam, 26, Tema.VURGU))
	var odul := _odul(m)
	v.add_child(Tema.etiket("Kazanılan: +%d SL  (bakiye %d SL)" % [odul, int(Ayar.profil.sl)], 24, Tema.YESIL))
	if Ayar.mac.get("tur", "") == "lig": _lig_isle(m)
	# düğmeler
	var d := HBoxContainer.new(); d.add_theme_constant_override("separation", 12); v.add_child(d)
	for b in [["Golleri izle", _golleri_izle, false], ["Tekrar oyna", func(): get_tree().paused = false; get_tree().reload_current_scene(), false],
			["Ana menü", func(): ana.ust_menu(), true]]:
		var x := Tema.dugme(b[0], b[1], b[2]); x.size_flags_horizontal = Control.SIZE_EXPAND_FILL; d.add_child(x)
	if ana.tekrar.klipler.is_empty(): d.get_child(0).disabled = true

func _yuzde(s: Dictionary) -> int: return roundi(100.0 * s.pas_isabet / maxi(1, s.pas))

func _cubuk(ad: String, a: int, b: int, ek: String) -> Control:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14)
	var la := Tema.etiket("%d%s" % [a, ek], 22); la.custom_minimum_size.x = 80; la.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(la)
	var orta := VBoxContainer.new(); orta.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(orta)
	var e := Tema.etiket(ad, 18, Tema.SOLUK); e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; orta.add_child(e)
	var bar := HBoxContainer.new(); bar.add_theme_constant_override("separation", 4); bar.custom_minimum_size.y = 10; orta.add_child(bar)
	var top_d := maxf(1.0, a + b)
	for x in [[a, Color(0.82, 0.08, 0.1)], [b, Color(0.1, 0.35, 0.9)]]:
		var r := ColorRect.new(); r.color = x[1]; r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.size_flags_stretch_ratio = maxf(0.02, x[0] / top_d); r.custom_minimum_size.y = 10; bar.add_child(r)
	var lb := Tema.etiket("%d%s" % [b, ek], 22); lb.custom_minimum_size.x = 80; h.add_child(lb)
	return h

func _macin_adami(m: Mac) -> String:
	# gol 3 puan, kurtarış (kaleci) 1 puan; kazanan takıma +1
	var puan := {}
	for o in m.olaylar:
		if o[1] == "gol" and o[3] != "": puan[o[3]] = puan.get(o[3], 0.0) + 3.0
	var kazanan := 1 if m.skor[1] > m.skor[-1] else (-1 if m.skor[-1] > m.skor[1] else 0)
	for t in [1, -1]:
		var k: Futbolcu = m.takim[t][0]
		var soy: String = k.bilgi.get("soyad", "")
		puan[soy] = puan.get(soy, 0.0) + m.ist[t].kurtaris * 0.8 + (1.0 if t == kazanan else 0.0)
	var en := ""; var ep := -1.0
	for k in puan: if puan[k] > ep: ep = puan[k]; en = k
	return en if en != "" else "—"

func _odul(m: Mac) -> int:
	var s := 150
	if m.skor[1] > m.skor[-1]: s = 300
	elif m.skor[1] < m.skor[-1]: s = 50
	s += m.skor[1] * 20
	Ayar.profil.sl = int(Ayar.profil.sl) + s; Ayar.kaydet()
	return s

func _lig_isle(m: Mac):
	var yol := "user://lig_tablo.json"
	var tablo: Array = []
	if FileAccess.file_exists(yol):
		var j = JSON.parse_string(FileAccess.get_file_as_string(yol))
		if j is Array: tablo = j
	if tablo.is_empty():
		tablo = [["Azatspor FK", 0, 0, 0, 0], ["Fehimspor FK", 0, 0, 0, 0], ["Mazlumspor FK", 0, 0, 0, 0], ["Naimspor FK", 0, 0, 0, 0]]
	for t in [1, -1]:
		var ad: String = ana.takim_adi(t)
		var r: Array = []
		for x in tablo: if x[0] == ad: r = x
		if r.is_empty(): r = [ad, 0, 0, 0, 0]; tablo.append(r)
		var a: int = m.skor[t]; var y: int = m.skor[-t]
		r[1] = int(r[1]) + 1; r[2] = int(r[2]) + a; r[3] = int(r[3]) + a - y
		r[4] = int(r[4]) + (3 if a > y else (1 if a == y else 0))
	tablo.sort_custom(func(x, z): return x[4] > z[4] or (x[4] == z[4] and x[3] > z[3]))
	var f := FileAccess.open(yol, FileAccess.WRITE); f.store_string(JSON.stringify(tablo))
	Sunucu.yaz("lig/sonuclar/%d" % Time.get_unix_time_from_system(), {"ev": ana.takim_adi(1), "dep": ana.takim_adi(-1),
		"skor": [m.skor[1], m.skor[-1]], "olaylar": m.olaylar.filter(func(o): return o[1] in ["gol", "sari", "kirmizi", "ikinci_sari"])})

func _golleri_izle():
	visible = false
	for k in ana.tekrar.klipler:
		await ana.tekrar.oynat(k.kareler, [["yayin", 1.0], ["kale", 0.5]], "%d'  %s" % [k.dakika, k.yazi])
	visible = true
