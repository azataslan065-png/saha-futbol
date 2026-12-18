# Stadyum LED medyası (Admin Paneli → SAHA FUTBOL → Stadyum LED medyası): fotoğraflar kayan yazı şeridinde yer alır,
# videolar belli aralıklarla bütün panolarda oynar. Panel videoyu tarayıcıda kare şeridine (JPG ızgara) çevirip yükler;
# adresin sonundaki #kare=..&sutun=..&fps=..&en=..&boy=.. bilgisiyle oyun kareleri sırayla gösterir (codec gerekmez).
class_name LedMedya
extends RefCounted

static func liste() -> Array:
	var ham = Ortak.ayar("led_medya", null)
	if ham is Dictionary: ham = ham.values()
	var l := []
	if not (ham is Array): return l
	for x in ham:
		if not (x is Dictionary) or x.get("acik", true) == false: continue
		var tam := str(x.get("medya", "")).strip_edges()
		if not tam.begins_with("http"): continue
		var p := {"url": tam.get_slice("#", 0), "video": false, "sure": clampf(float(x.get("sure", 8)), 2.0, 60.0)}
		if tam.contains("#"):
			for kv in tam.get_slice("#", 1).split("&"):
				var k := kv.get_slice("=", 0); var v := kv.get_slice("=", 1)
				if k in ["kare", "sutun", "fps", "en", "boy"] and v.is_valid_float(): p[k] = float(v)
			p.video = int(p.get("kare", 0)) > 1 and int(p.get("sutun", 0)) > 0
		l.append(p)
	return l

static func yol(url: String) -> String: return "user://led/%s.img" % url.md5_text()

static func doku(url: String) -> Texture2D:
	var img := resim(url)
	return ImageTexture.create_from_image(img) if img else null

static func resim(url: String) -> Image:
	if url == "" or not FileAccess.file_exists(yol(url)): return null
	var b := FileAccess.get_file_as_bytes(yol(url))
	var img := Image.new(); var h := ERR_FILE_UNRECOGNIZED
	if b.size() > 8 and b[0] == 0x89 and b[1] == 0x50: h = img.load_png_from_buffer(b)
	elif b.size() > 3 and b[0] == 0xFF and b[1] == 0xD8: h = img.load_jpg_from_buffer(b)
	elif b.size() > 12 and b.slice(8, 12).get_string_from_ascii() == "WEBP": h = img.load_webp_from_buffer(b)
	return img if h == OK else null

# Eksik dosyaları indirir; en az biri yeni indiyse true
static func indir(ebeveyn: Node) -> bool:
	DirAccess.make_dir_recursive_absolute("user://led")
	var yeni := false
	for p in liste():
		var url: String = p.url
		if FileAccess.file_exists(yol(url)): continue
		var h := HTTPRequest.new(); ebeveyn.add_child(h); h.timeout = 40.0; h.download_file = yol(url)
		if h.request(url) == OK:
			var r: Array = await h.request_completed
			if int(r[0]) == HTTPRequest.RESULT_SUCCESS and int(r[1]) == 200: yeni = true
			else: DirAccess.remove_absolute(yol(url))
		h.queue_free()
	return yeni
