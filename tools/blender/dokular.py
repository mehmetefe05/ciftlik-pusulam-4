import numpy as np
from PIL import Image, ImageDraw, ImageFilter
rng = np.random.default_rng(7)
OUT = "/home/claude/model/tex/"
import os; os.makedirs(OUT, exist_ok=True)

def noise(h, w, scale, oct=4, seed=None, wrapx=False):
    r = np.random.default_rng(seed) if seed is not None else rng
    acc = np.zeros((h, w)); amp = 1; tot = 0
    for o in range(oct):
        sh, sw = max(2, int(h / scale * 2**o)), max(2, int(w / scale * 2**o))
        a = r.random((sh, sw))
        if wrapx:
            a = np.concatenate([a, a[:, :1]], 1)
            im = Image.fromarray((a * 255).astype(np.uint8)).resize((w + w // (sw), h), Image.BICUBIC)
            b = np.asarray(im, float)[:, :w] / 255
        else:
            b = np.asarray(Image.fromarray((a * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), float) / 255
        acc += b * amp; tot += amp; amp *= 0.5
    return acc / tot

def save(a, name):
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(OUT + name)

def mix(c1, c2, t):
    t = t[..., None]
    return np.array(c1) * (1 - t) + np.array(c2) * t

# ---------- döner koni: u = çevre, v = yükseklik (v=0 üst), 28 katman ----------
H, W, L = 1024, 1024, 28
v = np.linspace(0, 1, H)[:, None] * np.ones((1, W))
n1 = noise(H, W, 48, 5, 1); n2 = noise(H, W, 10, 3, 2)
wave = (noise(H, W, 160, 2, 3) - 0.5) * 0.35
f = (v * L + wave) % 1.0
ridge = np.clip(1 - np.abs(f - 0.45) / 0.45, 0, 1) ** 1.6      # katmanın dışa çıkan kısmı
groove = np.exp(-((f - 0.97) / 0.06) ** 2) + np.exp(-((f + 0.03) / 0.06) ** 2)
layer_rand = np.random.default_rng(30).uniform(-0.25, 0.25, L + 2)
lr = layer_rand[np.clip((v * L + wave).astype(int), 0, L + 1)]
base = mix((206, 138, 70), (138, 68, 22), np.clip(ridge * 0.8 + n1 * 0.35 + lr, 0, 1))  # içi açık, dışı kızarmış
base = mix(base, (96, 46, 14), np.clip((n2 - 0.58) * 4, 0, 1) * ridge)  # çıtır uçlar
base = mix(base, (236, 196, 130), groove * 0.6)                    # katman arası yağlı açık çizgi
fib = noise(H, W, 3, 2, 4)
base *= (0.88 + 0.24 * fib)[..., None]
spec = np.clip((noise(H, W, 6, 2, 5) - 0.75) * 5, 0, 1) * ridge
base = mix(base, (240, 190, 140), spec * 0.5)
save(base, "doner_cone.png")

# döner üst/alt kesiti: halka halka katmanlar
S = 512
y, x = np.mgrid[0:S, 0:S] / S - 0.5
rr = np.sqrt(x * x + y * y) * 2
ang = np.arctan2(y, x)
rings = (rr * 14 + (noise(S, S, 40, 3, 6) - 0.5) * 1.2) % 1
top = mix((228, 172, 108), (170, 98, 42), np.clip(np.abs(rings - 0.5) * 2, 0, 1) ** 2)
top = mix(top, (120, 60, 20), np.clip((rr - 0.85) * 8, 0, 1))
top *= (0.9 + 0.2 * noise(S, S, 4, 2, 7))[..., None]
save(top, "doner_top.png")

# kesilmiş et parçası dokusu: u = uzunluk, v = en
h, w = 128, 512
vv = np.linspace(0, 1, h)[:, None] * np.ones((1, w))
edge = np.clip(np.abs(vv - 0.5) * 2, 0, 1) ** 3
fib = noise(h, w, 2, 2, 8)
m = mix((206, 140, 72), (118, 58, 18), np.clip(edge + (noise(h, w, 20, 3, 9) - 0.5) * 0.8, 0, 1))
m = mix(m, (80, 34, 12), np.clip((noise(h, w, 8, 3, 10) - 0.68) * 5, 0, 1))
m *= (0.85 + 0.3 * fib)[..., None]
save(m, "shaving.png")

# ekmek kabuğu: u = boy, v = kesit açısı (v=0.25 üst)
H2, W2 = 512, 1024
v2 = np.linspace(0, 1, H2)[:, None] * np.ones((1, W2))
u2 = np.linspace(0, 1, W2)[None, :] * np.ones((H2, 1))
top_w = np.clip(np.cos((v2 - 0.25) * 2 * np.pi), 0, 1)        # üstte 1
bot_w = np.clip(-np.cos((v2 - 0.25) * 2 * np.pi), 0, 1)
ends = np.abs(u2 - 0.5) * 2
c = mix((236, 200, 140), (186, 112, 42), top_w ** 0.7)          # yanlar açık, üst kızarık
c = mix(c, (150, 82, 28), np.clip(top_w * ends ** 2 * 1.3, 0, 1)) # uçlar daha koyu
c = mix(c, (214, 168, 108), bot_w ** 0.8 * 0.8)
slash = np.exp(-((v2 - 0.25) / 0.03) ** 2) * np.clip(1 - ends ** 3, 0, 1)
c = mix(c, (244, 222, 172), slash * 0.9)                         # çizik yeri açık
cr = noise(H2, W2, 12, 4, 11)
c *= (0.86 + 0.26 * cr)[..., None]
flour = (rng.random((H2, W2)) > 0.996) * bot_w
c = mix(c, (250, 245, 235), np.clip(flour * 1.0, 0, 1))
save(c, "bread_crust.png")

# ekmek içi
S = 512
b = np.full((S, S, 3), 240.0) * np.array([1, 0.97, 0.9])
holes = noise(S, S, 5, 2, 12)
b *= (1 - np.clip((holes - 0.62) * 3, 0, 0.35))[..., None]
b *= (0.93 + 0.1 * noise(S, S, 2, 1, 13))[..., None]
save(b, "bread_crumb.png")

# lavaş: kahverengi pişme kabarcıkları
S = 512
l = np.full((S, S, 3), 1.0) * np.array([238, 220, 182])
spots = noise(S, S, 10, 4, 14)
l = mix(l, (196, 146, 82), np.clip((spots - 0.58) * 4, 0, 1))
l = mix(l, (130, 82, 40), np.clip((spots - 0.7) * 6, 0, 1) * 0.8)
l *= (0.94 + 0.1 * noise(S, S, 3, 2, 15))[..., None]
save(l, "lavas2.png")

# dürüm kâğıdı
S = 256
p = np.full((S, S, 3), 1.0) * np.array([246, 242, 232])
yy = np.mgrid[0:S, 0:S][1]
stripe = ((yy // 16) % 4 == 0)
p[stripe] = (200, 40, 32)
p *= (0.95 + 0.08 * noise(S, S, 8, 2, 16))[..., None]
save(p, "paper.png")

# ------------- iç malzeme katmanları (şeffaf), 512x256 -------------
def layer(name, draw_fn, n, seed):
    img = Image.new("RGBA", (512, 256), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    r = np.random.default_rng(seed)
    for i in range(n):
        draw_fn(d, r, float(r.uniform(30, 482)), float(r.uniform(34, 222)))
    img = img.filter(ImageFilter.SMOOTH)
    al = img.split()[3].filter(ImageFilter.GaussianBlur(3))
    sh = Image.new("RGBA", img.size, (40, 20, 5, 0))
    sh.putalpha(al.point(lambda v: int(v * 0.55)))
    base = Image.new("RGBA", img.size, (0, 0, 0, 0))
    base.alpha_composite(sh, (3, 4))
    base.alpha_composite(img)
    img = base
    a = np.asarray(img, float)
    shade = 0.85 + 0.3 * noise(256, 512, 6, 2, seed)
    a[..., :3] *= shade[..., None]
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(OUT + name)

def meat(d, r, x, y):
    L = r.uniform(44, 72); w = r.uniform(15, 24); a = r.uniform(0, np.pi)
    pts = []
    for k in range(10):
        t = k / 9
        px = x + (t - 0.5) * L * np.cos(a); py = y + (t - 0.5) * L * np.sin(a)
        off = w * (0.6 + 0.4 * r.random()) * np.sin(np.pi * t) ** 0.5
        pts.append((px - off * np.sin(a), py + off * np.cos(a)))
    for k in range(9, -1, -1):
        t = k / 9
        px = x + (t - 0.5) * L * np.cos(a); py = y + (t - 0.5) * L * np.sin(a)
        off = w * (0.6 + 0.4 * r.random()) * np.sin(np.pi * t) ** 0.5
        pts.append((px + off * np.sin(a), py - off * np.cos(a)))
    col = tuple(int(c) for c in np.array([168, 96, 44]) * r.uniform(0.75, 1.15))
    d.polygon(pts, fill=col + (255,), outline=(90, 40, 15, 255))

def tomato(d, r, x, y):
    R = r.uniform(24, 31)
    d.pieslice([x - R, y - R, x + R, y + R], r.uniform(0, 360), 0, fill=(205, 30, 25, 255)) if False else None
    d.ellipse([x - R, y - R, x + R, y + R], fill=(200, 28, 22, 255))
    d.ellipse([x - R * 0.82, y - R * 0.82, x + R * 0.82, y + R * 0.82], fill=(232, 70, 50, 255))
    for k in range(3):
        a = k * 2.094 + r.uniform(0, 1)
        cx, cy = x + np.cos(a) * R * 0.42, y + np.sin(a) * R * 0.42
        d.ellipse([cx - R * 0.26, cy - R * 0.2, cx + R * 0.26, cy + R * 0.2], fill=(245, 150, 70, 255))
        d.ellipse([cx - 2, cy - 2, cx + 2, cy + 2], fill=(250, 220, 140, 255))
    d.ellipse([x - R * 0.15, y - R * 0.15, x + R * 0.15, y + R * 0.15], fill=(240, 110, 80, 255))

def onion(d, r, x, y):
    R = r.uniform(22, 30)
    for k in range(3):
        rr = R * (1 - k * 0.28)
        d.arc([x - rr, y - rr, x + rr, y + rr], r.uniform(0, 90), r.uniform(250, 360), fill=(150, 50, 120, 255), width=6)
        d.arc([x - rr + 3, y - rr + 3, x + rr - 3, y + rr - 3], 0, 360, fill=(235, 215, 235, 255), width=2)

def lettuce(d, r, x, y):
    L = r.uniform(45, 80); a = r.uniform(0, np.pi)
    pts = []
    for k in range(14):
        t = k / 13
        px = x + (t - 0.5) * L * np.cos(a) + r.normal(0, 2); py = y + (t - 0.5) * L * np.sin(a) + r.normal(0, 2)
        pts.append((px, py))
    g = tuple(int(c) for c in np.array([90, 170, 50]) * r.uniform(0.8, 1.2))
    d.line(pts, fill=g + (255,), width=int(r.uniform(16, 24)), joint="curve")
    d.line(pts, fill=(200, 235, 150, 255), width=3)

layer("fill_et.png", meat, 55, 21)
layer("fill_domates.png", tomato, 11, 22)
layer("fill_sogan.png", onion, 12, 23)
layer("fill_marul.png", lettuce, 22, 24)
print("ok")

# ------------- aşama 2: kırmızı et, soslar, baharatlar -------------
et = np.asarray(Image.open(OUT + "fill_et.png"), float)
et[..., 0] *= 0.82; et[..., 1] *= 0.62; et[..., 2] *= 0.55
Image.fromarray(np.clip(et, 0, 255).astype(np.uint8)).save(OUT + "fill_kirmizi.png")

def sauce_zigzag(name, col, width, seed):
    img = Image.new("RGBA", (512, 256), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    r = np.random.default_rng(seed)
    for row in range(2):
        pts = []
        y0 = 90 + row * 80 + r.uniform(-10, 10)
        for k in range(15):
            x = 40 + k * 31
            y = y0 + (28 if k % 2 else -28) + r.uniform(-6, 6)
            pts.append((x, y))
        d.line(pts, fill=col + (255,), width=width, joint="curve")
        hl = tuple(min(255, int(c * 1.25 + 40)) for c in col)
        d.line([(x + 2, y - 2) for x, y in pts], fill=hl + (255,), width=max(2, width // 4), joint="curve")
    img = img.filter(ImageFilter.SMOOTH)
    img.save(OUT + name)

sauce_zigzag("fill_aci_sos.png", (150, 20, 10), 11, 31)
sauce_zigzag("fill_mayonez.png", (245, 232, 180), 12, 32)
sauce_zigzag("fill_ketcap.png", (210, 25, 20), 11, 33)

def blobs(name, col, n, rmin, rmax, seed, alpha=255):
    img = Image.new("RGBA", (512, 256), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    r = np.random.default_rng(seed)
    for i in range(n):
        x, y = r.uniform(60, 452), r.uniform(50, 206)
        rx, ry = r.uniform(rmin, rmax), r.uniform(rmin, rmax) * 0.7
        d.ellipse([x - rx, y - ry, x + rx, y + ry], fill=col + (alpha,))
    img = img.filter(ImageFilter.GaussianBlur(1.2))
    a = np.asarray(img, float)
    a[..., 3] = np.where(a[..., 3] > 60, 255, 0)
    Image.fromarray(a.astype(np.uint8)).save(OUT + name)

blobs("fill_yogurt.png", (248, 248, 240), 9, 26, 40, 34)
blobs("fill_sos_domates.png", (190, 40, 20), 26, 18, 34, 35)

def specks(name, cols, n, seed):
    img = Image.new("RGBA", (512, 256), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    r = np.random.default_rng(seed)
    for i in range(n):
        x, y = r.uniform(30, 482), r.uniform(30, 226)
        s = r.uniform(1.5, 3.5)
        c = cols[r.integers(0, len(cols))]
        d.polygon([(x - s, y), (x, y - s * 0.7), (x + s, y + s * 0.3), (x - s * 0.2, y + s)], fill=c + (255,))
    img.save(OUT + name)

specks("fill_pul_biber.png", [(190, 30, 15), (150, 20, 10), (230, 150, 40)], 700, 36)
specks("fill_sumak.png", [(120, 20, 45), (90, 15, 35), (150, 40, 60)], 900, 37)
print("ok2")
