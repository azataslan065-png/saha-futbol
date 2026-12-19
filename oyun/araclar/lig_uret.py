#!/usr/bin/env python3
# Lig verisi (Y8): 17 hazır takım (rastgele kurulmuş kadrolar) + kullanıcının başlangıç kadrosu + serbest oyuncu havuzu.
# Bütün oyuncu adları burada sabitlenir (oyuna kayıtlı): spiker / yorumcu isim kayıtları bu listeye göre yapılır.
# Ad + soyad birleşimleri benzersizdir. Tohum sabit: dosya her üretimde aynı çıkar.
# Çıktı: varliklar/veri/lig.json ve varliklar/veri/oyuncu_adlari.txt (Ses Kaydı sayfası için düz liste)
# Çalıştırma: python3 araclar/lig_uret.py
import json, os, random

R = random.Random(18_2026)
KOK = os.path.join(os.path.dirname(__file__), "..", "varliklar", "veri")

ADLAR = """Ahmet Mehmet Emre Burak Can Kerem Mert Oğuz Yusuf Arda Selim Barış Hakan Onur Ufuk Serkan Tolga Volkan Eren Kaan
Furkan Cem Umut Alper Batuhan Berk Bora Caner Deniz Ege Enes Erkan Ferhat Gökhan Hasan İlker İsmail Kadir Koray Levent Melih
Murat Mustafa Necati Okan Orhan Ozan Recep Rıza Salih Sami Sinan Taner Tarık Tuncay Uğur Yasin Yiğit Zafer Anıl Atakan
Baran Bülent Cengiz Doruk Emir Ertuğrul Fatih Görkem Halil Harun İbrahim Kemal Kutay Mahmut Nihat Oktay Polat Rüzgar Sefa
Şükrü Tamer Utku Vedat Yavuz Yunus Zeki Abdullah Ali Arif Aykut Bayram Cihan Çağlar Erdem Gürkan Hüseyin Kubilay Mithat""".split()
SOYADLAR = """Yılmaz Kaya Demir Şahin Çelik Yıldız Aydın Öztürk Arslan Doğan Koç Kurt Özdemir Polat Aslan Erdem Kılıç Güneş Aksoy Tekin
Bulut Keskin Ateş Uçar Acar Akın Aktaş Albayrak Altun Aral Avcı Ayhan Bayram Bilgin Bozkurt Bulduk Çakır Çetin Coşkun Demirci
Duman Duran Ekinci Elmas Erbil Eren Ergin Erkoç Ersoy Gök Gümüş Gündoğdu Güler Gürbüz Işık Kahraman Kalkan Kandemir Karaca
Karadağ Karakaya Kaplan Kara Kartal Kaçar Kocabaş Korkmaz Kuru Metin Oral Orhan Oruç Özbek Özcan Özer Özgür Özkan Öztekin
Sarı Sezer Soylu Şen Şimşek Taş Taşkın Temiz Toprak Turan Tuna Uysal Ünal Uzun Varol Yalçın Yavuz Yazıcı Yücel Zengin
Akbaş Altıntop Ağaoğlu Ceylan Doğanay Erdoğmuş Güngör Işıkçı Kurtoğlu Özçelik Sarıgül Taşkıran Uğurlu Yavuzer Yılmazer
Aydoğdu Çelikkaya Demirtaş Kılıçaslan Akgül Balcı Başaran Bektaş Cömert Dinç Ekici Erdinç Gültekin İnce Karabulut Odabaşı""".split()

# 17 hazır takım: kurgusal adlar (gerçek kulüp adı yok), kısaltma, renkler, güç, arma
TAKIMLAR = [
    ("Fehimspor FK", "FEH", "#1a40cc", "#f2d91a"), ("Mazlumspor FK", "MAZ", "#1a8c3a", "#ffffff"),
    ("Naimspor FK", "NAI", "#f2a51a", "#1a1a1a"), ("Karakaya SK", "KRK", "#2b2b2b", "#e8e8e8"),
    ("Yeşilvadi FK", "YVD", "#2f9e44", "#f1f3f5"), ("Gökova Spor", "GÖK", "#1c7ed6", "#ffffff"),
    ("Altınkum FK", "ALT", "#f0b400", "#7a1f1f"), ("Demirtepe SK", "DMR", "#5c5f66", "#e03131"),
    ("Kuzeyrüzgârı FK", "KZY", "#0b7285", "#ffffff"), ("Çamlıbel Spor", "ÇAM", "#2b8a3e", "#ffd43b"),
    ("Sarıgöl FK", "SRG", "#fab005", "#1864ab"), ("Kartaltepe SK", "KRT", "#111111", "#ffffff"),
    ("Mavikent Spor", "MVK", "#4dabf7", "#0b1f3a"), ("Kızılkaya FK", "KZL", "#c92a2a", "#ffffff"),
    ("Taşdelen SK", "TŞD", "#868e96", "#1c1c1c"), ("Akçaburun FK", "AKÇ", "#e8590c", "#ffffff"),
    ("Ilgazdağ Spor", "ILG", "#5f3dc4", "#ffffff"),
]
SEKIL = ["kalkan", "yuvarlak", "sivri", "altigen"]
DESEN = ["capraz", "dikey", "yatay", "sevron", "dortlu", "duz"]
AMBLEM = ["yildiz", "top", "tac", "dalga", "kule"]
MEVKI = ["K", "SĞB", "STP", "STP", "SLB", "SĞK", "MO", "MO", "SLK", "SF", "SF", "K", "STP", "MO", "SĞK", "SF", "SLB", "MO"]
NUMARA = [1, 2, 4, 5, 3, 7, 8, 6, 11, 9, 10, 12, 13, 14, 15, 16, 17, 18]

