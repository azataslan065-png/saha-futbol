# Yarım kalan maç (istem §7.5): maç sürerken birkaç saniyede bir ve uygulama arka plana atılınca kaydedilir. Uygulama
# kapanırsa sonraki açılışta "Devam et" ile aynı dakikadan, aynı skor, kart ve değişikliklerle sürer; "Bırak" ya da maç
# içinden menüye dönüş hükmen yenilgi sayılır (lig maçında 0-3; fark daha büyükse gerçek skor). Antrenman, yapay zekâ
# maçı ve arkadaş maçı kaydedilmez.
class_name YarimMac
extends RefCounted

const YOL := "user://yarim_mac.json"

static func uygun(ana) -> bool:
	return not ana.test_modu and ana.mac and not ana.mac.yapay_ev and ana.ag == null and str(Ayar.mac.get("tur", "")) in ["lig", "serbest"]

static func kaydet(ana):
	if not uygun(ana) or ana.mac.durum == "bitti": return
	var m: Mac = ana.mac
	var cikan := []
	for t in [1, -1]:
		for i in m.takim[t].size():
			var o: Futbolcu = m.takim[t][i]
			if not m._oyunda(o): cikan.append([t, i])
	var d := {"mac": Ayar.mac, "sure": m.sure, "devre": m.devre, "skor": [m.skor[1], m.skor[-1]], "uzatma": [m.uzatma[1], m.uzatma[2]],
		"olaylar": m.olaylar, "degisiklik": [m.degisiklik[1], m.degisiklik[-1]], "cikan": cikan,
		"ist": [_ist(m.ist[1]), _ist(m.ist[-1])], "sari": m.takim[1].map(func(o): return int(o.get_meta("sari", 0))) + m.takim[-1].map(func(o): return int(o.get_meta("sari", 0))),
		"zaman": Time.get_unix_time_from_system()}
	var f := FileAccess.open(YOL, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(d)); f.close()

static func _ist(x: Dictionary) -> Dictionary:
	var r := {}
	for k in x: if k != "kadro": r[k] = x[k]
	return r

static func var_mi() -> bool: return FileAccess.file_exists(YOL)
static func oku() -> Dictionary:
	if not var_mi(): return {}
	var j = JSON.parse_string(FileAccess.get_file_as_string(YOL))
	return j if j is Dictionary else {}
static func sil(): if var_mi(): DirAccess.remove_absolute(YOL)

# Maç kurulduktan sonra kayıttaki durumu uygular (ana.gd, Ayar.mac.devam varsa)
static func uygula(ana, d: Dictionary):
	var m: Mac = ana.mac
	m.sure = float(d.get("sure", 0.0)); m.devre = int(d.get("devre", 1))
	var s: Array = d.get("skor", [0, 0]); m.skor[1] = int(s[0]); m.skor[-1] = int(s[1])
	var u: Array = d.get("uzatma", [0, 0]); m.uzatma[1] = int(u[0]); m.uzatma[2] = int(u[1])
	m.olaylar = d.get("olaylar", [])
	var dg: Array = d.get("degisiklik", [0, 0]); m.degisiklik[1] = int(dg[0]); m.degisiklik[-1] = int(dg[1])
	var ist: Array = d.get("ist", [{}, {}])
	for i in 2:
		var t := 1 if i == 0 else -1
		for k in ist[i]: m.ist[t][k] = int(ist[i][k]) if ist[i][k] is float else ist[i][k]
	var sari: Array = d.get("sari", [])
	var tum: Array = m.takim[1] + m.takim[-1]
	for i in mini(sari.size(), tum.size()): tum[i].set_meta("sari", int(sari[i]))
	for c in d.get("cikan", []):
		var t := int(c[0]); var i := int(c[1])
		if i < m.takim[t].size(): m._oyundan_cik(m.takim[t][i])
	m.baslama_vurusu(m.ilk_santra if m.devre % 2 == 1 else -m.ilk_santra)

# Hükmen: lig maçında bekleyen sonuç olarak 0-3 (ya da daha büyük gerçek fark) yazılır
static func hukmen(d: Dictionary, skor_biz := 0, skor_rakip := 0):
	var mac: Dictionary = d.get("mac", {})
	if str(mac.get("tur", "")) == "lig" and str(mac.get("fikstur_id", "")) != "":
		var biz: String = Ayar.profil.takim; var rakip: String = str(mac.get("rakip_adi", ""))
		var ev_biz: bool = mac.get("ev_sahibi", true)
		var sb := skor_biz; var sr := maxi(skor_rakip, skor_biz + 3)
		if skor_rakip - skor_biz < 3: sb = 0; sr = 3
		var kayit := {"ev": biz if ev_biz else rakip, "dep": rakip if ev_biz else biz, "skor": [sb, sr] if ev_biz else [sr, sb],
			"oyuncu": Ayar.profil.kimlik, "zaman": Time.get_unix_time_from_system(), "hukmen": true, "olaylar": []}
		var b = Lig._oku("bekleyen", {})
		if not (b is Dictionary): b = {}
		b["s%d/%s" % [Lig.sezon(), str(mac.fikstur_id)]] = kayit
		Lig.yaz("bekleyen", b)
		Sunucu.lig_bekleyenleri_gonder()
	sil()
