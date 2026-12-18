# İlk açılış ve giriş ekranı (istem §5):
#  - Tam ekran giriş görseli: canlı 3D sahne (stadyum, turuncu formalı topla koşan futbolcu) + "SAHA FUTBOL" yazısı,
#    hafif kamera kaydırma ve ışık parlaması. (Admin görseli değiştirince varliklar/giris_gorseli.png gösterilir.)
#  - "Başlamak için dokun", kayıtlı kullanıcının adı ve avatarı; ana ekranda giriş düğmesi yok, bir dokunuş yeter.
#  - İsim/şifre ve Google hesabı cihazda bir kez; hesap ayarları sağ alttaki üç çizgili menüde.
#  - Bağlantı hatası, BAKIM MODU, zorunlu güncelleme, ilk girişte tanıtım + "Takımını seç" + bildirim izni,
#    günlük giriş ödülü (SL), zayıf cihazda "Düşük performans modu" önerisi.
extends Node3D

const Isik = preload("res://dunya/isik.gd")
const Saha = preload("res://dunya/saha.gd")
const Stadyum = preload("res://dunya/stadyum.gd")

var kamera: Camera3D
var oyuncu: Futbolcu
var top: Top
var isik
var ui: Control
var _ipucu: Label
var _baslik: Label
var _parilti: ColorRect
var _t := 0.0
var _hazir := false
var _durum := {}
var _katman: Control

func _ready():
	isik = Isik.new(); add_child(isik); isik.kur("aksam")
	var saha = Saha.new(); add_child(saha); saha.kur(); isik.zemin_mat = saha.zemin_mat
	var st = Stadyum.new(); add_child(st); st.kur(Color(0.95, 0.45, 0.08), Color(0.1, 0.25, 0.8))
	oyuncu = Futbolcu.new(); add_child(oyuncu); oyuncu.kur()
	oyuncu.forma(Color(0.98, 0.5, 0.08), Color(0.1, 0.1, 0.12), Color(0.1, 0.1, 0.12), Color(0.98, 0.5, 0.08))
	oyuncu.kimlik({"no": 10, "soyad": "SAHA"}, Color(0.08, 0.08, 0.1))
	top = Top.new(); add_child(top)
	kamera = Camera3D.new(); kamera.fov = 38; add_child(kamera); kamera.current = true
	_ui_kur()
	Ses.muzik(true)
	_baslat()

