"""Kasaba haritası (Blender 5 bpy modülü ile).

Bütün geometri Godot koordinatlarında kurulur (x doğu, y yukarı, z güney), en sonda
Blender'a (x, -z, y) olarak aktarılır. Çıktılar:
  galeri/models/kasaba.glb  -> parçalara (chunk) bölünmüş zemin, yol, kaldırım, bina, ağaç mesh'leri
  galeri/data/kasaba.json   -> çarpışma kutuları, tepe, yollar (mini harita), yerler, park etmiş araçlar

Malzemeler: Palet (bina, ağaç, çizgi...), Asfalt, Kaldirim, Cim, Toprak.
Kullanım: python3 tools/kasaba.py
"""
import bpy  # noqa: I001
import bmesh
import json
import math
import os
import random
import sys

from mathutils import Vector

sys.path.insert(0, os.path.dirname(__file__))
from palet_tanim import uv as palet_uv  # noqa: E402

KOK = os.path.join(os.path.dirname(__file__), "..", "galeri")
rnd = random.Random(42)

PARCA = 200.0  # chunk boyu (m)
SINIR = 300.0  # sürülebilir alan yarı genişliği

# ------------------------------------------------------------------ tepe (villa)
TEPE = dict(x=185.0, z=-215.0, r=115.0, h=11.0)


def zemin_y(x, z):
    d = math.hypot(x - TEPE["x"], z - TEPE["z"])
    if d >= TEPE["r"]:
        return 0.0
    return TEPE["h"] * 0.5 * (1 + math.cos(math.pi * d / TEPE["r"]))


# ------------------------------------------------------------------ kova (mesh toplayıcı)
class Kova:
    def __init__(self):
        self.v = []
        self.f = []  # (indeksler, uvler)

    def yuz(self, pts, uvs, ipucu=None):
        if ipucu is not None:
            a, b, c = Vector(pts[0]), Vector(pts[1]), Vector(pts[2])
            n = (b - a).cross(c - a)
            if n.length > 1e-9 and n.dot(Vector(ipucu)) < 0:
                pts = list(reversed(pts))
                uvs = list(reversed(uvs))
        base = len(self.v)
        self.v.extend(pts)
        self.f.append((list(range(base, base + len(pts))), uvs))


KOVALAR = {}  # (ad, malzeme) -> Kova


def kova(ad, malzeme):
    k = (ad, malzeme)
    if k not in KOVALAR:
        KOVALAR[k] = Kova()
    return KOVALAR[k]


