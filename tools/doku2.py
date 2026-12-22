"""Yenilenmiş ana dokular (v0.16): ahşap, karo zemin, fayans ve koli kartonu.
Hepsi kendi üretimimiz, döşenebilir (FFT gürültüsü). Renk ortalamaları eskileriyle aynı tutuldu: oyunun tarzı değişmez.
Kullanım: python3 tools/doku2.py oyun/tex
"""
import numpy as np, sys, os
from PIL import Image, ImageDraw, ImageFilter
O = sys.argv[1]; os.makedirs(O, exist_ok=True)
rng = np.random.default_rng(16)


def fft_gur(n, m=None, beta=2.0, fx=1.0, fy=1.0, kes=0, tohum=None):
    """Döşenebilir 1/f gürültüsü, 0..1. fx/fy: yöne göre sıklık ölçeği (lif için fx küçük)."""
    m = m or n; r = np.random.default_rng(tohum) if tohum is not None else rng
    w = r.normal(size=(m, n)); F = np.fft.fft2(w)
    ky = np.fft.fftfreq(m)[:, None] * m / fy; kx = np.fft.fftfreq(n)[None, :] * n / fx
    k = np.sqrt(kx ** 2 + ky ** 2); k[0, 0] = 1
    f = 1 / k ** (beta / 2)
    if kes: f *= np.exp(-(k / kes) ** 2)
    f[0, 0] = 0
    a = np.real(np.fft.ifft2(F * f)); a -= a.min(); return a / a.max()


def kar(a, b, t): return np.array(a, float)[None, None] * (1 - t[..., None]) + np.array(b, float)[None, None] * t[..., None]


def kaydet(a, ad): Image.fromarray(np.clip(a, 0, 255).astype('uint8')).save(f'{O}/{ad}.png'); print('DOKU', ad)


def ortala(a, hedef):
    """Ortalama rengi eski dokununkine çeker (tarz aynı kalsın)."""
    m = a.reshape(-1, 3).mean(0); return a * (np.array(hedef, float) / m)[None, None]


# ---------------- ahşap: 6 tahta, kesik tahta uçları, budak, yıllık halkalar, gözenek
def ahsap():
    N = 1024; P = 6; h = N // P; out = np.zeros((N, N, 3))
    lif = fft_gur(N, N, beta=1.8, fx=24, fy=.8)          # boyuna ince lif
    gozenek = fft_gur(N, N, beta=.6, fx=40, fy=.6)       # çok ince gözenek
    leke = fft_gur(N, N, beta=3.0)
    yy, xx = np.mgrid[0:h, 0:N].astype(float)
    for i in range(P):
        r = np.random.default_rng(100 + i)
        ton = r.uniform(-.10, .10)
        # yıllık halkalar: tahtanın ortasından geçen kemerli (katedral) desen; x'te döşenebilir
        bukum = fft_gur(N, h, beta=3.0, fx=6.0, fy=1.0, kes=6, tohum=200 + i)
        per = 1
        merkez = h * (.5 + .7 * np.sin(2 * np.pi * per * xx / N + r.uniform(0, 6.28)))
        d = np.abs(yy - merkez) + bukum * h * .22
        halka = (d / (h * r.uniform(.16, .24))) % 1.0
        halka = np.clip((halka - .45) * 1.8, 0, 1) ** 2.2 * .8      # koyu yaz odunu ince
        t = np.clip(.32 + ton + halka * .50 + (lif[i * h:(i + 1) * h] - .5) * .40 + (gozenek[i * h:(i + 1) * h] - .5) * .30, 0, 1)
        tahta = kar((204, 152, 100), (128, 82, 46), t)
        # budak (her tahtada en çok bir tane)
        if r.random() < .55:
            bx, by = r.uniform(0, N), r.uniform(.3, .7) * h
            dx = np.minimum(np.abs(xx - bx), N - np.abs(xx - bx)); dyb = yy - by
            q = np.sqrt((dx / 26) ** 2 + (dyb / 11) ** 2)
            kb = np.exp(-q ** 2 * 1.4)[..., None]; hl = (np.sin(q * 9) * .5 + .5) * np.exp(-q * .6)
            tahta = tahta * (1 - kb * .55) + np.array((90, 52, 28))[None, None] * kb * .55
            tahta *= (1 - .12 * hl * (q < 4))[..., None]
        # tahta ucu: bir ya da iki ek yeri, iki parça arasında ton farkı
        ek = sorted(r.uniform(0, N, r.integers(1, 3)))
        if len(ek) == 2 and min(ek[1] - ek[0], N - ek[1] + ek[0]) < N * .3: ek = ek[:1]
        parca = np.zeros_like(xx)
        for e in ek: parca += (xx > e)
        parca = parca % 2
        tahta *= (1 + (parca * r.uniform(-.07, .07)))[..., None]
        for e in ek:
            m = np.abs(xx - e) < 1.6
            tahta[m] *= .42
            tahta[np.abs(xx - e - 2.5) < 1.2] *= 1.07
        # kenar: üstte koyu derz, altında hafif ışık, en altta hafif gölge
        tahta[0:2] *= .40; tahta[2:4] *= .74; tahta[4:7] *= 1.05; tahta[-2:] *= .90
        out[i * h:(i + 1) * h] = tahta
    out *= (1 + (leke - .5) * .16)[..., None]
    kaydet(ortala(out, (167, 118, 75)), 'ahsap')