func _ui_kur():
	var cl := CanvasLayer.new(); add_child(cl)
	ui = Control.new(); cl.add_child(ui); ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Ekranın tamamı tek dokunma alanı (düz bir Control dokunuşu yutuyordu, _unhandled_input'a hiç ulaşmıyordu)
	var alan := Button.new(); alan.flat = true; alan.focus_mode = Control.FOCUS_NONE
	for d in ["normal", "hover", "pressed", "focus", "disabled"]: alan.add_theme_stylebox_override(d, StyleBoxEmpty.new())
	ui.add_child(alan); alan.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	alan.button_down.connect(_dokunus)
	# alt karartma
	var alt := TextureRect.new()
	var g := GradientTexture2D.new(); var gr := Gradient.new()
	gr.set_color(0, Color(0, 0, 0, 0)); gr.set_color(1, Color(0, 0, 0, 0.75)); g.gradient = gr
	g.fill_from = Vector2(0, 0); g.fill_to = Vector2(0, 1)
	alt.texture = g; alt.stretch_mode = TextureRect.STRETCH_SCALE
	ui.add_child(alt); alt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	alt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# başlık
	_baslik = Tema.etiket("SAHA FUTBOL", 96, Color(1, 1, 1))
	_baslik.add_theme_color_override("font_outline_color", Color(0.98, 0.5, 0.08))
	_baslik.add_theme_constant_override("outline_size", 10)
	_baslik.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui.add_child(_baslik); _baslik.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_baslik.position.y = 70; _baslik.grow_horizontal = Control.GROW_DIRECTION_BOTH
	# ışık parlaması (başlığın üzerinden geçen parlak şerit)
	_parilti = ColorRect.new(); _parilti.color = Color(1, 1, 1, 0.0); _parilti.size = Vector2(60, 140)
	_parilti.rotation = 0.35; _parilti.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := CanvasItemMaterial.new(); mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; _parilti.material = mat
	ui.add_child(_parilti)
	# ipucu
	_ipucu = Tema.etiket("Başlamak için dokun", 30)
	_ipucu.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui.add_child(_ipucu); _ipucu.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_ipucu.position.y -= 80; _ipucu.grow_horizontal = Control.GROW_DIRECTION_BOTH
	# kullanıcı adı + avatar (sol üst)
	var kul := HBoxContainer.new(); kul.position = Vector2(28, 24); ui.add_child(kul); kul.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kul.add_theme_constant_override("separation", 12)
	var av := Panel.new(); av.custom_minimum_size = Vector2(56, 56); av.mouse_filter = Control.MOUSE_FILTER_IGNORE
	av.add_theme_stylebox_override("panel", Tema.kutu_stil(Tema.VURGU, 28))
	var bas_harf := Tema.etiket(_bas_harf(), 28, Color(0.05, 0.05, 0.05)); bas_harf.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bas_harf.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	av.add_child(bas_harf); bas_harf.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	kul.add_child(av)
	var ad_l := Tema.etiket(Ayar.profil.ad if Ayar.profil.ad != "" else "Misafir", 28); kul.add_child(ad_l)
	var sl := Tema.etiket("%d SL" % maxi(0, int(Ayar.profil.sl)), 22, Tema.VURGU); kul.add_child(sl)
	# sürüm (sağ üst)
	var surum := Tema.etiket("Sürüm %s%s" % [Ayar.SURUM, " · TEST" if Ayar.TEST else ""], 18, Tema.SOLUK)
	ui.add_child(surum); surum.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT); surum.position += Vector2(-280, 24)
	# üç çizgili menü (sağ alt)
	var men := Tema.dugme("≡", _hesap_menusu); men.custom_minimum_size = Vector2(70, 70)
	men.add_theme_font_size_override("font_size", 40)
	ui.add_child(men); men.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT); men.position += Vector2(-100, -100)

# Yönetim Paneli'nden giriş görseli verildiyse canlı sahnenin önüne tam ekran konur (cihazda saklanır)
func _giris_gorseli(url: String) -> void:
	if url == "": return
	var yol := "user://giris_gorseli.img"
	var kayitli := ""
	if FileAccess.file_exists(yol + ".url"): kayitli = FileAccess.get_file_as_string(yol + ".url")
	if kayitli != url or not FileAccess.file_exists(yol):
		var h := HTTPRequest.new(); add_child(h); h.timeout = 20.0; h.download_file = yol
		if h.request(url) != OK: h.queue_free(); return
		var r: Array = await h.request_completed
		h.queue_free()
		if r[0] != HTTPRequest.RESULT_SUCCESS or r[1] >= 400: return
		var f := FileAccess.open(yol + ".url", FileAccess.WRITE); f.store_string(url)
	var img := Image.new()
	var veri := FileAccess.get_file_as_bytes(yol)
	if img.load_jpg_from_buffer(veri) != OK and img.load_png_from_buffer(veri) != OK and img.load_webp_from_buffer(veri) != OK: return
	var tr := TextureRect.new(); tr.texture = ImageTexture.create_from_image(img)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(tr); ui.move_child(tr, 1); tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_baslik.visible = false

func _bas_harf() -> String:
	var a: String = Ayar.profil.ad
	return a.substr(0, 1).to_upper() if a != "" else "?"

# Açılış: ortak sistemden kayıtlı oturum (ekran göstermeden). Bakım/kapalı/engel/güncelleme perdesini Ortak kendisi gösterir.
var _oturum := false
func _baslat():
	_ipucu.text = "Bağlanıyor…"
	Ortak.ekran("açılış")
	_oturum = await Ortak.oturum_ac()
	Sunucu.icerik_yukle()
	_giris_gorseli(str(Ortak.ayar("giris_gorseli", "")))
	_ipucu.text = ("Çevrimdışı · " if not Ortak.baglanti else "") + "Başlamak için dokun"
	_hazir = true

