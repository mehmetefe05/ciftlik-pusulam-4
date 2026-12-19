"""Oyun seslerini üretir (hepsi kodla sentezlenir, telifsiz): galeri/ses/*.wav"""
import os
import wave

import numpy as np

KOK = os.path.join(os.path.dirname(__file__), "..", "galeri", "ses")
os.makedirs(KOK, exist_ok=True)
SR = 22050
rng = np.random.default_rng(3)


def kaydet(ad, x):
    x = np.clip(x, -1, 1)
    with wave.open(os.path.join(KOK, ad), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32000).astype(np.int16).tobytes())
    print(ad)


def gurultu(n, yumusak=8):
    g = rng.standard_normal(n)
    k = np.ones(yumusak) / yumusak
    return np.convolve(g, k, mode="same")


# motor (döngü): 1 sn, tüm frekanslar tam sayı Hz -> kusursuz döngü
t = np.arange(SR) / SR
temel = 48
motor = np.zeros_like(t)
for h, a in [(1, 1.0), (2, 0.55), (3, 0.35), (4, 0.22), (6, 0.12), (8, 0.06)]:
    motor += a * np.sin(2 * np.pi * temel * h * t + h)
# silindir vuruşu hissi: 4 zamanlı titreşim
motor *= 0.75 + 0.25 * np.sin(2 * np.pi * temel / 2 * t)
g = gurultu(SR, 30)
g = g / np.abs(g).max()
motor = motor / np.abs(motor).max() * 0.55 + g * 0.08
kaydet("motor.wav", motor * 0.8)

# çarpma: boğuk gümleme + saç tıngırtısı
n = int(SR * 0.7)
t = np.arange(n) / SR
gum = np.sin(2 * np.pi * 70 * t * (1 - t * 0.4)) * np.exp(-t * 9)
gur = gurultu(n, 3) * np.exp(-t * 14)
teneke = sum(np.sin(2 * np.pi * f * t) * np.exp(-t * d) for f, d in [(410, 11), (690, 13), (1130, 16), (1760, 20)]) * 0.25
x = gum * 0.9 + gur / np.abs(gur).max() * 0.5 + teneke
kaydet("carpma.wav", x / np.abs(x).max() * 0.9)

# tık (arayüz)
n = int(SR * 0.06)
t = np.arange(n) / SR
kaydet("tik.wav", np.sin(2 * np.pi * 1400 * t) * np.exp(-t * 90) * 0.6)

# kapı kapanması
n = int(SR * 0.5)
t = np.arange(n) / SR
x = np.sin(2 * np.pi * 95 * t) * np.exp(-t * 18) + gurultu(n, 4) * np.exp(-t * 30) * 2.0 + \
    np.sin(2 * np.pi * 820 * t) * np.exp(-t * 40) * 0.2
kaydet("kapi.wav", x / np.abs(x).max() * 0.8)

# kuş cıvıltılı kasaba ortamı (döngü, 6 sn)
n = SR * 6
t = np.arange(n) / SR
ruzgar = gurultu(n, 200)
ruzgar = ruzgar / np.abs(ruzgar).max() * 0.12
x = ruzgar.copy()
for _ in range(9):
    bas = rng.uniform(0.2, 5.4)
    f0 = rng.uniform(2600, 4200)
    for k in range(rng.integers(2, 5)):
        b = bas + k * 0.11
        m = (t > b) & (t < b + 0.07)
        tt = t[m] - b
        x[m] += np.sin(2 * np.pi * (f0 + 1800 * tt / 0.07) * tt) * np.sin(np.pi * tt / 0.07) * 0.1
kaydet("ortam.wav", x)

# para sayma makinesi: "trrrr" (motor vınlaması + saniyede ~24 kâğıt şıkırtısı), 0,8 sn
n = int(SR * 0.8)
t = np.arange(n) / SR
zarf = np.clip(t / 0.05, 0, 1) * np.clip((0.8 - t) / 0.08, 0, 1)
vin = sum(a * np.sin(2 * np.pi * f * t * (1 + 0.04 * np.clip(t / 0.15, 0, 1))) for f, a in [(170, 0.5), (340, 0.3), (510, 0.15), (1020, 0.06)])
fis = np.zeros(n)
yuksek = gurultu(n, 1) - gurultu(n, 6)  # yüksek geçiren basit süzgeç
aralik = SR / 24.0
k = 0.0
while k < n:
    i = int(k)
    m = min(n - i, int(SR * 0.018))
    fis[i:i + m] += yuksek[i:i + m] * np.exp(-np.arange(m) / (SR * 0.004)) * rng.uniform(0.7, 1.0)
    k += aralik * rng.uniform(0.85, 1.15)
x = (vin * 0.35 + fis / np.abs(fis).max() * 0.75) * zarf
kaydet("makine_tr.wav", x / np.abs(x).max() * 0.85)

# makine uyarısı: sahte banknot (iki kısa bip)
n = int(SR * 0.42)
t = np.arange(n) / SR
x = np.sin(2 * np.pi * 2300 * t) * (((t > 0.0) & (t < 0.14)) | ((t > 0.22) & (t < 0.36)))
kaydet("makine_bip.wav", x * 0.5)

# kâğıt para masaya: hafif hışırtı ve şap
n = int(SR * 0.22)
t = np.arange(n) / SR
x = (gurultu(n, 2) - gurultu(n, 9)) * np.exp(-t * 22) + np.sin(2 * np.pi * 160 * t) * np.exp(-t * 45) * 0.3
kaydet("para_kagit.wav", x / np.abs(x).max() * 0.7)

# deste masaya: tok bir pat
n = int(SR * 0.25)
t = np.arange(n) / SR
x = np.sin(2 * np.pi * 110 * t) * np.exp(-t * 35) + (gurultu(n, 3) - gurultu(n, 12)) * np.exp(-t * 40) * 0.8
kaydet("para_deste.wav", x / np.abs(x).max() * 0.8)