# ---------------- karo zemin: sırlı karo, hafif pah, derz, çizik ve kir
def karo(ad, c1, c2, n=1024, adet=4, derz=(146, 128, 108)):
    k = n // adet; a = np.zeros((n, n, 3))
    bulut = fft_gur(n, beta=2.6); ince = fft_gur(n, beta=1.0); kir = fft_gur(n, beta=3.4)
    for i in range(adet):
        for j in range(adet):
            c = np.array(c1 if (i + j) % 2 else c2, float)
            a[i * k:(i + 1) * k, j * k:(j + 1) * k] = c * (1 + rng.uniform(-.035, .035))
    a *= (1 + (bulut - .5) * .16 + (ince - .5) * .05)[..., None]
    yy, xx = np.mgrid[0:n, 0:n]; ux = xx % k; uy = yy % k
    # pah: sol-üst kenar açık, sağ-alt kenar koyu (ışık yukarıdan)
    ken = 10
    sol = np.clip(1 - ux / ken, 0, 1); ust = np.clip(1 - uy / ken, 0, 1)
    sag = np.clip(1 - (k - 1 - ux) / ken, 0, 1); alt = np.clip(1 - (k - 1 - uy) / ken, 0, 1)
    a *= (1 + .10 * np.maximum(sol, ust) ** 2 - .16 * np.maximum(sag, alt) ** 2)[..., None]
    # sır parlaması: karonun ortasında çok hafif açıklık
    mx = (ux - k / 2) / (k / 2); my = (uy - k / 2) / (k / 2)
    a *= (1 + .035 * np.exp(-(mx ** 2 + my ** 2) * 1.5))[..., None]
    # derz: kirli, hafif değişken
    dd = np.minimum(np.minimum(ux, k - 1 - ux), np.minimum(uy, k - 1 - uy))
    dz = np.array(derz, float)[None, None] * (1 + (kir[..., None] - .5) * .25)
    m = (dd < 4)[..., None]
    a = np.where(m, dz, a)
    a[(dd >= 4) & (dd < 5)] *= .85
    # kir: derz yanında ve rastgele lekelerde biraz koyu
    a *= (1 - .06 * np.clip((kir - .55) * 3, 0, 1))[..., None]
    # ince çizikler ve küçük çentikler
    im = Image.fromarray(np.clip(a, 0, 255).astype('uint8')); d = ImageDraw.Draw(im, 'RGBA')
    for _ in range(70):
        x, y = rng.uniform(0, n, 2); L = rng.uniform(8, 40); t = rng.uniform(0, 6.28)
        d.line((x, y, x + np.cos(t) * L, y + np.sin(t) * L), fill=(255, 255, 255, int(rng.uniform(10, 26))), width=1)
    for _ in range(30):
        i, j = rng.integers(0, adet, 2); kx = rng.choice([0, k - 6]); ky = rng.uniform(6, k - 12)
        x0, y0 = (j * k + kx, i * k + ky) if rng.random() < .5 else (j * k + ky, i * k + kx)
        d.ellipse((x0, y0, x0 + rng.uniform(3, 7), y0 + rng.uniform(3, 6)), fill=(*derz, 150))
    kaydet(np.asarray(im).astype(float), ad)


# ---------------- tezgâh önü fayansı: küçük sırlı fayans, dalgalı sır
def fayans(ad, renk):
    n = 512; k = 128; a = np.zeros((n, n, 3))
    dal = fft_gur(n, beta=2.2); ince = fft_gur(n, beta=1.2)
    for i in range(4):
        for j in range(4): a[i * k:(i + 1) * k, j * k:(j + 1) * k] = np.array(renk, float) * (1 + rng.uniform(-.06, .06))
    a *= (1 + (dal - .5) * .14 + (ince - .5) * .04)[..., None]
    yy, xx = np.mgrid[0:n, 0:n]; ux = xx % k; uy = yy % k
    dd = np.minimum(np.minimum(ux, k - 1 - ux), np.minimum(uy, k - 1 - uy))
    # yastık kenar: kenara doğru açılır (eski dokudaki gibi), içeride hafif koyu-açık dalga
    a += np.clip((12 - dd) * 1.6, 0, 16)[..., None]
    sol = np.clip(1 - ux / 8, 0, 1); ust = np.clip(1 - uy / 8, 0, 1)
    sag = np.clip(1 - (k - 1 - ux) / 8, 0, 1); alt = np.clip(1 - (k - 1 - uy) / 8, 0, 1)
    a *= (1 + .08 * np.maximum(sol, ust) - .12 * np.maximum(sag, alt))[..., None]
    # sır yansıması: her fayansta çapraz hafif bant
    bant = np.exp(-(((ux + uy) / k - .8) ** 2) / .02)
    a += (bant * 14)[..., None]
    a[dd < 3] = (214, 206, 190); a[(dd >= 3) & (dd < 4)] *= .82
    kaydet(a, ad)


