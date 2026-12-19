"""Galeri için dokular.

1) Poly Haven (CC0) dokuları: depodaki oyun-ornekleri dalından alınıp küçültülür (tex/ph/).
2) Kendi ürettiğimiz döşenebilir dokular (tex/g_*.png): çakıl, oluklu sac, beton, sıva, deri.
3) Yazılı dokular: tabela, ofis süsleri (poster, takvim, saat, ekran), banknotlar (arayüz).
Her doku için Godot .import dosyası da yazılır: VRAM sıkıştırma + mipmap (telefon belleği için).

Kullanım: python3 tools/doku_galeri.py <poly_haven_klasoru>
"""
import json
import math
import os
import shutil
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

KOK = os.path.join(os.path.dirname(__file__), "..", "galeri")
TEX = os.path.join(KOK, "tex")
FONT = os.path.join(KOK, "font", "Montserrat.ttf")
rng = np.random.default_rng(11)


def font(boy, agirlik=b"Bold"):
    f = ImageFont.truetype(FONT, boy)
    try:
        f.set_variation_by_name(agirlik)
    except Exception:  # noqa: BLE001
        pass
    return f


# ------------------------------------------------------------------ .import dosyaları
def import_yaz(yol, normal=False, mipmap=True, sikistir=True, kayipsiz=False):
    ad = os.path.basename(yol)
    mod = 0 if kayipsiz else (2 if sikistir else 0)
    metin = f"""[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://{os.path.relpath(yol, KOK).replace(os.sep, '/')}"

[params]

compress/mode={mod}
compress/high_quality=false
compress/lossy_quality=0.7
compress/hdr_compression=1
compress/normal_map={1 if normal else 2}
compress/channel_pack=0
mipmaps/generate={'true' if mipmap else 'false'}
mipmaps/limit=-1
roughness/mode=0
roughness/src_normal=""
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
"""
    # Godot kendi uid/path alanlarını ekler; var olan dosyayı ezmeyelim ki uid değişmesin
    hedef = yol + ".import"
    if os.path.exists(hedef):
        eski = open(hedef, encoding="utf-8").read()
        if f"compress/mode={mod}" in eski and f"mipmaps/generate={'true' if mipmap else 'false'}" in eski:
            return
    with open(hedef, "w", encoding="utf-8") as f:
        f.write(metin)


def kaydet(arr_or_im, ad, normal=False, mipmap=True, kayipsiz=False):
    yol = os.path.join(TEX, ad)
    os.makedirs(os.path.dirname(yol), exist_ok=True)
    im = arr_or_im if isinstance(arr_or_im, Image.Image) else Image.fromarray(np.clip(arr_or_im, 0, 255).astype(np.uint8))
    if ad.endswith(".jpg"):
        im.convert("RGB").save(yol, quality=88)
    else:
        im.save(yol, optimize=True)
    import_yaz(yol, normal=normal, mipmap=mipmap, kayipsiz=kayipsiz)
    print(ad, im.size)


# ------------------------------------------------------------------ gürültü yardımcıları
def gurultu(n, olcekler=(4, 8, 16, 32, 64), agirlik=(1, 0.6, 0.35, 0.2, 0.12), m=None):
    m = n if m is None else m
    out = np.zeros((m, n))
    for s, a in zip(olcekler, agirlik):
        sy = max(1, int(round(s * m / n)))
        g = rng.random((sy, s))
        g2 = np.tile(g, (3, 3))
        im = Image.fromarray((g2 * 255).astype(np.uint8)).resize((n * 3, m * 3), Image.BICUBIC)
        out += np.asarray(im, dtype=float)[m:2 * m, n:2 * n] / 255.0 * a
    return out / sum(agirlik)


