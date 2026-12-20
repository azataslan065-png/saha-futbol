# Haberler ve sosyal medya (2026-12-19): maçlardan sonra gazete manşetleri ve maç raporu, taraftarların ve rakip
# taraftarların sosyal medya paylaşımları (maçın sonucuna, golcülere, oyuncu puanlarına göre), basın toplantısındaki
# cevaplardan çıkan haberler ve taraftar tepkileri; kulüp olayları (transfer, stadyum, akademi, kariyer).
# profil.haberler: en yeni başta, en çok 80 kayıt.
class_name Haberler
extends RefCounted

const EN_COK := 80
const GAZETELER := ["Spor Gazetesi", "Saha TV", "Futbol Ajansı", "Gol Radyo", "Tribün Dergisi", "Haber Spor", "Fanatik Saha", "Maç Önü"]
const ADLAR := ["Mert", "Elif", "Can", "Zeynep", "Emre", "Ayşe", "Burak", "Deniz", "Oğuz", "Selin", "Kaan", "Ece", "Barış", "Derya", "Umut", "Gökhan", "Sena", "Onur", "İrem", "Tolga", "Hakan", "Melis", "Serkan", "Yağmur"]

static func _ayar(): return Engine.get_main_loop().root.get_node("Ayar")

static func liste(tur := "") -> Array:
	var l: Array = _ayar().profil.get("haberler", [])
	if tur == "": return l
	return l.filter(func(h): return str(h.tur) == tur or (tur == "manset" and str(h.tur) in ["manset", "basin", "kulup", "transfer"]))

static func okunmamis() -> int:
	var son := int(_ayar().profil.get("haber_okunan", 0))
	var n := 0
	for h in liste(): if int(h.id) > son: n += 1
	return n
static func okundu():
	var l := liste()
	if not l.is_empty(): _ayar().profil["haber_okunan"] = int(l[0].id); _ayar().kaydet()

# Türkçe özel ad ekleri: "Fehimspor FK'e" → "Fehimspor FK'ya" (ünlü uyumu, kısaltmalar harf adıyla okunur)
const HARF := {"A": "a", "B": "be", "C": "ce", "Ç": "çe", "D": "de", "E": "e", "F": "fe", "G": "ge", "Ğ": "ge", "H": "he", "I": "ı", "İ": "i",
	"J": "je", "K": "ka", "L": "le", "M": "me", "N": "ne", "O": "o", "Ö": "ö", "P": "pe", "R": "re", "S": "se", "Ş": "şe", "T": "te",
	"U": "u", "Ü": "ü", "V": "ve", "Y": "ye", "Z": "ze", "X": "iks", "W": "ve", "Q": "ku"}
static func _okunus(kelime: String) -> String:
	if kelime.length() <= 4 and kelime == kelime.to_upper() and kelime.to_lower() != kelime:
		var o := ""
		for ch in kelime: o += HARF.get(ch, ch.to_lower())
		return o
	return kelime.to_lower()
static func _ek(kelime: String, tip: String) -> String:
	var o := _okunus(kelime)
	var son_unlu := "e"
	for i in range(o.length() - 1, -1, -1):
		if "aıoueiöü".contains(o[i]): son_unlu = o[i]; break
	var son := o[o.length() - 1] if o.length() > 0 else "a"
	var unlu_bitis := "aıoueiöü".contains(son)
	var sert := "fsthşçkp".contains(son)
	var kalin := "aıou".contains(son_unlu)
	var dort: String = {"a": "ı", "ı": "ı", "o": "u", "u": "u", "e": "i", "i": "i", "ö": "ü", "ü": "ü"}[son_unlu]
	var iki := "a" if kalin else "e"
	match tip:
		"in": return ("n" if unlu_bitis else "") + dort + "n"
		"e": return ("y" if unlu_bitis else "") + iki
		"i": return ("y" if unlu_bitis else "") + dort
		"de": return ("t" if sert else "d") + iki
		"den": return ("t" if sert else "d") + iki + "n"
	return ""