func _process(dt: float):
	_t += dt
	# topla koşan futbolcu (çember üzerinde), top önünde
	var r := 16.0; var w := 0.28
	var a := _t * w
	var hedef := Vector3(cos(a) * r, 0, sin(a) * r * 0.6)
	var ileri := Vector3(-sin(a), 0, cos(a) * 0.6).normalized()
	oyuncu.sur((hedef - oyuncu.position) * 2.0 + ileri * 5.0, dt)
	top.position = oyuncu.position + oyuncu.global_transform.basis.z * (0.9 + 0.3 * sin(_t * 6.0)) + Vector3(0, Top.R, 0)
	# hafif kamera kaydırma
	var k := oyuncu.position + Vector3(6.0 * cos(_t * 0.1) - 4.0, 2.2, 9.0 + 1.5 * sin(_t * 0.13))
	kamera.position = kamera.position.lerp(k, clampf(dt * 1.5, 0.0, 1.0))
	kamera.look_at(oyuncu.position + Vector3(0, 1.1, 0))
	isik.odakla(kamera, oyuncu.position)
	# yazı ışık parlaması ve ipucu yanıp sönmesi
	var bs := _baslik.get_global_rect()
	var p := fmod(_t * 0.45, 1.6)
	_parilti.position = Vector2(bs.position.x - 80 + p * (bs.size.x + 160), bs.position.y - 20)
	_parilti.color = Color(1, 0.95, 0.8, 0.35 * clampf(1.0 - absf(p - 0.6), 0.0, 1.0))
	_ipucu.modulate.a = 0.55 + 0.45 * sin(_t * 3.0)

func _unhandled_input(e: InputEvent):
	if e is InputEventKey and e.pressed: _dokunus()

func _dokunus():
	if not _hazir or is_instance_valid(_katman): return
	_hazir = false
	_dokunuldu()

func _dokunuldu():
	Ses.tus()
	if Ortak.engelli(): _hazir = true; return
	if not _oturum:
		await _isim_sor()
		_oturum = true
	if Ayar.profil.ilk_giris:
		await _tanitim()
		await _takim_sec()
		_bildirim_izni()
		Ayar.profil.ilk_giris = false
		if int(Ayar.profil.sl) < 0: Ayar.profil.sl = int(Ortak.ayar("baslangic_sl", 1000))
		Ayar.zorluk = str(Ortak.ayar("varsayilan_zorluk", "orta"))
		Ayar.kaydet()
		if Ayar.zayif_cihaz() and Ayar.kalite != "dusuk": await _dusuk_mod_onerisi()
	await _gunluk_odul()
	get_tree().change_scene_to_file("res://menu.tscn")

# ───────── katmanlar ─────────
func _bilgi_katmani(baslik: String, metin: String, dugmeler: Array) -> VBoxContainer:
	_katman = ColorRect.new(); (_katman as ColorRect).color = Color(0.02, 0.03, 0.05, 0.86)
	ui.add_child(_katman); _katman.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := Tema.panel(); p.custom_minimum_size = Vector2(760, 0)
	_katman.add_child(p); p.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH; p.grow_vertical = Control.GROW_DIRECTION_BOTH
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 14); p.add_child(v)
	var b := Tema.etiket(baslik, 36, Tema.VURGU); b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(b)
	if metin != "":
		var m := Tema.etiket(metin, 24, Tema.YAZI, true); m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(m)
	for d in dugmeler: v.add_child(Tema.dugme(d[0], d[1], d == dugmeler[0]))
	return v

