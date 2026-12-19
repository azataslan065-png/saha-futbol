#!/usr/bin/env python3
# SAHA FUTBOL efekt sesleri (Y11): fiziksel modele dayalı özgün sentez, hepsi aynı "açık stadyum" yankısıyla (uyumlu).
#  Vuruş = topun derisinin şaklaması (çok kısa geniş bant tıkırtı) + deri/ayak çarpması (orta frekans patlama)
#          + gövde gümbürtüsü (perdesi düşen alçak ton) + şişik topun hava boşluğu çınlaması (kısa, alçak seviye)
#  Direk = gümbürtü + içi boş çelik borunun uyumsuz kısmi tonları (yavaş sönen çınlama)
#  Ağ    = topun ağa girişi: ağ ipliklerinin dalgalanmasıyla titreyen hışırtı
#  Düdük = bilyesiz hakem düdüğü: üç odacığın birbirine yakın tonları (pürüzlü vuruşma) + nefes
# Çıktı: varliklar/ses/*.wav (44,1 kHz, 16 bit, mono). Çalıştırma: python3 araclar/ses_uret.py
import os, wave
import numpy as np
from scipy import signal

HZ = 44100
rng = np.random.default_rng(2026)
CIKTI = os.path.join(os.path.dirname(__file__), "..", "varliklar", "ses")

def t_(sure): return np.arange(int(sure * HZ)) / HZ

def bant(x, alt, ust, derece=4):
    sos = signal.butter(derece, [alt, ust], btype="band", fs=HZ, output="sos")
    return signal.sosfilt(sos, x)

def alcak(x, f, derece=4): return signal.sosfilt(signal.butter(derece, f, btype="low", fs=HZ, output="sos"), x)
def yuksek(x, f, derece=4): return signal.sosfilt(signal.butter(derece, f, btype="high", fs=HZ, output="sos"), x)
def gurultu(n): return rng.standard_normal(n)

def zarf(t, atak, sonum):
    z = np.exp(-t / sonum)
    if atak > 0: z *= np.clip(t / atak, 0, 1)
    return z

def sweep(t, f0, f1, tau):          # perdesi f0'dan f1'e üstel düşen sinüs
    f = f1 + (f0 - f1) * np.exp(-t / tau)
    return np.sin(2 * np.pi * np.cumsum(f) / HZ)

# açık stadyum yankısı: 28 ms ve 61 ms'de tribün yansımaları + seyrek, hızla sönen dağınık kuyruk (RT ≈ 0,7 sn)
def yanki_ir():
    n = int(0.9 * HZ); ir = np.zeros(n); ir[0] = 1.0
    for gec, g in [(0.028, 0.22), (0.061, 0.14), (0.093, 0.08)]: ir[int(gec * HZ)] += g
    t = t_(0.9)
    kuyruk = alcak(gurultu(n), 3500) * np.exp(-t / 0.1) * 0.035
    kuyruk[: int(0.02 * HZ)] = 0
    return ir + kuyruk

IR = yanki_ir()

def bitir(x, yanki=1.0, sure=None, tepe=0.89):
    if yanki > 0:
        islak = signal.fftconvolve(x, IR)[: len(x) + int(0.5 * HZ)]
        kuru = np.concatenate([x, np.zeros(len(islak) - len(x))])
        x = kuru + (islak - kuru) * yanki
    if sure: x = x[: int(sure * HZ)]
    x = yuksek(x, 35, 2)                  # DC / ses dışı alçak
    son = int(0.015 * HZ)                 # sonda tık olmasın
    x[-son:] *= np.linspace(1, 0, son)
    return x / (np.max(np.abs(x)) + 1e-9) * tepe

def vurus(guc, parlak, kafa=False):
    t = t_(0.35); n = len(t)
    klik = yuksek(gurultu(n), 2500) * zarf(t, 0, 0.0007 + 0.0005 * (1 - parlak)) * (0.9 * parlak)
    pat_f = 750 if kafa else 1150 + 350 * parlak
    pat = bant(gurultu(n), pat_f * 0.6, pat_f * 1.6) * zarf(t, 0.0003, 0.005 + 0.004 * (1 - guc)) * (0.9 if kafa else 0.7)
    gov = (sweep(t, 175 + 40 * guc, 85, 0.02) + 0.25 * sweep(t, 350 + 80 * guc, 170, 0.02)) * zarf(t, 0.0015, 0.03 + 0.015 * guc) * (0.9 + 0.5 * guc)
    bos = (np.sin(2 * np.pi * 410 * t) + 0.4 * np.sin(2 * np.pi * 1130 * t + 0.7)) * zarf(t, 0.001, 0.022) * 0.18
    x = klik + pat + gov + bos
    return bitir(x, 0.55 + 0.35 * guc, 0.55)