kullanilan = set()
def yeni_ad():
    while True:
        a, s = R.choice(ADLAR), R.choice(SOYADLAR)
        if (a, s) not in kullanilan:
            kullanilan.add((a, s)); return a, s

def oyuncu(no, mevki, guc, kaptan=False):
    a, s = yeni_ad()
    g = max(35, min(99, guc + R.randint(-9, 9)))
    f = lambda: max(30, min(99, g + R.randint(-8, 8)))
    return {"no": no, "ad": a, "soyad": s, "mevki": mevki, "guc": g, "hiz": f(), "sut": f(), "pas": f(), "kaptan": kaptan}

def kadro(guc):
    return [oyuncu(NUMARA[i], MEVKI[i], guc, i == 6) for i in range(18)]

takimlar = []
for i, (ad, kisa, forma, sort) in enumerate(TAKIMLAR):
    guc = R.randint(56, 80)
    takimlar.append({"ad": ad, "kisa": kisa, "forma": forma, "sort": sort, "guc": guc,
        "stadyum": ad.replace(" FK", "").replace(" SK", "").replace(" Spor", "") + " Stadı",
        "arma": {"sekil": R.choice(SEKIL), "desen": R.choice(DESEN), "amblem": R.choice(AMBLEM)},
        "kadro": kadro(guc - 15)})                  # oyun içi kadro gücü panel gücünün 15 altı (eski kural)
kullanici = kadro(57)
serbest = [oyuncu(0, R.choice(["K", "STP", "SĞB", "SLB", "MO", "SĞK", "SLK", "SF"]), R.randint(62, 88)) for _ in range(72)]
for o in serbest: o.pop("kaptan", None)

# Saha 1. Lig (2026-12-19): 18 alt lig takımı — üretim sırası en sonda: mevcut takım ve oyuncu adları değişmez
ALT_TAKIMLAR = [
    ("Bozkırspor", "BOZ", "#a0522d", "#f5deb3"), ("Karanfil FK", "KRF", "#d6336c", "#ffffff"), ("Ulubey SK", "ULB", "#364fc7", "#ffd43b"),
    ("Kumsal Spor", "KUM", "#f59f00", "#1971c2"), ("Ardıçlı FK", "ARD", "#2b8a3e", "#000000"), ("Çınaraltı SK", "ÇIN", "#5c940d", "#ffffff"),
    ("Tepecik Spor", "TPC", "#e67700", "#212529"), ("Kayalar FK", "KYL", "#495057", "#fab005"), ("Değirmenspor", "DEĞ", "#1098ad", "#ffffff"),
    ("Yıldırım SK", "YLD", "#f03e3e", "#fcc419"), ("Ormanlı FK", "ORM", "#2f9e44", "#e9ecef"), ("Narlıdere Spor", "NRL", "#c2255c", "#212529"),
    ("Gümüşsu FK", "GMŞ", "#adb5bd", "#1864ab"), ("Ilıca SK", "ILC", "#15aabf", "#f8f9fa"), ("Bağlarbaşı FK", "BĞL", "#7048e8", "#ffffff"),
    ("Kocataş Spor", "KCT", "#343a40", "#ff922b"), ("Pınarbaşı SK", "PNR", "#1c7ed6", "#e64980"), ("Sarıçam FK", "SRÇ", "#fcc419", "#2b8a3e"),
]
alt_takimlar = []
for ad, kisa, forma, sort in ALT_TAKIMLAR:
    guc = R.randint(48, 66)
    alt_takimlar.append({"ad": ad, "kisa": kisa, "forma": forma, "sort": sort, "guc": guc, "lig": "bir",
        "stadyum": ad.replace(" FK", "").replace(" SK", "").replace(" Spor", "").replace("spor", "") + " Stadı",
        "arma": {"sekil": R.choice(SEKIL), "desen": R.choice(DESEN), "amblem": R.choice(AMBLEM)},
        "kadro": kadro(guc - 15)})

