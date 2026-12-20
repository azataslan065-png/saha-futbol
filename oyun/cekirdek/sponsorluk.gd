# Sponsor sözleşmeleri (istem §6.3). Admin Paneli → SAHA FUTBOL → Sponsorlar: ad, tür (forma / stadyum), logo adresi,
# LED yazısı ve rengi, maç başına ödeme, süre (maç), hedef (galibiyet / gol / maç / gol yemeden maç), hedef sayısı, prim,
# oyuncu adı (boşsa herkese). Kullanıcı aynı anda 1 forma ve 2 stadyum sponsoru taşır. Forma sponsorunun logosu formanın
# göğsünde, stadyum sponsorları LED panolarda görünür. Hedef tutunca prim hesaba geçer; süre bitince yer boşalır.
class_name Sponsorluk
extends RefCounted

const HEDEF_ADI := {"galibiyet": "galibiyet", "gol": "gol", "mac": "maç", "gol_yemeden": "gol yemeden maç"}

static func aktif() -> Dictionary:
	var a = Ayar.profil.get("sponsorluk")
	if not (a is Dictionary):
		a = {"forma": {}, "stadyum": []}
		var eski: Dictionary = Ayar.profil.get("sponsor", {})            # eski tek sponsor → forma sponsoru
		if not eski.is_empty(): a.forma = _eski(eski)
		Ayar.profil["sponsorluk"] = a; Ayar.profil.erase("sponsor")
	if not (a.get("forma") is Dictionary): a["forma"] = {}
	if not (a.get("stadyum") is Array): a["stadyum"] = []
	if not a.forma.is_empty(): a.forma = _tam(a.forma)
	a.stadyum = (a.stadyum as Array).filter(func(x): return x is Dictionary).map(func(x): return _tam(x))
	_panelle_esitle(a)
	return a

# Yöneticinin değişiklikleri aktif sözleşmelere de geçer (önceden sözleşme kabul anındaki kopyası olarak donuyordu: LED yazısı,
# logo, ücret, hedef değişse ya da sponsor kapatılıp silinse bile eski haliyle sürüyordu). Kalan maç ve hedef ilerlemesi korunur.
# Panel listesi yüklenmemişse (çevrim dışı, ilk açılış) dokunulmaz.
static func _panelle_esitle(a: Dictionary):
	if not Ortak.ayarlar.has("t"): return
	var ham = Ortak.ayarlar.get("sponsorlar", [])
	if ham is Dictionary: ham = ham.values()
	if not (ham is Array): ham = []
	var ben := str(Ayar.profil.get("ad", "")).strip_edges().to_lower()
	var bul := func(s: Dictionary):
		for x in ham:
			if x is Dictionary and str(x.get("ad", "")).strip_edges().to_lower() == str(s.ad).strip_edges().to_lower(): return x
		return null
	# Yönetim Paneli → Sözleşme sonlandır: sponsor adı (+ oyuncu adı; boşsa herkes) eşleşen sözleşme biter
	var iptal = Ortak.ayarlar.get("sponsor_iptal", [])
	if iptal is Dictionary: iptal = iptal.values()
	if not (iptal is Array): iptal = []
	var iptal_mi := func(s: Dictionary) -> bool:
		for x in iptal:
			if not (x is Dictionary) or x.get("acik", true) == false: continue
			if str(x.get("sponsor", "")).strip_edges().to_lower() != str(s.ad).strip_edges().to_lower(): continue
			var o := str(x.get("oyuncu", "")).strip_edges().to_lower()
			if o == "" or o == ben: return true
		return false
	var guncel := func(s: Dictionary):        # null = sözleşme biter
		if iptal_mi.call(s): return null
		var x = bul.call(s)
		if x == null or x.get("acik", true) == false: return null
		var hedef := str(x.get("oyuncu", "")).strip_edges().to_lower()
		if hedef != "" and hedef != ben: return null
		var n := _panel_kaydi(x, hedef != "")
		if n.tur != s.tur: return null                  # türü değişti (forma ↔ stadyum): yeni teklif olarak gelir
		for k in ["led", "ucret", "renk", "logo", "hedef", "hedef_sayi", "prim"]: s[k] = n[k]
		if int(n.sure) != int(s.sure): s.kalan = mini(int(s.kalan), int(n.sure)); s.sure = n.sure
		return s
	var degisti := false
	if not a.forma.is_empty():
		var f = guncel.call(a.forma.duplicate())
		if f == null: a.forma = {}; degisti = true
		elif f != a.forma: a.forma = f; degisti = true
	var st := []
	for s in a.stadyum:
		var g = guncel.call(s.duplicate())
		if g != null: st.append(g)
		if g != s: degisti = true
	a.stadyum = st
	if degisti: Ayar.profil["sponsorluk"] = a; Ayar.kaydet()