# ORTAK HESAP girişi (Puan Tablosu / SAHA / diğer oyunlarla aynı ad ve şifre): önce ad, sonra şifre ya da yeni hesap.
func _isim_sor() -> void:
	var sonuc := [""]
	while sonuc[0] == "":
		var v := _bilgi_katmani("Giriş", "Devam etmek için adını gir. Puan Tablosu ve SAHA hesabınla da girebilirsin.", [])
		var ad := LineEdit.new(); ad.placeholder_text = "Adın"; ad.add_theme_font_size_override("font_size", 26); ad.custom_minimum_size = Vector2(0, 56)
		ad.text = Ayar.profil.get("ortak", {}).get("ad", ""); v.add_child(ad)
		var hata := Tema.etiket("", 20, Tema.KIRMIZI, true); v.add_child(hata)
		var adim := [""]
		v.add_child(Tema.dugme("Devam", func():
			if ad.text.strip_edges().length() < 2: hata.text = "Adın en az 2 harf olmalı."; return
			hata.add_theme_color_override("font_color", Tema.SOLUK); hata.text = "Lütfen bekleyin…"
			var d: String = await Ortak.ad_kontrol(ad.text)
			hata.add_theme_color_override("font_color", Tema.KIRMIZI)
			if d == "cevrimdisi": hata.text = "İnternete bağlanılamadı. Çevrim dışı devam edebilirsin."; adim[0] = "cevrimdisi_sor"; return
			if d == "hata": hata.text = "Bir sorun oldu, tekrar dene."; return
			adim[0] = d, true))
		var gd := Tema.dugme("Google ile giriş", func(): adim[0] = "google"); v.add_child(gd)
		if Ortak.google_bekliyor(): hata.add_theme_color_override("font_color", Tema.VURGU); hata.text = "Google hesabın bu girişten sonra hesabına bağlanacak."
		if Ortak.ayar("misafirKapali", false) != true:
			v.add_child(Tema.dugme("Misafir olarak devam et", func(): adim[0] = "misafir"))
		var cd := Tema.dugme("Çevrim dışı devam et", func(): adim[0] = "cevrimdisi"); cd.visible = false; v.add_child(cd)
		while adim[0] == "" or adim[0] == "cevrimdisi_sor":
			if adim[0] == "cevrimdisi_sor": cd.visible = true; adim[0] = ""
			await get_tree().process_frame
		_katman.queue_free()
		match adim[0]:
			"google":
				var _bk := _bilgi_katmani("Google ile giriş", "Tarayıcıda Google hesabını seç, sonra oyuna dön. Giriş kendiliğinden tamamlanır.",
					[["Vazgeç", func(): Ortak.google_iptal = true]])
				var g: String = await Ortak.google_giris()
				if is_instance_valid(_katman): _katman.queue_free()
				match g:
					"tamam":
						sonuc[0] = "tamam"
						if Ortak.oyun_db_durum == "sifre_gerek":
							await _uyari("Bir kez şifre gerekiyor", "Oyun verilerin (lig, arkadaşlar) eski şifrenle korunuyor. Bir sonraki girişte bir kez adın ve şifrenle gir; sonra Google yeter.")
					"bagli_degil": await _uyari("Google hesabın henüz bağlı değil", "Bir kez adını ve şifreni gir; Google hesabın o hesaba bağlanır. Sonra yalnızca Google ile girebilirsin.")
					"yonetici": await _uyari("Bu Google hesabı kullanılamaz", "Bu Google hesabı bir yönetici hesabına ait; oyuncu girişinde kullanılamaz. Başka bir Google hesabı seç.")
					"iptal": pass
					"cevrimdisi": await _uyari("Bağlanılamadı", "Google girişi tamamlanamadı. İnternetini kontrol edip tekrar dene.")
					_: await _uyari("Google ile giriş olmadı", "Sebep: " + g)
			"misafir":
				var m: String = await Ortak.misafir()
				sonuc[0] = "tamam" if m == "tamam" else ""
				if m != "tamam": await _uyari("Bağlanılamadı", "Misafir girişi için internet gerekiyor.")
			"cevrimdisi":
				Ayar.profil.ad = Ayar.profil.ad if Ayar.profil.ad != "" else "Oyuncu"; sonuc[0] = "tamam"
			"tasinmamis":
				await _uyari("Hesap taşınmamış", "%s hesabı henüz yeni giriş sistemine taşınmamış. Önce Puan Tablosu'na bu adla bir kez giriş yap, sonra burada da girebilirsin." % Ortak.bekleyen_ad())
			"sifre", "yeni":
				sonuc[0] = await _sifre_sor(adim[0] == "yeni")
	Ayar.profil.kimlik = Sunucu.kullanici_id
	Ayar.kaydet()