static func duzelt(t: String) -> String:
	var r := RegEx.new()
	r.compile("([A-Za-zÇĞİÖŞÜçğıöşü0-9]+)'(nın|nin|nun|nün|ın|in|un|ün|ya|ye|a|e|yı|yi|yu|yü|ı|i|u|ü|dan|den|tan|ten|da|de|ta|te)(?![A-Za-zçğıöşü])")
	var sonuc := ""; var bas := 0
	for mm in r.search_all(t):
		var ek := mm.get_string(2); var tip := ""
		if ek.ends_with("n") and ek.length() >= 2 and not ek.begins_with("d") and not ek.begins_with("t"): tip = "in"
		elif ek in ["ya", "ye", "a", "e"]: tip = "e"
		elif ek in ["yı", "yi", "yu", "yü", "ı", "i", "u", "ü"]: tip = "i"
		elif ek.length() == 3: tip = "den"
		else: tip = "de"
		sonuc += t.substr(bas, mm.get_start(2) - bas) + _ek(mm.get_string(1), tip)
		bas = mm.get_end(2)
	return sonuc + t.substr(bas)

static func ekle(tur: String, baslik: String, metin: String, kaynak := "", ek := {}, kaydet := true):
	baslik = duzelt(baslik); metin = duzelt(metin)
	var a = _ayar()
	var l: Array = a.profil.get("haberler", [])
	var id := int(a.profil.get("haber_sayac", 0)) + 1
	a.profil["haber_sayac"] = id
	var h := {"id": id, "z": int(Time.get_unix_time_from_system()), "sezon": Lig.sezon(), "tur": tur, "baslik": baslik, "metin": metin, "kaynak": kaynak}
	h.merge(ek, true)
	l.push_front(h)
	if l.size() > EN_COK: l = l.slice(0, EN_COK)
	a.profil["haberler"] = l
	if kaydet: a.kaydet()

static func _sec(l: Array) -> Variant: return l[randi() % l.size()]
static func _kisa(ad: String) -> String:
	var tk := Takimlar.bul(ad)
	return str(tk.get("kisa", ad.substr(0, 3))).to_lower() if not tk.is_empty() else ad.substr(0, 3).to_lower()
static func _hesap(takim: String) -> String:
	var k := _kisa(takim).replace("ı", "i").replace("ğ", "g").replace("ü", "u").replace("ş", "s").replace("ö", "o").replace("ç", "c")
	return "@" + _sec(["%s_tribun", "%sultras", "%s_sevdasi", "%s1907", "kalbim%s", "%s_net", "%s_haber"]) % k if randf() < 0.45 \
		else "@" + str(_sec(ADLAR)).to_lower().replace("ı", "i").replace("ğ", "g").replace("ü", "u").replace("ş", "s").replace("ö", "o").replace("ç", "c").replace("İ", "i") + "_" + k + str(randi_range(1, 99))
static func _begeni(buyuk: bool) -> int:
	var sv := Tesis.seviye()
	return int(randf_range(40, 400) * (1.0 + sv * 0.6) * (2.2 if buyuk else 1.0))

