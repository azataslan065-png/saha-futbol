# Tekrar (istem §7.8): son ~10 sn sürekli kaydedilir (60 Hz; 22 oyuncu + top + tek seferlik hareketler).
# Golde: önce yayın açısından gerçek hızda, sonra kale arkasından ağır çekim (0,5×). Ekrana dokununca atlanır.
# Maç sonunda "Maçın golleri" de aynı kayıtlardan oynatılır (her gol için ayrı klip saklanır).
class_name Tekrar
extends Node

const KARE := 600                    # 10 sn
var ana: Node3D
var oyuncular: Array = []
var top: Top
var _tampon: Array = []              # her kare: [PackedFloat32Array oyuncular(6×n), Vector3 top, Array eylemler]
var oynuyor := false
var _atla := false
var klipler: Array = []              # gol klipleri: {dakika, yazi, kareler}
var kamera_yer := Vector3.ZERO
var kamera_bak := Vector3.ZERO
var gecis: TekrarGecis

func kur(a: Node3D, liste: Array, t: Top):
	ana = a; oyuncular = liste; top = t
	process_mode = Node.PROCESS_MODE_ALWAYS
	gecis = TekrarGecis.new(); gecis.name = "TekrarGecis"
	gecis.tema = {"kupa": "kupa", "avrupa": "avrupa"}.get(str(Ayar.mac.get("tur", "")), "lig")     # turnuvaya göre geçiş
	add_child(gecis)

func kaydet():
	if oynuyor: return
	_tampon.append(anlik())
	if _tampon.size() > KARE: _tampon.pop_front()

# şimdiki durumun karesi (VAR tekrarından sonra oyuncular bulundukları yere döner)
func anlik() -> Array:
	var p := PackedFloat32Array(); p.resize(oyuncular.size() * 6)
	var e := []
	for i in oyuncular.size():
		var o: Futbolcu = oyuncular[i]
		p[i * 6] = o.position.x; p[i * 6 + 1] = o.position.y; p[i * 6 + 2] = o.position.z
		p[i * 6 + 3] = o.rotation.y; p[i * 6 + 4] = o.hiz.x; p[i * 6 + 5] = o.hiz.z
		if not o.son_eylem.is_empty(): e.append([i, o.son_eylem[0], o.son_eylem[1]]); o.son_eylem = []
	return [p, top.position, e]

func gol_klibi_sakla(yazi: String, dk: int, takim := 0, skor := []):
	var k := {"yazi": yazi, "dakika": dk, "kareler": _tampon.slice(maxi(0, _tampon.size() - 420)), "tur": "gol", "takim": takim, "skor": skor}
	klipler.append(k)
	ozet.append(k)

# Maç özeti (2026-12-20): gollere ek olarak kurtarışlar, direkten dönenler, kırmızı kartlar ve tartışmalı pozisyonlar.
# Her klip son ~6 sn'yi saklar; en çok 16 klip (önemsizler önce düşer).
const ONEM := {"gol": 10, "kirmizi": 7, "tartismali": 6, "direk": 5, "kurtaris": 4}
var ozet: Array = []
func ozet_sakla(tur: String, yazi: String, dk: int, takim: int, skor := []):
	if oynuyor: return
	ozet.append({"tur": tur, "yazi": yazi, "dakika": dk, "takim": takim, "skor": skor, "kareler": _tampon.slice(maxi(0, _tampon.size() - 360))})
	if ozet.size() > 16:
		var en := -1
		for i in ozet.size():
			if ozet[i].tur == "gol": continue
			if en < 0 or ONEM[ozet[i].tur] < ONEM[ozet[en].tur]: en = i
		if en >= 0: ozet.remove_at(en)

# Tekrar ekranı: yalnız sol üstte "POZİSYON TEKRARI" etiketi, sağ üstte geçiş tuşları (GEÇ: tekrarı bitir); oyun
# arayüzü (skor, radar, düğmeler) tekrar boyunca gizli. Ekranın herhangi bir yerine dokunmak artık tekrarı geçmez.
func atla(): _atla = true

