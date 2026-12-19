# Hareketli GIF yazıcı (Z17 gol videosu): Android'de yerel video kodlayıcıya erişim (eklenti) olmadığından gol klibi
# galeride oynayan ve WhatsApp/Telegram'ın video gibi gönderdiği hareketli GIF olarak kaydedilir.
# Klibe göre uyarlanmış 255 renklik palet (medyan kesme, 15 bit renk histogramı) + 4×4 Bayer titreme; renk eşleme
# önbellekli (yalnız görülen 15 bit hücreler için en yakın renk aranır). LZW sıkıştırma (GIF89a, sonsuz döngü).
class_name GifYazici
extends RefCounted

const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]

static func paleti() -> PackedByteArray:
	var p := PackedByteArray(); p.resize(256 * 3)
	var i := 0
	for r in 6:
		for g in 7:
			for b in 6:
				p[i * 3] = r * 255 / 5; p[i * 3 + 1] = g * 255 / 6; p[i * 3 + 2] = b * 255 / 5
				i += 1
	return p

# kareler: aynı boyutta RGB8 Image listesi; gecikme: kare başına 1/100 sn
static func yaz(kareler: Array, gecikme: int, ilerleme: Callable = Callable()) -> PackedByteArray:
	var o := PackedByteArray()
	if kareler.is_empty(): return o
	var w: int = kareler[0].get_width(); var h: int = kareler[0].get_height()
	o.append_array("GIF89a".to_ascii_buffer())
	_u16(o, w); _u16(o, h)
	o.append(0xF7); o.append(0); o.append(0)            # global renk tablosu, 256 renk
	for img in kareler: if img.get_format() != Image.FORMAT_RGB8: img.convert(Image.FORMAT_RGB8)
	var pal := uyarlanmis_palet(kareler)
	o.append_array(pal)
	var lut := PackedInt32Array(); lut.resize(32768); lut.fill(-1)
	# NETSCAPE2.0: sonsuz döngü
	o.append_array(PackedByteArray([0x21, 0xFF, 0x0B])); o.append_array("NETSCAPE2.0".to_ascii_buffer())
	o.append_array(PackedByteArray([3, 1, 0, 0, 0]))
	for n in kareler.size():
		var img: Image = kareler[n]
		if img.get_format() != Image.FORMAT_RGB8: img.convert(Image.FORMAT_RGB8)
		o.append_array(PackedByteArray([0x21, 0xF9, 4, 0x04, gecikme & 0xFF, (gecikme >> 8) & 0xFF, 0, 0]))
		o.append(0x2C); _u16(o, 0); _u16(o, 0); _u16(o, w); _u16(o, h); o.append(0)
		o.append(8)                                        # LZW en küçük kod boyu
		var veri := _lzw(_dizinle_p(img.get_data(), w, h, pal, lut))
		var i := 0
		while i < veri.size():                             # 255 baytlık alt bloklar
			var n2 := mini(255, veri.size() - i)
			o.append(n2); o.append_array(veri.slice(i, i + n2)); i += n2
		o.append(0)
		if ilerleme.is_valid(): ilerleme.call(float(n + 1) / kareler.size())
	o.append(0x3B)
	return o

# medyan kesme: örneklenen piksellerin 15 bit histogramından 255 renk
static func uyarlanmis_palet(kareler: Array) -> PackedByteArray:
	var say := {}
	for n in range(0, kareler.size(), 2):
		var d: PackedByteArray = kareler[n].get_data()
		var i := 0
		while i < d.size():
			var key := ((d[i] >> 3) << 10) | ((d[i + 1] >> 3) << 5) | (d[i + 2] >> 3)
			say[key] = int(say.get(key, 0)) + 1
			i += 3 * 5
	var kutular := [say.keys()]
	while kutular.size() < 255:
		var en := -1; var en_skor := 0
		for bi in kutular.size():
			var b: Array = kutular[bi]
			if b.size() < 2: continue
			var ar := _aralik(b)
			var skor: int = ar[0]
			if skor > en_skor: en_skor = skor; en = bi
		if en < 0: break
		var b2: Array = kutular[en]
		var kanal: int = _aralik(b2)[1]
		var kay := (2 - kanal) * 5
		b2.sort_custom(func(x, y): return ((x >> kay) & 31) < ((y >> kay) & 31))
		var top := 0
		for key in b2: top += int(say[key])
		var yari := top / 2; var acc := 0; var kes := 1
		for j in b2.size():
			acc += int(say[b2[j]])
			if acc >= yari: kes = clampi(j + 1, 1, b2.size() - 1); break
		kutular[en] = b2.slice(0, kes); kutular.append(b2.slice(kes))
	var p := PackedByteArray(); p.resize(256 * 3)
	for bi in kutular.size():
		var r := 0.0; var g := 0.0; var bb := 0.0; var t := 0.0
		for key in kutular[bi]:
			var c := float(say[key])
			r += ((key >> 10) & 31) * c; g += ((key >> 5) & 31) * c; bb += (key & 31) * c; t += c
		if t <= 0.0: continue
		p[bi * 3] = clampi(int(r / t * 8.0 + 4.0), 0, 255); p[bi * 3 + 1] = clampi(int(g / t * 8.0 + 4.0), 0, 255); p[bi * 3 + 2] = clampi(int(bb / t * 8.0 + 4.0), 0, 255)
	return p