def dokunus():                       # sürüşte ayağın üstü / içiyle hafif dokunuş
    t = t_(0.12); n = len(t)
    gov = sweep(t, 140, 90, 0.015) * zarf(t, 0.002, 0.02)
    surt = alcak(gurultu(n), 3000) * zarf(t, 0.001, 0.008) * 0.35
    return bitir(gov + surt, 0.15, 0.2)

def sekme():                         # topun çime düşmesi
    t = t_(0.2); n = len(t)
    gov = sweep(t, 120, 70, 0.02) * zarf(t, 0.002, 0.035)
    cim = bant(gurultu(n), 800, 4000) * zarf(t, 0.003, 0.018) * 0.3
    return bitir(gov + cim, 0.3, 0.4)

def tutus():                         # kalecinin eldivenle topu kavraması
    t = t_(0.3); n = len(t)
    sap = bant(gurultu(n), 1200, 3200) * zarf(t, 0.0005, 0.012) * 0.8
    gov = sweep(t, 150, 95, 0.02) * zarf(t, 0.002, 0.04)
    sik = bant(gurultu(n), 300, 900) * zarf(t - 0.03, 0.02, 0.05) * (t > 0.03) * 0.25    # eldivenin sıkışması
    return bitir(sap + gov + sik, 0.45, 0.5)

def direk():
    t = t_(2.0); n = len(t)
    kisim = [(523, 1.0, 0.42), (527, 0.5, 0.4), (1436, 0.45, 0.28), (2790, 0.25, 0.17), (4570, 0.12, 0.1)]
    ton = sum(a * np.sin(2 * np.pi * f * t + rng.uniform(0, 6)) * zarf(t, 0.0008, s) for f, a, s in kisim) * 0.45
    vur = vurus(1.0, 1.0)
    vur = np.concatenate([vur, np.zeros(max(0, n - len(vur)))])[:n]
    return bitir(ton + vur * 0.9, 0.6, 2.0)

def ag():
    t = t_(0.9); n = len(t)
    hisirti = bant(gurultu(n), 900, 6000) * zarf(t, 0.02, 0.22)
    dalga = 0.65 + 0.35 * np.sin(2 * np.pi * (19 - 8 * t) * t)            # ağ ipliklerinin titreşimi yavaşlar
    gum = sweep(t, 110, 70, 0.03) * zarf(t, 0.003, 0.05) * 0.8
    return bitir(hisirti * dalga * 0.9 + gum, 0.5, 0.9)

def duduk(parcalar):                 # parcalar: [(süre, ara), ...]
    x = np.zeros(0)
    for sure, ara in parcalar:
        t = t_(sure); n = len(t)
        vib = 1 + 0.006 * np.sin(2 * np.pi * 5.5 * t)
        ton = sum(a * np.sin(2 * np.pi * np.cumsum(f * vib) / HZ) for f, a in [(2930, 1.0), (3170, 0.8), (3420, 0.55), (5860, 0.12)])
        nefes = bant(gurultu(n), 2500, 4500) * 0.25
        z = np.clip(t / 0.015, 0, 1) * np.clip((sure - t) / 0.04, 0, 1)
        z *= 1 + 0.15 * np.exp(-t / 0.05)                                   # ilk üflemede vurgu
        x = np.concatenate([x, (ton + nefes) * z, np.zeros(int(ara * HZ))])
    return bitir(x, 0.6, len(x) / HZ + 0.4, 0.8)

def gok_gurultusu():                 # uzak gök gürültüsü: alçak, yuvarlanan gürleme (3,5 sn)
    t = t_(3.5); n = len(t)
    g = alcak(gurultu(n), 160, 2) * 1.0
    zarf_ = np.exp(-t / 1.1) * (1 - np.exp(-t / 0.05))
    dalga = 0.55 + 0.45 * np.abs(np.sin(2 * np.pi * 1.3 * t + 0.6 * np.sin(2 * np.pi * 0.37 * t)))
    catir = bant(gurultu(n), 300, 1400) * np.exp(-t / 0.18) * 0.35
    return bitir(g * zarf_ * dalga + catir, 0.4, 3.5)

