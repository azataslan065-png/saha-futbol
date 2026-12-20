# Hakem kişilikleri (2026-12-20): her maça kadrodan bir orta hakem atanır (maç öncesi açıklanır).
#  · sertlik: kart eğilimi (0,6 serbest … 1,5 çok sert) — faul kartı olasılığını çarpar
#  · avantaj: avantaj uygulama isteği (0,3 … 0,95)
#  · hata: tartışmalı karar olasılığı — ceza sahasındaki faulde penaltıyı görmeyebilir (VAR her zaman kurtarmaz)
# Maç sonunda tartışmalı karar haberlere düşer; aleyhinize ise taraftar memnuniyeti azalır. Hakemin sizin maçlarınızdaki
# kart ortalaması tutulur. Kayıt: Ayar.profil.hakem_ist {ad: {mac, kart, tartisma}}
class_name HakemKadrosu
extends RefCounted

const HAKEMLER := [
	{"ad": "Cemal Yurdakul", "unvan": "FIFA kokartlı", "sertlik": 1.05, "avantaj": 0.85, "hata": 0.02},
	{"ad": "Hüseyin Arslan", "unvan": "Kartları cebinden eksik etmez", "sertlik": 1.45, "avantaj": 0.4, "hata": 0.05},
	{"ad": "Levent Okur", "unvan": "Oyunu akıtır", "sertlik": 0.65, "avantaj": 0.95, "hata": 0.06},
	{"ad": "Mehmet Ali Gök", "unvan": "Tecrübeli", "sertlik": 1.0, "avantaj": 0.7, "hata": 0.04},
	{"ad": "Sinan Tekin", "unvan": "Genç ve hırslı", "sertlik": 1.2, "avantaj": 0.55, "hata": 0.1},
	{"ad": "Erdal Kocabaş", "unvan": "Tartışmalı kararlarıyla bilinir", "sertlik": 1.1, "avantaj": 0.5, "hata": 0.14},
	{"ad": "Kerem Dündar", "unvan": "Sakin ve otoriter", "sertlik": 0.85, "avantaj": 0.8, "hata": 0.03},
	{"ad": "Volkan Şeker", "unvan": "Sert müdahaleye izin vermez", "sertlik": 1.3, "avantaj": 0.6, "hata": 0.07},
	{"ad": "Arda Yıldırım", "unvan": "İlk sezonunda", "sertlik": 0.9, "avantaj": 0.45, "hata": 0.12},
	{"ad": "Özkan Demirel", "unvan": "Büyük maç hakemi", "sertlik": 1.0, "avantaj": 0.9, "hata": 0.02}]

static func _ayar(): return Engine.get_main_loop().root.get_node("Ayar")

# maça atanan hakem: maç kimliğinden (lig/kupa/Avrupa) ya da güne göre; büyük maçlara tecrübeli hakem
static func ata(kimlik: String, buyuk := false) -> Dictionary:
	var l: Array = HAKEMLER.filter(func(h): return float(h.hata) <= 0.05) if buyuk else HAKEMLER
	return l[absi(hash(kimlik + str(Lig.sezon()))) % l.size()]

static func bul(ad: String) -> Dictionary:
	for h in HAKEMLER: if h.ad == ad: return h
	return HAKEMLER[0]

static func tarif(h: Dictionary) -> String:
	var s := "sert" if float(h.sertlik) >= 1.25 else ("serbest" if float(h.sertlik) <= 0.8 else "dengeli")
	return "%s · %s · %s" % [h.ad, s, h.unvan]

static func istatistik(ad: String) -> Dictionary: return (_ayar().profil.get("hakem_ist", {}) as Dictionary).get(ad, {"mac": 0, "kart": 0, "tartisma": 0})

static func mac_sonu(ad: String, kart: int, tartisma: int):
	var t: Dictionary = _ayar().profil.get("hakem_ist", {})
	var s: Dictionary = t.get(ad, {"mac": 0, "kart": 0, "tartisma": 0})
	s.mac = int(s.mac) + 1; s.kart = int(s.kart) + kart; s.tartisma = int(s.tartisma) + tartisma
	t[ad] = s; _ayar().profil["hakem_ist"] = t
