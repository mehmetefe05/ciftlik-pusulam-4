"""Palet dokularını üretir: galeri/tex/palet.png ve galeri/tex/palet_orm.png"""
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
from palet_tanim import HUCRE, RENKLER, SUTUN  # noqa: E402

KOK = os.path.join(os.path.dirname(__file__), "..", "galeri", "tex")
boyut = HUCRE * SUTUN
renk = Image.new("RGB", (boyut, boyut), (255, 0, 255))
orm = Image.new("RGB", (boyut, boyut), (255, 128, 0))
for i, (ad, hx, pur, met) in enumerate(RENKLER):
    x, y = (i % SUTUN) * HUCRE, (i // SUTUN) * HUCRE
    c = tuple(int(hx[k:k + 2], 16) for k in (0, 2, 4))
    renk.paste(c, (x, y, x + HUCRE, y + HUCRE))
    orm.paste((255, int(pur * 255), int(met * 255)), (x, y, x + HUCRE, y + HUCRE))
renk.save(os.path.join(KOK, "palet.png"))
orm.save(os.path.join(KOK, "palet_orm.png"))
print("palet", len(RENKLER), "renk")