def parca_adi(x, z):
    i = int((x + 450) // PARCA)
    j = int((z + 450) // PARCA)
    return f"{i}_{j}"


# palet yüzü
def pyuz(grup, pts, renk, ipucu=None):
    u = palet_uv(renk)
    kova(grup, "Palet").yuz(pts, [u] * len(pts), ipucu)


# dokulu (dünya UV) yüz
def dyuz(grup, malz, pts, ipucu=None, uvfn=None):
    if uvfn is None:
        uvs = [(p[0], p[2]) for p in pts]
    else:
        uvs = [uvfn(p) for p in pts]
    kova(grup, malz).yuz(pts, uvs, ipucu)


# ------------------------------------------------------------------ çarpışma ve veri
VERI = dict(kutular=[], silindirler=[], yollar=[], binalar=[], yerler={}, park=[], tepe=TEPE, sinir=SINIR,
            agaclar=[], lambalar=[])


def carpisma_kutu(cx, cz, sx, sz, yaw=0.0, y0=0.0, h=4.0):
    VERI["kutular"].append(dict(p=[round(cx, 2), round(y0 + h / 2, 2), round(cz, 2)], s=[round(sx, 2), round(h, 2), round(sz, 2)],
                                r=round(yaw, 4)))


def carpisma_silindir(cx, cz, r, h=3.0, y0=0.0):
    VERI["silindirler"].append(dict(p=[round(cx, 2), round(y0 + h / 2, 2), round(cz, 2)], r=round(r, 2), h=round(h, 2)))


# ------------------------------------------------------------------ geometri yardımcıları
def don(px, pz, cx, cz, yaw):
    """(px,pz) yerel noktayı yaw (radyan, y ekseni etrafında) ile döndürüp (cx,cz)'ye taşır."""
    c, s = math.cos(yaw), math.sin(yaw)
    return (cx + px * c + pz * s, cz - px * s + pz * c)


def kutu(grup, cx, cz, sx, sz, y0, h, yaw=0.0, renk="duvar_krem", ust=None, alt=False, yan_renkler=None):
    """Döndürülmüş kutu. ust: tavan rengi (None = renk). yan_renkler: [ön(+z), arka(-z), sağ(+x), sol(-x)]"""
    hx, hz = sx / 2, sz / 2
    kose = [don(-hx, -hz, cx, cz, yaw), don(hx, -hz, cx, cz, yaw), don(hx, hz, cx, cz, yaw), don(-hx, hz, cx, cz, yaw)]
    y1 = y0 + h
    mx, mz = cx, cz
    # üst
    pyuz(grup, [(kose[0][0], y1, kose[0][1]), (kose[3][0], y1, kose[3][1]), (kose[2][0], y1, kose[2][1]), (kose[1][0], y1, kose[1][1])],
         ust or renk, (0, 1, 0))
    if alt:
        pyuz(grup, [(k[0], y0, k[1]) for k in kose], renk, (0, -1, 0))
    yanlar = [(2, 3), (0, 1), (1, 2), (3, 0)]  # +z, -z, +x, -x (yerel)
    for i, (a, b) in enumerate(yanlar):
        r = yan_renkler[i] if yan_renkler else renk
        ka, kb = kose[a], kose[b]
        orta = ((ka[0] + kb[0]) / 2 - mx, 0, (ka[1] + kb[1]) / 2 - mz)
        pyuz(grup, [(ka[0], y0, ka[1]), (kb[0], y0, kb[1]), (kb[0], y1, kb[1]), (ka[0], y1, ka[1])], r, orta)


def prizma(grup, cx, cz, r, y0, h, kenar, renk, ust=None, r2=None):
    """Dikey çokgen prizma (silindir benzeri). r2: üst yarıçap (koni)."""
    r2 = r if r2 is None else r2
    noktalar = []
    for i in range(kenar):
        t = 2 * math.pi * i / kenar
        noktalar.append((math.cos(t), math.sin(t)))
    for i in range(kenar):
        a, b = noktalar[i], noktalar[(i + 1) % kenar]
        pts = [(cx + a[0] * r, y0, cz + a[1] * r), (cx + b[0] * r, y0, cz + b[1] * r),
               (cx + b[0] * r2, y0 + h, cz + b[1] * r2), (cx + a[0] * r2, y0 + h, cz + a[1] * r2)]
        if r2 < 1e-4:
            pts = pts[:3]
            pts[2] = (cx, y0 + h, cz)
        pyuz(grup, pts, renk, ((a[0] + b[0]) / 2, 0.2, (a[1] + b[1]) / 2))
    if r2 > 1e-4 and ust:
        pyuz(grup, [(cx + p[0] * r2, y0 + h, cz + p[1] * r2) for p in noktalar], ust, (0, 1, 0))


def kure(grup, cx, cy, cz, r, renk, ry=None, bozul=0.12, alt_kes=False):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1.0)
    ry = ry or r
    for f in bm.faces:
        pts = []
        for v in f.verts:
            k = 1.0 + rnd.uniform(-bozul, bozul) * 0  # köşeler ortak olsun diye aşağıda deterministik bozulma
            x, y, z = v.co.x, v.co.z, v.co.y
            h = (math.sin(x * 7.1 + cx) * math.cos(z * 5.3 + cz) * 0.5 + 0.5)
            k = 1.0 + (h - 0.5) * 2 * bozul
            pts.append((cx + x * r * k, cy + y * ry * k, cz + z * r * k))
        if alt_kes and all(p[1] < cy - ry * 0.5 for p in pts):
            continue
        n = f.normal
        pyuz(grup, pts, renk, (n.x, n.z, n.y))
    bm.free()


def pencere(grup, p0, p1, y0, y1, disari, cerceve="cerceve", cam="pencere", derin=0.04):
    """Duvar üstüne pencere: p0->p1 duvar boyunca yatay uçlar (x,z), disari: dış normal (x,z)."""
    nx, nz = disari
    o = 0.03
    f = 0.07
    ax, az = p0
    bx, bz = p1
    # çerçeve (biraz dışarıda dikdörtgen)
    pts = [(ax + nx * o, y0, az + nz * o), (bx + nx * o, y0, bz + nz * o), (bx + nx * o, y1, bz + nz * o), (ax + nx * o, y1, az + nz * o)]
    pyuz(grup, pts, cerceve, (nx, 0, nz))
    # cam (çerçevenin içinde, biraz daha dışarıda ama küçük)
    dx, dz = bx - ax, bz - az
    L = math.hypot(dx, dz)
    ux, uz = dx / L, dz / L
    o2 = o + 0.01
    cx0, cz0 = ax + ux * f, az + uz * f
    cx1, cz1 = bx - ux * f, bz - uz * f
    pts = [(cx0 + nx * o2, y0 + f, cz0 + nz * o2), (cx1 + nx * o2, y0 + f, cz1 + nz * o2), (cx1 + nx * o2, y1 - f, cz1 + nz * o2),
           (cx0 + nx * o2, y1 - f, cz0 + nz * o2)]
    pyuz(grup, pts, cam, (nx, 0, nz))
    # orta kayıt (dikey çubuk)
    mx, mz = (ax + bx) / 2, (az + bz) / 2
    w = 0.03
    pts = [(mx - ux * w + nx * (o2 + 0.005), y0 + f, mz - uz * w + nz * (o2 + 0.005)),
           (mx + ux * w + nx * (o2 + 0.005), y0 + f, mz + uz * w + nz * (o2 + 0.005)),
           (mx + ux * w + nx * (o2 + 0.005), y1 - f, mz + uz * w + nz * (o2 + 0.005)),
           (mx - ux * w + nx * (o2 + 0.005), y1 - f, mz - uz * w + nz * (o2 + 0.005))]
    pyuz(grup, pts, cerceve, (nx, 0, nz))
    # denizlik
    pts = [(ax - ux * 0.05 + nx * 0.02, y0, az - uz * 0.05 + nz * 0.02), (bx + ux * 0.05 + nx * 0.02, y0, bz + uz * 0.05 + nz * 0.02),
           (bx + ux * 0.05 + nx * 0.12, y0, bz + uz * 0.05 + nz * 0.12), (ax - ux * 0.05 + nx * 0.12, y0, az - uz * 0.05 + nz * 0.12)]
    pyuz(grup, pts, "bordur", (0, 1, 0))


def duvar_pencereleri(grup, cx, cz, sx, sz, yaw, katlar, kat_h, y0, aralik=3.2, pw=1.2, ph=1.4, zemin_atla=False, cerceve="cerceve"):
    hx, hz = sx / 2, sz / 2
    kenarlar = [((-hx, hz), (hx, hz), (0, 1)), ((hx, -hz), (-hx, -hz), (0, -1)), ((hx, hz), (hx, -hz), (1, 0)), ((-hx, -hz), (-hx, hz), (-1, 0))]
    c, s = math.cos(yaw), math.sin(yaw)
    for a, b, n in kenarlar:
        L = math.hypot(b[0] - a[0], b[1] - a[1])
        adet = max(1, int((L - 1.0) // aralik))
        bosluk = L / adet
        wn = (n[0] * c + n[1] * s, -n[0] * s + n[1] * c)
        for k in range(1 if zemin_atla else 0, katlar):
            yb = y0 + k * kat_h + 0.9
            for i in range(adet):
                t = (i + 0.5) * bosluk / L
                px = a[0] + (b[0] - a[0]) * t
                pz = a[1] + (b[1] - a[1]) * t
                ux, uz = (b[0] - a[0]) / L, (b[1] - a[1]) / L
                p0 = don(px - ux * pw / 2, pz - uz * pw / 2, cx, cz, yaw)
                p1 = don(px + ux * pw / 2, pz + uz * pw / 2, cx, cz, yaw)
                pencere(grup, p0, p1, yb, yb + ph, wn, cerceve=cerceve)


def kirma_cati(grup, cx, cz, sx, sz, y0, h, yaw, renk="cati_kiremit", tasma=0.35):
    """Kırma (dört yana eğimli) çatı."""
    hx, hz = sx / 2 + tasma, sz / 2 + tasma
    kose = [don(-hx, -hz, cx, cz, yaw), don(hx, -hz, cx, cz, yaw), don(hx, hz, cx, cz, yaw), don(-hx, hz, cx, cz, yaw)]
    # mahya
    if sx >= sz:
        m = (sx - sz) / 2
        r0, r1 = don(-m, 0, cx, cz, yaw), don(m, 0, cx, cz, yaw)
    else:
        m = (sz - sx) / 2
        r0, r1 = don(0, -m, cx, cz, yaw), don(0, m, cx, cz, yaw)
    y1 = y0 + h
    K = [(k[0], y0, k[1]) for k in kose]
    R0, R1 = (r0[0], y1, r0[1]), (r1[0], y1, r1[1])
    if sx >= sz:
        yuzler = [[K[0], K[1], R1, R0], [K[2], K[3], R0, R1], [K[1], K[2], R1], [K[3], K[0], R0]]
    else:
        yuzler = [[K[1], K[2], R1, R0], [K[3], K[0], R0, R1], [K[2], K[3], R1], [K[0], K[1], R0]]
    for pts in yuzler:
        mxp = sum(p[0] for p in pts) / len(pts) - cx
        mzp = sum(p[2] for p in pts) / len(pts) - cz
        pyuz(grup, pts, renk, (mxp, 1.5, mzp))
    # saçak altı
    pyuz(grup, K, "cati_koyu", (0, -1, 0))


def tente(grup, cx, cz, genislik, y, yaw, renk1, renk2, derin=1.4):
    """Çizgili dükkan tentesi (eğimli)."""
    serit = 0.6
    adet = max(2, int(genislik / serit))
    w = genislik / adet
    for i in range(adet):
        x0 = -genislik / 2 + i * w
        x1 = x0 + w
        a = don(x0, 0.02, cx, cz, yaw)
        b = don(x1, 0.02, cx, cz, yaw)
        c = don(x1, derin, cx, cz, yaw)
        d = don(x0, derin, cx, cz, yaw)
        r = renk1 if i % 2 == 0 else renk2
        pts = [(a[0], y, a[1]), (b[0], y, b[1]), (c[0], y - 0.6, c[1]), (d[0], y - 0.6, d[1])]
        n = don(0, 1, 0, 0, yaw)
        pyuz(grup, pts, r, (n[0], 1.2, n[1]))
        # saçak
        pts2 = [(d[0], y - 0.6, d[1]), (c[0], y - 0.6, c[1]), (c[0], y - 0.85, c[1]), (d[0], y - 0.85, d[1])]
        pyuz(grup, pts2, r, (n[0], 0, n[1]))


# ------------------------------------------------------------------ binalar
DUVARLAR = ["duvar_krem", "duvar_beyaz", "duvar_seftali", "duvar_kiremit", "duvar_sari", "duvar_mavi", "duvar_yesil", "duvar_gri"]
TENTELER = [("tente_kirmizi", "tente_beyaz"), ("tente_yesil", "tente_beyaz"), ("tente_mavi", "tente_beyaz"), ("tente_sari", "tente_beyaz")]


def bina_kaydet(cx, cz, sx, sz, yaw, tur="bina"):
    VERI["binalar"].append(dict(p=[round(cx, 1), round(cz, 1)], s=[round(sx, 1), round(sz, 1)], r=round(yaw, 3), t=tur))
    carpisma_kutu(cx, cz, sx, sz, yaw, 0.0, 8.0)


def apartman(cx, cz, sx, sz, yaw, kat=3, renk=None, dukkan=True, cati="kirma"):
    g = parca_adi(cx, cz)
    renk = renk or rnd.choice(DUVARLAR)
    kat_h = 3.0
    y0 = zemin_y(cx, cz)
    zemin_h = 3.6 if dukkan else kat_h
    H = zemin_h + (kat - 1) * kat_h
    # zemin kat biraz koyu taban şeridi
    kutu(g, cx, cz, sx, sz, y0 - 0.5, 0.9, yaw, "tas_koyu")
    kutu(g, cx, cz, sx - 0.02, sz - 0.02, y0 + 0.4, H - 0.4, yaw, renk, ust="cati_duz")
    # kat silmeleri
    for k in range(1, kat):
        yk = y0 + zemin_h + (k - 1) * kat_h
        kutu(g, cx, cz, sx + 0.12, sz + 0.12, yk - 0.12, 0.14, yaw, "bordur")
    duvar_pencereleri(g, cx, cz, sx, sz, yaw, kat, kat_h, y0 + (zemin_h - kat_h), zemin_atla=dukkan)
    if dukkan:
        # ön cephe (+z yerel) vitrin ve tente
        on = don(0, sz / 2, cx, cz, yaw)
        n = don(0, 1, 0, 0, yaw)
        ux, uz = don(1, 0, 0, 0, yaw)
        vw = sx * 0.7
        a = (on[0] - ux * vw / 2, on[1] - uz * vw / 2)
        b = (on[0] + ux * vw / 2, on[1] + uz * vw / 2)
        pencere(g, a, b, y0 + 0.5, y0 + 2.7, n, cerceve="cerceve_koyu", cam="pencere_acik")
        # kapı
        kp = don(sx * 0.42, sz / 2, cx, cz, yaw)
        ka = (kp[0] - ux * 0.5, kp[1] - uz * 0.5)
        kb = (kp[0] + ux * 0.5, kp[1] + uz * 0.5)
        pencere(g, ka, kb, y0 + 0.02, y0 + 2.4, n, cerceve="ahsap_koyu", cam="ahsap")
        r1, r2 = rnd.choice(TENTELER)
        tp = don(0, sz / 2, cx, cz, yaw)
        tente(g, tp[0], tp[1], sx * 0.85, y0 + 3.3, yaw, r1, r2)
        # tabela bandı
        tb = don(0, sz / 2 + 0.06, cx, cz, yaw)
        kutu(g, tb[0], tb[1], sx * 0.8, 0.1, y0 + 3.35, 0.6, yaw, rnd.choice(["tabela_lacivert", "tabela_yesil", "cay_kirmizi"]))
    if cati == "kirma":
        kirma_cati(g, cx, cz, sx, sz, y0 + H, min(sx, sz) * 0.28, yaw)
    else:
        # düz çatı + korkuluk + su deposu
        kutu(g, cx, cz, sx + 0.1, sz + 0.1, y0 + H, 0.5, yaw, "bordur", ust="cati_duz")
        dp = don(sx * 0.25, -sz * 0.2, cx, cz, yaw)
        prizma(g, dp[0], dp[1], 0.6, y0 + H + 0.5, 1.4, 8, "metal", "metal")
    bina_kaydet(cx, cz, sx, sz, yaw, "apartman")


def ev(cx, cz, sx, sz, yaw, kat=1, renk=None, cati_renk="cati_kiremit", bahce=0.0, cit="cit_beyaz", baca=True):
    g = parca_adi(cx, cz)
    renk = renk or rnd.choice(DUVARLAR[:6])
    y0 = zemin_y(cx, cz)
    kat_h = 2.9
    H = kat * kat_h + 0.4
    kutu(g, cx, cz, sx + 0.1, sz + 0.1, y0 - 0.6, 1.0, yaw, "tas")
    kutu(g, cx, cz, sx, sz, y0 + 0.4, H - 0.4, yaw, renk)
    duvar_pencereleri(g, cx, cz, sx, sz, yaw, kat, kat_h, y0 + 0.2, aralik=3.0, pw=1.1, ph=1.3)
    n = don(0, 1, 0, 0, yaw)
    ux, uz = don(1, 0, 0, 0, yaw)
    kp = don(-sx * 0.25, sz / 2, cx, cz, yaw)
    pencere(g, (kp[0] - ux * 0.5, kp[1] - uz * 0.5), (kp[0] + ux * 0.5, kp[1] + uz * 0.5), y0 + 0.4, y0 + 2.5, n, cerceve="cerceve",
            cam="ahsap")
    # kapı önü basamak
    bp = don(-sx * 0.25, sz / 2 + 0.5, cx, cz, yaw)
    kutu(g, bp[0], bp[1], 1.6, 1.0, y0 - 0.3, 0.7, yaw, "tas")
    kirma_cati(g, cx, cz, sx, sz, y0 + H, min(sx, sz) * 0.36, yaw, renk=cati_renk, tasma=0.5)
    if baca:
        bc = don(sx * 0.25, -sz * 0.15, cx, cz, yaw)
        kutu(g, bc[0], bc[1], 0.6, 0.6, y0 + H, min(sx, sz) * 0.36 + 0.8, yaw, "duvar_tugla", ust="tas_koyu")
    if bahce > 0:
        # bahçe çiti (ön ve yanlar), kapı boşluklu
        hx, hz = sx / 2 + bahce, sz / 2 + bahce
        cit_parcalari = [((-hx, hz), (-1.6, hz)), ((0.6, hz), (hx, hz)), ((hx, hz), (hx, -hz)), ((-hx, -hz), (-hx, hz)), ((hx, -hz), (-hx, -hz))]
        for a, b in cit_parcalari:
            pa, pb = don(a[0], a[1], cx, cz, yaw), don(b[0], b[1], cx, cz, yaw)
            L = math.hypot(pb[0] - pa[0], pb[1] - pa[1])
            if L < 0.3:
                continue
            mx, mz = (pa[0] + pb[0]) / 2, (pa[1] + pb[1]) / 2
            yw = math.atan2(-(pb[1] - pa[1]), pb[0] - pa[0])
            kutu(g, mx, mz, L, 0.08, y0, 0.9, yw, cit)
            adet = int(L / 2.0) + 1
            for i in range(adet + 1):
                t = i / adet
                kutu(g, pa[0] + (pb[0] - pa[0]) * t, pa[1] + (pb[1] - pa[1]) * t, 0.14, 0.14, y0, 1.1, yw, cit)
            carpisma_kutu(mx, mz, L, 0.3, yw, y0, 1.2)
    bina_kaydet(cx, cz, sx, sz, yaw, "ev")


# ------------------------------------------------------------------ ağaçlar ve sokak eşyası
def agac(x, z, boy=1.0, tur=None):
    g = "agac_" + parca_adi(x, z)
    y0 = zemin_y(x, z)
    tur = tur or rnd.choice(["yuvarlak", "yuvarlak", "selvi", "cift"])
    if tur == "selvi":
        prizma(g, x, z, 0.18 * boy, y0, 1.0 * boy, 5, "govde")
        prizma(g, x, z, 0.9 * boy, y0 + 0.7 * boy, 6.5 * boy, 7, "selvi", r2=0.0)
    else:
        prizma(g, x, z, 0.2 * boy, y0, 2.6 * boy, 5, "govde", r2=0.14 * boy)
        renk = rnd.choice(["yaprak", "yaprak_koyu", "yaprak_acik"])
        kure(g, x, y0 + 3.4 * boy, z, 1.9 * boy, renk, ry=1.6 * boy)
        if tur == "cift":
            kure(g, x + 0.9 * boy, y0 + 2.9 * boy, z + 0.4 * boy, 1.3 * boy, renk)
    carpisma_silindir(x, z, 0.35 * boy, 3.0, y0)
    VERI["agaclar"].append([round(x, 1), round(z, 1)])


def lamba(x, z, yon):
    g = parca_adi(x, z)
    y0 = zemin_y(x, z)
    prizma(g, x, z, 0.08, y0, 5.2, 6, "metal_koyu")
    ux, uz = yon
    kutu(g, x + ux * 0.6, z + uz * 0.6, 1.3 if abs(ux) > 0 else 0.1, 0.1 if abs(ux) > 0 else 1.3, y0 + 5.1, 0.08, 0, "metal_koyu")
    kutu(g, x + ux * 1.2, z + uz * 1.2, 0.5, 0.5, y0 + 4.9, 0.2, 0, "metal_koyu", ust="metal_koyu")
    pyuz(g, [(x + ux * 1.2 - 0.2, y0 + 4.89, z + uz * 1.2 - 0.2), (x + ux * 1.2 + 0.2, y0 + 4.89, z + uz * 1.2 - 0.2),
             (x + ux * 1.2 + 0.2, y0 + 4.89, z + uz * 1.2 + 0.2), (x + ux * 1.2 - 0.2, y0 + 4.89, z + uz * 1.2 + 0.2)], "lamba", (0, -1, 0))
    carpisma_silindir(x, z, 0.15, 5.0, y0)
    VERI["lambalar"].append([round(x + ux * 1.2, 1), round(y0 + 4.85, 2), round(z + uz * 1.2, 1)])


def bank(x, z, yaw):
    g = parca_adi(x, z)
    y0 = zemin_y(x, z)
    kutu(g, x, z, 1.8, 0.45, y0 + 0.42, 0.06, yaw, "bank")
    bp = don(0, -0.22, x, z, yaw)
    kutu(g, bp[0], bp[1], 1.8, 0.06, y0 + 0.5, 0.45, yaw, "bank")
    for s in (-0.75, 0.75):
        a = don(s, 0, x, z, yaw)
        kutu(g, a[0], a[1], 0.08, 0.45, y0, 0.45, yaw, "metal_koyu")


def saksı(x, z, boy=0.6):
    g = parca_adi(x, z)
    y0 = zemin_y(x, z)
    prizma(g, x, z, 0.35 * boy, y0, 0.5 * boy, 8, "duvar_kiremit", "toprak_koyu", r2=0.42 * boy)
    kure(g, x, y0 + 0.75 * boy, z, 0.42 * boy, "yaprak_acik")


# ------------------------------------------------------------------ zemin ve uzak dağlar
def zemin():
    N = 600.0
    adim = 12.0
    yari = N / 2 + 150
    n = int(2 * yari / adim)
    for i in range(n):
        for j in range(n):
            x0 = -yari + i * adim
            z0 = -yari + j * adim
            x1, z1 = x0 + adim, z0 + adim
            g = "zemin_" + parca_adi((x0 + x1) / 2, (z0 + z1) / 2)
            pts = [(x0, zemin_y(x0, z0), z0), (x0, zemin_y(x0, z1), z1), (x1, zemin_y(x1, z1), z1), (x1, zemin_y(x1, z0), z0)]
            dyuz(g, "Cim", pts, (0, 1, 0))
    # uzak dağ halkası (sis içinde)
    seg = 48
    for i in range(seg):
        t0 = 2 * math.pi * i / seg
        t1 = 2 * math.pi * (i + 1) / seg
        r_ic, r_dis = 470.0, 700.0
        def h(t):
            return 40 + 35 * math.sin(t * 3.0 + 1.0) * math.sin(t * 5.0) + 18 * math.sin(t * 11.0 + 2.0)
        a = (math.cos(t0) * r_ic, -2.0, math.sin(t0) * r_ic)
        b = (math.cos(t1) * r_ic, -2.0, math.sin(t1) * r_ic)
        c = (math.cos(t1) * (r_ic + 90), h(t1), math.sin(t1) * (r_ic + 90))
        d = (math.cos(t0) * (r_ic + 90), h(t0), math.sin(t0) * (r_ic + 90))
        e = (math.cos(t1) * r_dis, h(t1) * 0.6, math.sin(t1) * r_dis)
        f = (math.cos(t0) * r_dis, h(t0) * 0.6, math.sin(t0) * r_dis)
        pyuz("dag", [a, b, c, d], "cim_koyu", (-math.cos(t0), 0.5, -math.sin(t0)))
        pyuz("dag", [d, c, e, f], "selvi", (-math.cos(t0), 1.0, -math.sin(t0)))
    # her şeyin altında büyük düz zemin (uzak parçalar gizlenince boşluk görünmesin)
    dyuz("dag", "Cim", [(-900, -0.35, -900), (-900, -0.35, 900), (900, -0.35, 900), (900, -0.35, -900)], (0, 1, 0))
    # zemin dış halka (dağlara kadar)
    for i in range(seg):
        t0 = 2 * math.pi * i / seg
        t1 = 2 * math.pi * (i + 1) / seg
        pts = [(math.cos(t0) * 440, -0.05, math.sin(t0) * 440), (math.cos(t1) * 440, -0.05, math.sin(t1) * 440),
               (math.cos(t1) * 480, -2.2, math.sin(t1) * 480), (math.cos(t0) * 480, -2.2, math.sin(t0) * 480)]
        dyuz("dag", "Cim", pts, (0, 1, 0))


# ------------------------------------------------------------------ yollar
YOLLAR = [
    # ad, noktalar (x,z), genişlik, kaldırım
    ("ana_cadde", [(-300, 0), (220, 0)], 10.0, True),
    ("anayol", [(-240, -300), (-240, 300)], 10.0, False),
    ("merkez", [(0, -170), (0, 150)], 9.0, True),
    ("sanayi", [(-150, 110), (120, 110)], 8.0, True),
    ("pazar", [(120, 0), (120, 175)], 8.0, True),
    ("kuzey", [(-150, -110), (120, -110)], 8.0, True),
    ("bati", [(-150, -110), (-150, 110)], 8.0, True),
    ("villa", [(120, -110), (150, -130), (168, -165), (180, -200)], 7.0, False),
]
KAVSAK_R = 9.0  # meydan göbeği


def yol_parcala(p0, p1, adim=8.0):
    L = math.hypot(p1[0] - p0[0], p1[1] - p0[1])
    n = max(1, int(L / adim))
    return [(p0[0] + (p1[0] - p0[0]) * i / n, p0[1] + (p1[1] - p0[1]) * i / n) for i in range(n + 1)]


def kavsaklar():
    """Eksene paralel yolların kesişimleri."""
    k = []
    duz = [(a, pts, w) for a, pts, w, _ in YOLLAR if len(pts) == 2]
    for i in range(len(duz)):
        for j in range(i + 1, len(duz)):
            (a1, p, w1), (a2, q, w2) = duz[i], duz[j]
            yatay1 = abs(p[0][1] - p[1][1]) < 1e-6
            yatay2 = abs(q[0][1] - q[1][1]) < 1e-6
            if yatay1 == yatay2:
                continue
            h, v = (p, q) if yatay1 else (q, p)
            x, z = v[0][0], h[0][1]
            if min(h[0][0], h[1][0]) - 0.1 <= x <= max(h[0][0], h[1][0]) + 0.1 and min(v[0][1], v[1][1]) - 0.1 <= z <= max(v[0][1], v[1][1]) + 0.1:
                k.append((x, z, max(w1, w2)))
    return k


def yollar():
    kav = kavsaklar()
    for ad, pts, w, kald in YOLLAR:
        VERI["yollar"].append(dict(ad=ad, n=[[round(p[0], 1), round(p[1], 1)] for p in pts], w=w))
        for s in range(len(pts) - 1):
            p0, p1 = pts[s], pts[s + 1]
            dx, dz = p1[0] - p0[0], p1[1] - p0[1]
            L = math.hypot(dx, dz)
            ux, uz = dx / L, dz / L
            nx, nz = -uz, ux
            # sonraki ve önceki parçayla kesişen kısımları üst üste bindir
            ek0 = w / 2 if s > 0 else 0
            ek1 = w / 2 if s < len(pts) - 2 else 0
            a = (p0[0] - ux * ek0, p0[1] - uz * ek0)
            b = (p1[0] + ux * ek1, p1[1] + uz * ek1)
            dilim = yol_parcala(a, b, 6.0)
            for i in range(len(dilim) - 1):
                q0, q1 = dilim[i], dilim[i + 1]
                g = "yol_" + parca_adi((q0[0] + q1[0]) / 2, (q0[1] + q1[1]) / 2)
                ys = 0.04
                P = [(q0[0] + nx * w / 2, zemin_y(q0[0], q0[1]) + ys, q0[1] + nz * w / 2),
                     (q0[0] - nx * w / 2, zemin_y(q0[0], q0[1]) + ys, q0[1] - nz * w / 2),
                     (q1[0] - nx * w / 2, zemin_y(q1[0], q1[1]) + ys, q1[1] - nz * w / 2),
                     (q1[0] + nx * w / 2, zemin_y(q1[0], q1[1]) + ys, q1[1] + nz * w / 2)]
                dyuz(g, "Asfalt", P, (0, 1, 0))
                # orta kesik çizgi (kavşak yakınında yok)
                mx, mz = (q0[0] + q1[0]) / 2, (q0[1] + q1[1]) / 2
                yakin = any(math.hypot(mx - kx, mz - kz) < kw / 2 + 4 for kx, kz, kw in kav) or math.hypot(mx, mz) < KAVSAK_R + 14
                if not yakin and w >= 8 and i % 2 == 0:
                    yc = ys + 0.012
                    cw = 0.12
                    C = [(q0[0] + nx * cw, zemin_y(q0[0], q0[1]) + yc, q0[1] + nz * cw),
                         (q0[0] - nx * cw, zemin_y(q0[0], q0[1]) + yc, q0[1] - nz * cw),
                         (q1[0] - nx * cw, zemin_y(q1[0], q1[1]) + yc, q1[1] - nz * cw),
                         (q1[0] + nx * cw, zemin_y(q1[0], q1[1]) + yc, q1[1] + nz * cw)]
                    pyuz("cizgi_" + parca_adi(mx, mz), C, "cizgi_beyaz", (0, 1, 0))
                # kenar çizgileri
                if not yakin and w >= 8:
                    for t in (-1, 1):
                        o1, o2 = t * (w / 2 - 0.35), t * (w / 2 - 0.5)
                        C = [(q0[0] + nx * o1, zemin_y(q0[0], q0[1]) + ys + 0.012, q0[1] + nz * o1),
                             (q0[0] + nx * o2, zemin_y(q0[0], q0[1]) + ys + 0.012, q0[1] + nz * o2),
                             (q1[0] + nx * o2, zemin_y(q1[0], q1[1]) + ys + 0.012, q1[1] + nz * o2),
                             (q1[0] + nx * o1, zemin_y(q1[0], q1[1]) + ys + 0.012, q1[1] + nz * o1)]
                        pyuz("cizgi_" + parca_adi(mx, mz), C, "cizgi_beyaz", (0, 1, 0))
            if kald:
                kaldirimlar(p0, p1, w, kav)


def kaldirimlar(p0, p1, w, kav):
    """Düz yol boyunca iki yanda kaldırım; kavşaklarda kesilir."""
    dx, dz = p1[0] - p0[0], p1[1] - p0[1]
    L = math.hypot(dx, dz)
    ux, uz = dx / L, dz / L
    nx, nz = -uz, ux
    kw = 3.0
    h = 0.12
    # kesilecek aralıklar (yol boyunca t değerleri)
    kes = []
    for kx, kz, kww in kav + [(0.0, 0.0, 2 * (KAVSAK_R + 12))]:
        t = (kx - p0[0]) * ux + (kz - p0[1]) * uz
        d = abs((kx - p0[0]) * nx + (kz - p0[1]) * nz)
        if d < 1.0:
            kes.append((t - kww / 2 - kw - 0.5, t + kww / 2 + kw + 0.5))
    araliklar = [(0.0, L)]
    for a, b in kes:
        yeni = []
        for x0, x1 in araliklar:
            if b <= x0 or a >= x1:
                yeni.append((x0, x1))
            else:
                if a > x0:
                    yeni.append((x0, a))
                if b < x1:
                    yeni.append((b, x1))
        araliklar = yeni
    for t0, t1 in araliklar:
        if t1 - t0 < 2:
            continue
        for side in (-1, 1):
            o_ic = side * (w / 2)
            o_dis = side * (w / 2 + kw)
            for q0t, q1t in [(t0 + i * 6.0, min(t1, t0 + (i + 1) * 6.0)) for i in range(int(math.ceil((t1 - t0) / 6.0)))]:
                a = (p0[0] + ux * q0t, p0[1] + uz * q0t)
                b = (p0[0] + ux * q1t, p0[1] + uz * q1t)
                g = "kald_" + parca_adi((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
                ya, yb = zemin_y(*a) + h, zemin_y(*b) + h
                P = [(a[0] + nx * o_ic, ya, a[1] + nz * o_ic), (a[0] + nx * o_dis, ya, a[1] + nz * o_dis),
                     (b[0] + nx * o_dis, yb, b[1] + nz * o_dis), (b[0] + nx * o_ic, yb, b[1] + nz * o_ic)]
                dyuz(g, "Kaldirim", P, (0, 1, 0))
                # bordür yüzü
                B = [(a[0] + nx * o_ic, ya - h - 0.05, a[1] + nz * o_ic), (b[0] + nx * o_ic, yb - h - 0.05, b[1] + nz * o_ic),
                     (b[0] + nx * o_ic, yb, b[1] + nz * o_ic), (a[0] + nx * o_ic, ya, a[1] + nz * o_ic)]
                pyuz(g, B, "bordur", (-side * nx, 0, -side * nz))
                B2 = [(a[0] + nx * (o_ic + side * 0.18), ya + 0.002, a[1] + nz * (o_ic + side * 0.18)),
                      (b[0] + nx * (o_ic + side * 0.18), yb + 0.002, b[1] + nz * (o_ic + side * 0.18)),
                      (b[0] + nx * o_ic, yb + 0.002, b[1] + nz * o_ic), (a[0] + nx * o_ic, ya + 0.002, a[1] + nz * o_ic)]
                pyuz(g, B2, "bordur", (0, 1, 0))
            # ağaç ve lamba dizileri
            adim = 24.0
            tt = t0 + 8.0
            i = 0
            while tt < t1 - 6.0:
                px = p0[0] + ux * tt + nx * (side * (w / 2 + kw - 0.9))
                pz = p0[1] + uz * tt + nz * (side * (w / 2 + kw - 0.9))
                if i % 2 == 0:
                    lamba(px, pz, (-side * nx, -side * nz))
                elif not bina_yakin(px, pz, 2.0):
                    agac(px, pz, 0.8 + rnd.random() * 0.25, "yuvarlak")
                tt += adim / 2
                i += 1


YASAK = []  # ağaç konmayacak alanlar (x0,z0,x1,z1)


def bina_yakin(x, z, pay):
    for b in VERI["binalar"]:
        if abs(x - b["p"][0]) < b["s"][0] / 2 + pay + 1 and abs(z - b["p"][1]) < b["s"][1] / 2 + pay + 1:
            return True
    for x0, z0, x1, z1 in YASAK:
        if x0 - pay <= x <= x1 + pay and z0 - pay <= z <= z1 + pay:
            return True
    return False


# ------------------------------------------------------------------ meydan
def meydan():
    g = parca_adi(0, 0)
    # göbek: çim halka + çeşme
    seg = 24
    R = KAVSAK_R
    for i in range(seg):
        t0, t1 = 2 * math.pi * i / seg, 2 * math.pi * (i + 1) / seg
        a0, a1 = (math.cos(t0), math.sin(t0)), (math.cos(t1), math.sin(t1))
        # bordür yan
        pyuz(g, [(a0[0] * R, 0.0, a0[1] * R), (a1[0] * R, 0.0, a1[1] * R), (a1[0] * R, 0.25, a1[1] * R), (a0[0] * R, 0.25, a0[1] * R)],
             "bordur", (a0[0], 0, a0[1]))
        pyuz(g, [(a0[0] * R, 0.25, a0[1] * R), (a1[0] * R, 0.25, a1[1] * R), (a1[0] * (R - 0.4), 0.25, a1[1] * (R - 0.4)),
                 (a0[0] * (R - 0.4), 0.25, a0[1] * (R - 0.4))], "bordur", (0, 1, 0))
        dyuz(g, "Cim", [(a0[0] * (R - 0.4), 0.24, a0[1] * (R - 0.4)), (a1[0] * (R - 0.4), 0.24, a1[1] * (R - 0.4)),
                        (a1[0] * 3.2, 0.24, a1[1] * 3.2), (a0[0] * 3.2, 0.24, a0[1] * 3.2)], (0, 1, 0))
    # çeşme: taş havuz + orta sütun + su
    prizma(g, 0, 0, 3.2, 0.0, 0.7, 12, "tas", "tas")
    pyuz(g, [(math.cos(2 * math.pi * i / 12) * 2.9, 0.62, math.sin(2 * math.pi * i / 12) * 2.9) for i in range(12)], "havuz", (0, 1, 0))
    prizma(g, 0, 0, 0.5, 0.6, 1.6, 8, "tas_koyu", "tas")
    prizma(g, 0, 0, 1.2, 2.2, 0.25, 10, "tas", "havuz")
    prizma(g, 0, 0, 0.25, 2.45, 0.8, 8, "tas_koyu", "tas")
    carpisma_silindir(0, 0, R, 1.0)
    for a in range(6):
        t = a * math.pi / 3 + 0.5
        saksı(math.cos(t) * 6.5, math.sin(t) * 6.5, 0.9)
    # meydan köşeleri: kaldırım taşı döşeli dört köşe (halka yolun dışı)
    for sx in (-1, 1):
        for sz in (-1, 1):
            for (ax, bx, az, bz) in [(17.0, 30.0, 5.0, 30.0), (4.5, 17.0, 17.0, 30.0), (12.2, 17.0, 12.2, 17.0)]:
                xs = sorted((sx * ax, sx * bx))
                zs = sorted((sz * az, sz * bz))
                plaza(g, xs[0], zs[0], xs[1], zs[1])
    # meydan asfaltı (halka yol)
    for i in range(40):
        t0, t1 = 2 * math.pi * i / 40, 2 * math.pi * (i + 1) / 40
        a0, a1 = (math.cos(t0), math.sin(t0)), (math.cos(t1), math.sin(t1))
        dyuz("yol_" + g, "Asfalt", [(a0[0] * R, 0.04, a0[1] * R), (a1[0] * R, 0.04, a1[1] * R), (a1[0] * 17, 0.04, a1[1] * 17),
                                    (a0[0] * 17, 0.04, a0[1] * 17)], (0, 1, 0))
    # çay ocağı (KD köşe) ve banklar, ağaçlar
    cay_ocagi(20.0, -20.0)
    for p in [(18, 18), (-18, 18), (-18, -18)]:
        agac(p[0] * 1.15, p[1] * 1.15, 1.2, "cift")
        bank(p[0] * 0.95, p[1] * 0.8, math.atan2(p[0], p[1]))
    YASAK.append((-30, -30, 30, 30))


def plaza(g, x0, z0, x1, z1):
    h = 0.12
    dyuz("kald_" + g, "Kaldirim", [(x0, h, z0), (x0, h, z1), (x1, h, z1), (x1, h, z0)], (0, 1, 0))
    for (a, b, n) in [((x0, z0), (x1, z0), (0, -1)), ((x1, z0), (x1, z1), (1, 0)), ((x1, z1), (x0, z1), (0, 1)), ((x0, z1), (x0, z0), (-1, 0))]:
        pyuz(g, [(a[0], -0.05, a[1]), (b[0], -0.05, b[1]), (b[0], h, b[1]), (a[0], h, a[1])], "bordur", (n[0], 0, n[1]))


def cay_ocagi(x, z):
    g = parca_adi(x, z)
    kutu(g, x, z, 5.0, 4.0, 0.1, 2.8, 0.0, "duvar_beyaz", ust="cati_duz")
    kirma_cati(g, x, z, 5.0, 4.0, 2.9, 1.0, 0.0, "cati_kiremit", 0.4)
    pencere(g, (x - 1.8, z + 2.0), (x + 0.6, z + 2.0), 0.9, 2.2, (0, 1), cerceve="cerceve", cam="pencere_acik")
    pencere(g, (x + 1.0, z + 2.0), (x + 1.9, z + 2.0), 0.15, 2.3, (0, 1), cerceve="cerceve", cam="ahsap")
    tente(g, x, z + 2.0, 5.0, 2.9, 0.0, "cay_kirmizi", "tente_beyaz", 1.8)
    # masalar ve tabureler
    for i, (mx, mz) in enumerate([(x - 1.5, z + 5.0), (x + 1.5, z + 5.5), (x - 0.2, z + 7.5)]):
        prizma(g, mx, mz, 0.06, 0.12, 0.6, 6, "metal_koyu")
        prizma(g, mx, mz, 0.45, 0.7, 0.04, 10, "duvar_beyaz", "duvar_beyaz")
        for k in range(3):
            t = k * 2.1
            prizma(g, mx + math.cos(t) * 0.8, mz + math.sin(t) * 0.8, 0.18, 0.12, 0.4, 6, "cay_kirmizi", "cay_kirmizi")
    bina_kaydet(x, z, 5.0, 4.0, 0.0, "cay")


# ------------------------------------------------------------------ özel yerler
def galeri1():
    """Kasaba girişindeki toprak sahalı ilk galeri. Sabit kamera görünümleri buraya bakar."""
    cx, cz = -196.0, 24.0  # saha merkezi (ana caddenin güneyi)
    W, D = 30.0, 26.0
    g = "galeri1"
    x0, x1, z0, z1 = cx - W / 2, cx + W / 2, cz - D / 2, cz + D / 2
    # toprak saha (hafif yüksek)
    dyuz(g, "Toprak", [(x0, 0.05, z0), (x0, 0.05, z1), (x1, 0.05, z1), (x1, 0.05, z0)], (0, 1, 0))
    # saha kenarları: taş bordür
    for (a, b, n) in [((x0, z1), (x1, z1), (0, 1)), ((x1, z0), (x1, z1), (1, 0)), ((x0, z0), (x0, z1), (-1, 0))]:
        pyuz(g, [(a[0], 0.0, a[1]), (b[0], 0.0, b[1]), (b[0], 0.18, b[1]), (a[0], 0.18, a[1])], "tas", (n[0], 0, n[1]))
    # arka ve yan tel çit (direkler + tel şeridi)
    for (a, b) in [((x0, z1), (x1, z1)), ((x1, z0 + 2), (x1, z1)), ((x0, z0 + 2), (x0, z1))]:
        L = math.hypot(b[0] - a[0], b[1] - a[1])
        yw = math.atan2(-(b[1] - a[1]), b[0] - a[0])
        mx, mz = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
        adet = int(L / 3)
        for i in range(adet + 1):
            t = i / adet
            prizma(g, a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, 0.06, 0.0, 1.6, 6, "metal_koyu")
        kutu(g, mx, mz, L, 0.03, 1.45, 0.06, yw, "metal")
        kutu(g, mx, mz, L, 0.03, 0.75, 0.04, yw, "metal")
        carpisma_kutu(mx, mz, L, 0.3, yw, 0.0, 1.6)
    # ofis konteyneri (arka sol köşe)
    ox, oz = x0 + 5.5, z1 - 3.0
    OW, OD, OH = 7.0, 2.8, 2.7
    VERI["yerler"]["ofis"] = dict(p=[ox, 0.25, oz], s=[OW, OH, OD])
    konteyner(g, ox, oz, OW, OD, OH)
    carpisma_kutu(ox, oz, OW + 0.2, OD + 0.2, 0.0, 0.0, 3.0)
    # galeri tabelası (sahanın önünde iki direkli ahşap tabela)
    tx, tz = cx + 4.0, z0 + 0.6
    for s in (-3.2, 3.2):
        prizma(g, tx + s, tz, 0.12, 0.0, 4.2, 6, "ahsap_koyu")
        carpisma_silindir(tx + s, tz, 0.2, 4.0)
    kutu(g, tx, tz, 7.2, 0.15, 2.8, 1.3, 0.0, "ahsap", ust="ahsap_koyu")
    kutu(g, tx, tz - 0.09, 6.8, 0.04, 2.9, 1.1, 0.0, "tabela_sari")
    VERI["yerler"]["tabela"] = dict(p=[tx, 3.45, tz - 0.12])
    # bayrak ipi (renkli üçgen bayraklar) sahanın önünde
    direkler = [(x0 + 0.5, z0 + 1.0), (cx - 3.0, z0 + 1.0), (x1 - 0.5, z0 + 1.0)]
    for d in direkler[:1] + direkler[2:]:
        prizma(g, d[0], d[1], 0.08, 0.0, 6.6, 6, "metal")
    renkler = ["bayrak_kirmizi", "bayrak_sari", "bayrak_mavi", "bayrak_yesil"]
    a, b = direkler[0], direkler[2]
    adet = 26
    for i in range(adet):
        t0, t1 = i / adet, (i + 0.8) / adet
        sark = lambda t: 6.5 - math.sin(t * math.pi) * 0.7  # noqa: E731
        p0 = (a[0] + (b[0] - a[0]) * t0, sark(t0), a[1])
        p1 = (a[0] + (b[0] - a[0]) * t1, sark(t1), a[1])
        alt = ((p0[0] + p1[0]) / 2, (p0[1] + p1[1]) / 2 - 0.36, a[1])
        pyuz(g, [p0, p1, alt], renkler[i % 4], (0, 0, -1))
        pyuz(g, [p1, p0, alt], renkler[i % 4], (0, 0, 1))
    # satılık araç park yerleri (2 adet, beyaz taş sınırlı) - sahanın ortası
    yerler = []
    for i, px in enumerate([cx - 3.5, cx + 3.5]):
        pz = cz + 1.5
        yerler.append([px, pz, 0.0])
        for s in (-1.6, 1.6):
            kutu(g, px + s, pz, 0.12, 5.2, 0.05, 0.05, 0.0, "cizgi_beyaz")
        kutu(g, px, pz - 2.6, 3.32, 0.12, 0.05, 0.05, 0.0, "cizgi_beyaz")
        # tekerlek takozları
        kutu(g, px, pz + 2.9, 1.6, 0.3, 0.05, 0.15, 0.0, "tas")
    # ilerideki 3. ve 4. park yeri (kapalı: taşla işaretli boş alan)
    for px in [cx + 10.5]:
        for k in range(4):
            prizma(g, px - 1.2 + k * 0.8, cz + 4.5, 0.2, 0.05, 0.18, 6, "tas", "tas")
    # yedek lastik yığını, varil, saksı
    for i in range(4):
        prizma(g, x1 - 2.0, z1 - 2.0, 0.42, 0.05 + i * 0.22, 0.2, 10, "lastik_yigin", "lastik_yigin")
    prizma(g, x1 - 3.4, z1 - 1.6, 0.35, 0.05, 0.9, 10, "konteyner_mavi", "metal_koyu")
    prizma(g, x1 - 3.4, z1 - 2.5, 0.35, 0.05, 0.9, 10, "turuncu", "metal_koyu")
    carpisma_kutu(x1 - 2.7, z1 - 2.0, 2.4, 2.0, 0.0, 0.0, 1.2)
    saksı(ox + 4.2, oz - 1.4, 0.8)
    saksı(ox - 4.0, oz - 1.4, 0.8)
    # yıkama köşesi: hortum makarası duvar
    kutu(g, x1 - 1.0, cz - 2.0, 0.3, 1.4, 0.05, 1.2, 0.0, "duvar_gri")
    VERI["yerler"]["galeri1"] = dict(
        merkez=[cx, cz], boyut=[W, D], park_yerleri=yerler,
        # oyuncunun aracını bırakacağı yer (sahanın girişinde, sağda)
        park=[cx + 10.0, cz - 7.5, 0.0], bolge=[cx + 10.0, cz - 7.5, 6.0],
        kapi=[cx + 0.0, z0],
    )
    YASAK.append((x0 - 2, z0 - 2, x1 + 2, z1 + 2))


def konteyner(g, cx, cz, W, D, H):
    """Galeri ofisi: içi de modellenmiş konteyner (ön yüz -z, sahaya bakar)."""
    y0 = 0.25
    kalin = 0.08
    # dış kabuk (oluklu görünüm için şeritler)
    kutu(g, cx, cz, W + 0.2, D + 0.2, 0.0, y0, 0.0, "tas_koyu")
    on_z = cz - D / 2
    arka_z = cz + D / 2
    # dış duvarlar (tek tek; ön duvarda kapı ve pencere boşluğu)
    def dis(pts, n, renk="konteyner"):
        pyuz(g, pts, renk, n)

    def ic(pts, n, renk="duvar_beyaz"):
        pyuz(g, pts, renk, n)
    x0, x1 = cx - W / 2, cx + W / 2
    y1 = y0 + H
    # arka duvar
    dis([(x0, y0, arka_z), (x1, y0, arka_z), (x1, y1, arka_z), (x0, y1, arka_z)], (0, 0, 1))
    ic([(x0, y0, arka_z - kalin), (x1, y0, arka_z - kalin), (x1, y1, arka_z - kalin), (x0, y1, arka_z - kalin)], (0, 0, -1))
    # yan duvarlar
    for xx, s in ((x0, -1), (x1, 1)):
        dis([(xx, y0, on_z), (xx, y0, arka_z), (xx, y1, arka_z), (xx, y1, on_z)], (s, 0, 0))
        ic([(xx - s * kalin, y0, on_z), (xx - s * kalin, y0, arka_z), (xx - s * kalin, y1, arka_z), (xx - s * kalin, y1, on_z)], (-s, 0, 0))
    # tavan ve zemin
    dis([(x0 - 0.1, y1, on_z - 0.1), (x1 + 0.1, y1, on_z - 0.1), (x1 + 0.1, y1, arka_z + 0.1), (x0 - 0.1, y1, arka_z + 0.1)], (0, 1, 0), "konteyner")
    ic([(x0, y1 - 0.02, on_z), (x1, y1 - 0.02, on_z), (x1, y1 - 0.02, arka_z), (x0, y1 - 0.02, arka_z)], (0, -1, 0), "duvar_beyaz")
    pyuz(g, [(x0, y0 + 0.01, on_z), (x1, y0 + 0.01, on_z), (x1, y0 + 0.01, arka_z), (x0, y0 + 0.01, arka_z)], "ahsap_acik", (0, 1, 0))
    # ön duvar: kapı (x0+1.0..x0+2.0), pencere (x0+3..x0+6, y0+0.9..y0+2.1)
    kx0, kx1 = x0 + 1.0, x0 + 2.0
    px0, px1, py0, py1 = x0 + 3.0, x0 + 6.0, y0 + 0.9, y0 + 2.1
    parcalar = [
        (x0, kx0, y0, y1), (kx0, kx1, y0 + 2.1, y1), (kx1, px0, y0, y1), (px0, px1, y0, py0), (px0, px1, py1, y1), (px1, x1, y0, y1),
    ]
    for a, b, ya, yb in parcalar:
        dis([(a, ya, on_z), (b, ya, on_z), (b, yb, on_z), (a, yb, on_z)], (0, 0, -1))
        ic([(a, ya, on_z + kalin), (b, ya, on_z + kalin), (b, yb, on_z + kalin), (a, yb, on_z + kalin)], (0, 0, 1))
    # pencere camı yok (açık), çerçeve
    kutu(g, (px0 + px1) / 2, on_z, px1 - px0 + 0.1, 0.14, py0 - 0.05, 0.05, 0.0, "cerceve")
    kutu(g, (px0 + px1) / 2, on_z, px1 - px0 + 0.1, 0.14, py1, 0.05, 0.0, "cerceve")
    kutu(g, (px0 + px1) / 2, on_z, 0.05, 0.14, py0, py1 - py0, 0.0, "cerceve")
    # kapı (açık duran kanat)
    kutu(g, kx0 - 0.0, on_z - 0.45, 0.05, 0.9, y0, 2.05, 0.0, "konteyner_mavi")
    # oluk şeritleri dış yüzde
    for i in range(int(W / 0.5)):
        xx = x0 + 0.25 + i * 0.5
        if kx0 - 0.1 < xx < kx1 + 0.1 or px0 - 0.1 < xx < px1 + 0.1:
            continue
        kutu(g, xx, on_z - 0.02, 0.08, 0.04, y0 + 0.05, H - 0.1, 0.0, "konteyner")
        kutu(g, xx, arka_z + 0.02, 0.08, 0.04, y0 + 0.05, H - 0.1, 0.0, "konteyner")
    # kapı basamağı ve sundurma
    kutu(g, (kx0 + kx1) / 2, on_z - 0.5, 1.4, 0.8, 0.0, y0, 0.0, "tas")
    kutu(g, cx, on_z - 0.7, W + 0.2, 1.4, y1 + 0.05, 0.08, 0.0, "konteyner_mavi")
    for s in (x0 + 0.1, x1 - 0.1):
        prizma(g, s, on_z - 1.35, 0.05, 0.0, H + 0.3, 6, "metal")
    # klima dış ünitesi
    kutu(g, x1 + 0.35, cz + 0.5, 0.5, 0.9, 0.6, 0.6, 0.0, "duvar_beyaz")
    # --- iç düzen: masa, sandalye, dolap, takvim, saksı
    mx, mz = x0 + 4.5, cz + 0.35
    kutu(g, mx, mz, 1.8, 0.8, y0 + 0.72, 0.05, 0.0, "ahsap", ust="ahsap")
    for sx in (-0.8, 0.8):
        kutu(g, mx + sx, mz, 0.08, 0.7, y0, 0.72, 0.0, "ahsap_koyu")
    kutu(g, mx, mz + 0.3, 1.6, 0.05, y0 + 0.2, 0.5, 0.0, "ahsap_koyu")
    # sandalye (masanın arkasında, galericinin)
    kutu(g, mx, mz + 0.85, 0.55, 0.55, y0 + 0.42, 0.08, 0.0, "siyah")
    kutu(g, mx, mz + 1.1, 0.55, 0.06, y0 + 0.5, 0.7, 0.0, "siyah")
    prizma(g, mx, mz + 0.85, 0.04, y0, 0.42, 5, "metal_koyu")
    # müşteri sandalyesi
    kutu(g, mx - 0.3, mz - 0.9, 0.5, 0.5, y0 + 0.42, 0.06, 0.0, "konteyner_mavi")
    kutu(g, mx - 0.3, mz - 1.13, 0.5, 0.05, y0 + 0.46, 0.5, 0.0, "konteyner_mavi")
    # dolap
    kutu(g, x1 - 0.5, arka_z - 0.45, 0.8, 0.6, y0, 1.9, 0.0, "metal", ust="metal")
    for k in range(3):
        kutu(g, x1 - 0.5, arka_z - 0.76, 0.6, 0.02, y0 + 0.3 + k * 0.6, 0.02, 0.0, "metal_koyu")
    # duvar takvimi ve pano
    kutu(g, x0 + 4.5, arka_z - kalin - 0.01, 1.2, 0.02, y0 + 1.3, 0.8, 0.0, "ahsap_acik")
    kutu(g, x0 + 4.5, arka_z - kalin - 0.02, 1.05, 0.02, y0 + 1.38, 0.64, 0.0, "duvar_beyaz")
    # masa üstü: eski telefon, kalemlik
    kutu(g, mx + 0.6, mz + 0.1, 0.22, 0.18, y0 + 0.77, 0.08, 0.0, "siyah_parlak")
    prizma(g, mx - 0.6, mz + 0.1, 0.05, y0 + 0.77, 0.12, 6, "cay_kirmizi")
    saksı(x0 + 0.5, arka_z - 0.5, 0.7)
    VERI["yerler"]["ofis_masa"] = dict(p=[mx, y0 + 0.77, mz])


def benzinlik():
    cx, cz = -214.0, -26.0
    g = "benzin"
    W, D = 34.0, 24.0
    dyuz(g, "Kaldirim", [(cx - W / 2, 0.06, cz - D / 2), (cx - W / 2, 0.06, cz + D / 2), (cx + W / 2, 0.06, cz + D / 2), (cx + W / 2, 0.06, cz - D / 2)],
         (0, 1, 0))
    # kanopi
    kutu(g, cx - 2, cz + 1.0, 16, 9, 4.6, 0.7, 0.0, "benzin_beyaz", ust="benzin_beyaz",
         yan_renkler=["benzin_kirmizi", "benzin_kirmizi", "benzin_kirmizi", "benzin_kirmizi"])
    pyuz(g, [(cx - 10, 4.59, cz - 3.5), (cx + 6, 4.59, cz - 3.5), (cx + 6, 4.59, cz + 5.5), (cx - 10, 4.59, cz + 5.5)], "lamba", (0, -1, 0))
    for px in (cx - 8, cx + 4):
        for pz in (cz - 1.5, cz + 3.5):
            kutu(g, px, pz, 0.4, 0.4, 0.0, 4.6, 0.0, "benzin_beyaz")
            carpisma_kutu(px, pz, 0.5, 0.5)
    # pompalar
    for px in (cx - 5, cx + 1):
        kutu(g, px, cz + 1.0, 2.0, 0.9, 0.0, 0.2, 0.0, "tas", ust="tas")
        kutu(g, px, cz + 1.0, 0.8, 0.5, 0.2, 1.7, 0.0, "benzin_kirmizi", ust="benzin_beyaz",
             yan_renkler=["benzin_beyaz", "benzin_beyaz", "benzin_kirmizi", "benzin_kirmizi"])
        carpisma_kutu(px, cz + 1.0, 2.0, 0.9, 0.0, 0.0, 1.9)
    # market binası
    mx, mz = cx + 10, cz - 7
    kutu(g, mx, mz, 10, 6, 0.06, 3.6, 0.0, "benzin_beyaz", ust="cati_duz")
    kutu(g, mx, mz - 0.0, 10.2, 6.2, 3.6, 0.5, 0.0, "benzin_kirmizi", ust="cati_duz")
    pencere(g, (mx - 4, mz + 3), (mx + 1.5, mz + 3), 0.3, 2.7, (0, 1), cerceve="metal_koyu", cam="pencere_acik")
    bina_kaydet(mx, mz, 10, 6, 0.0, "benzin")
    # oto yıkama tüneli
    yx, yz = cx - 10, cz - 7
    kutu(g, yx, yz, 5.0, 8.0, 3.6, 0.4, 0.0, "konteyner_mavi", ust="cati_duz")
    for s in (-2.4, 2.4):
        kutu(g, yx + s, yz, 0.2, 8.0, 0.0, 3.6, 0.0, "benzin_beyaz")
        carpisma_kutu(yx + s, yz, 0.3, 8.0)
    for k in range(3):
        prizma(g, yx - 1.7 + k * 1.7, yz, 0.35, 0.4, 2.8, 8, "konteyner_mavi", "metal")
    # direk tabela
    prizma(g, cx + 15, cz + 10, 0.2, 0.0, 7.0, 6, "metal")
    kutu(g, cx + 15, cz + 10, 2.6, 0.4, 6.0, 2.4, 0.0, "benzin_kirmizi", ust="benzin_beyaz")
    carpisma_silindir(cx + 15, cz + 10, 0.3)
    VERI["yerler"]["benzinlik"] = dict(merkez=[cx, cz], bolge=[cx - 2, cz + 1, 7.0], yikama=[yx, yz])
    YASAK.append((cx - W / 2, cz - D / 2, cx + W / 2, cz + D / 2))


def yedek_parca():
    cx, cz = -60.0, 98.0
    g = parca_adi(cx, cz)
    kutu(g, cx, cz, 12, 8, 0.0, 4.2, 0.0, "duvar_gri", ust="cati_gri")
    # kepenk ve tabela
    pencere(g, (cx - 4, cz + 4), (cx + 1, cz + 4), 0.05, 3.0, (0, 1), cerceve="metal_koyu", cam="metal")
    pencere(g, (cx + 2, cz + 4), (cx + 5, cz + 4), 0.8, 2.6, (0, 1), cerceve="cerceve", cam="pencere_acik")
    kutu(g, cx, cz + 4.1, 10, 0.12, 3.3, 0.8, 0.0, "tabela_lacivert")
    for i in range(5):
        prizma(g, cx + 5.4, cz + 5.0 - i * 0.0, 0.42, i * 0.2, 0.2, 10, "lastik_yigin", "lastik_yigin")
    bina_kaydet(cx, cz, 12, 8, 0.0, "yedek")
    VERI["yerler"]["yedek_parca"] = dict(merkez=[cx, cz], bolge=[cx, cz + 8, 6.0])


def oto_pazari():
    cx, cz = 165.0, 135.0
    g = "pazar"
    W, D = 70.0, 56.0
    x0, x1, z0, z1 = cx - W / 2, cx + W / 2, cz - D / 2, cz + D / 2
    dyuz(g, "Toprak", [(x0, 0.05, z0), (x0, 0.05, z1), (x1, 0.05, z1), (x1, 0.05, z0)], (0, 1, 0))
    # çevre çiti (giriş batıda, pazar yolundan)
    for (a, b) in [((x0, z0), (x1, z0)), ((x1, z0), (x1, z1)), ((x1, z1), (x0, z1)), ((x0, z1), (x0, cz + 6)), ((x0, cz - 6), (x0, z0))]:
        L = math.hypot(b[0] - a[0], b[1] - a[1])
        yw = math.atan2(-(b[1] - a[1]), b[0] - a[0])
        mx, mz = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
        kutu(g, mx, mz, L, 0.1, 0.0, 1.0, yw, "cit_yesil")
        carpisma_kutu(mx, mz, L, 0.3, yw, 0.0, 1.2)
    # giriş kemeri
    for s in (-6.5, 6.5):
        kutu(g, x0, cz + s, 0.5, 0.5, 0.0, 5.0, 0.0, "metal_koyu")
        carpisma_kutu(x0, cz + s, 0.6, 0.6)
    kutu(g, x0, cz, 0.4, 13.5, 4.4, 1.2, 0.0, "tabela_yesil", ust="metal_koyu")
    # çadırlar
    for i in range(3):
        tx, tz = x0 + 14 + i * 18, z1 - 6
        for s in ((-2.8, -2.0), (2.8, -2.0), (-2.8, 2.0), (2.8, 2.0)):
            prizma(g, tx + s[0], tz + s[1], 0.06, 0.0, 2.6, 5, "metal")
        kirma_cati(g, tx, tz, 5.6, 4.0, 2.6, 1.1, 0.0, ["tente_kirmizi", "tente_mavi", "tente_sari"][i], 0.2)
    VERI["yerler"]["oto_pazari"] = dict(merkez=[cx, cz], bolge=[x0 + 6, cz, 7.0], boyut=[W, D])
    YASAK.append((x0, z0, x1, z1))
    # park etmiş satılık araçlar
    modeller = ["klio", "gulf", "korolla", "sahan", "klio", "gulf", "korolla", "sahan"]
    renkler = ["c62828", "1e5aa8", "e8e8e4", "d4b36a", "2e7d32", "37474f", "8d1b1b", "f0f0f0"]
    i = 0
    for r in range(2):
        for k in range(4):
            px = x0 + 15 + k * 10
            pz = cz - 12 + r * 12
            VERI["park"].append(dict(m=modeller[i], p=[px, pz], r=math.pi / 2 if r == 0 else -math.pi / 2, c=renkler[i], k=0.25))
            i += 1


def evler():
    # 1) küçük daire: meydanın KD'sinde apartman (oyuncunun evi bu binada)
    apartman(26.0, -48.0, 14.0, 11.0, 0.0, kat=4, renk="duvar_seftali", dukkan=True)
    VERI["yerler"]["ev1"] = dict(ad="Küçük daire", bolge=[26.0, -38.0, 6.0], park=[33.0, -36.0, math.pi / 2])
    # 2) müstakil ev: sakin mahallede (kuzey sokağın kuzeyi)
    ev(-100.0, -128.0, 10.0, 8.0, 0.0, kat=2, renk="duvar_mavi", bahce=3.0)
    VERI["yerler"]["ev2"] = dict(ad="Müstakil ev", bolge=[-100.0, -118.0, 6.0], fiyat=40000)
    # 3) bahçeli ev: kasaba kenarı
    ev(90.0, -146.0, 12.0, 9.0, 0.0, kat=2, renk="duvar_krem", bahce=6.0, cati_renk="cati_koyu")
    for i in range(5):
        agac(80 + i * 5.0, -162.0, 1.0, "yuvarlak")
    VERI["yerler"]["ev3"] = dict(ad="Bahçeli ev", bolge=[90.0, -122.0, 6.0], fiyat=120000)
    # 4) tepedeki villa
    villa(186.0, -214.0)
    VERI["yerler"]["ev4"] = dict(ad="Tepedeki villa", bolge=[180.0, -200.0, 7.0], fiyat=500000)


def villa(cx, cz):
    g = parca_adi(cx, cz)
    y0 = zemin_y(cx, cz)
    kutu(g, cx, cz, 18, 12, y0 - 0.8, 1.3, 0.0, "tas")
    kutu(g, cx - 3, cz, 12, 12, y0 + 0.5, 6.4, 0.0, "duvar_beyaz", ust="cati_duz")
    kutu(g, cx + 6, cz + 1, 6, 9, y0 + 0.5, 3.4, 0.0, "duvar_beyaz", ust="cati_duz")
    kutu(g, cx - 3, cz, 12.6, 12.6, y0 + 6.9, 0.35, 0.0, "metal_koyu", ust="cati_gri")
    kutu(g, cx + 6, cz + 1, 6.6, 9.6, y0 + 3.9, 0.3, 0.0, "metal_koyu", ust="cati_gri")
    # büyük camlar
    pencere(g, (cx - 8.5, cz + 6), (cx + 2.5, cz + 6), y0 + 0.7, y0 + 3.2, (0, 1), cerceve="metal_koyu", cam="pencere_acik")
    pencere(g, (cx - 8.5, cz + 6), (cx + 2.5, cz + 6), y0 + 3.9, y0 + 6.2, (0, 1), cerceve="metal_koyu", cam="pencere_acik")
    pencere(g, (cx + 3.5, cz + 5.5), (cx + 8.5, cz + 5.5), y0 + 0.7, y0 + 3.2, (0, 1), cerceve="metal_koyu", cam="pencere_acik")
    # havuz
    kutu(g, cx - 2, cz + 11, 10, 5, y0 - 0.3, 0.5, 0.0, "bordur", ust="havuz")
    bina_kaydet(cx, cz, 18, 12, 0.0, "villa")
    carpisma_kutu(cx - 2, cz + 11, 10, 5, 0.0, y0, 1.0)
    for i in range(6):
        agac(cx - 10 + i * 4.0, cz - 9.0, 1.0, "selvi")


def galeri2_arsa():
    cx, cz = 62.0, -22.0
    g = parca_adi(cx, cz)
    dyuz("kald_" + g, "Kaldirim", [(cx - 14, 0.1, cz - 10), (cx - 14, 0.1, cz + 10), (cx + 14, 0.1, cz + 10), (cx + 14, 0.1, cz - 10)], (0, 1, 0))
    kutu(g, cx, cz - 9.0, 6.0, 0.2, 1.6, 1.6, 0.0, "duvar_beyaz")
    kutu(g, cx, cz - 9.12, 5.6, 0.05, 1.75, 1.3, 0.0, "tabela_lacivert")
    prizma(g, cx - 2.6, cz - 9.0, 0.08, 0.0, 1.6, 5, "metal")
    prizma(g, cx + 2.6, cz - 9.0, 0.08, 0.0, 1.6, 5, "metal")
    VERI["yerler"]["galeri2"] = dict(merkez=[cx, cz], durum="kiralık")
    YASAK.append((cx - 14, cz - 10, cx + 14, cz + 10))


def galeri3_arsa():
    cx, cz = -268.0, -130.0
    g = "galeri3"
    dyuz(g, "Asfalt", [(cx - 18, 0.06, cz - 25), (cx - 18, 0.06, cz + 25), (cx + 18, 0.06, cz + 25), (cx + 18, 0.06, cz - 25)], (0, 1, 0))
    prizma(g, cx + 14, cz, 0.25, 0.0, 9.0, 6, "metal")
    kutu(g, cx + 14, cz, 0.5, 5.0, 7.0, 2.4, 0.0, "duvar_beyaz", ust="metal_koyu")
    carpisma_silindir(cx + 14, cz, 0.35)
    VERI["yerler"]["galeri3"] = dict(merkez=[cx, cz], durum="satılık arsa")
    YASAK.append((cx - 18, cz - 25, cx + 18, cz + 25))


def dolgu_binalari():
    """Cadde boylarında dükkanlı apartmanlar ve evler (sokak dokusu)."""
    # ana cadde, kuzey ve güney yüzleri (x -150..150), meydan ve özel yerler hariç
    def sira(x0, x1, z, yaw, derinlik, adim, tur):
        x = x0
        while x < x1:
            g = rnd.uniform(10, 14)
            cx = x + g / 2
            cz = z
            if not bina_yakin(cx, cz, -1.0) and not (abs(cx) < 34 and abs(cz) < 34) and not (cz > 0 and abs(cx - 120) < 15):
                if tur == "apartman":
                    apartman(cx, cz, g - 0.6, derinlik, yaw, kat=rnd.choice([2, 3, 3, 4]), dukkan=True, cati=rnd.choice(["kirma", "kirma", "duz"]))
                else:
                    ev(cx, cz, g - 3.5, derinlik, yaw, kat=rnd.choice([1, 1, 2]), bahce=1.2)
            x += g + adim
    # ana cadde (kaldırım dışı: yol 5 + kaldırım 3 = 8 m, bina merkezi 8 + d/2)
    sira(-140, 165, -15.5, 0.0, 12, 1.0, "apartman")
    sira(-140, 165, 15.5, math.pi, 12, 1.0, "apartman")
    # merkez sokak
    for z0, z1 in [(-160, -36), (36, 100)]:
        z = z0
        while z < z1:
            g = rnd.uniform(11, 14)
            for side in (-1, 1):
                cx, cz = side * 13.5, z + g / 2
                if not bina_yakin(cx, cz, -1.0) and abs(cz + 110) > 14 and abs(cz - 110) > 14:
                    apartman(cx, cz, g - 0.8, 11, side * -math.pi / 2, kat=rnd.choice([2, 3, 4]), dukkan=rnd.random() < 0.6)
            z += g + 1.5
    # sanayi sokağı: atölyeler (tek katlı, gri)
    x = -140
    while x < 110:
        g = rnd.uniform(12, 16)
        for side in (-1, 1):
            cx, cz = x + g / 2, 110 + side * 14.5
            if not bina_yakin(cx, cz, 0.0) and abs(cx - 120) > 14 and abs(cx) > 12:
                atolye(cx, cz, g - 1.0, 13, math.pi if side > 0 else 0.0)
        x += g + 2.0
    # kuzey sokak ve batı sokak: evler
    x = -140
    while x < 110:
        g = rnd.uniform(14, 18)
        for side in (-1, 1):
            cx, cz = x + g / 2, -110 + side * 13.0
            if not bina_yakin(cx, cz, 0.5) and abs(cx) > 14:
                ev(cx, cz, g - 6.0, 8.0, math.pi if side > 0 else 0.0, kat=rnd.choice([1, 2]), bahce=1.5)
        x += g + 1.0
    z = -98
    while z < 98:
        g = rnd.uniform(14, 18)
        for side in (-1, 1):
            cx, cz = -150 + side * 13.0, z + g / 2
            if not bina_yakin(cx, cz, 0.5) and abs(cz) > 14:
                ev(cx, cz, g - 6.0, 8.0, side * -math.pi / 2 + (0 if True else 0), kat=rnd.choice([1, 2]), bahce=1.5)
        z += g + 1.0


def atolye(cx, cz, sx, sz, yaw):
    g = parca_adi(cx, cz)
    kutu(g, cx, cz, sx, sz, 0.0, 4.5, yaw, rnd.choice(["duvar_gri", "duvar_krem", "duvar_tugla"]), ust="cati_gri")
    n = don(0, 1, 0, 0, yaw)
    ux, uz = don(1, 0, 0, 0, yaw)
    on = don(-sx * 0.15, sz / 2, cx, cz, yaw)
    pencere(g, (on[0] - ux * 2.2, on[1] - uz * 2.2), (on[0] + ux * 2.2, on[1] + uz * 2.2), 0.05, 3.4, n, cerceve="metal_koyu", cam="metal")
    tb = don(0, sz / 2 + 0.07, cx, cz, yaw)
    kutu(g, tb[0], tb[1], sx * 0.7, 0.1, 3.7, 0.6, yaw, rnd.choice(["tabela_sari", "tabela_lacivert", "tabela_yesil"]))
    bina_kaydet(cx, cz, sx, sz, yaw, "atolye")


def kenar_agaclar():
    # kasaba çevresi ve boş alanlara ağaç kümeleri
    adet = 0
    deneme = 0
    while adet < 260 and deneme < 6000:
        deneme += 1
        x = rnd.uniform(-290, 290)
        z = rnd.uniform(-290, 290)
        if any(abs(x - p[0][0]) < 9 if abs(p[0][0] - p[1][0]) < 1e-6 and min(p[0][1], p[1][1]) - 9 < z < max(p[0][1], p[1][1]) + 9 else False
               for _a, p, _w, _k in YOLLAR if len(p) == 2):
            continue
        if any(abs(z - p[0][1]) < 9 if abs(p[0][1] - p[1][1]) < 1e-6 and min(p[0][0], p[1][0]) - 9 < x < max(p[0][0], p[1][0]) + 9 else False
               for _a, p, _w, _k in YOLLAR if len(p) == 2):
            continue
        # villa yolu
        vp = YOLLAR[-1][1]
        if any(math.hypot(x - q[0], z - q[1]) < 10 for i in range(len(vp) - 1) for q in yol_parcala(vp[i], vp[i + 1], 4.0)):
            continue
        if bina_yakin(x, z, 4.0):
            continue
        agac(x, z, rnd.uniform(0.85, 1.35))
        adet += 1


def sinirlar():
    for (cx, cz, sx, sz) in [(0, -SINIR, 2 * SINIR, 2), (0, SINIR, 2 * SINIR, 2), (-SINIR, 0, 2, 2 * SINIR), (SINIR, 0, 2, 2 * SINIR)]:
        carpisma_kutu(cx, cz, sx, sz, 0.0, -5.0, 30.0)


# ------------------------------------------------------------------ dışa aktarım
def disari_aktar():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    malzemeler = {}
    for m in ("Palet", "Asfalt", "Kaldirim", "Cim", "Toprak"):
        malzemeler[m] = bpy.data.materials.get(m) or bpy.data.materials.new(m)
    # aynı gruptaki farklı malzemeleri tek nesnede ayrı yüzey olarak tut
    # az çizim çağrısı için her parçada (chunk) iki nesne: "z_" düz zemin (gölge atmaz)
    # ve "p_" binalar/ağaçlar/eşyalar (gölge atar). Aynı malzemeli kovalar birleştirilir.
    birlesik = {}
    for (ad, malz), kv in KOVALAR.items():
        for on in ("zemin_", "yol_", "kald_", "cizgi_"):
            if ad.startswith(on):
                yeni = "z_" + ad[len(on):]
                break
        else:
            if ad.startswith("agac_"):
                yeni = "p_" + ad[len("agac_"):]
            elif ad[:1].isdigit():
                yeni = "p_" + ad
            else:
                yeni = ad
        hedef = birlesik.setdefault((yeni, malz), Kova())
        taban = len(hedef.v)
        hedef.v.extend(kv.v)
        for idx, uvs in kv.f:
            hedef.f.append(([i + taban for i in idx], uvs))
    gruplar = {}
    for (ad, malz), kv in birlesik.items():
        gruplar.setdefault(ad, []).append((malz, kv))
    nesneler = []
    toplam = 0
    for ad, liste in gruplar.items():
        bm = bmesh.new()
        uvl = bm.loops.layers.uv.new("UVMap")
        me = bpy.data.meshes.new(ad)
        for i, (malz, kv) in enumerate(liste):
            me.materials.append(malzemeler[malz])
            vs = [bm.verts.new((p[0], -p[2], p[1])) for p in kv.v]
            for idx, uvs in kv.f:
                try:
                    f = bm.faces.new([vs[j] for j in idx])
                except ValueError:
                    continue
                f.material_index = i
                f.smooth = False
                for lp, uv in zip(f.loops, uvs):
                    lp[uvl].uv = uv
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0005)
        toplam += len(bm.faces)
        bm.to_mesh(me)
        bm.free()
        o = bpy.data.objects.new(ad, me)
        bpy.context.scene.collection.objects.link(o)
        nesneler.append(o)
    print("nesne:", len(nesneler), "yüz:", toplam)
    for o in nesneler:
        o.select_set(True)
    yol = os.path.join(KOK, "models", "kasaba.glb")
    bpy.ops.export_scene.gltf(filepath=yol, export_format="GLB", use_selection=True, export_apply=True, export_yup=True,
                              export_materials="EXPORT", export_normals=True, export_texcoords=True, export_animations=False)
    os.makedirs(os.path.join(KOK, "data"), exist_ok=True)
    with open(os.path.join(KOK, "data", "kasaba.json"), "w", encoding="utf-8") as f:
        json.dump(VERI, f, ensure_ascii=False, separators=(",", ":"))
    print("kutu:", len(VERI["kutular"]), "silindir:", len(VERI["silindirler"]), "bina:", len(VERI["binalar"]),
          "ağaç:", len(VERI["agaclar"]))


if __name__ == "__main__":
    zemin()
    galeri1()
    benzinlik()
    yedek_parca()
    oto_pazari()
    galeri2_arsa()
    galeri3_arsa()
    meydan()
    evler()
    dolgu_binalari()
    yollar()
    kenar_agaclar()
    sinirlar()
    VERI["baslangic"] = [-170.0, 0.0, -4.0, -math.pi / 2]  # ana caddede, galeriye yakın (x, y, z, yaw)
    disari_aktar()