# ---------------- koli kartonu: lifli oluklu karton, bant ve "bu taraf yukarı" oku
def karton():
    n = 1024; a = kar((206, 162, 108), (176, 128, 78), fft_gur(n, beta=2.4))
    lif = fft_gur(n, beta=1.0, fx=8, fy=.6); a *= (1 + (lif - .5) * .10)[..., None]
    yy, xx = np.mgrid[0:n, 0:n]
    a *= (1 + .018 * np.sin(xx * 2 * np.pi / 8))[..., None]   # oluk izi
    leke = fft_gur(n, beta=3.6); a *= (1 - .10 * np.clip((leke - .62) * 4, 0, 1))[..., None]
    im = Image.fromarray(np.clip(a, 0, 255).astype('uint8')); d = ImageDraw.Draw(im, 'RGBA')
    # dokunun üst yarısı: kolinin yanları (ok baskısı), alt yarısı: üst kapak (bant)
    for cx in (n * .25, n * .75):
        for s in (-1, 1):
            x = cx + s * 34; y0 = n * .10
            d.polygon([(x, y0), (x - 26, y0 + 34), (x - 9, y0 + 34), (x - 9, y0 + 92), (x + 9, y0 + 92), (x + 9, y0 + 34), (x + 26, y0 + 34)], fill=(70, 44, 24, 150))
        d.rectangle((cx - 64, n * .10 + 104, cx + 64, n * .10 + 110), fill=(70, 44, 24, 150))
    # bant (alt yarının ortasından geçer): yarı saydam, parlak
    y = int(n * .75); d.rectangle((0, y - 46, n, y + 46), fill=(214, 182, 128, 200))
    for q in range(0, n, 3): d.line((q, y - 46, q + rng.integers(-2, 3), y + 46), fill=(255, 240, 200, int(rng.uniform(0, 22))))
    d.line((0, y - 46, n, y - 46), fill=(150, 112, 66, 180), width=2); d.line((0, y + 46, n, y + 46), fill=(150, 112, 66, 180), width=2)
    # kapak ayrımı (iki kanat birleşir): bandın ortasında ince çizgi görünür
    d.line((0, y, n, y), fill=(120, 84, 48, 120), width=2)
    im = im.filter(ImageFilter.GaussianBlur(.6))
    kaydet(np.asarray(im).astype(float), 'karton')


# ---------------- saksı bitkisi yaprağı (yaprak modeli UV'si: kök solda, uç sağda)
def yaprak():
    n = 512; yy, xx = np.mgrid[0:n, 0:n] / n
    a = kar((52, 118, 46), (30, 84, 30), fft_gur(n, beta=2.2))
    damar = np.abs(yy - .5) < .008 + .006 * (1 - xx)
    a[damar] = a[damar] * .5 + np.array((150, 196, 110)) * .5
    for k in np.linspace(.12, .86, 8):
        for s in (-1, 1):
            t = (xx - k); m = (t > 0) & (np.abs((yy - .5) - s * t * .9) < .004) & (np.abs(yy - .5) < .45)
            a[m] = a[m] * .65 + np.array((120, 176, 90)) * .35
    ken = np.abs(yy - .5) * 2; a *= (1 - .18 * ken ** 2)[..., None]
    a *= (1 + .10 * (1 - xx))[..., None]
    kaydet(a, 'yaprak')


ahsap()
karo('zemin', (226, 208, 178), (168, 104, 82))
karo('zemin_sb', (226, 222, 214), (38, 38, 42)); karo('zemin_mavi', (226, 218, 200), (52, 96, 150)); karo('zemin_yesil', (226, 214, 186), (60, 110, 70))
fayans('fayans', (42, 124, 128))
for ad, r in (('fayans_kirmizi', (168, 46, 38)), ('fayans_lacivert', (36, 58, 112)), ('fayans_zumrut', (28, 112, 72)), ('fayans_krem', (222, 206, 170))): fayans(ad, r)
karton()
yaprak()