func _sifre_sor(yeni: bool) -> String:
	var v := _bilgi_katmani(("Yeni hesap: " if yeni else "Hoş geldin, ") + Ortak.bekleyen_ad(),
		"Bu adla bir hesap yok. Bir şifre belirle; bu hesap diğer uygulamalarda da geçerli olur." if yeni else "", [])
	var sf := LineEdit.new(); sf.placeholder_text = "Şifre belirle (en az 4 karakter)" if yeni else "Şifre"; sf.secret = true
	sf.add_theme_font_size_override("font_size", 26); sf.custom_minimum_size = Vector2(0, 56); v.add_child(sf)
	var sf2 := LineEdit.new(); sf2.placeholder_text = "Şifre (tekrar)"; sf2.secret = true; sf2.visible = yeni
	sf2.add_theme_font_size_override("font_size", 26); sf2.custom_minimum_size = Vector2(0, 56); v.add_child(sf2)
	var hata := Tema.etiket("", 20, Tema.KIRMIZI, true); v.add_child(hata)
	var sonuc := [""]
	v.add_child(Tema.dugme("Hesap oluştur" if yeni else "Giriş yap", func():
		if sf.text.length() < 4: hata.text = "Şifre en az 4 karakter olmalı."; return
		if yeni and sf2.text != sf.text: hata.text = "Şifreler aynı değil."; return
		hata.add_theme_color_override("font_color", Tema.SOLUK); hata.text = "Lütfen bekleyin…"
		var r: String = await Ortak.giris(sf.text, yeni)
		hata.add_theme_color_override("font_color", Tema.KIRMIZI)
		if r == "tamam": sonuc[0] = "tamam"
		elif r == "sifre": hata.text = "Şifre yanlış."
		elif r == "cevrimdisi": hata.text = "Bağlanılamadı, internetini kontrol et."
		elif r == "cok": hata.text = "Çok fazla deneme yapıldı, biraz sonra tekrar dene."
		else: hata.text = "Olmadı: " + r
		, true))
	v.add_child(Tema.dugme("← Başka bir ad", func(): sonuc[0] = "geri"))
	while sonuc[0] == "": await get_tree().process_frame
	_katman.queue_free()
	return "tamam" if sonuc[0] == "tamam" else ""

func _uyari(baslik: String, metin: String) -> void:
	var bitti := [false]
	_bilgi_katmani(baslik, metin, [["Tamam", func(): bitti[0] = true]])
	while not bitti[0]: await get_tree().process_frame
	_katman.queue_free()

const TANITIM := [
	["Hoş geldin!", "SAHA FUTBOL'da kendi takımını kur, ligde kendi maçını oyna, arkadaşlarınla karşılaş."],
	["Kontroller", "Sol yarıda parmağının değdiği yerde çubuk açılır. Sağda ŞUT (basılı tut: güç), PAS, ORTA ve KOŞ var. Top sende değilken düğmeler KAY, BASKI ve DEĞİŞ olur."],
	["Lig ve takım", "Takımın düşük güçlü bir kadroyla başlar. Maçlardan SL kazan, transfer piyasasından güçlü oyuncular al."],
]
var _tanitim_i := 0
var _tanitim_bitti := false

# Not: önceki sürümde sayfa geçişi kendini çağıran bir lambda ile yapılıyordu; GDScript lambdası değişkeni
# oluşturulduğu andaki değeriyle yakaladığı için "İleri" hiçbir şey yapmıyor, giriş tanıtımda takılıyordu.
func _tanitim() -> void:
	_tanitim_i = 0; _tanitim_bitti = false
	_tanitim_sayfa()
	while not _tanitim_bitti: await get_tree().process_frame
	if is_instance_valid(_katman): _katman.queue_free()

func _tanitim_sayfa():
	if is_instance_valid(_katman): _katman.queue_free()
	var son := _tanitim_i == TANITIM.size() - 1
	var baslik: String = TANITIM[_tanitim_i][0]
	if _tanitim_i == 0: baslik = "Hoş geldin, %s!" % Ayar.profil.ad
	_bilgi_katmani(baslik, TANITIM[_tanitim_i][1], [
		["Başla ✓" if son else "İleri →", _tanitim_ileri],
		["Atla", func(): _tanitim_bitti = true]])