# Kareleri oynatır. kameralar: [["yayin"|"kale"|"yan", hız], ...]
func son_kareler(n: int) -> Array: return _tampon.slice(maxi(0, _tampon.size() - n))

func oynat(kareler: Array, kameralar: Array, _yazi := "TEKRAR", rozet := "POZİSYON TEKRARI", donus: Array = []) -> void:
	if kareler.size() < 10: return
	oynuyor = true; _atla = false
	var gizliydi: bool = ana.dokunmatik != null and ana.dokunmatik.gizli_dugmeler    # izleyicide düğmeler zaten gizli
	if ana.dokunmatik: ana.dokunmatik.gizli_dugmeler = true
	var son: Array = kareler[kareler.size() - 1]
	await gecis.kapat()                              # pozisyon başı: amblem geçişi (arkada sahne değişir)
	top.set_physics_process(false)
	ana.halka.visible = false; ana.ok.visible = false
	var ilk := true
	for k in kameralar:
		if _atla: break
		var tur: String = k[0]; var hiz: float = k[1]
		var bas := 0 if tur == "yayin" else maxi(0, kareler.size() - 210)
		var t := float(bas)
		_uygula(kareler[bas]); _kamera(tur, kareler, bas)   # açı değişimi: geçişsiz, doğrudan kesme
		if ilk:
			await get_tree().physics_frame
			gecis.rozet_yazi = rozet
			gecis.gec_goster(true, atla)
			if ana.dokunmatik: ana.dokunmatik.visible = false
			gecis.ac()
			ilk = false
		while t < kareler.size() - 1 and not _atla:
			_uygula(kareler[int(t)])
			_kamera(tur, kareler, int(t))
			await get_tree().physics_frame
			t += hiz
	gecis.gec_goster(false)
	await gecis.kapat()                              # pozisyon sonu: amblem geçişi → canlı
	gecis.rozet_yazi = ""
	if ana.dokunmatik: ana.dokunmatik.visible = true
	_uygula(son if donus.is_empty() else donus)
	top.set_physics_process(true)
	if ana.dokunmatik: ana.dokunmatik.gizli_dugmeler = gizliydi
	oynuyor = false
	await gecis.ac()

func _uygula(k: Array):
	var p: PackedFloat32Array = k[0]
	for i in oyuncular.size():
		var o: Futbolcu = oyuncular[i]
		o.tekrar_kare(Vector3(p[i * 6], p[i * 6 + 1], p[i * 6 + 2]), p[i * 6 + 3], Vector3(p[i * 6 + 4], 0, p[i * 6 + 5]))
	top.position = k[1]
	for e in k[2]: oyuncular[e[0]].eylem(e[1], e[2])

func _kamera(tur: String, kareler: Array, i: int):
	var b: Vector3 = kareler[i][1]
	var kam: Camera3D = ana.kamera
	var son_top: Vector3 = kareler[kareler.size() - 1][1]
	var yer: Vector3; var bak: Vector3
	match tur:
		"kale":       # golün atıldığı kalenin arkası, yüksekten
			var sx := signf(son_top.x) if son_top.x != 0.0 else 1.0
			yer = Vector3(sx * (Ayar.SAHA_X + 9.0), 6.5, clampf(b.z * 0.3, -6.0, 6.0))
			bak = Vector3(b.x * 0.7 + sx * 6.0, 0.8, b.z * 0.8)
			kam.fov = lerpf(kam.fov, 42.0, 0.1)
		"yan":
			yer = b + Vector3(0, 2.2, 12.0); bak = b + Vector3(0, 0.8, 0)
			kam.fov = lerpf(kam.fov, 45.0, 0.1)
		_:
			yer = Vector3(b.x * 0.9, 13.0, 30.0 + b.z * 0.3); bak = Vector3(b.x, 0, b.z * 0.7)
			kam.fov = lerpf(kam.fov, 36.0, 0.1)
	if i == 0 or kam.position.distance_to(yer) > 25.0: kam.position = yer
	kam.position = kam.position.lerp(yer, 0.12)
	kam.look_at(bak)
	kamera_yer = yer; kamera_bak = bak