def normal_yap(h, guc=4.0):
    """Döşenebilir yükseklik haritasından OpenGL normal haritası."""
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * guc
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * guc
    n = np.dstack([-dx, dy, np.ones_like(h)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    return (n * 0.5 + 0.5) * 255


def sar_daire(h, cx, cy, r, deger, fn):
    """Döşenebilir (sarmalanan) daire şeklinde yükseklik/renk yaz."""
    n = h.shape[0]
    ys = np.arange(int(cy - r) - 1, int(cy + r) + 2)
    xs = np.arange(int(cx - r) - 1, int(cx + r) + 2)
    X, Y = np.meshgrid(xs, ys)
    d = np.hypot((X - cx), (Y - cy)) / r
    mask = d < 1
    fn(h, Y[mask] % n, X[mask] % n, d[mask], deger)


# ------------------------------------------------------------------ 1) Poly Haven
def poly_haven(kaynak):
    hedef = os.path.join(TEX, "ph")
    os.makedirs(hedef, exist_ok=True)
    secim = {
        # ad: (kaynak dosya, boyut)
        "ahsap_diff.jpg": ("wood_diff.jpg", 1024), "ahsap_nor.jpg": ("wood_nor.jpg", 512),
        "karo_diff.jpg": ("counter_tiles_diff.jpg", 1024), "karo_nor.jpg": ("counter_tiles_nor.jpg", 512),
        "fayans_diff.jpg": ("wall_tiles_diff.jpg", 512), "fayans_nor.jpg": ("wall_tiles_nor.jpg", 512),
        "mermer_diff.jpg": ("marble_diff.jpg", 512),
        "kumas_nor.jpg": ("fabric_nor.jpg", 512),
    }
    for ad, (k, boy) in secim.items():
        im = Image.open(os.path.join(kaynak, k)).convert("RGB")
        if im.size[0] != boy:
            im = im.resize((boy, boy), Image.LANCZOS)
        kaydet(im, "ph/" + ad, normal=ad.endswith("_nor.jpg"))
    kay = json.load(open(os.path.join(kaynak, "KAYNAKLAR.json"), encoding="utf-8"))
    eslem = {"ahsap": "wood", "karo": "counter_tiles", "fayans": "wall_tiles", "mermer": "marble", "kumas": "fabric"}
    with open(os.path.join(hedef, "KAYNAKLAR.json"), "w", encoding="utf-8") as f:
        json.dump({a: kay[b] for a, b in eslem.items()}, f, ensure_ascii=False, indent=1)


# ------------------------------------------------------------------ 2) üretilen dokular
def cakil():
    N = 1024
    taban = gurultu(N)
    h = gurultu(N, (16, 32, 64), (1, .6, .4)) * 0.25
    renk = np.zeros((N, N, 3))
    renk[...] = np.array([128, 112, 92])[None, None] * (0.8 + 0.35 * taban[..., None])

    def yaz(arr, ys, xs, d, v):
        r, yuk, c = v
        k = np.sqrt(np.clip(1 - d * d, 0, 1))
        eski = h[ys, xs]
        yeni = 0.25 + yuk * k
        sec = yeni > eski
        h[ys[sec], xs[sec]] = yeni[sec]
        golge = (0.72 + 0.28 * k[sec])[:, None]
        renk[ys[sec], xs[sec]] = c[None] * golge

    for _ in range(5200):
        x, y = rng.random(2) * N
        r = rng.uniform(3, 9) if rng.random() < .85 else rng.uniform(9, 15)
        t = rng.random()
        if t < .45:
            c = np.array([170, 164, 152]) * rng.uniform(.75, 1.1)
        elif t < .75:
            c = np.array([176, 150, 118]) * rng.uniform(.75, 1.1)
        elif t < .9:
            c = np.array([120, 116, 112]) * rng.uniform(.8, 1.15)
        else:
            c = np.array([196, 186, 168]) * rng.uniform(.85, 1.05)
        sar_daire(h, x, y, r, (r, rng.uniform(.25, .6), c), yaz)
    ince = gurultu(N, (128, 256), (1, 1))
    renk *= (0.9 + 0.2 * ince)[..., None]
    kaydet(renk, "g_cakil.jpg")
    kucuk = np.asarray(Image.fromarray((np.clip(h, 0, 1) * 255).astype(np.uint8)).resize((512, 512), Image.LANCZOS), float) / 255.0
    kaydet(normal_yap(kucuk, 3.0), "g_cakil_nor.jpg", normal=True)


def oluklu():
    """Oluklu sac: U yönünde dalga, V boyunca (yükseklik) aşağıda kir ve akıntı izleri. Gri ton: rengi malzeme verir."""
    W, H = 512, 512
    u = np.arange(W) / W
    dalga = 0.5 + 0.5 * np.sin(u * 2 * math.pi * 8)
    h = np.tile(dalga, (H, 1))
    nm = normal_yap(h * 0.6, 3.0)
    kaydet(nm, "g_oluklu_nor.png", normal=True)
    g = gurultu(W, (8, 16, 64), (1, .5, .3))
    v = np.linspace(0, 1, H)[:, None]  # 0 üst 1 alt
    akinti = gurultu(W, (64, 128), (1, .6), m=H)
    akinti = np.clip((akinti - 0.55) * 4, 0, 1) * np.clip(v * 1.4, 0, 1)
    kir = np.clip((v - 0.72) * 3.0, 0, 1) * (0.6 + 0.4 * g)
    t = 0.92 + 0.08 * g + 0.06 * (dalga[None, :] - 0.5)
    t = t * (1 - 0.18 * akinti) * (1 - 0.35 * kir)
    renk = np.dstack([t * 238, t * 236, t * 232])
    pas = np.clip((gurultu(W, (16, 32, 64), (1, .7, .5)) - 0.7) * 6, 0, 1) * np.clip(v * 1.6 - 0.3, 0, 1)
    renk = renk * (1 - pas[..., None] * 0.6) + np.array([140, 80, 45])[None, None] * pas[..., None] * 0.6
    kaydet(renk, "g_oluklu.jpg")


def beton():
    N = 512
    g = gurultu(N)
    g2 = gurultu(N, (64, 128, 256), (1, .8, .6))
    t = 0.82 + 0.16 * g + 0.08 * g2
    h = g2 * 0.3
    im = Image.fromarray((np.clip(t, 0, 1) * 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    for _ in range(900):
        x, y = rng.integers(0, N, 2)
        r = rng.uniform(.6, 1.8)
        c = int(rng.integers(150, 190))
        d.ellipse((x - r, y - r, x + r, y + r), fill=c)
    # derz çizgileri (2x2 plaka)
    for k in (0, N // 2):
        d.line((0, k, N, k), fill=110, width=3)
        d.line((k, 0, k, N), fill=110, width=3)
    a = np.asarray(im, float)
    kaydet(np.dstack([a * 1.0, a * 0.99, a * 0.96]), "g_beton.jpg")
    hh = h.copy()
    for k in (0, N // 2):
        hh[max(k - 2, 0):k + 2, :] -= 0.3
        hh[:, max(k - 2, 0):k + 2] -= 0.3
    kaydet(normal_yap(hh, 2.0), "g_beton_nor.jpg", normal=True)


def siva():
    N = 512
    g = gurultu(N, (16, 32, 64, 128, 256), (.4, .5, .6, .7, .6))
    t = 0.9 + 0.1 * g
    kaydet(np.dstack([t * 250, t * 248, t * 244]), "g_siva.jpg")
    kaydet(normal_yap(g, 1.6), "g_siva_nor.jpg", normal=True)


def deri():
    N = 512
    # hücresel desen: rastgele noktalara uzaklık (döşenebilir)
    pts = rng.random((420, 2)) * N
    ys, xs = np.mgrid[0:N, 0:N]
    d1 = np.full((N, N), 1e9)
    d2 = np.full((N, N), 1e9)
    for px, py in pts:
        dx = np.abs(xs - px)
        dx = np.minimum(dx, N - dx)
        dy = np.abs(ys - py)
        dy = np.minimum(dy, N - dy)
        d = np.hypot(dx, dy)
        k = d < d1
        d2 = np.where(k, d1, np.minimum(d2, d))
        d1 = np.where(k, d, d1)
    kenar = np.clip((d2 - d1) / 4.0, 0, 1)
    h = kenar * 0.25 + gurultu(N, (64, 128), (1, 1)) * 0.25
    t = 0.95 + 0.05 * kenar
    kaydet(np.dstack([t * 255, t * 255, t * 255]), "g_deri.jpg")
    kaydet(normal_yap(h, 2.5), "g_deri_nor.jpg", normal=True)


def tugla():
    """Alçak bahçe duvarı için tuğla (sıvasız, kırmızımsı)."""
    N = 512
    im = Image.new("RGB", (N, N), (178, 172, 160))
    d = ImageDraw.Draw(im)
    bw, bh = 128, 42
    h = np.zeros((N, N))
    for j in range(N // bh + 1):
        kay = bw // 2 if j % 2 else 0
        for i in range(-1, N // bw + 1):
            x0, y0 = i * bw + kay + 3, j * bh + 3
            c = rng.uniform(.8, 1.08)
            renk = (int(168 * c), int(86 * c), int(60 * c))
            d.rectangle((x0, y0, x0 + bw - 6, y0 + bh - 6), fill=renk)
            ya, yb = max(y0, 0), min(y0 + bh - 6, N)
            xa, xb = max(x0, 0), min(x0 + bw - 6, N)
            if ya < yb and xa < xb:
                h[ya:yb, xa:xb] = 1.0
    g = gurultu(N, (32, 64, 128), (1, .7, .5))
    a = np.asarray(im.filter(ImageFilter.GaussianBlur(0.7)), float) * (0.86 + 0.24 * g)[..., None]
    kaydet(a, "g_tugla.jpg")
    hb = np.asarray(Image.fromarray((h * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.5)), float) / 255
    kaydet(normal_yap(hb * 0.8 + g * 0.2, 2.0), "g_tugla_nor.jpg", normal=True)


# ------------------------------------------------------------------ 3) yazılı dokular
def ortala(d, kutu, metin, f, renk):
    x0, y0, x1, y1 = kutu
    b = d.textbbox((0, 0), metin, font=f)
    w, h = b[2] - b[0], b[3] - b[1]
    d.text(((x0 + x1 - w) / 2 - b[0], (y0 + y1 - h) / 2 - b[1]), metin, font=f, fill=renk)


def araba_silueti(d, x, y, s, renk):
    """Basit sedan silueti (kendi çizimimiz)."""
    p = [(0, .62), (.06, .45), (.26, .40), (.38, .18), (.66, .16), (.80, .38), (.97, .44), (1, .62)]
    d.polygon([(x + a * s, y + b * s * 0.5) for a, b in p], fill=renk)
    for cx in (.22, .78):
        r = .11 * s
        d.ellipse((x + cx * s - r, y + .31 * s - r, x + cx * s + r, y + .31 * s + r), fill=(30, 30, 34))
        r2 = r * .5
        d.ellipse((x + cx * s - r2, y + .31 * s - r2, x + cx * s + r2, y + .31 * s + r2), fill=(190, 190, 196))


def tabela():
    W, H = 1024, 320
    im = Image.new("RGB", (W, H), (22, 52, 110))
    d = ImageDraw.Draw(im)
    # degrade
    for y in range(H):
        t = y / H
        d.line((0, y, W, y), fill=(int(24 + 20 * (1 - t)), int(58 + 30 * (1 - t)), int(120 + 40 * (1 - t))))
    d.rectangle((0, H - 46, W, H), fill=(200, 32, 38))
    d.rectangle((0, 0, W, 10), fill=(245, 196, 40))
    d.rectangle((14, 22, W - 14, H - 58), outline=(245, 196, 40), width=4)
    araba_silueti(d, 40, 70, 220, (245, 196, 40))
    ortala(d, (280, 30, W - 30, 200), "OTO GALERİ", font(100, b"ExtraBold"), (255, 255, 255))
    ortala(d, (280, 190, W - 30, H - 62), "ALIM  •  SATIM  •  TEMİZ ARAÇ", font(30, b"SemiBold"), (245, 196, 40))
    ortala(d, (0, H - 46, W, H), "0532 000 00 00", font(30, b"Bold"), (255, 255, 255))
    kaydet(im, "g_tabela.png", mipmap=True)


def ofis_atlas():
    """Ofis süsleri tek atlasta (tek malzeme): 4x4 ızgara, her hücre 256 px.
    0: duvar saati  1: takvim  2: poster (2 hücre geniş, 1-2)  4: monitör ekranı  5: klavye
    6: sertifika  7: anahtar panosu  8: para sayma ekranı  9: fiyat kartı  10: harita  11: perde/jaluzi
    """
    S = 256
    im = Image.new("RGB", (S * 4, S * 4), (240, 240, 236))
    d = ImageDraw.Draw(im)

    def hucre(i):
        x, y = (i % 4) * S, (i // 4) * S
        return x, y

    # 0 saat
    x, y = hucre(0)
    d.rectangle((x, y, x + S, y + S), fill=(40, 40, 44))
    d.ellipse((x + 8, y + 8, x + S - 8, y + S - 8), fill=(250, 250, 246))
    c = (x + S / 2, y + S / 2)
    for k in range(12):
        a = k / 12 * 2 * math.pi
        r0, r1 = (88, 112) if k % 3 == 0 else (100, 112)
        d.line((c[0] + math.sin(a) * r0, c[1] - math.cos(a) * r0, c[0] + math.sin(a) * r1, c[1] - math.cos(a) * r1),
               fill=(30, 30, 30), width=6 if k % 3 == 0 else 3)
    d.line((c[0], c[1], c[0] + 52, c[1] - 30), fill=(30, 30, 30), width=8)
    d.line((c[0], c[1], c[0] - 20, c[1] - 86), fill=(30, 30, 30), width=5)
    d.ellipse((c[0] - 8, c[1] - 8, c[0] + 8, c[1] + 8), fill=(200, 30, 30))
    # 1 takvim
    x, y = hucre(1)
    d.rectangle((x, y, x + S, y + S), fill=(252, 252, 250))
    d.rectangle((x, y, x + S, y + 64), fill=(198, 34, 40))
    ortala(d, (x, y, x + S, y + 64), "ARALIK", font(36), (255, 255, 255))
    for k in range(35):
        cx_, cy_ = x + 14 + (k % 7) * 33, y + 80 + (k // 7) * 34
        renk = (200, 30, 30) if k % 7 == 6 else (60, 60, 60)
        ortala(d, (cx_, cy_, cx_ + 30, cy_ + 30), str(k + 1) if k < 31 else "", font(18, b"SemiBold"), renk)
    # 2-3 poster (yatay iki hücre)
    x, y = hucre(2)
    d.rectangle((x, y, x + 2 * S, y + S), fill=(250, 196, 40))
    d.polygon([(x, y + S), (x + 2 * S, y + 90), (x + 2 * S, y + S)], fill=(28, 60, 120))
    araba_silueti(d, x + 120, y + 70, 280, (210, 40, 40))
    ortala(d, (x, y + 8, x + 2 * S, y + 60), "TEMİZ ARAÇ, UYGUN FİYAT", font(32, b"ExtraBold"), (28, 40, 70))
    ortala(d, (x, y + 200, x + 2 * S, y + 250), "Kasabanın galericisi", font(26, b"SemiBold"), (255, 255, 255))
    # 4 monitör ekranı (galeri programı)
    x, y = hucre(4)
    d.rectangle((x, y, x + S, y + S), fill=(232, 238, 246))
    d.rectangle((x, y, x + S, y + 34), fill=(30, 90, 170))
    ortala(d, (x, y, x + S, y + 34), "GALERİ PROGRAMI", font(18), (255, 255, 255))
    for k in range(6):
        yy = y + 48 + k * 32
        d.rectangle((x + 10, yy, x + S - 10, yy + 24), fill=(255, 255, 255) if k % 2 == 0 else (222, 230, 242))
        d.rectangle((x + 14, yy + 6, x + 90, yy + 18), fill=(120, 130, 150))
        d.rectangle((x + 180, yy + 6, x + 240, yy + 18), fill=(40, 150, 80))
    # 5 klavye
    x, y = hucre(5)
    d.rectangle((x, y, x + S, y + S), fill=(36, 36, 40))
    for r_ in range(5):
        for k in range(12):
            kx, ky = x + 6 + k * 20.5, y + 40 + r_ * 36
            d.rounded_rectangle((kx, ky, kx + 17, ky + 30), 3, fill=(70, 70, 76))
    # 6 sertifika / ruhsat çerçevesi
    x, y = hucre(6)
    d.rectangle((x, y, x + S, y + S), fill=(250, 246, 232))
    d.rectangle((x + 10, y + 10, x + S - 10, y + S - 10), outline=(180, 140, 50), width=6)
    ortala(d, (x, y + 30, x + S, y + 80), "BELGE", font(36), (120, 90, 30))
    for k in range(5):
        d.line((x + 40, y + 110 + k * 24, x + S - 40, y + 110 + k * 24), fill=(160, 150, 130), width=3)
    d.ellipse((x + S - 90, y + S - 90, x + S - 40, y + S - 40), fill=(200, 40, 40))
    # 7 anahtar panosu
    x, y = hucre(7)
    d.rectangle((x, y, x + S, y + S), fill=(190, 150, 100))
    for k in range(12):
        kx, ky = x + 30 + (k % 4) * 56, y + 40 + (k // 4) * 72
        d.ellipse((kx - 5, ky - 5, kx + 5, ky + 5), fill=(90, 90, 90))
        d.line((kx, ky, kx, ky + 30), fill=(200, 200, 205), width=4)
        d.rectangle((kx - 10, ky + 30, kx + 10, ky + 48), fill=[(200, 40, 40), (40, 90, 200), (250, 200, 40), (40, 160, 80)][k % 4])
    # 8 para sayma makinesi ekranı
    x, y = hucre(8)
    d.rectangle((x, y, x + S, y + S), fill=(16, 34, 26))  # boş ekran: sayıyı oyun yazar
    # 9 fiyat kartı (sahne yazısı Label3D ile ayrıca basılır; bu kartın zemini)
    x, y = hucre(9)
    d.rectangle((x, y, x + S, y + S), fill=(255, 255, 255))
    d.rectangle((x, y, x + S, y + 60), fill=(200, 32, 38))
    ortala(d, (x, y, x + S, y + 60), "SATILIK", font(38, b"ExtraBold"), (255, 255, 255))
    # 10 kasaba haritası
    x, y = hucre(10)
    d.rectangle((x, y, x + S, y + S), fill=(226, 232, 214))
    for k in range(5):
        d.line((x + 20 + k * 50, y, x + 10 + k * 50, y + S), fill=(250, 250, 250), width=8)
        d.line((x, y + 30 + k * 48, x + S, y + 40 + k * 48), fill=(250, 250, 250), width=8)
    d.ellipse((x + 110, y + 110, x + 140, y + 140), fill=(220, 40, 40))
    # 11 jaluzi
    x, y = hucre(11)
    for k in range(16):
        d.rectangle((x, y + k * 16, x + S, y + k * 16 + 13), fill=(236, 236, 232))
        d.rectangle((x, y + k * 16 + 13, x + S, y + k * 16 + 16), fill=(170, 170, 166))
    # 12 bitki yaprağı (alfa yok, yeşil tonlar) 13 halı deseni
    x, y = hucre(12)
    d.rectangle((x, y, x + S, y + S), fill=(48, 110, 52))
    for k in range(20):
        yy = y + k * 13
        d.line((x + S / 2, y, x + 10 + (k % 2) * (S - 20), yy), fill=(70, 140, 64), width=4)
    x, y = hucre(13)
    d.rectangle((x, y, x + S, y + S), fill=(150, 40, 44))
    d.rectangle((x + 14, y + 14, x + S - 14, y + S - 14), outline=(230, 190, 120), width=8)
    d.rectangle((x + 40, y + 40, x + S - 40, y + S - 40), outline=(40, 60, 110), width=10)
    d.ellipse((x + 90, y + 90, x + S - 90, y + S - 90), fill=(230, 190, 120))
    # 14 kapı plakası "OFİS"  15 boş
    x, y = hucre(14)
    d.rectangle((x, y, x + S, y + S), fill=(230, 230, 228))
    ortala(d, (x, y, x + S, y + S), "OFİS", font(70, b"ExtraBold"), (30, 60, 120))
    kaydet(im, "g_ofis_atlas.png")


def banknotlar():
    """Arayüzde gösterilen kendi tasarımımız banknotlar (gerçek paranın kopyası değildir)."""
    for deger, renk, koyu in [(100, (196, 148, 214), (96, 50, 120)), (500, (120, 176, 210), (30, 80, 120)),
                              (10, (226, 150, 130), (130, 50, 40)), (50, (240, 180, 90), (140, 80, 20))]:
        W, H = 480, 240
        im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        d = ImageDraw.Draw(im)
        d.rounded_rectangle((0, 0, W - 1, H - 1), 14, fill=renk + (255,), outline=koyu + (255,), width=4)
        for k in range(0, W, 12):
            d.line((k, 0, k + 60, H), fill=tuple(min(255, c + 18) for c in renk) + (255,), width=2)
        d.ellipse((W - 190, 30, W - 30, 190), fill=tuple(min(255, c + 30) for c in renk) + (255,), outline=koyu + (255,), width=4)
        ortala(d, (W - 190, 30, W - 30, 190), "₺", font(110, b"ExtraBold"), koyu + (255,))
        d.text((22, 14), str(deger), font=font(86, b"ExtraBold"), fill=koyu + (255,))
        d.text((24, 120), "KASABA BANKASI", font=font(26, b"Bold"), fill=koyu + (255,))
        d.text((24, 160), f"{deger} LİRA", font=font(30, b"SemiBold"), fill=koyu + (255,))
        d.text((W - 80, H - 46), str(deger), font=font(30, b"ExtraBold"), fill=koyu + (255,))
        kaydet(im, f"ui/para_{deger}.png", mipmap=False, kayipsiz=True)


def tel():
    """Tel çit (elmas örgü), alfa ile: tek dörtgene uygulanır, ucuz."""
    S = 256
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    adim = S // 4
    for k in range(-4, 9):
        x = k * adim
        d.line((x, 0, x + S, S), fill=(190, 196, 196, 255), width=5)
        d.line((x + S, 0, x, S), fill=(190, 196, 196, 255), width=5)
    kaydet(im, "g_tel.png", kayipsiz=False)


def simgeler():
    """Alt menü simgeleri (beyaz, saydam zemin, 128 px), Mahalle Bakkalı'daki simgelerin tarzında."""
    S = 128
    B = (255, 255, 255, 255)

    def yeni():
        im = Image.new("RGBA", (S * 4, S * 4), (0, 0, 0, 0))
        return im, ImageDraw.Draw(im)

    def bitir(im, ad):
        im = im.resize((S, S), Image.LANCZOS)
        kaydet(im, f"ui/ik_{ad}.png", mipmap=False, kayipsiz=True)

    k = 4
    # saha: araba
    im, d = yeni()
    d.rounded_rectangle((40, 250, 472, 380), 40, fill=B)
    d.polygon([(110, 260), (170, 150), (340, 150), (410, 260)], fill=B)
    d.polygon([(150, 250), (190, 180), (250, 180), (250, 250)], fill=(0, 0, 0, 0))
    d.polygon([(270, 250), (270, 180), (325, 180), (370, 250)], fill=(0, 0, 0, 0))
    for x in (140, 372):
        d.ellipse((x - 58, 320, x + 58, 436), fill=(0, 0, 0, 0))
        d.ellipse((x - 44, 334, x + 44, 422), fill=B)
    bitir(im, "saha")
    # giriş: tabela
    im, d = yeni()
    d.rounded_rectangle((40, 70, 472, 270), 30, fill=B)
    d.rectangle((110, 270, 150, 470), fill=B)
    d.rectangle((362, 270, 402, 470), fill=B)
    d.rounded_rectangle((90, 130, 420, 210), 20, fill=(0, 0, 0, 0))
    bitir(im, "giris")
    # ofis: prefabrik ofis
    im, d = yeni()
    d.rectangle((40, 140, 472, 440), fill=B)
    d.rectangle((20, 110, 492, 160), fill=B)
    d.rectangle((90, 220, 230, 330), fill=(0, 0, 0, 0))
    d.rectangle((300, 230, 400, 440), fill=(0, 0, 0, 0))
    bitir(im, "ofis")
    # masa: masa ve karşıda kişi
    im, d = yeni()
    d.ellipse((196, 40, 316, 160), fill=B)
    d.pieslice((140, 160, 372, 400), 180, 360, fill=B)
    d.rectangle((30, 290, 482, 340), fill=B)
    d.rectangle((60, 340, 100, 480), fill=B)
    d.rectangle((412, 340, 452, 480), fill=B)
    bitir(im, "masa")
    # araçlarım: anahtar
    im, d = yeni()
    d.ellipse((40, 150, 240, 350), fill=B)
    d.ellipse((95, 205, 185, 295), fill=(0, 0, 0, 0))
    d.rectangle((220, 225, 470, 275), fill=B)
    d.rectangle((380, 275, 420, 340), fill=B)
    d.rectangle((310, 275, 345, 320), fill=B)
    bitir(im, "araclar")
    # bekle: saat ve ileri oku
    im, d = yeni()
    d.ellipse((30, 60, 410, 440), outline=B, width=44)
    d.line((220, 250, 220, 140), fill=B, width=40)
    d.line((220, 250, 300, 300), fill=B, width=40)
    d.polygon([(380, 330), (500, 400), (380, 470)], fill=B)
    bitir(im, "bekle")
    # gün sonu: ay
    im, d = yeni()
    d.ellipse((70, 60, 450, 440), fill=B)
    d.ellipse((170, 20, 520, 370), fill=(0, 0, 0, 0))
    bitir(im, "gun")
    # arabaya bin: direksiyon
    im, d = yeni()
    d.ellipse((40, 40, 472, 472), outline=B, width=48)
    d.ellipse((206, 206, 306, 306), fill=B)
    d.line((70, 230, 220, 256), fill=B, width=46)
    d.line((442, 230, 292, 256), fill=B, width=46)
    d.line((256, 300, 256, 450), fill=B, width=46)
    bitir(im, "bin")
    _ = k


if __name__ == "__main__":
    if len(sys.argv) > 1:
        poly_haven(sys.argv[1])
    cakil()
    oluklu()
    beton()
    siva()
    deri()
    tugla()
    tabela()
    tel()
    ofis_atlas()
    banknotlar()
    simgeler()