# ───── maç sonu: manşet, maç raporu, sosyal medya ─────
# m: Mac, a: ana. Yalnız kullanıcının kendi takımıyla oynadığı tek kişilik maçlarda.
static func mac_sonu(m, a):
	var tur := str(_ayar().mac.get("tur", ""))
	if not tur in ["lig", "kupa", "avrupa", "serbest"]: return
	var b: int = a.biz()
	var biz: String = a.takim_adi(b); var rakip: String = a.takim_adi(-b)
	var g := int(m.skor[b]); var y := int(m.skor[-b])
	var pen: Array = m.penalti
	var pen_kazandi: bool = g == y and pen.size() == 2 and ((pen[0] > pen[1]) == (b == 1))
	var sonuc := "g" if g > y or pen_kazandi else ("b" if g == y and pen.size() != 2 else "m")
	var fark := absi(g - y)
	var buyuk := Tesis.buyuk_mac(rakip)
	var final_ := bool(_ayar().mac.get("final", false))
	# goller
	var ek_rapor := ""
	var golcu := {}; var dakikalar := []; var son_dk_gol := false; var geri_donus := false
	var sk := {1: 0, -1: 0}; var geride := false
	for o in m.olaylar:
		if o[1] != "gol": continue
		sk[o[2]] += 1
		if o[2] == b and str(o[3]) != "": golcu[o[3]] = int(golcu.get(o[3], 0)) + 1; dakikalar.append("%s %d'" % [o[3], o[0]])
		if sk[-b] > sk[b]: geride = true
		if o[2] == b and int(o[0]) >= 87 and sk[b] > sk[-b] and sk[b] - 1 <= sk[-b]: son_dk_gol = true
	if geride and sonuc == "g": geri_donus = true
	var hat := ""
	for k in golcu: if int(golcu[k]) >= 3: hat = k
	var en_golcu := ""; var en := 0
	for k in golcu: if int(golcu[k]) > en: en = golcu[k]; en_golcu = k
	var adam := ""; var adam_p := 0.0; var kotu := ""; var kotu_p := 99.0
	for o in m.takim[b]:
		if not o.bilgi: continue
		var p: float = m.oyuncu_puani(o)
		if p > adam_p: adam_p = p; adam = str(o.bilgi.get("soyad", ""))
		if p < kotu_p and o.visible: kotu_p = p; kotu = str(o.bilgi.get("soyad", ""))
	var skor := "%d-%d" % [g, y]
	var yer := "evinde" if _ayar().mac.get("ev_sahibi", true) else "deplasmanda"
	var baslik := ""
	var derbi := Rakiplik.derbi_mi(rakip)
	if derbi and not final_:                              # ezeli rakip: derbiye özel manşet
		var rv := Rakiplik.veri()
		match sonuc:
			"g": baslik = _sec(["Derbi %s'in! %s yıkıldı" % [biz, rakip], "Ezeli rakibe %s'lik darbe" % skor, "Şehir bu gece %s renginde" % biz])
			"b": baslik = _sec(["Derbide kazanan çıkmadı: %s" % skor, "Nefes kesen derbi berabere bitti"])
			_: baslik = _sec(["Derbide acı gece: %s, %s'e boyun eğdi" % [biz, rakip], "%s ezeli rakibine kaybetti" % biz])
		ek_rapor = " Rekabette durum: %d galibiyet, %d beraberlik, %d mağlubiyet." % [int(rv.g), int(rv.b), int(rv.m)]
	if baslik != "": pass
	elif final_ and sonuc == "g": baslik = _sec(["ŞAMPİYON %s!" % biz.to_upper(), "Kupa %s'in! Tarihi gece" % biz, "%s zirveye çıktı: Kupa müzede" % biz])
	elif final_: baslik = _sec(["Finalde hüzün: %s kupayı kaçırdı" % biz, "%s finalde %s'e boyun eğdi" % [biz, rakip]])
	elif hat != "": baslik = _sec(["%s'den hat-trick şov!" % hat, "Gecenin adamı %s: 3 gol" % hat, "%s durdurulamadı, %s %s" % [hat, biz, skor]])
	elif son_dk_gol and sonuc == "g": baslik = _sec(["Son dakika delisi! %s %s" % [biz, skor], "%s'den son nefeste galibiyet" % biz, "Uzatmada gelen zafer"])
	elif geri_donus: baslik = _sec(["Muhteşem geri dönüş: %s %s" % [biz, skor], "%s pes etmedi!" % biz])
	elif sonuc == "g" and fark >= 3: baslik = _sec(["%s'den gol yağmuru: %s" % [biz, skor], "%s, %s'i farka boğdu" % [biz, rakip], "Fark %d! %s coştu" % [fark, biz]])
	elif sonuc == "g": baslik = _sec(["%s %s %s'i geçti" % [biz, yer, rakip], "%s yoluna kayıpsız devam ediyor" % biz, "Üç puan %s'in: %s" % [biz, skor]] + (["Derbi %s'in!" % biz] if buyuk else []))
	elif sonuc == "b": baslik = _sec(["%s ile %s yenişemedi" % [biz, rakip], "Puanlar paylaşıldı: %s" % skor, "%s'e bir puan yetmedi" % biz])
	elif fark >= 3: baslik = _sec(["%s'e ağır darbe: %s" % [biz, skor], "Kabus gibi gece: %s farklı kaybetti" % biz, "%s, %s karşısında dağıldı" % [biz, rakip]])
	else: baslik = _sec(["%s %s kaybetti" % [biz, yer], "%s'e %s freni" % [biz, rakip], "%s puan kaybetti: %s" % [biz, skor]])
	var rapor := ("Derbi: " if derbi else "") + "%s, %s %s karşısında %s %s." % [biz, yer, rakip, skor, {"g": "kazandı", "b": "berabere kaldı", "m": "kaybetti"}[sonuc]]
	if pen.size() == 2: rapor += " Seri penaltılarda sonuç %d-%d." % ([pen[0], pen[1]] if b == 1 else [pen[1], pen[0]])
	if not dakikalar.is_empty(): rapor += " Goller: " + ", ".join(dakikalar) + "."
	if adam != "": rapor += " Maçın en iyisi %.1f puanla %s." % [adam_p, adam]
	var kart := 0
	for o in m.olaylar: if o[2] == b and o[1] in ["kirmizi", "ikinci_sari"]: kart += 1
	if kart > 0: rapor += " Takım %d kırmızı kart gördü." % kart
	rapor += ek_rapor
	var tur_ad: String = {"lig": Lig.lig_adi(), "kupa": "Saha Kupası", "avrupa": Avrupa.AD, "serbest": "Hazırlık maçı"}.get(tur, "")
	ekle("manset", baslik, rapor, _sec(GAZETELER), {"etiket": tur_ad, "sonuc": sonuc}, false)
	# sosyal medya: kendi taraftarlarımız
	var havuz := []
	match sonuc:
		"g": havuz = ["Helal olsun çocuklar! %s", "Bu takım şampiyon olur, yazın bir kenara.", "Tribünden sesimiz kısıldı ama değdi!", "Hoca taktiği tutturdu, bravo.", "%s yine sahayı yaktı." % (adam if adam != "" else "Kaptan"), "Böyle devam! Sıradaki maç da bizim.", "Üç puan geldi, gece uzun"]
		"b": havuz = ["Bir puan da bir puandır, ama daha iyisini yapabilirdik.", "Orta saha kayboldu, hoca değişikliği geç yaptı.", "Beraberlik bize yakışmıyor.", "Oyun fena değildi, şans yoktu.", "Hakem çok düdük çaldı, oyun akmadı."]
		_: havuz = ["Bu oyunla bir yere varamayız.", "Hoca bu ilk 11'i neden oynatıyor?", "Utandık bugün, toparlanın artık.", "Sezon daha bitmedi, takımın arkasındayız", "Savunma yine çok kolay gol yedi.", "%s bugün sahada yoktu." % (kotu if kotu != "" else "Forvet")]
	havuz.shuffle()
	var n := randi_range(3, 4) + (1 if buyuk else 0)
	for i in mini(n, havuz.size()):
		var t: String = havuz[i]
		if t.contains("%s"): t = t % skor
		ekle("sosyal", "", t, _hesap(biz), {"takim": biz, "begeni": _begeni(buyuk), "ruh": sonuc}, false)
	if en_golcu != "" and randf() < 0.85:
		ekle("sosyal", "", _sec(["%s! %s! %s! Adını tribünler haykırıyor." % [en_golcu.to_upper(), en_golcu.to_upper(), en_golcu.to_upper()], "%s'e bir heykel dikilsin." % en_golcu, "%s formasını hemen alıyorum." % en_golcu]), _hesap(biz), {"takim": biz, "begeni": _begeni(buyuk) * 2, "ruh": "g"}, false)
	if kotu != "" and kotu_p < 5.6 and randf() < 0.7:
		ekle("sosyal", "", _sec(["%s bu formayı hak etmiyor." % kotu, "%s yedeğe, başka yolu yok." % kotu, "%s'in kötü günüydü, olur böyle." % kotu]), _hesap(biz), {"takim": biz, "begeni": _begeni(false), "ruh": "m"}, false)
	if derbi:
		var dh: Array = {"g": ["Bu şehrin tek hakimi biziz!", "Ezeli rakip yine boynunu büktü.", "Derbi haftası bizim haftamız."],
			"b": ["Derbide bir puan... içimiz rahat değil.", "Bu derbi kazanılırdı."],
			"m": ["Derbi kaybedilmez! Kabul edemiyoruz.", "Ezeli rakibe yenilmek her şeyden kötü."]}[sonuc]
		ekle("sosyal", "", _sec(dh), _hesap(biz), {"takim": biz, "begeni": _begeni(true) * 2, "ruh": sonuc}, false)
	var md := Memnuniyet.deger()
	if md < 25.0: ekle("sosyal", "", _sec(["#YönetimİstifA Bu gidişe dur deyin.", "Tribünleri boşaltırsanız bu olur. Taraftara saygı!", "Biz bu formaya ter istiyoruz, bahane değil."]), _hesap(biz), {"takim": biz, "begeni": _begeni(true), "ruh": "m"}, false)
	elif md >= 85.0: ekle("sosyal", "", _sec(["Bu takımla gurur duyuyoruz, sonuna kadar arkanızdayız!", "Tribünler doluyor, bu sezon bizim!", "Böyle bir bağ az bulunur, takım ve taraftar tek yürek."]), _hesap(biz), {"takim": biz, "begeni": _begeni(true), "ruh": "g"}, false)
	# rakip taraftar
	var rh := []
	match sonuc:
		"g": rh = ["Hak ettiler, tebrikler %s." % biz, "Hakem maçı onlara verdi.", "Biz kendi kendimizi yendik.", "Rövanşta görüşürüz %s" % biz]
		"b": rh = ["Deplasmanda bir puan fena değil.", "Kazanabileceğimiz maçtı.", "%s'den korkacak bir şey yok." % biz]
		_: rh = ["%s'i yendik, gece bizim!" % biz, "Eşek şakası gibi maçtı, rahat kazandık.", "Tebrikler çocuklar, %s karşısında harika oyun." % biz]
	ekle("sosyal", "", _sec(rh), _hesap(rakip), {"takim": rakip, "begeni": _begeni(buyuk) / 2, "ruh": "rakip"}, false)
	# sıradaki lig maçı ezeli rakiple: derbi haftası haberi
	var sr := Lig.siradaki(biz)
	if not sr.is_empty():
		var sr_rakip: String = sr.dep if sr.ev == biz else sr.ev
		if Rakiplik.derbi_mi(sr_rakip):
			var rv2 := Rakiplik.veri()
			ekle("manset", "Derbi haftası: %s – %s" % [sr.ev, sr.dep], "Gözler ezeli rekabete çevrildi. Son durum: %s %d galibiyet, %d beraberlik, %d mağlubiyet (atılan %d, yenilen %d)." % [biz, int(rv2.g), int(rv2.b), int(rv2.m), int(rv2.attik), int(rv2.yedik)], _sec(GAZETELER), {"etiket": "Derbi"}, false)
	# lig tablosu: zirve haberi
	if tur == "lig":
		var tb := Lig.tablo()
		if not tb.is_empty() and str(tb[0][0]) == biz and int(tb[0][1]) >= 3:
			ekle("manset", _sec(["Zirvenin sahibi %s" % biz, "%s liderliği bırakmıyor" % biz, "Lider %s, %d puan" % [biz, int(tb[0][4])]]), "%s, %d maçta topladığı %d puanla %s'de ilk sırada." % [biz, int(tb[0][1]), int(tb[0][4]), Lig.lig_adi()], _sec(GAZETELER), {"etiket": "Puan durumu"}, false)
		elif tb.size() >= 3:
			for i in range(tb.size() - 3, tb.size()):
				if str(tb[i][0]) == biz and int(tb[i][1]) >= 4:
					ekle("manset", "%s düşme hattında" % biz, "%s, %d. sırada. Yönetimin sabrı azalıyor." % [biz, i + 1], _sec(GAZETELER), {"etiket": "Puan durumu"}, false)
	_ayar().kaydet()

