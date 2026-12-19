"""Zemin dokularını üretir (çim, toprak, kaldırım taşı). Hepsi döşenebilir (seamless)."""
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

KOK = os.path.join(os.path.dirname(__file__), "..", "galeri", "tex")
rng = np.random.default_rng(7)


def gurultu(n, olcekler=(4, 8, 16, 32, 64), agirlik=(1, 0.6, 0.35, 0.2, 0.12)):
    out = np.zeros((n, n))
    for s, a in zip(olcekler, agirlik):
        g = rng.random((s, s))
        im = Image.fromarray((g * 255).astype(np.uint8)).resize((n, n), Image.BICUBIC)
        # döşenebilir olsun diye: küçük ızgarayı sarmalayarak büyüt
        g2 = np.tile(g, (3, 3))
        im = Image.fromarray((g2 * 255).astype(np.uint8)).resize((n * 3, n * 3), Image.BICUBIC)
        arr = np.asarray(im, dtype=float)[n:2 * n, n:2 * n] / 255.0
        out += arr * a
    out /= sum(agirlik)
    return out


def renk_karisim(n, a, b, m):
    a = np.array(a, float)
    b = np.array(b, float)
    return (a[None, None, :] * (1 - m[..., None]) + b[None, None, :] * m[..., None])


def kaydet(arr, ad):
    Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8)).save(os.path.join(KOK, ad))
    print(ad)


N = 512
# çim
g1 = gurultu(N)
g2 = gurultu(N, (16, 32, 64, 128), (1, 0.7, 0.5, 0.4))
m = np.clip((g1 - 0.35) * 2.2, 0, 1)
cim = renk_karisim(N, (96, 138, 58), (128, 160, 72), m)
cim = cim * (0.86 + 0.28 * g2[..., None])
kuru = np.clip((gurultu(N, (3, 6, 12), (1, .5, .3)) - 0.62) * 4, 0, 1)
cim = cim * (1 - kuru[..., None] * 0.35) + np.array([150, 140, 80])[None, None, :] * kuru[..., None] * 0.35
kaydet(cim, "cim.png")

# toprak (galeri sahası)
g1 = gurultu(N)
g2 = gurultu(N, (32, 64, 128), (1, 0.8, 0.6))
toprak = renk_karisim(N, (140, 110, 78), (170, 142, 105), np.clip((g1 - 0.3) * 1.8, 0, 1))
toprak = toprak * (0.84 + 0.3 * g2[..., None])
im = Image.fromarray(np.clip(toprak, 0, 255).astype(np.uint8))
d = ImageDraw.Draw(im)
for _ in range(900):  # çakıl taşları
    x, y = rng.integers(0, N, 2)
    r = int(rng.integers(1, 4))
    c = int(rng.integers(150, 215))
    d.ellipse((x - r, y - r, x + r, y + r), fill=(c, c - 10, c - 25))
kaydet(np.asarray(im), "toprak.png")

# kaldırım taşı (gri-bej, döşeme deseni)
K = 512
im = Image.new("RGB", (K, K), (120, 116, 108))
d = ImageDraw.Draw(im)
tas_w, tas_h = 64, 32
for j in range(K // tas_h):
    kay = (tas_w // 2) if j % 2 else 0
    for i in range(-1, K // tas_w + 1):
        x0 = i * tas_w + kay + 2
        y0 = j * tas_h + 2
        c = int(rng.integers(170, 198))
        renk = (c, c - 3, c - 10)
        d.rectangle((x0, y0, x0 + tas_w - 4, y0 + tas_h - 4), fill=renk)
im = im.filter(ImageFilter.GaussianBlur(0.8))
arr = np.asarray(im, float) * (0.9 + 0.18 * gurultu(K, (32, 64, 128), (1, .7, .5))[..., None])
kaydet(arr, "kaldirim.png")