# Avrupa Kupası (2026-12-19): 12 yabancı kulüp (kurgusal adlar) ve yabancı oyuncu adları — en sonda üretilir
Y_ADLAR = """Lucas Marco Luca Jonas Mats Erik Pablo Diego Hugo Tiago Rafael Bruno Nico Matteo Lorenzo Jan Pieter Sven Lars Henrik
Tomas Milan Marek Pavel Andrei Bogdan Dimitri Nikola Luka Ivan Kevin Thomas Julian Felix Leon Oscar Adrien Bastien Enzo Mathis
Joao Andre Sergio Alvaro Iker Unai Kasper Mikkel Oskar Viktor Stefan Dario Filip Gabriel Samuel Noah Elias Liam Ruben Jesper""".split()
Y_SOYADLAR = """Moreau Lefevre Dubois Laurent Rossi Bianchi Romano Ferrari Costa Silva Santos Pereira Almeida Fernandes Garcia Lopez Navarro
Ortega Romero Muller Schmidt Wagner Becker Hoffmann Richter Jansen DeVries Bakker Visser Smit Larsen Nielsen Hansen Lindqvist
Berg Novak Horvat Kovac Popescu Ionescu Petrov Ivanov Markovic Jovanovic Nowak Kowalski Dvorak Svoboda Esposito Conti Marino
Gallo Fontaine Mercier Girard Leclerc Ramos Vidal Castro Blanco Vogel Keller Kruger Bergstrom Holm Andersen Lund Eriksen""".split()
Y_TAKIMLAR = [
    ("Nordhavn FC", "NOR", "#0b3d91", "#ffffff"), ("Real Montaro", "RMO", "#f8f9fa", "#c9a227"), ("Porto Azul", "PAZ", "#1c4fc4", "#f1f3f5"),
    ("Sporting Vella", "SVE", "#0f9d58", "#ffffff"), ("Dynamo Karvel", "DYK", "#1e3a8a", "#e5e7eb"), ("Atletico Serrano", "ATS", "#c1121f", "#ffffff"),
    ("Olympique Lisle", "OLL", "#4dabf7", "#ffffff"), ("Inter Castellana", "INC", "#111111", "#1971c2"), ("Rapid Valdora", "RVA", "#2f9e44", "#ffffff"),
    ("Ajax Brummel", "AJB", "#ffffff", "#e03131"), ("Celtic Dunmore", "CDU", "#2b8a3e", "#ffffff"), ("Union Saint-Roch", "USR", "#fcc419", "#1d3557"),
]
y_kullanilan = set()
def y_ad():
    while True:
        a, s = R.choice(Y_ADLAR), R.choice(Y_SOYADLAR)
        if (a, s) not in y_kullanilan: y_kullanilan.add((a, s)); return a, s
yabanci = []
for ad, kisa, forma, sort in Y_TAKIMLAR:
    guc = R.randint(70, 88)
    k = []
    for i in range(18):
        a, so = y_ad(); g = max(35, min(99, guc - 15 + R.randint(-9, 9))); f = lambda: max(30, min(99, g + R.randint(-8, 8)))
        k.append({"no": NUMARA[i], "ad": a, "soyad": so, "mevki": MEVKI[i], "guc": g, "hiz": f(), "sut": f(), "pas": f(), "kaptan": i == 6})
    yabanci.append({"ad": ad, "kisa": kisa, "forma": forma, "sort": sort, "guc": guc, "lig": "yabanci",
        "stadyum": ad.split(" ")[-1] + " Arena", "arma": {"sekil": R.choice(SEKIL), "desen": R.choice(DESEN), "amblem": R.choice(AMBLEM)}, "kadro": k})

# Altyapı ve gözlemci (2026-12-19): genç oyuncu ad havuzları (kayıtlı) — yurt içi 120, yurt dışı 80
genc_yurtici = [list(yeni_ad()) for _ in range(120)]
genc_yurtdisi = [list(y_ad()) for _ in range(80)]

adlar = sorted({"%s %s" % (o["ad"], o["soyad"]) for t in takimlar + alt_takimlar + yabanci for o in t["kadro"]} | {"%s %s" % (a, b) for a, b in genc_yurtici + genc_yurtdisi} | {"%s %s" % (o["ad"], o["soyad"]) for o in kullanici + serbest})
os.makedirs(KOK, exist_ok=True)
json.dump({"surum": 2, "takimlar": takimlar, "alt_takimlar": alt_takimlar, "yabanci_takimlar": yabanci, "genc_yurtici": genc_yurtici, "genc_yurtdisi": genc_yurtdisi, "kullanici_kadro": kullanici, "serbest": serbest, "adlar": adlar},
          open(os.path.join(KOK, "lig.json"), "w", encoding="utf8"), ensure_ascii=False, indent=1)
open(os.path.join(KOK, "oyuncu_adlari.txt"), "w", encoding="utf8").write("\n".join(adlar) + "\n")
print("takım", len(takimlar), "· oyuncu adı", len(adlar))