# ───── basın toplantısı: verilen cevaplar haber olur, taraftar tepki verir ─────
# cevaplar: [[gazete, soru, cevap, ton (0 sakin, 1 emin, 2 sert), moral, taraftar]]
static func basin(cevaplar: Array, td: String):
	if cevaplar.is_empty(): return
	var biz := str(_ayar().profil.get("takim", ""))
	var en_ses: Array = cevaplar[0]
	for c in cevaplar: if int(c[3]) == 2: en_ses = c                    # sert cevap manşet olur
	var ton := int(en_ses[3])
	var baslik: String = ["%s hocası sakin: “%s”", "%s hocası iddialı: “%s”", "%s hocasından sert çıkış: “%s”"][ton] % [biz, str(en_ses[2]).trim_suffix(".")]
	var metin := "Teknik direktör %s, basın toplantısında soruları yanıtladı. " % td
	for c in cevaplar: metin += "“%s” sorusuna “%s” yanıtını verdi. " % [str(c[1]).trim_suffix("?"), str(c[2]).trim_suffix(".")]
	ekle("basin", baslik, metin.strip_edges(), str(en_ses[0]), {"etiket": "Basın toplantısı"}, false)
	var top_t := 0
	for c in cevaplar: top_t += int(c[5])
	if top_t != 0: Memnuniyet.degistir(clampf(top_t * 1.5, -8.0, 8.0), "basın toplantısındaki sözler", false)
	var tepki := []
	if top_t >= 3: tepki = ["Hocanın sözleri içimizi ısıttı, arkandayız!", "İşte böyle konuşan bir hoca istiyorduk.", "Bu sözlerden sonra tribün dolar."]
	elif top_t >= 0: tepki = ["Klasik basın toplantısı, sahada görelim.", "Sözler güzel, icraat önemli.", "Hoca dengeli konuştu."]
	else: tepki = ["Taraftara laf sokmak ne demek? Kabul etmiyoruz.", "Hoca oyuncuları harcıyor, yanlış.", "Bu açıklamalar soyunma odasını karıştırır."]
	tepki.shuffle()
	for i in 2: ekle("sosyal", "", tepki[i], _hesap(biz), {"takim": biz, "begeni": _begeni(false), "ruh": "g" if top_t >= 0 else "m"}, false)
	_ayar().kaydet()

# ───── kulüp olayları ─────
static func kulup(baslik: String, metin: String, tur := "kulup"):
	ekle(tur, baslik, metin, _sec(GAZETELER), {"etiket": {"kulup": "Kulüp", "transfer": "Transfer"}.get(tur, "Kulüp")})

static func zaman_yazi(z: int) -> String:
	var f := int(Time.get_unix_time_from_system()) - z
	if f < 60: return "az önce"
	if f < 3600: return "%d dk önce" % (f / 60)
	if f < 86400: return "%d sa önce" % (f / 3600)
	return "%d gün önce" % (f / 86400)

static func begeni_yazi(n: int) -> String:
	if n >= 1000: return ("%.1f" % (n / 1000.0)).replace(".", ",") + " B"
	return str(n)