def avrupa_marsi():                  # Avrupa Kupası marşı (~20 sn): koro benzeri dolgun akorlar, bakır ezgi, timpani
    # Re majör ilerleme; her akor 2,5 sn. Koro: ayarı hafif kaydırılmış testere dalgalar + alçak geçiren + vibrato.
    sure = 20.0; t = t_(sure); x = np.zeros_like(t)
    akorlar = [[62, 66, 69], [59, 62, 67], [57, 62, 66], [55, 59, 62], [62, 66, 69], [64, 67, 71], [57, 61, 64], [62, 66, 69, 74]]
    nota = lambda n: 440.0 * 2 ** ((n - 69) / 12)
    for i, ak in enumerate(akorlar):
        b = i * 2.5; e = b + (3.2 if i < 7 else 4.5)
        m = (t >= b) & (t < e); tt = t[m] - b
        env = np.minimum(1, tt / 0.35) * np.minimum(1, (e - b - tt) / 0.6)
        for n in ak + [ak[0] - 12]:
            f = nota(n)
            for det in (-0.004, 0.0, 0.005):
                ff = f * (1 + det) * (1 + 0.004 * np.sin(2 * np.pi * 5.2 * tt + n))
                faz = 2 * np.pi * np.cumsum(ff) / HZ
                x[m] += 0.05 * env * (2 * ((faz / (2 * np.pi)) % 1) - 1)
    x = alcak(x, 2600)
    # bakır ezgi (tepe notalar)
    ezgi = [(0, 74, 1.2), (1.25, 76, 1.2), (2.5, 78, 2.4), (5, 76, 1.2), (6.25, 74, 1.2), (7.5, 71, 2.4), (10, 74, 1.2), (11.25, 76, 1.2),
            (12.5, 79, 2.4), (15, 76, 1.2), (16.25, 73, 1.2), (17.5, 74, 2.5)]
    for b, n, d in ezgi:
        m = (t >= b) & (t < b + d); tt = t[m] - b
        env = np.minimum(1, tt / 0.06) * np.exp(-tt * 0.6) * np.minimum(1, (d - tt) / 0.15)
        f = nota(n); faz = 2 * np.pi * f * tt
        x[m] += 0.16 * env * (np.sin(faz) + 0.5 * np.sin(2 * faz) + 0.3 * np.sin(3 * faz) + 0.15 * np.sin(4 * faz))
    # timpani: akor başlarında
    for i in range(8):
        b = i * 2.5; m = (t >= b) & (t < b + 1.6); tt = t[m] - b
        x[m] += 0.35 * np.exp(-tt * 3.5) * np.sin(2 * np.pi * (nota(38 if i % 2 == 0 else 45)) * tt) * (1 + 0.3 * np.exp(-tt * 30))
    x *= np.minimum(1, (sure - t) / 1.5)
    return bitir(x, yanki=1.6)

def tus():
    t = t_(0.05)
    x = np.sin(2 * np.pi * 2100 * t) * zarf(t, 0.0005, 0.006) + alcak(gurultu(len(t)), 6000) * zarf(t, 0, 0.0015) * 0.3
    return bitir(x, 0.0, 0.05, 0.6)

def yaz(ad, x):
    os.makedirs(CIKTI, exist_ok=True)
    v = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    with wave.open(os.path.join(CIKTI, ad + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(HZ); w.writeframes(v.tobytes())
    print(ad, "%.2f sn" % (len(x) / HZ))

if __name__ == "__main__":
    yaz("vurus_sut", vurus(1.0, 1.0))
    yaz("vurus_pas", vurus(0.45, 0.55))
    yaz("vurus_kafa", vurus(0.6, 0.3, kafa=True))
    yaz("dokunus", dokunus())
    yaz("sekme", sekme())
    yaz("tutus", tutus())
    yaz("direk", direk())
    yaz("ag", ag())
    yaz("duduk", duduk([(0.32, 0)]))                                   # faul / ofsayt / başlama
    yaz("duduk_devre", duduk([(0.35, 0.18), (0.8, 0)]))                # devre arası: kısa + uzun
    yaz("duduk_son", duduk([(0.3, 0.16), (0.3, 0.16), (1.0, 0)]))      # maç sonu: kısa + kısa + uzun
    yaz("tus", tus())
    yaz("gok_gurultusu", gok_gurultusu())
    yaz("avrupa_marsi", avrupa_marsi())