static func _aralik(b: Array) -> Array:
	var mn := [31, 31, 31]; var mx := [0, 0, 0]
	for key in b:
		var c := [(key >> 10) & 31, (key >> 5) & 31, key & 31]
		for k in 3:
			if c[k] < mn[k]: mn[k] = c[k]
			if c[k] > mx[k]: mx[k] = c[k]
	var en := 0
	for k in 3: if mx[k] - mn[k] > mx[en] - mn[en]: en = k
	return [(mx[en] - mn[en]) * 64 + mini(b.size(), 63), en]

static func _dizinle_p(d: PackedByteArray, w: int, h: int, pal: PackedByteArray, lut: PackedInt32Array) -> PackedByteArray:
	var p := PackedByteArray(); p.resize(w * h)
	var k := 0
	for y in h:
		var by := (y & 3) * 4
		for x in w:
			var t: int = (BAYER[by + (x & 3)] - 8)            # titreme ±8
			var r := clampi(d[k * 3] + t, 0, 255); var g := clampi(d[k * 3 + 1] + t, 0, 255); var b := clampi(d[k * 3 + 2] + t, 0, 255)
			var key := ((r >> 3) << 10) | ((g >> 3) << 5) | (b >> 3)
			var v := lut[key]
			if v < 0:
				var rr := (r >> 3) * 8 + 4; var gg := (g >> 3) * 8 + 4; var bb := (b >> 3) * 8 + 4
				var en := 0; var ed := 1 << 30
				for i in 255:
					var dr := rr - pal[i * 3]; var dg := gg - pal[i * 3 + 1]; var db := bb - pal[i * 3 + 2]
					var dd := dr * dr * 3 + dg * dg * 4 + db * db * 2
					if dd < ed: ed = dd; en = i
				lut[key] = en; v = en
			p[k] = v
			k += 1
	return p

static func _u16(o: PackedByteArray, v: int): o.append(v & 0xFF); o.append((v >> 8) & 0xFF)

static func _dizinle(d: PackedByteArray, w: int, h: int) -> PackedByteArray:
	var p := PackedByteArray(); p.resize(w * h)
	var k := 0
	for y in h:
		var by := (y & 3) * 4
		for x in w:
			var t: int = BAYER[by + (x & 3)] * 3 - 22       # titreme ±~22
			var r := clampi(d[k * 3] + t, 0, 255); var g := clampi(d[k * 3 + 1] + t, 0, 255); var b := clampi(d[k * 3 + 2] + t, 0, 255)
			p[k] = ((r * 6) >> 8) * 42 + ((g * 7) >> 8) * 6 + ((b * 6) >> 8)
			k += 1
	return p

static func _lzw(px: PackedByteArray) -> PackedByteArray:
	var out := PackedByteArray()
	var acc := 0; var nb := 0
	var boy := 9; var sonraki := 258
	var sozluk := {}
	# temizle kodu
	acc |= 256 << nb; nb += boy
	var onek: int = px[0]
	for i in range(1, px.size()):
		var c: int = px[i]
		var anahtar := (onek << 8) | c
		var v = sozluk.get(anahtar)
		if v != null:
			onek = v
			continue
		acc |= onek << nb; nb += boy
		while nb >= 8: out.append(acc & 0xFF); acc >>= 8; nb -= 8
		if sonraki < 4096:
			sozluk[anahtar] = sonraki
			if sonraki == (1 << boy) and boy < 12: boy += 1
			sonraki += 1
		else:                                              # sözlük doldu: temizle
			acc |= 256 << nb; nb += boy
			while nb >= 8: out.append(acc & 0xFF); acc >>= 8; nb -= 8
			sozluk.clear(); boy = 9; sonraki = 258
		onek = c
	acc |= onek << nb; nb += boy
	if sonraki < 4096 and sonraki == (1 << boy) and boy < 12: boy += 1
	acc |= 257 << nb; nb += boy
	while nb > 0: out.append(acc & 0xFF); acc >>= 8; nb -= 8
	return out
