# Lig verisi (Y8, araclar/lig_uret.py üretir): 17 hazır takım ve kadroları, kullanıcının başlangıç kadrosu, serbest
# oyuncular, oyuna kayıtlı bütün oyuncu adları (spiker / yorumcu isim kayıtları bu listeye göre yapılır).
class_name LigVerisi
extends RefCounted

static var _veri := {}

static func veri() -> Dictionary:
	if _veri.is_empty():
		var j = JSON.parse_string(FileAccess.get_file_as_string("res://varliklar/veri/lig.json"))
		_veri = j if j is Dictionary else {"takimlar": [], "kullanici_kadro": [], "serbest": [], "adlar": []}
		# JSON sayıları ondalık gelir: oyuncu değerleri tam sayıya
		var hepsi: Array = _veri.get("kullanici_kadro", []) + _veri.get("serbest", [])
		for t in _veri.get("takimlar", []) + _veri.get("alt_takimlar", []) + _veri.get("yabanci_takimlar", []): hepsi += t.get("kadro", []); t.guc = int(t.get("guc", 70))
		for o in hepsi:
			for a in ["no", "guc", "hiz", "sut", "pas"]: if o.has(a): o[a] = int(o[a])
	return _veri

static func takimlar() -> Array: return veri().get("takimlar", [])                 # Süper Lig'in 17 hazır takımı (başlangıç)
static func alt_takimlar() -> Array: return veri().get("alt_takimlar", [])         # Saha 1. Lig'in 18 takımı (başlangıç)
static func yabanci_takimlar() -> Array: return veri().get("yabanci_takimlar", [])  # Avrupa Kupası'nın 12 yabancı kulübü
static func tum_takimlar() -> Array: return takimlar() + alt_takimlar() + yabanci_takimlar()

static func kadro(ad: String) -> Array:
	for t in tum_takimlar():
		if t.ad == ad: return (t.kadro as Array).duplicate(true)
	return []

static func kullanici_kadro() -> Array: return (veri().get("kullanici_kadro", []) as Array).duplicate(true)
static func serbest() -> Array: return veri().get("serbest", [])
static func adlar() -> Array: return veri().get("adlar", [])