static func _iptalde(s: Dictionary) -> bool:
	var iptal = Ortak.ayarlar.get("sponsor_iptal", [])
	if iptal is Dictionary: iptal = iptal.values()
	if not (iptal is Array): return false
	var ben := str(Ayar.profil.get("ad", "")).strip_edges().to_lower()
	for x in iptal:
		if not (x is Dictionary) or x.get("acik", true) == false: continue
		if str(x.get("sponsor", "")).strip_edges().to_lower() != str(s.ad).strip_edges().to_lower(): continue
		var o := str(x.get("oyuncu", "")).strip_edges().to_lower()
		if o == "" or o == ben: return true
	return false

static func _panel_kaydi(x: Dictionary, ozel: bool) -> Dictionary:
	return {"ad": str(x.ad), "led": str(x.get("led", x.ad)).to_upper(), "ucret": int(x.get("ucret", 100)),
		"sure": maxi(1, int(x.get("sure", 10))), "renk": str(x.get("renk", "#ffd21a")), "ozel": ozel,
		"tur": "stadyum" if str(x.get("tur", "forma")) == "stadyum" else "forma", "logo": str(x.get("logo", "")).strip_edges().get_slice("#", 0),
		"hedef": str(x.get("hedef", "")), "hedef_sayi": maxi(0, int(x.get("hedef_sayi", 0))), "prim": maxi(0, int(x.get("prim", 0)))}

# Kayıtta eksik alan kalmasın (eski sürüm / bozuk veri): her sözleşme aynı anahtarları taşır
static func _tam(s: Dictionary) -> Dictionary:
	var v := {"ad": "Sponsor", "led": "", "ucret": 0, "sure": 1, "kalan": 0, "renk": "#ffd21a", "tur": "forma", "logo": "",
		"hedef": "", "hedef_sayi": 0, "prim": 0, "ilerleme": 0, "tamam": false, "ozel": false}
	for k in v:
		if not s.has(k) or s[k] == null: s[k] = v[k]
	if str(s.led) == "": s.led = str(s.ad).to_upper()
	return s

static func _eski(e: Dictionary) -> Dictionary:
	var d := e.duplicate(); d["tur"] = "forma"; d["ilerleme"] = 0; return d

static func teklifler() -> Array:
	var ham = Ortak.ayar("sponsorlar", null)
	if ham is Dictionary: ham = ham.values()
	var l := []
	if not (ham is Array): return l
	var ben := str(Ayar.profil.get("ad", "")).strip_edges().to_lower()
	var a := aktif()
	var var_olan := [str(a.forma.get("ad", ""))] + (a.stadyum as Array).map(func(x): return str(x.get("ad", "")))
	for x in ham:
		if not (x is Dictionary) or str(x.get("ad", "")) == "" or x.get("acik", true) == false: continue
		var hedef := str(x.get("oyuncu", "")).strip_edges().to_lower()
		if hedef != "" and hedef != ben: continue
		if str(x.ad) in var_olan: continue
		var k := _panel_kaydi(x, hedef != "")
		if _iptalde(k): continue                     # bu oyuncu için sonlandırılmış sponsor yeniden teklif olarak gelmez
		l.append(k)
	return l

