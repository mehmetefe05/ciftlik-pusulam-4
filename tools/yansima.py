"""Araç boyası, krom ve camın yansıttığı çevre dokusu (eşdikdörtgen, 360x180 derece).

Gerçek araba fotoğraflarını gerçekçi gösteren şey gövdede kayan ufuk çizgisidir: üstte açık
gökyüzü, ortada koyu bina ve ağaç silüeti, altta gri asfalt. Bu doku elle (kodla) çizilir,
dışarıdan indirilmez. İki dosya üretir: keskin (vernik ve krom için) ve çok bulanık (mat yüzeyler).

    python3 yansima.py
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageFilter

KOK = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CIKTI = os.path.join(KOK, "galeri", "tex")
G, Y = 1024, 512


def uret():
    rnd = random.Random(7)
    v = (np.arange(Y) + 0.5) / Y            # 0 tepe, 0.5 ufuk, 1 dip
    u = (np.arange(G) + 0.5) / G
    U, V = np.meshgrid(u, v)
    img = np.zeros((Y, G, 3), float)

    # gökyüzü: tepede koyu mavi, ufka doğru beyazımsı
    t = np.clip(V / 0.5, 0, 1)
    tepe = np.array([0.30, 0.47, 0.76])
    ufuk = np.array([0.86, 0.91, 0.96])
    gok = tepe[None, None] * (1 - t[..., None] ** 1.6) + ufuk[None, None] * (t[..., None] ** 1.6)
    img[:] = gok
    # bulutlar: yumuşak, beyaz lekeler
    for _ in range(26):
        cu, cv = rnd.random(), rnd.uniform(0.12, 0.42)
        su, sv = rnd.uniform(0.03, 0.09), rnd.uniform(0.015, 0.04)
        du = np.minimum(abs(U - cu), 1 - abs(U - cu))
        m = np.exp(-(du / su) ** 2 - ((V - cv) / sv) ** 2) * rnd.uniform(0.35, 0.8)
        img = img * (1 - m[..., None]) + np.array([0.97, 0.97, 0.98])[None, None] * m[..., None]
    # güneş: parlak leke (boyada keskin parıltı)
    gu, gv = 0.18, 0.2
    du = np.minimum(abs(U - gu), 1 - abs(U - gu))
    d = np.sqrt((du * 2) ** 2 + (V - gv) ** 2)
    img += (np.exp(-(d / 0.012) ** 2) * 1.0 + np.exp(-(d / 0.06) ** 2) * 0.25)[..., None]

    # ufuk silüeti: binalar ve ağaçlar (koyu bant)
    sil = np.zeros(G)
    x = 0
    while x < G:
        en = rnd.randint(10, 60)
        tur = rnd.random()
        if tur < 0.45:      # bina
            h = rnd.uniform(0.02, 0.075)
            sil[x:x + en] = np.maximum(sil[x:x + en], h)
        elif tur < 0.85:    # ağaç (yuvarlak tepe)
            h = rnd.uniform(0.025, 0.06)
            xs = np.arange(en)
            sil[x:x + en] = np.maximum(sil[x:x + en], h * np.sqrt(np.clip(1 - ((xs - en / 2) / (en / 2)) ** 2, 0, 1)))
        else:               # direk
            sil[x:x + 3] = np.maximum(sil[x:x + 3], rnd.uniform(0.05, 0.1))
        x += en
    ust = 0.5 - sil[None, :]
    bant = (V >= ust) & (V < 0.5)
    renk_sil = np.array([0.16, 0.18, 0.17])
    img[bant] = renk_sil
    # bina pencereleri: silüette ufak açık noktalar
    for _ in range(400):
        px = rnd.randrange(G)
        py = int((0.5 - rnd.uniform(0.004, sil[px] if sil[px] > 0.01 else 0.004)) * Y)
        if 0 <= py < Y and bant[py, px]:
            img[py, px] = img[py, px] * 0.4 + np.array([0.55, 0.6, 0.62]) * 0.6

    # zemin: ufka yakın açık gri asfalt, aşağıda koyu (aracın altı)
    tz = np.clip((V - 0.5) / 0.5, 0, 1)
    zemin = np.array([0.40, 0.40, 0.39])[None, None] * (1 - tz[..., None] ** 0.6) + np.array([0.08, 0.08, 0.08])[None, None] * (tz[..., None] ** 0.6)
    alt = V >= 0.5
    img[alt] = zemin[alt]
    # ufuk hattında ince açık şerit (uzak yol ve kaldırım)
    img[(V >= 0.5) & (V < 0.506)] = np.array([0.62, 0.62, 0.6])

    img = np.clip(img, 0, 1)
    # sRGB
    srgb = np.where(img <= 0.0031308, img * 12.92, 1.055 * np.power(img, 1 / 2.4) - 0.055)
    im = Image.fromarray((srgb * 255 + 0.5).astype(np.uint8), "RGB")
    keskin = im.filter(ImageFilter.GaussianBlur(1.2)).resize((G // 2, Y // 2), Image.LANCZOS)
    keskin.save(os.path.join(CIKTI, "yansima.png"), optimize=True)
    bulanik = im.resize((128, 64), Image.LANCZOS).filter(ImageFilter.GaussianBlur(6)).resize((64, 32), Image.LANCZOS)
    bulanik.save(os.path.join(CIKTI, "yansima_bulanik.png"), optimize=True)
    print("yansima.png ve yansima_bulanik.png yazıldı")


if __name__ == "__main__":
    uret()