func _tanitim_ileri():
	if _tanitim_i >= TANITIM.size() - 1: _tanitim_bitti = true; return
	_tanitim_i += 1
	_tanitim_sayfa()

func _takim_sec() -> void:
	var bitti := [false]
	var takimlar := ["Azatspor FK", "Fehimspor FK", "Mazlumspor FK", "Naimspor FK"]   # ileride ligden okunur
	var v := _bilgi_katmani("Takımını seç", "", [])
	for t in takimlar:
		v.add_child(Tema.dugme(t, func(): Ayar.profil.takim = t; bitti[0] = true))
	v.add_child(Tema.dugme("Sonra seç", func(): bitti[0] = true))
	while not bitti[0]: await get_tree().process_frame
	_katman.queue_free()

func _bildirim_izni():
	if OS.get_name() == "Android":
		OS.request_permission("android.permission.POST_NOTIFICATIONS")

func _dusuk_mod_onerisi() -> void:
	var bitti := [false]
	_bilgi_katmani("Düşük performans modu", "Cihazın için düşük performans modu öneriliyor: gölge, taraftar ve çözünürlük azaltılır, oyun daha akıcı olur. Ayarlar'dan istediğin zaman değiştirebilirsin.",
		[["Aç", func(): Ayar.kalite = "dusuk"; Ayar.kaydet(); bitti[0] = true], ["Şimdi değil", func(): bitti[0] = true]])
	while not bitti[0]: await get_tree().process_frame
	_katman.queue_free()

func _gunluk_odul() -> void:
	var bugun := Time.get_date_string_from_system()
	if Ayar.profil.son_odul == bugun: return
	var miktar := int(int(Ortak.ayar("gunluk_odul", 500)) * Ortak.carpan("sl"))   # Admin Paneli → SAHA FUTBOL → Oyun ayarları
	Ayar.profil.sl = int(Ayar.profil.sl) + miktar; Ayar.profil.son_odul = bugun; Ayar.kaydet()
	var bitti := [false]
	_bilgi_katmani("Günlük giriş ödülü", "+%d SL hesabına eklendi." % miktar, [["Tamam", func(): bitti[0] = true]])
	while not bitti[0]: await get_tree().process_frame
	_katman.queue_free()

# ───────── hesap menüsü (≡) ─────────
func _hesap_menusu():
	if is_instance_valid(_katman): return
	_bilgi_katmani("Hesap", "Giriş yapılan ad: %s" % (Ayar.profil.ad if Ayar.profil.ad != "" else "—"), [
		["Google hesabını bağla" + (" (bağlı)" if Ayar.profil.get("google", false) else ""), _google_bagla],
		["Başka hesapla gir", func(): _katman.queue_free(); Ortak.cikis(); get_tree().reload_current_scene()],
		["Çıkış", func(): Ortak.cikis(); get_tree().reload_current_scene()],
		["Kapat", func(): _katman.queue_free()]])

# Açık hesaba Google bağla (sonraki girişlerde yalnızca "Google ile giriş")
func _google_bagla() -> void:
	if is_instance_valid(_katman): _katman.queue_free()
	if Ortak.oyuncu.get("misafir", true) or str(Ortak.oyuncu.get("profil", "")) == "":
		await _uyari("Önce giriş yap", "Google hesabı, adınla ve şifrenle açtığın hesaba bağlanır. Misafir hesabına bağlanamaz."); return
	var _bk := _bilgi_katmani("Google hesabını bağla", "Tarayıcıda Google hesabını seç, sonra oyuna dön.", [["Vazgeç", func(): Ortak.google_iptal = true]])
	var r: String = await Ortak.google_bagla()
	if is_instance_valid(_katman): _katman.queue_free()
	match r:
		"tamam": await _uyari("Bağlandı", "Google hesabın bağlandı. Artık \"Google ile giriş\" ile girebilirsin.")
		"baska": await _uyari("Bağlanamadı", "Bu Google hesabı başka bir hesaba bağlı.")
		"iptal": pass
		_: await _uyari("Bağlanamadı", "Sebep: " + r)