static func kabul(t: Dictionary) -> String:
	var a := aktif()
	var s := t.duplicate(); s["kalan"] = int(t.sure); s["ilerleme"] = 0; s["tamam"] = false
	if t.tur == "forma":
		if not a.forma.is_empty(): return "Önce şimdiki forma sponsorunun sözleşmesini bitir."
		a.forma = s
	else:
		if (a.stadyum as Array).size() >= 2: return "İki stadyum sponsoru dolu. Önce birinin sözleşmesini bitir."
		a.stadyum.append(s)
	Ayar.profil["sponsorluk"] = a; Ayar.kaydet()
	return ""

static func bitir(ad: String):
	var a := aktif()
	if str(a.forma.get("ad", "")) == ad: a.forma = {}
	a.stadyum = (a.stadyum as Array).filter(func(x): return str(x.get("ad", "")) != ad)
	Ayar.profil["sponsorluk"] = a; Ayar.kaydet()

static func hepsi() -> Array:
	var a := aktif()
	return ([a.forma] if not a.forma.is_empty() else []) + a.stadyum

# Maç sonu: ödeme + hedef ilerlemesi + prim; [toplam SL, notlar]
static func mac_sonu(attik: int, yedik: int) -> Array:
	var a := aktif(); var toplam := 0; var notlar := []
	for s in hepsi():
		toplam += int(s.ucret)
		var art := 0
		match str(s.get("hedef", "")):
			"galibiyet": art = 1 if attik > yedik else 0
			"gol": art = attik
			"mac": art = 1
			"gol_yemeden": art = 1 if yedik == 0 else 0
		if int(s.get("hedef_sayi", 0)) > 0 and not s.get("tamam", false):
			s["ilerleme"] = mini(int(s.get("ilerleme", 0)) + art, int(s.hedef_sayi))
			if int(s.ilerleme) >= int(s.hedef_sayi):
				s["tamam"] = true; toplam += int(s.get("prim", 0))
				notlar.append("%s hedefi tuttu: +%d SL prim" % [s.ad, int(s.get("prim", 0))])
		s["kalan"] = int(s.kalan) - 1
	if not a.forma.is_empty() and int(a.forma.kalan) <= 0: notlar.append("%s sözleşmesi bitti" % a.forma.ad); a.forma = {}
	for s in (a.stadyum as Array).filter(func(x): return int(x.kalan) <= 0): notlar.append("%s sözleşmesi bitti" % s.ad)
	a.stadyum = (a.stadyum as Array).filter(func(x): return int(x.kalan) > 0)
	Ayar.profil["sponsorluk"] = a
	return [toplam, notlar]

# ── logo: ilk ihtiyaçta indirilir, user://sponsor/ altında saklanır ──
static func logo_yolu(url: String) -> String: return "user://sponsor/%s.img" % url.md5_text()

static func logo_doku(s: Dictionary) -> Texture2D:
	var url := str(s.get("logo", ""))
	if url == "" or not FileAccess.file_exists(logo_yolu(url)): return null
	var img := Image.new()
	var b := FileAccess.get_file_as_bytes(logo_yolu(url))
	var h := ERR_FILE_UNRECOGNIZED
	if b.size() > 8 and b[0] == 0x89 and b[1] == 0x50: h = img.load_png_from_buffer(b)
	elif b.size() > 3 and b[0] == 0xFF and b[1] == 0xD8: h = img.load_jpg_from_buffer(b)
	elif b.size() > 12 and b.slice(8, 12).get_string_from_ascii() == "WEBP": h = img.load_webp_from_buffer(b)
	if h != OK: return null
	return ImageTexture.create_from_image(img)

static func logolari_indir(ebeveyn: Node) -> void:
	DirAccess.make_dir_recursive_absolute("user://sponsor")
	for s in hepsi() + teklifler():
		var url := str(s.get("logo", ""))
		if url == "" or FileAccess.file_exists(logo_yolu(url)): continue
		var h := HTTPRequest.new(); ebeveyn.add_child(h); h.timeout = 20.0; h.download_file = logo_yolu(url)
		if h.request(url) == OK: await h.request_completed
		h.queue_free()
