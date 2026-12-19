"""Ayrıntılı araç modelleri (sürüm 2, Blender 5 bpy).

Gövde, yan siluet (üst ve alt çizgi), plan genişliği, kemer çizgisi ve tavan genişliği eğrilerinden
yoğun kesitlerle örülür (alt bölümleme yok, şekil eğrilerden gelir). Camlar gövdeden bölge olarak
seçilip içe gömülür, çevresine siyah fitil oluşur. Kapı, kaput ve bagaj aralıkları yüzeye oturan ince
şeritlerdir. Farlar ve stoplar yüzeyi izleyen kabuk parçalarıdır (içlerinde projektör, gündüz farı).
Teker: yuvarlak omuzlu, dişli lastik; derinlikli alaşım jant (5 kol, çift kol, çok kol) ya da çelik jant;
fren diski ve kaliper. Camdan iç görünür: koltuklar, torpido, direksiyon.

Çıktı: galeri/models/arac_<ad>.glb  (govde0/1/2 + 4 teker; malzemeler Boya, Parca, Cam)
Kullanım: python3 tools/araba.py [ad ...]
"""
import math
import os
import sys

import bpy  # noqa: I001
import bmesh
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(__file__))
import arac as A  # noqa: E402
from palet_tanim import uv as palet_uv  # noqa: E402

CIKTI = A.CIKTI


# ---------------------------------------------------------------- eğri (monoton kübik)
def egri(noktalar):
    """[(u, değer)] -> f(u) monoton kübik (taşma yapmaz)."""
    xs = np.array([p[0] for p in noktalar], float)
    ys = np.array([p[1] for p in noktalar], float)
    h = np.diff(xs)
    d = np.diff(ys) / h
    m = np.zeros_like(ys)
    m[0], m[-1] = d[0], d[-1]
    for i in range(1, len(xs) - 1):
        if d[i - 1] * d[i] <= 0:
            m[i] = 0.0
        else:
            w1 = 2 * h[i] + h[i - 1]
            w2 = h[i] + 2 * h[i - 1]
            m[i] = (w1 + w2) / (w1 / d[i - 1] + w2 / d[i])

    def f(u):
        u = min(max(u, xs[0]), xs[-1])
        i = int(np.searchsorted(xs, u) - 1)
        i = max(0, min(i, len(xs) - 2))
        t = (u - xs[i]) / h[i]
        t2, t3 = t * t, t * t * t
        return float((2 * t3 - 3 * t2 + 1) * ys[i] + (t3 - 2 * t2 + t) * h[i] * m[i] + (-2 * t3 + 3 * t2) * ys[i + 1]
                     + (t3 - t2) * h[i] * m[i + 1])
    return f


def ornekle(n, k=0.55):
    """0..1 arası n nokta; uçlarda (burun ve kuyruk) daha sık."""
    t = np.linspace(0, 1, n)
    return list((1 - k) * t + k * (0.5 - 0.5 * np.cos(np.pi * t)))


# ---------------------------------------------------------------- gövde
class Govde:
    """Araç gövdesinin eğrileri. Bütün u: 0 arka, 1 ön. Ölçüler metre (Blender z yukarı, y ileri)."""

    def __init__(self, s):
        self.s = s
        self.L = s["L"]
        self.ust = egri(s["ust"])
        self.alt = egri(s["alt"])
        self.kemer = egri(s["kemer"])
        self.gen = egri(s["gen"])           # yarım genişlik (omuz)
        self.tavan = egri(s["tavan"])       # tavan yarım genişliği
        self.omuz_r = s.get("omuz_r", 0.05)
        self.tavan_r = s.get("tavan_r", 0.09)
        self.sis = s.get("sis", 0.012)      # yan karın şişkinliği
        self.alt_r = s.get("alt_r", 0.08)
        self.kirisim = s.get("kirisim", 0.7)
        self.kabarik = s.get("kabarik", 0.0)          # teker üstü çamurluk şişkinliği (m)
        self.akslar = (s["L"] / 2 - s["on_aks"], -s["L"] / 2 + s["arka_aks"])
        self.kab_sig = s["R"] * s.get("kabarik_gen", 1.35)
        self.camurluk = s.get("camurluk", False)      # çamurluk tepesi kaputtan yüksek olabilir (vosvos, 911)
        self.egim = s.get("egim", 0.06)

    def y(self, u):
        return -self.L / 2 + u * self.L

    def kesit(self, u, n_yan=7, n_sera=4, n_tavan=7):
        """Bir yarım kesit: [(x, z, etiket)] alt ortadan tepe ortaya."""
        zb = self.alt(u)
        zt = self.ust(u)
        W = self.gen(u)
        # plan köşeleri: tampon köşeleri gerçek arabalardaki gibi geniş yayla döner (kutu burun yerine)
        d_on, d_arka = (1.0 - u) * self.L, u * self.L
        for d, rc, k0 in ((d_on, self.s.get("kose_on", 0.0), self.s.get("kose_on_k", 0.7)),
                          (d_arka, self.s.get("kose_arka", 0.0), self.s.get("kose_arka_k", 0.74))):
            if rc > 0 and d < rc:
                uc = (self.L - rc) / self.L if d is d_on else rc / self.L
                W = self.gen(uc) * (k0 + (1 - k0) * math.sqrt(max(0.0, 1 - (1 - d / rc) ** 2)))
        Wr = min(self.tavan(u), W * 0.97)
        zk = self.kemer(u) if self.camurluk else min(self.kemer(u), zt - 0.05)
        zk = max(zk, zb + 0.12)
        yy = self.y(u)
        kb = self.kabarik * max(math.exp(-((yy - ya) / self.kab_sig) ** 2) for ya in self.akslar) if self.kabarik else 0.0
        rs = min(self.omuz_r, max(0.008, (zt - zk) * 0.35))
        rr = min(self.tavan_r, max(0.006, (zt - zk - rs) * 0.6), Wr * 0.5)
        rb = min(self.alt_r, (zk - zb) * 0.3)
        P = []
        # alt
        for x in (0.0, 0.45, 0.8):
            P.append((W * x * 0.97, zb, "alt"))
        # alt köşe
        for k in range(1, 3):
            a = k / 3 * math.pi / 2
            P.append((W * 0.97 - rb + math.sin(a) * rb, zb + rb - math.cos(a) * rb, "alt"))
        # yan (hafif karınlı)
        z0, z1 = zb + rb, zk
        # yan yüzey noktaları; omuz çizgisinin (kırım) tam yerine bir nokta eklenir, orada kenar keskin bırakılır
        ts = [k / (n_yan - 1) for k in range(n_yan)]
        if self.egim > 0 and 0.05 < self.kirisim < 0.95:
            ts = sorted([t for t in ts if abs(t - self.kirisim) > 0.04] + [self.kirisim])
        for t in ts:
            z = z0 + (z1 - z0) * t
            x = W * (0.97 + 0.03 * math.sin(min(1, t * 1.25) * math.pi / 2)) + self.sis * math.sin(t * math.pi)
            x -= max(0.0, t - self.kirisim) * self.egim   # omuz çizgisi: üstü içe yatık, belirgin kırım
            x += kb * math.sin(min(1.0, t * 1.4) * math.pi / 2)
            P.append((x - (0.012 if t > 0.92 else 0), z, "kirisim" if t == self.kirisim else "yan"))
        # omuz yuvarlaması
        W = W + kb
        Wg = W - rs * 0.9
        for k in range(1, 3):
            a = k / 3 * math.pi / 2
            P.append((W - (1 - math.cos(a)) * rs * 0.9, zk + math.sin(a) * rs, "omuz"))
        # sera (cam yanı): omuzdan tavan kenarına, içe eğimli
        zs0, zs1 = zk + rs, zt - rr
        for k in range(n_sera):
            t = k / (n_sera - 1)
            P.append((Wg + (Wr - Wg) * t, zs0 + (zs1 - zs0) * t, "sera"))
        # tavan: kenar yuvarlaması (çeyrek daire) sonra hafif bombeli düzlük
        n_q = max(1, n_tavan // 2)
        for k in range(1, n_q + 1):
            a = k / n_q * math.pi / 2
            P.append((Wr - rr + math.cos(a) * rr, zt - rr + math.sin(a) * rr - 0.008, "tavan"))
        n_d = n_tavan - n_q
        for k in range(1, n_d + 1):
            t = k / n_d
            P.append(((Wr - rr) * (1 - t), zt - 0.008 * (1 - t) ** 2, "tavan"))
        return P

    def kur(self, n_u=64, n_yan=7, n_sera=4, n_tavan=7, adi="govde"):
        bm = bmesh.new()
        us = ornekle(n_u)
        # uçları biraz içeri al: tam 0 ve 1'de kesit küçültülür (burun/kuyruk kapanır)
        halkalar = []
        etiketler = None
        for u in us:
            yarim = self.kesit(u, n_yan, n_sera, n_tavan)
            etiketler = [e for _, _, e in yarim]
            tam = [(x, z) for x, z, _ in yarim] + [(-x, z) for x, z, _ in reversed(yarim[1:-1])]
            y = self.y(u)
            halkalar.append([bm.verts.new((x, y, z)) for x, z in tam])
        n = len(halkalar[0])
        yarim_n = len(etiketler)
        ilk_tavan = etiketler.index("tavan")
        etk = etiketler + list(reversed(etiketler[1:-1]))
        sp = self.s
        siniflar = []
        for i in range(len(halkalar) - 1):
            um = (us[i] + us[i + 1]) / 2
            for j in range(n):
                j2 = (j + 1) % n
                f = bm.faces.new([halkalar[i][j], halkalar[i][j2], halkalar[i + 1][j2], halkalar[i + 1][j]])
                e1, e2 = etk[j], etk[j2]
                sinif = "boya"
                if e1 == "alt" and e2 == "alt":
                    sinif = "alt"
                if e1 == "sera" and e2 == "sera":
                    if sp["yan_cam"][0] <= um <= sp["yan_cam"][1] and not any(abs(um - b) < sp.get("direk", 0.009) for b in sp["b_direk"]):
                        sinif = "cam"
                    elif any(abs(um - b) < sp.get("direk", 0.009) for b in sp["b_direk"]):
                        sinif = "siyah"
                if e1 == "tavan" and e2 == "tavan":
                    h1 = j if j < yarim_n else n - j
                    h2 = j2 if j2 < yarim_n else n - j2
                    kenar = min(h1, h2) <= ilk_tavan
                    if sp["on_cam"][0] <= um <= sp["on_cam"][1] and not kenar:
                        sinif = "cam"
                    elif sp["arka_cam"][0] <= um <= sp["arka_cam"][1] and not kenar:
                        sinif = "cam"
                    elif sp.get("tavan_renk") and sp["on_cam"][1] > um > sp["arka_cam"][1]:
                        sinif = sp["tavan_renk"]
                siniflar.append((f, sinif))
        # omuz kırımı: boyunca keskin kenar (yansıma bu çizgide birden değişir, gerçek sac gövde hissi)
        for jk in [j for j, e in enumerate(etk) if e == "kirisim"]:
            for i in range(len(halkalar) - 1):
                if 0.035 < us[i] < 0.965:
                    kn = bm.edges.get([halkalar[i][jk], halkalar[i + 1][jk]])
                    if kn:
                        kn.smooth = False
        # uç kapakları
        for h, ters in ((halkalar[0], False), (halkalar[-1], True)):
            f = bm.faces.new(list(reversed(h)) if not ters else h)
            siniflar.append((f, "boya"))
        bm.normal_update()
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        o = A.obj_yap(adi, bm)
        for m in ("boya", "cam", "siyah", "alt"):
            o.data.materials.append(A.mat(m))
        idx = {"boya": 0, "cam": 1, "siyah": 2, "alt": 3}
        for p, (_f, s) in zip(o.data.polygons, siniflar):
            p.material_index = idx.get(s, 0)
        # alt: koyu gri palet rengi
        o.data.materials[3] = A.mat("kasa_ic")
        return o


# ---------------------------------------------------------------- yüzeye oturan parçalar
class Yuzey:
    def __init__(self, o):
        bpy.context.view_layer.update()
        dg = bpy.context.evaluated_depsgraph_get()
        self.bvh = BVHTree.FromObject(o, dg)

    def vur(self, basla, yon):
        hit = self.bvh.ray_cast(Vector(basla), Vector(yon).normalized(), 30.0)
        if hit[0] is None:
            return None, None
        return hit[0], hit[1]


# Far, stop ve ızgara biçimleri: sağ taraf (+x) için, [-1,1] karesinde, merkeze göre yıldız biçimli çokgenler.
SEKILLER = {
    "kare": [(-1, -1), (1, -1), (1, 1), (-1, 1)],
    "yamuk": [(-1, -1), (1, -0.55), (1, 0.75), (-1, 1)],               # dış kenarı daha ince
    "yamuk_ters": [(-1, -0.6), (1, -1), (1, 1), (-1, 0.7)],            # iç kenarı ince
    "damla": [(-1, -0.2), (-0.7, -0.85), (0.2, -1), (0.8, -0.7), (1, 0.15), (0.85, 1), (0.2, 0.75), (-0.6, 0.45)],
    "ok": [(-1, -0.35), (-0.2, -1), (1, -0.3), (1, 1), (0.1, 0.55), (-1, 0.3)],    # dışa ve yukarı kalkan çekik far
    "ince_cekik": [(-1, -0.6), (0.3, -1), (1, -0.2), (1, 1), (0.4, 0.6), (-1, 0.75)],
    "altigen": [(-0.7, -1), (0.7, -1), (1, -0.2), (0.85, 1), (-0.85, 1), (-1, -0.2)],
    "kalkan": [(-0.65, -1), (0.65, -1), (1, 0.1), (0.9, 1), (-0.9, 1), (-1, 0.1)],
    "dikdortgen_yuvarlak": None,   # süperelips ile çizilir
}


def _sinir(poly, ang):
    """Çokgenin merkezden 'ang' yönünde kenara uzaklığı."""
    dx, dy = math.cos(ang), math.sin(ang)
    en = 1e9
    n = len(poly)
    for i in range(n):
        x1, y1 = poly[i]
        x2, y2 = poly[(i + 1) % n]
        ex, ey = x2 - x1, y2 - y1
        den = dx * ey - dy * ex
        if abs(den) < 1e-9:
            continue
        tt = (x1 * ey - y1 * ex) / den
        ss = (x1 * dy - y1 * dx) / den
        if tt > 0 and -1e-6 <= ss <= 1 + 1e-6:
            en = min(en, tt)
    return en if en < 1e8 else 1.0


def yama(ad, yz, merkez, yon, ebat, malzeme, kalinlik=0.006, kabarik=0.004, bicim=3.0, nu=8, nv=6, kenar_malz=None, eksenler=None,
         sekil=None):
    """Yüzeyi izleyen kabuk parça (far, stop, ızgara...). merkez: yüzeye bakılan noktanın (a,b) koordinatı,
    yon: ışın yönü (ör. (0,-1,0) önden), ebat: (genişlik, yükseklik), bicim: süperelips üssü (2 oval, 8 köşeli).
    eksenler: ışının başladığı düzlemin iki ekseni (Vector, Vector); verilmezse yona göre seçilir."""
    yon = Vector(yon).normalized()
    if eksenler is None:
        if abs(yon.y) > 0.7:
            ea, eb = Vector((1, 0, 0)), Vector((0, 0, 1))
        elif abs(yon.x) > 0.7:
            ea, eb = Vector((0, 1, 0)), Vector((0, 0, 1))
        else:
            ea, eb = Vector((1, 0, 0)), Vector((0, 1, 0))
    else:
        ea, eb = eksenler
    c = Vector(merkez)
    bm = bmesh.new()
    ust = []
    alt = []
    for i in range(nu + 1):
        sat_u, sat_a = [], []
        for j in range(nv + 1):
            # süperelips içine eşlenen ızgara
            a = (i / nu) * 2 - 1
            b = (j / nv) * 2 - 1
            # kare ızgarayı süperelipse sıkıştır
            r = max(abs(a), abs(b))
            if r > 1e-6:
                ang = math.atan2(b, a)
                ca, sa = math.cos(ang), math.sin(ang)
                if sekil:
                    ex = _sinir(sekil, ang)
                else:
                    ex = (abs(ca) ** bicim + abs(sa) ** bicim) ** (-1 / bicim)
                a2, b2 = ca * ex * r, sa * ex * r
            else:
                a2, b2 = 0.0, 0.0
            basla = c + ea * (a2 * ebat[0] / 2) + eb * (b2 * ebat[1] / 2) - yon * 3.0
            p, n = yz.vur(basla, yon)
            if p is None:
                bm.free()
                return None
            kab = kabarik * (1 - r * r)
            sat_u.append(bm.verts.new(p + n * (kalinlik + kab)))
            sat_a.append(bm.verts.new(p - n * 0.004))
        ust.append(sat_u)
        alt.append(sat_a)
    for i in range(nu):
        for j in range(nv):
            bm.faces.new([ust[i][j], ust[i + 1][j], ust[i + 1][j + 1], ust[i][j + 1]])
    # yan duvarlar (kenar halkası)
    kenar = [(i, 0) for i in range(nu)] + [(nu, j) for j in range(nv)] + [(i, nv) for i in range(nu, 0, -1)] + [(0, j) for j in range(nv, 0, -1)]
    for k in range(len(kenar)):
        i1, j1 = kenar[k]
        i2, j2 = kenar[(k + 1) % len(kenar)]
        bm.faces.new([ust[i1][j1], alt[i1][j1], alt[i2][j2], ust[i2][j2]])
    bm.normal_update()
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    o = A.obj_yap(ad, bm)
    i0 = A.slot(o, malzeme)
    i1 = A.slot(o, kenar_malz or malzeme)
    for p in o.data.polygons:
        p.material_index = i0 if p.normal.dot(-yon) > 0.2 else i1
    return o


def serit(ad, yz, noktalar, yon, gen, malzeme, kalkik=0.0012):
    """Yüzey üstünde ince şerit (kapı aralığı, kaput çizgisi). noktalar: ışın başlangıçları, yon: ışın yönü."""
    bm = bmesh.new()
    son = []
    yon = Vector(yon).normalized()
    for basla in noktalar:
        p, n = yz.vur(Vector(basla), yon)
        if p is not None:
            son.append((p, n))
    if len(son) < 2:
        bm.free()
        return None
    vs = []
    for k, (p, n) in enumerate(son):
        ileri = (son[min(k + 1, len(son) - 1)][0] - son[max(k - 1, 0)][0]).normalized()
        yan = n.cross(ileri).normalized() * gen / 2
        vs.append((bm.verts.new(p + n * kalkik + yan), bm.verts.new(p + n * kalkik - yan)))
    for k in range(len(vs) - 1):
        a, b = vs[k], vs[k + 1]
        bm.faces.new([a[0], a[1], b[1], b[0]])
    bm.normal_update()
    o = A.obj_yap(ad, bm)
    i = A.slot(o, malzeme)
    for p in o.data.polygons:
        p.material_index = i
    # normaller dışa baksın
    me = o.data
    bm2 = bmesh.new()
    bm2.from_mesh(me)
    for f in bm2.faces:
        p, n = son[0]
        if f.normal.dot(n) < 0:
            f.normal_flip()
    bm2.to_mesh(me)
    bm2.free()
    return o


def yuvarlak_kutu(ad, merkez, boyut, malzeme, r=0.02, seg=2, rot=None):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * boyut[0], v.co.y * boyut[1], v.co.z * boyut[2]))
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(r, min(boyut) * 0.45), segments=seg, affect="EDGES", profile=0.5)
    o = A.obj_yap(ad, bm)
    o.matrix_world = Matrix.Translation(Vector(merkez)) @ (rot or Matrix.Identity(4))
    i = A.slot(o, malzeme)
    for p in o.data.polygons:
        p.material_index = i
    return o


def disk(ad, merkez, r, kalin, eksen, malzeme, seg=20, r2=None):
    bm = bmesh.new()
    rot = {"x": Matrix.Rotation(math.radians(90), 4, "Y"), "y": Matrix.Rotation(math.radians(90), 4, "X"), "z": Matrix.Identity(4)}[eksen]
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=seg, radius1=r, radius2=r2 if r2 is not None else r, depth=kalin,
                          matrix=rot)
    o = A.obj_yap(ad, bm)
    o.location = merkez
    i = A.slot(o, malzeme)
    for p in o.data.polygons:
        p.material_index = i
    return o


# ---------------------------------------------------------------- teker (lastik + jant + fren)
def teker2(ad, R, gen, sol=True, jant="bes", jant_oran=0.64, seg=32, sade=False):
    """X ekseni boyunca duran teker, merkez orijinde. sol: jant yüzü -X'e bakar."""
    w = gen / 2
    j = R * jant_oran
    parcalar = []
    # lastik: yuvarlak omuz, iki diş kanalı, yanak şişkinliği
    if sade:
        prof = [(j, -w), (R * 0.96, -w), (R, -w * 0.6), (R, w * 0.6), (R * 0.96, w), (j, w)]
    else:
        prof = [(j * 0.98, -w * 0.86), (j * 1.02, -w * 0.98), (R * 0.8, -w * 1.02), (R * 0.93, -w * 0.97), (R * 0.985, -w * 0.82),
                (R, -w * 0.62), (R, -w * 0.4), (R * 0.985, -w * 0.36), (R * 0.985, -w * 0.28), (R, -w * 0.24), (R, w * 0.24),
                (R * 0.985, w * 0.28), (R * 0.985, w * 0.36), (R, w * 0.4), (R, w * 0.62), (R * 0.985, w * 0.82), (R * 0.93, w * 0.97),
                (R * 0.8, w * 1.02), (j * 1.02, w * 0.98), (j * 0.98, w * 0.86)]

    def lastik_renk(s, k):
        r = (prof[k][0] + prof[k + 1][0]) / 2
        return "lastik" if r > R * 0.975 else "lastik_yan"
    o = A.torna(ad + "_lastik", prof, seg, "X", lastik_renk)
    parcalar.append(o)
    yuz = -1 if sol else 1  # jant yüzünün yönü (x)
    if sade:
        d = disk(ad + "_j", (yuz * w * 0.7, 0, 0), j, 0.02, "x", "jant", seg=12)
        parcalar.append(d)
        return _teker_birlestir(ad, parcalar)
    # jant kasnağı (iç)
    kas = [(j * 0.98, -w * 0.86), (j * 0.94, -w * 0.7), (j * 0.94, w * 0.7), (j * 0.98, w * 0.86)]
    if not sol:
        kas = [(r, -a) for r, a in kas]
    parcalar.append(A.torna(ad + "_kas", kas, 32, "X", lambda s, k: "jant_koyu"))
    # fren diski ve kaliper (jantın arkasında)
    dx = yuz * w * 0.05
    parcalar.append(disk(ad + "_disk", (dx - yuz * 0.02, 0, 0), j * 0.78, 0.025, "x", "metal", seg=24))
    parcalar.append(yuvarlak_kutu(ad + "_kal", (dx + yuz * 0.012, -j * 0.35, j * 0.55), (0.06, j * 0.5, j * 0.28),
                                  "jant_koyu" if jant == "celik" else "stop", r=0.012))
    # jant yüzü
    dis = yuz * w * 0.82  # dudak düzlemi
    if jant == "celik":
        prof_j = [(j * 0.96, dis), (j * 0.9, dis - yuz * 0.01), (j * 0.62, dis - yuz * 0.03), (j * 0.55, dis - yuz * 0.025),
                  (j * 0.4, dis - yuz * 0.04), (0.0, dis - yuz * 0.04)]
        parcalar.append(A.torna(ad + "_jy", [(r, a) for r, a in prof_j], 32, "X",
                                lambda s, k: "jant" if k < 2 else ("jant_koyu" if (k == 2 and s % 4 < 2) else "jant")))
        # jant kapağı (krom göbek)
        parcalar.append(disk(ad + "_kapak", (dis - yuz * 0.035, 0, 0), j * 0.42, 0.03, "x", "krom", seg=20, r2=j * 0.36))
        return _teker_birlestir(ad, parcalar)
    # alaşım: dudak halkası + derin göbek + kollar
    dudak = [(j * 1.0, dis), (j * 0.93, dis), (j * 0.9, dis - yuz * 0.02)]
    parcalar.append(A.torna(ad + "_dud", dudak, 40, "X", lambda s, k: "jant"))
    gobek_a = dis - yuz * 0.055
    parcalar.append(disk(ad + "_gob", (gobek_a, 0, 0), j * 0.24, 0.05, "x", "jant", seg=20, r2=j * 0.21))
    parcalar.append(disk(ad + "_amb", (gobek_a + yuz * 0.026, 0, 0), j * 0.1, 0.006, "x", "krom", seg=16))
    # bijon somunları
    for k in range(5):
        a = 2 * math.pi * k / 5
        parcalar.append(disk(ad + "_som", (gobek_a + yuz * 0.024, math.cos(a) * j * 0.15, math.sin(a) * j * 0.15), 0.011, 0.012, "x", "krom",
                             seg=6))
    kollar = {"bes": [(k * 72.0, 0.0) for k in range(5)], "cift": [(k * 72.0 + s, 0.0) for k in range(5) for s in (-9, 9)],
              "cok": [(k * 24.0, 0.0) for k in range(15)], "y": [(k * 72.0 + s, 0.0) for k in range(5) for s in (-14, 14)]}[jant]
    kal = {"bes": 0.075, "cift": 0.038, "cok": 0.028, "y": 0.034}[jant]
    for (aci, _) in kollar:
        a = math.radians(aci)
        # kol: göbekten dudağa uzanan, dışa doğru bombeli (iç bükey jant) şekilli kutu
        bm = bmesh.new()
        r0, r1 = j * 0.2, j * 0.93
        # 4 kesit boyunca: kalınlık daralır, dışa hafif çıkar
        kes = []
        for t in (0.0, 0.35, 0.7, 1.0):
            r = r0 + (r1 - r0) * t
            gen_k = kal * (1.25 - 0.45 * t) * (1 + 0.6 * (t > 0.9))
            x_on = gobek_a + yuz * (0.022 + 0.03 * math.sin(t * math.pi * 0.5))
            x_arka = x_on - yuz * 0.035
            kes.append([(x_on, r, -gen_k / 2), (x_on, r, gen_k / 2), (x_arka, r, gen_k / 2), (x_arka, r, -gen_k / 2)])
        vs = [[bm.verts.new((p[0], p[1], p[2])) for p in k] for k in kes]
        for i in range(3):
            for q in range(4):
                bm.faces.new([vs[i][q], vs[i][(q + 1) % 4], vs[i + 1][(q + 1) % 4], vs[i + 1][q]])
        bm.faces.new(list(reversed(vs[0])))
        bm.faces.new(vs[-1])
        bm.normal_update()
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        # kolu açıya döndür (x ekseni etrafında)
        bmesh.ops.rotate(bm, verts=bm.verts, cent=(0, 0, 0), matrix=Matrix.Rotation(a, 3, "X"))
        ko = A.obj_yap(ad + "_kol", bm)
        i = A.slot(ko, "jant")
        for p in ko.data.polygons:
            p.material_index = i
        parcalar.append(ko)
    return _teker_birlestir(ad, parcalar)


def _teker_birlestir(ad, parcalar):
    o = A.birlestir(parcalar, ad)
    for p in parcalar:
        A.sil(p)
    return o


# ---------------------------------------------------------------- iç mekân (camdan görünen)
def ic_mekan(ad, s, y_on_koltuk, z_taban, g=None):
    w = s["W"] / 2
    p = []
    for t in (-1, 1):
        x = t * w * 0.42
        p.append(yuvarlak_kutu(ad + "_kot", (x, y_on_koltuk, z_taban + 0.18), (0.48, 0.5, 0.14), "ic", r=0.05))
        p.append(yuvarlak_kutu(ad + "_kos", (x, y_on_koltuk - 0.24, z_taban + 0.5), (0.46, 0.14, 0.62), "ic", r=0.06,
                               rot=Matrix.Rotation(-0.25, 4, "X")))
        p.append(yuvarlak_kutu(ad + "_kob", (x, y_on_koltuk - 0.32, z_taban + 0.88), (0.24, 0.1, 0.16), "ic", r=0.04))
    # arka koltuk
    p.append(yuvarlak_kutu(ad + "_ak", (0, y_on_koltuk - 0.95, z_taban + 0.18), (w * 1.6, 0.5, 0.14), "ic", r=0.05))
    p.append(yuvarlak_kutu(ad + "_aks", (0, y_on_koltuk - 1.2, z_taban + 0.48), (w * 1.6, 0.14, 0.56), "ic", r=0.06,
                           rot=Matrix.Rotation(-0.22, 4, "X")))
    # torpido ve direksiyon (sol direksiyon)
    y_tor, z_tor = y_on_koltuk + 0.62, z_taban + 0.6
    if g is not None:
        # torpido cam altında kalsın: alçak araçlarda kaputun üstüne taşmasın
        y_tor = min(y_tor, g.y(s["on_cam"][1]) - 0.24)
        u_t = (y_tor + g.L / 2) / g.L
        z_tor = min(z_tor, g.kemer(u_t) - 0.13, g.ust(u_t) - 0.16)
    p.append(yuvarlak_kutu(ad + "_tor", (0, y_tor, z_tor), (w * 1.85, 0.4, 0.22), "ic", r=0.06))
    dx = -w * 0.42
    p.append(A.torna(ad + "_dir", [(0.15, -0.015), (0.18, -0.02), (0.19, 0.0), (0.18, 0.02), (0.15, 0.015), (0.15, -0.015)], 20, "X",
                     lambda s_, k: "siyah"))
    p[-1].matrix_world = Matrix.Translation((dx, y_on_koltuk + 0.32, z_taban + 0.62)) @ Matrix.Rotation(math.pi / 2, 4, "Z") @ \
        Matrix.Rotation(-0.35, 4, "Y")
    return p


# ---------------------------------------------------------------- modele özel ön ve arka yüz
def tampon_bandi(ad, yz, s, taraf, z, h, malz, kalkik=0.02, sar=0.35, n_on=14, n_yan=5, gen_oran=0.97):
    """Gövdeyi ön (taraf=1) ya da arkadan saran yatay bant: tampon, koruma şeridi."""
    L, w = s["L"], s["W"] / 2
    yf = taraf * L / 2
    ray = []   # (başlangıç, yön)
    for k in range(n_yan):
        yy = yf - taraf * sar * (1 - k / n_yan)
        ray.append(((-3.0, yy), (1, 0)))
    for x in np.linspace(-w * gen_oran, w * gen_oran, n_on):
        ray.append(((x, yf + taraf * 3.0), (0, -taraf)))
    for k in range(n_yan):
        yy = yf - taraf * sar * (k + 1) / n_yan
        ray.append(((3.0, yy), (-1, 0)))
    if taraf < 0:
        ray = ray[::-1]
    bm = bmesh.new()
    satirlar = []
    for (bx, by), (dx, dy) in ray:
        sat = []
        for zz in (z - h / 2, z + h / 2):
            p, n = yz.vur((bx, by, zz), (dx, dy, 0))
            if p is None:
                sat = None
                break
            nn = Vector((n.x, n.y, 0)).normalized() if abs(n.z) < 0.95 else Vector((-dx, -dy, 0))
            sat.append((p, nn))
        if sat:
            (p0, n0), (p1, n1) = sat
            satirlar.append([bm.verts.new(p0 - n0 * 0.003), bm.verts.new(p0 + n0 * kalkik), bm.verts.new(p1 + n1 * kalkik),
                             bm.verts.new(p1 - n1 * 0.003)])
    if len(satirlar) < 2:
        bm.free()
        return None
    for i in range(len(satirlar) - 1):
        a_, b_ = satirlar[i], satirlar[i + 1]
        for j in range(3):
            bm.faces.new([a_[j], b_[j], b_[j + 1], a_[j + 1]])
    for sat in (satirlar[0], satirlar[-1]):
        bm.faces.new(sat)
    bm.normal_update()
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = A.obj_yap(ad, bm)
    i = A.slot(o, malz)
    for pp in o.data.polygons:
        pp.material_index = i
    return o


def yuz_kur(ad, s, yz, g, detay, detay0):
    """s['on_yuz'] ve s['arka_yuz'] listelerindeki parçaları kurar (far, stop, ızgara, tampon, plaka...)."""
    L = s["L"]
    for liste, taraf in ((s.get("on_yuz", []), 1), (s.get("arka_yuz", []), -1)):
        for k, c in enumerate(liste):
            tur = c.get("tur", "yama")
            hedef = detay0 if c.get("lod0") else detay
            if tur == "tampon":
                o = tampon_bandi(ad + "_tb%d" % k, yz, s, taraf, c["z"], c["h"], c.get("m", "siyah"), kalkik=c.get("kalkik", 0.02),
                                 sar=c.get("sar", 0.35), gen_oran=c.get("gen_oran", 0.97))
                if o:
                    hedef.append(o)
                continue
            if tur == "cubuk":
                for zz in c["z"]:
                    nok = [(x, taraf * (L / 2 + 3.0), zz) for x in np.linspace(c["x0"], c["x1"], 10)]
                    o = serit(ad + "_cb%d" % k, yz, nok, (0, -taraf, 0), c.get("kal", 0.012), c.get("m", "krom"), kalkik=c.get("kalkik", 0.012))
                    if o:
                        hedef.append(o)
                continue
            if tur == "kutu":
                for tt in ((-1, 1) if c.get("cift") else (0,)):
                    xx = (tt or 1) * c.get("x", 0.0) if tt else c.get("x", 0.0)
                    o = yuvarlak_kutu(ad + "_kt%d" % k, (xx, taraf * (L / 2 + c.get("y_ek", 0.0)), c["z"]), c["b"], c.get("m", "krom"),
                                      r=c.get("r", 0.02), seg=2)
                    hedef.append(o)
                continue
            if tur == "dikey_cubuk":
                for xx in c["x"]:
                    nok = [(xx, taraf * (L / 2 + 3.0), z) for z in np.linspace(c["z0"], c["z1"], 6)]
                    o = serit(ad + "_dc%d" % k, yz, nok, (0, -taraf, 0), c.get("kal", 0.012), c.get("m", "krom"), kalkik=c.get("kalkik", 0.012))
                    if o:
                        hedef.append(o)
                continue
            taraflar = (-1, 1) if c.get("cift", True) else (0,)
            for tt in taraflar:
                sg = 1 if tt == 0 else tt
                sek = c.get("sekil")
                if isinstance(sek, str):
                    sek = SEKILLER[sek]
                if sek is not None:
                    # şekil sağ taraf (+x) için tanımlı; sol taraf aynalanır
                    sek = [(sg * a_, b_) for a_, b_ in sek]
                # köşeye saran parçalar: ışın dışarıdan içeri ve geriye doğru gelir, köşe yüzeyini her zaman bulur
                yon = (-sg * c.get("yan", 0.0) if tt else 0.0, -taraf, -c.get("dusey", 0.0))
                merkez = (sg * c.get("x", 0.0) if tt else c.get("x", 0.0), taraf * L / 2, c["z"])
                if c.get("m") == "far_ic" and c.get("bicim") == 2.0 and c.get("lod0"):
                    # projektör: düz, koyu halka içinde parlak mercek (eski tek parça çıkıntılı "göz" yerine)
                    e1, e2 = c["e"]
                    for ek, (oran, malz, kal, kab, bic) in enumerate(((1.0, "siyah_parlak", 0.0125, 0.0004, 2.0),
                                                                     (0.78, "far_ic", 0.0129, 0.0006, 2.0),
                                                                     (0.42, "far", 0.0133, 0.0012, 2.0))):
                        o = yama(ad + "_y%d_%d" % (k, ek), yz, merkez, yon, (e1 * oran, e2 * oran), malz, kalinlik=kal, kabarik=kab,
                                 bicim=bic, nu=c.get("nu", 8), nv=c.get("nv", 6), kenar_malz=None)
                        if o:
                            hedef.append(o)
                    continue
                o = yama(ad + "_y%d" % k, yz, merkez, yon, c["e"],
                         c.get("m", "far_cam"), kalinlik=c.get("kal", 0.008), kabarik=c.get("kab", 0.003), bicim=c.get("bicim", 4.0),
                         nu=c.get("nu", 8), nv=c.get("nv", 6), kenar_malz=c.get("k"), sekil=sek)
                if o:
                    hedef.append(o)
                else:
                    print("UYARI yama tutmadı:", ad, "ön" if taraf == 1 else "arka", k, c.get("m"))


# ---------------------------------------------------------------- araç kurulumu
def araba_kur(ad, s):
    A.temizle()
    g = Govde(s)
    L, W = s["L"], s["W"]
    w = W / 2
    R = s["R"]
    y_on = L / 2 - s["on_aks"]
    y_arka = -L / 2 + s["arka_aks"]
    zaks = R

    def kemer_kes(o, R_kes):
        kes = []
        for yy in (y_on, y_arka):
            c = A.silindir(ad + "_kes", R_kes, W + 0.6, 40, "kasa_ic")
            c.location = (0, yy, zaks + 0.015)
            kes.append(c)
        k = A.birlestir(kes, ad + "_kesici")
        for c in kes:
            A.sil(c)
        b = o.modifiers.new("kemer", "BOOLEAN")
        b.operation = "DIFFERENCE"
        b.object = k
        b.solver = "EXACT"
        b.material_mode = "TRANSFER"
        k.hide_set(True)
        e = A.degerlendir(o)
        A.sil(o)
        A.sil(k)
        return e

    # ---- LOD0 gövde
    g0 = g.kur(70, 8, 5, 8, ad + "_g0")
    g0 = kemer_kes(g0, R * s.get("kemer_oran", 1.12))
    # camları içe göm, çevresinde siyah fitil
    bm = bmesh.new()
    bm.from_mesh(g0.data)
    adlar = [m.name for m in g0.data.materials]
    i_cam = adlar.index("cam")
    i_siyah = adlar.index("siyah")
    camlar = [f for f in bm.faces if f.material_index == i_cam]
    if camlar:
        r = bmesh.ops.inset_region(bm, faces=camlar, thickness=0.018, depth=-0.012, use_even_offset=True)
        for f in r["faces"]:
            f.material_index = i_siyah
    bm.to_mesh(g0.data)
    bm.free()
    yz = Yuzey(g0)
    detay, detay0 = [], []

    def kemerde_degil(y, z):
        return all(math.hypot(y - ya, z - zaks) > R * 1.28 for ya in (y_on, y_arka))

    # ---- kapı, kaput ve bagaj aralıkları
    kb = s["kemer_y"]  # kapı üst kenarı (kemer çizgisi yüksekliği)
    for yk in s["kapi_cizgi"]:
        for t in (-1, 1):
            nok = [(t * 3.0, g.y(yk), z) for z in np.linspace(s["alt"][3][1] + 0.08, kb - 0.01, 12) if kemerde_degil(g.y(yk), z)]
            o = serit(ad + "_kc", yz, nok, (-t, 0, 0), 0.006, "siyah")
            if o:
                detay0.append(o)
    # kapı alt kenarı
    for t in (-1, 1):
        nok = [(t * 3.0, g.y(u), s["alt"][3][1] + 0.08) for u in np.linspace(s["kapi_cizgi"][-1], s["kapi_cizgi"][0], 14)
               if kemerde_degil(g.y(u), s["alt"][3][1] + 0.08)]
        o = serit(ad + "_ka", yz, nok, (-t, 0, 0), 0.006, "siyah")
        if o:
            detay0.append(o)
    # kaput çizgisi (ön cam altından burna, iki yan ve ön kenar)
    if s.get("kaput"):
        u0, u1 = s["kaput"]
        for xx in (-w * 0.72, w * 0.72):
            nok = [(xx, g.y(u), 5.0) for u in np.linspace(u0, u1, 14)]
            o = serit(ad + "_kpt", yz, nok, (0, 0, -1), 0.005, "siyah")
            if o:
                detay0.append(o)
        nok = [(x, g.y(u0), 5.0) for x in np.linspace(-w * 0.72, w * 0.72, 12)]
        o = serit(ad + "_kpt", yz, nok, (0, 0, -1), 0.005, "siyah")
        if o:
            detay0.append(o)
    if s.get("bagaj"):
        u0, u1 = s["bagaj"]
        for xx in (-w * 0.7, w * 0.7):
            nok = [(xx, g.y(u), 5.0) for u in np.linspace(u0, u1, 10)]
            o = serit(ad + "_bgj", yz, nok, (0, 0, -1), 0.005, "siyah")
            if o:
                detay0.append(o)

    if "on_yuz" in s:
        yuz_kur(ad, s, yz, g, detay, detay0)
    else:
        # ---- farlar (ön yüz kabuk + projektörler + gündüz farı)
        fz = s["far_z"]
        fx = s["far_x"]
        for t in (-1, 1):
            fyon = (t * s.get("far_yan", 0.0), -1, 0)
            o = yama(ad + "_far", yz, (t * fx, L / 2, fz), fyon, s["far_ebat"], s.get("far_malz", "far_cam"), kalinlik=0.008, kabarik=0.004,
                     bicim=s.get("far_bicim", 3.0), kenar_malz="siyah")
            if o:
                detay.append(o)
            # iç: krom yansıtıcı ve projektör
            for k, dx in enumerate(s.get("projektor", [0.0])):
                o = yama(ad + "_prj", yz, (t * (fx + dx), L / 2, fz + s.get("prj_dz", 0.0)), fyon, s.get("prj_ebat", (0.07, 0.07)), "far_ic",
                         kalinlik=0.011, kabarik=0.002,
                         bicim=2.0, nu=6, nv=6)
                if o:
                    detay0.append(o)
            if s.get("drl"):
                o = yama(ad + "_drl", yz, (t * (fx - 0.02), L / 2, fz - s["far_ebat"][1] * 0.32), fyon, (s["far_ebat"][0] * 0.82, 0.016),
                         "lamba", kalinlik=0.012, kabarik=0.0, bicim=6.0, nu=8, nv=2)
                if o:
                    detay0.append(o)
            # sinyal / sis farı (tampon altında)
            o = yama(ad + "_sis", yz, (t * w * 0.72, 0, s["sis_z"]), (0, -1, 0), (0.12, 0.05), "far_ic", kalinlik=0.006, bicim=2.5,
                     nu=6, nv=4, kenar_malz="siyah")
            if o:
                detay0.append(o)
        # ızgara: krom çerçeve + koyu ızgara + çubuklar + amblem
        iz = s["izgara"]
        o = yama(ad + "_izc", yz, (0, 0, iz["z"]), (0, -1, 0), (iz["en"] + 0.03, iz["boy"] + 0.03), iz.get("cerceve", "krom"),
                 kalinlik=0.006, bicim=iz.get("bicim", 4.0), nu=10, nv=6)
        if o:
            detay.append(o)
        o = yama(ad + "_izg", yz, (0, 0, iz["z"]), (0, -1, 0), (iz["en"], iz["boy"]), "izgara", kalinlik=0.009, bicim=iz.get("bicim", 4.0),
                 nu=10, nv=6)
        if o:
            detay.append(o)
        for k in range(iz.get("cubuk", 0)):
            zz = iz["z"] - iz["boy"] / 2 + iz["boy"] * (k + 1) / (iz["cubuk"] + 1)
            nok = [(x, -5.0, zz) for x in np.linspace(-iz["en"] * 0.46, iz["en"] * 0.46, 10)]
            # ön yüzde, ızgaranın biraz önünde
            o = serit(ad + "_izb", yz, [(x, L, zz) for x in np.linspace(-iz["en"] * 0.46, iz["en"] * 0.46, 10)], (0, -1, 0),
                      iz.get("cubuk_kalin", 0.012), iz.get("cubuk_malz", "krom"), kalkik=0.014)
            if o:
                detay0.append(o)
            _ = nok
        o = yama(ad + "_amb", yz, (0, 0, iz["z"] + iz.get("amb_dz", 0.0)), (0, -1, 0), (0.08, 0.06), "krom", kalinlik=0.018, bicim=2.0,
                 nu=6, nv=6)
        if o:
            detay0.append(o)
        # alt hava girişi
        if s.get("alt_giris"):
            ag = s["alt_giris"]
            o = yama(ad + "_ag", yz, (0, 0, ag[0]), (0, -1, 0), (ag[1], ag[2]), "izgara", kalinlik=0.006, bicim=5.0, nu=10, nv=4)
            if o:
                detay.append(o)
        # tamponlar (klasik araçta krom)
        if s.get("krom_tampon"):
            for yon in (1, -1):
                zt = s["tampon_z"]
                yy = yon * (L / 2 + 0.03)
                o = yuvarlak_kutu(ad + "_tmp", (0, yy, zt), (W * 0.98, 0.1, 0.12), "krom", r=0.04, seg=3)
                detay.append(o)
                for t in (-1, 1):
                    o = yuvarlak_kutu(ad + "_tmpk", (t * w * 0.55, yy + yon * 0.04, zt), (0.06, 0.08, 0.16), "siyah", r=0.02)
                    detay0.append(o)
        else:
            # plastik alt tampon şeridi ve arka difüzör
            for yon in (1, -1):
                zz = s["tampon_z"]
                o = yama(ad + "_tms", yz, (0, 0, zz), (0, -yon, 0), (W * 0.82, 0.05), "siyah", kalinlik=0.008, bicim=8.0, nu=12, nv=2)
                if o:
                    detay.append(o)
        # plakalar
        for yon in (1, -1):
            zp = s["plaka_z"][0 if yon == 1 else 1]
            o = yama(ad + "_plk", yz, (0, 0, zp), (0, -yon, 0), (0.52, 0.11), "plaka", kalinlik=0.008, bicim=10.0, nu=4, nv=2,
                     kenar_malz="siyah")
            if o:
                detay.append(o)
            o = yama(ad + "_plkm", yz, (-0.215 * yon, 0, zp), (0, -yon, 0), (0.045, 0.1), "plaka_mavi", kalinlik=0.0095, bicim=10.0, nu=2, nv=2)
            if o:
                detay0.append(o)
        # stoplar
        sz = s["stop_z"]
        sx = s["stop_x"]
        for t in (-1, 1):
            o = yama(ad + "_stp", yz, (t * sx, 0, sz), (0, 1, 0), s["stop_ebat"], "stop", kalinlik=0.008, kabarik=0.003,
                     bicim=s.get("stop_bicim", 4.0), kenar_malz="stop_koyu")
            if o:
                detay.append(o)
            o = yama(ad + "_stpi", yz, (t * (sx - s["stop_ebat"][0] * 0.15), 0, sz), (0, 1, 0), (s["stop_ebat"][0] * 0.45, s["stop_ebat"][1] * 0.35),
                     "far_ic", kalinlik=0.011, bicim=4.0, nu=4, nv=2)
            if o:
                detay0.append(o)
        if s.get("stop_serit"):
            o = yama(ad + "_sts", yz, (0, 0, sz + 0.02), (0, 1, 0), (sx * 2 - s["stop_ebat"][0] * 0.6, 0.025), "stop_koyu", kalinlik=0.008,
                     bicim=8.0, nu=10, nv=2)
            if o:
                detay0.append(o)
    # aynalar: kol + kabuk + cam
    ua = s["ayna_u"]
    za = s["kemer_y"] + 0.06
    for t in (-1, 1):
        p, n = yz.vur((t * 3.0, g.y(ua), za), (-t, 0, 0))
        if p is None:
            continue
        kol = yuvarlak_kutu(ad + "_aykol", (p.x + t * 0.04, p.y, p.z - 0.01), (0.09, 0.06, 0.035), "siyah", r=0.012)
        kab = yuvarlak_kutu(ad + "_ay", (p.x + t * 0.13, p.y - 0.02, p.z + 0.03), (0.17, 0.1, 0.12), s.get("ayna_malz", "boya"), r=0.045, seg=3)
        cam = yuvarlak_kutu(ad + "_ayc", (p.x + t * 0.13, p.y - 0.072, p.z + 0.03), (0.14, 0.008, 0.09), "siyah_parlak", r=0.003)
        detay += [kol, kab]
        detay0.append(cam)
    # kapı kolları
    for yk in s["kol_u"]:
        for t in (-1, 1):
            p, n = yz.vur((t * 3.0, g.y(yk), kb - 0.09), (-t, 0, 0))
            if p is None:
                continue
            o = yuvarlak_kutu(ad + "_kol", (p.x + t * 0.008, p.y, p.z), (0.022, 0.15, 0.03), s.get("kol_malz", "boya"), r=0.01)
            detay0.append(o)
    # çamurluk kemeri dudağı (SUV'da kalın siyah kaplama)
    kk = s.get("kemer_kaplama")
    rk = R * s.get("kemer_oran", 1.12)
    for ya in (y_on, y_arka):
        for t in (-1, 1):
            nok = []
            for a in np.linspace(-0.12, math.pi + 0.12, 22):
                yy, zz = ya + math.cos(a) * (rk + (0.03 if kk else 0.012)), zaks + 0.015 + math.sin(a) * (rk + (0.03 if kk else 0.012))
                if zz > s["alt"][3][1] + 0.02:
                    nok.append((t * 3.0, yy, zz))
            o = serit(ad + "_kmr", yz, nok, (-t, 0, 0), 0.07 if kk else 0.022, "siyah" if kk else "boya", kalkik=0.012 if kk else 0.005)
            if o:
                (detay if kk else detay0).append(o)
    # yan marşpiyel (koyu)
    for t in (-1, 1):
        nok = [(t * 3.0, g.y(u), s["alt"][3][1] + 0.035) for u in np.linspace(g_u(g, y_arka + R * 1.3), g_u(g, y_on - R * 1.3), 14)]
        o = serit(ad + "_mrs", yz, nok, (-t, 0, 0), s.get("mars_gen", 0.06), s.get("mars_malz", "siyah"), kalkik=s.get("mars_kalkik", 0.004))
        if o:
            detay.append(o)
    # silecekler, anten, egzoz
    for t in (-0.3, 0.22):
        u = s["on_cam"][1] - 0.008
        nok = [(t + x, g.y(u), 5.0) for x in np.linspace(-0.25, 0.25, 6)]
        o = serit(ad + "_sil", yz, nok, (0, 0, -1), 0.012, "siyah", kalkik=0.01)
        if o:
            detay0.append(o)
    if s.get("anten", True):
        u = s["arka_cam"][1] + 0.01
        p, n = yz.vur((0, g.y(u), 5.0), (0, 0, -1))
        if p is not None:
            detay0.append(yuvarlak_kutu(ad + "_ant", (0, p.y, p.z + 0.025), (0.05, 0.16, 0.05), "siyah_parlak", r=0.02))
    for t in s.get("egzoz", [1]):
        detay0.append(disk(ad + "_egz", (t * w * 0.55, -L / 2 + 0.02, s["alt"][0][1] + 0.06), 0.035, 0.12, "y", "krom", seg=12))
    if s.get("tavan_bari"):
        for t in (-1, 1):
            nok = [(t * s["tavan"][3][1] * 0.82, g.y(u), 5.0) for u in np.linspace(s["arka_cam"][1] + 0.02, s["on_cam"][0] - 0.02, 12)]
            o = serit(ad + "_bar", yz, nok, (0, 0, -1), 0.035, "metal", kalkik=0.03)
            if o:
                detay.append(o)

    # ---- iç mekân (yalnız yakın LOD)
    ic = ic_mekan(ad + "_ic", s, g.y((s["b_direk"][0] + s["on_cam"][0]) / 2) - 0.1, s["alt"][3][1] + 0.12, g)

    detay = [d for d in detay if d]
    detay0 = [d for d in detay0 if d]

    # ---- LOD1 ve LOD2 gövdeleri
    g1 = g.kur(32, 4, 3, 4, ad + "_g1")
    g1 = kemer_kes(g1, R * s.get("kemer_oran", 1.12))
    g2 = g.kur(16, 2, 2, 3, ad + "_g2")

    # tekerler
    tekerler = []
    for isim, yy, t in (("teker_on_sol", y_on, -1), ("teker_on_sag", y_on, 1), ("teker_arka_sol", y_arka, -1), ("teker_arka_sag", y_arka, 1)):
        tk = teker2(isim, R, s["teker_gen"], sol=(t < 0), jant=s.get("jant", "bes"), jant_oran=s.get("jant_oran", 0.64))
        tk.location = (t * (w - s["teker_gen"] / 2 - 0.035), yy, zaks)
        tekerler.append(tk)
    # sade tekerler: orta (LOD1) ve uzak (LOD2) gövdeye gömülür; ayrıntılı dönen tekerler yalnız yakında çizilir
    sade, sade1 = [], []
    for yy in (y_on, y_arka):
        for t in (-1, 1):
            for liste, seg in ((sade, 12), (sade1, 20)):
                tk = teker2("sade", R, s["teker_gen"], sol=(t < 0), sade=True, seg=seg)
                tk.location = (t * (w - s["teker_gen"] / 2 - 0.035), yy, zaks)
                liste.append(tk)

    # ortam gölgesi için engeller: yalnız gövde kabuğu, tekerler ve zemin (ince yamalar altlarını karartmasın)
    ag0 = A.ao_agaci([g0] + tekerler)
    ag1 = A.ao_agaci([g1] + sade1)
    ag2 = A.ao_agaci([g2] + sade)
    G0 = A.birlestir([g0] + detay + detay0 + ic, "govde0")
    G1 = A.birlestir([g1] + detay + sade1, "govde1")
    G2 = A.birlestir([g2] + sade, "govde2")
    for G, ag in ((G0, ag0), (G1, ag1), (G2, ag2)):
        A.ao_hesapla(G, ag)
    for tk in tekerler:
        A.ao_hesapla(tk, A.ao_agaci([tk], zemin=False), yerel=True)
    for o in [g0, g1, g2] + detay + detay0 + ic + sade + sade1:
        A.sil(o)
    son = [son_hal3(G0, "govde0", cam_saydam=True), son_hal3(G1, "govde1"), son_hal3(G2, "govde2")]
    for tk in tekerler:
        loc = tk.location.copy()
        son_hal3(tk, tk.name)
        tk.location = loc
        son.append(tk)
    return A.disari_aktar_arac(ad, son)


def g_u(g, y):
    return (y + g.L / 2) / g.L


def son_hal3(o, ad, cam_saydam=False, yumusak_aci=38.0):
    """Malzemeler: Boya (0), Parca (1, palet), Cam (2, saydam; yalnız yakın LOD'da)."""
    me = o.data
    bm = bmesh.new()
    bm.from_mesh(me)
    uvk = bm.loops.layers.uv.new("UVMap") if not bm.loops.layers.uv else bm.loops.layers.uv[0]
    adlar = [m.name for m in me.materials]
    for f in bm.faces:
        n = adlar[f.material_index] if adlar else "boya"
        if n == "boya":
            f.material_index = 0
            for lp in f.loops:
                lp[uvk].uv = (0.5, 0.5)
        elif n == "cam" and cam_saydam:
            f.material_index = 2
            for lp in f.loops:
                lp[uvk].uv = (0.5, 0.5)
        else:
            f.material_index = 1
            u, v = palet_uv(n)
            for lp in f.loops:
                lp[uvk].uv = (u, v)
    for e in bm.edges:
        if len(e.link_faces) == 2:
            a, b = e.link_faces
            e.smooth = e.smooth and not (a.material_index != b.material_index or a.normal.angle(b.normal, 0) > math.radians(yumusak_aci))
    for f in bm.faces:
        f.smooth = True
    me.materials.clear()
    me.materials.append(A.mat("Boya"))
    me.materials.append(A.mat("Parca"))
    if cam_saydam:
        me.materials.append(A.mat("Cam"))
    bm.to_mesh(me)
    bm.free()
    o.name = ad
    me.name = ad
    return o


# ---------------------------------------------------------------- araç tarifleri
# u: 0 arka tampon, 1 ön tampon. "ust": siluetin üst çizgisi (orta hat), "alt": alt çizgi,
# "kemer": cam alt çizgisi, "gen": yarım genişlik, "tavan": tavan yarım genişliği.
def sedan(L=4.62, W=1.80, H=1.45, **kw):
    w = W / 2
    s = dict(
        L=L, W=W, R=0.35, teker_gen=0.225, on_aks=0.93, arka_aks=0.98,
        ust=[(0.0, 0.86), (0.006, 0.96), (0.018, 1.01), (0.06, 1.035), (0.17, 1.05), (0.21, 1.09), (0.3, H - 0.07), (0.38, H - 0.01),
             (0.44, H), (0.56, H - 0.005), (0.62, H - 0.035), (0.7, 1.25), (0.795, 1.0), (0.86, 0.95), (0.93, 0.9), (0.975, 0.85),
             (0.993, 0.79), (1.0, 0.72)],
        alt=[(0.0, 0.3), (0.008, 0.22), (0.04, 0.19), (0.2, 0.18), (0.8, 0.18), (0.96, 0.2), (0.992, 0.25), (1.0, 0.31)],
        kemer=[(0.0, 1.0), (0.22, 1.0), (0.5, 0.965), (0.78, 0.92), (1.0, 0.86)],
        gen=[(0.0, w * 0.86), (0.012, w * 0.94), (0.05, w * 0.985), (0.2, w), (0.8, w), (0.95, w * 0.985), (0.985, w * 0.94), (1.0, w * 0.86)],
        tavan=[(0.0, w * 0.85), (0.2, w * 0.86), (0.34, w * 0.76), (0.5, w * 0.74), (0.62, w * 0.76), (0.8, w * 0.88), (1.0, w * 0.82)],
        yan_cam=(0.265, 0.778), b_direk=[0.53], on_cam=(0.62, 0.795), arka_cam=(0.205, 0.37),
        kapi_cizgi=[0.3, 0.53, 0.77], kemer_y=0.96, kol_u=[0.42, 0.66], ayna_u=0.768,
        kaput=(0.805, 0.975), bagaj=(0.03, 0.195),
        far_z=0.735, far_x=w * 0.6, far_ebat=(0.44, 0.13), far_bicim=5.0, far_yan=0.5, projektor=[-0.08, 0.06], prj_dz=0.012,
        drl=True, sis_z=0.36, izgara=dict(z=0.66, en=0.72, boy=0.15, cubuk=3, bicim=5.0), alt_giris=(0.42, 1.0, 0.13),
        tampon_z=0.3, plaka_z=(0.52, 0.62), stop_z=0.9, stop_x=w * 0.7, stop_ebat=(0.42, 0.12), stop_bicim=5.0,
        omuz_r=0.045, tavan_r=0.1, egzoz=[1], jant="bes", jant_oran=0.7,
    )
    s.update(kw)
    return s


def hatchback(L=4.08, W=1.74, H=1.48, **kw):
    w = W / 2
    s = sedan(L, W, H)
    s.update(dict(
        R=0.31, teker_gen=0.2, on_aks=0.84, arka_aks=0.68,
        ust=[(0.0, 0.9), (0.006, 1.0), (0.02, 1.05), (0.05, 1.12), (0.1, 1.3), (0.16, H - 0.04), (0.24, H), (0.5, H - 0.01),
             (0.56, H - 0.04), (0.66, 1.22), (0.75, 0.99), (0.83, 0.93), (0.92, 0.87), (0.97, 0.82), (0.992, 0.76), (1.0, 0.69)],
        kemer=[(0.0, 1.0), (0.12, 1.02), (0.5, 0.96), (0.74, 0.92), (1.0, 0.86)],
        tavan=[(0.0, w * 0.86), (0.05, w * 0.86), (0.16, w * 0.76), (0.5, w * 0.75), (0.58, w * 0.77), (0.76, w * 0.9), (1.0, w * 0.82)],
        yan_cam=(0.15, 0.738), b_direk=[0.46], on_cam=(0.56, 0.75), arka_cam=(0.052, 0.16),
        kapi_cizgi=[0.25, 0.47, 0.738], kol_u=[0.36, 0.6], ayna_u=0.728, kemer_y=0.97,
        kaput=(0.76, 0.975), bagaj=None,
        far_z=0.76, far_ebat=(0.38, 0.14), stop_z=1.0, stop_x=w * 0.78, stop_ebat=(0.18, 0.24), stop_bicim=4.0,
        plaka_z=(0.52, 0.72), izgara=dict(z=0.67, en=0.52, boy=0.11, cubuk=2, bicim=5.0),
    ))
    s.update(kw)
    return s


def suv(L=4.62, W=1.86, H=1.7, **kw):
    w = W / 2
    s = sedan(L, W, H)
    s.update(dict(
        R=0.37, teker_gen=0.24, on_aks=0.92, arka_aks=0.96,
        ust=[(0.0, 0.98), (0.006, 1.1), (0.02, 1.2), (0.05, 1.3), (0.09, H - 0.08), (0.16, H - 0.01), (0.24, H), (0.56, H - 0.01),
             (0.62, H - 0.05), (0.7, 1.38), (0.775, 1.14), (0.86, 1.09), (0.93, 1.04), (0.975, 0.99), (0.993, 0.92), (1.0, 0.84)],
        alt=[(0.0, 0.42), (0.008, 0.34), (0.04, 0.31), (0.96, 0.31), (0.992, 0.36), (1.0, 0.44)],
        kemer=[(0.0, 1.16), (0.12, 1.16), (0.5, 1.12), (0.77, 1.08), (1.0, 1.02)],
        tavan=[(0.0, w * 0.86), (0.08, w * 0.85), (0.2, w * 0.8), (0.6, w * 0.8), (0.76, w * 0.88), (1.0, w * 0.86)],
        yan_cam=(0.09, 0.765), b_direk=[0.5, 0.24], on_cam=(0.62, 0.775), arka_cam=(0.05, 0.15),
        kapi_cizgi=[0.27, 0.51, 0.76], kol_u=[0.4, 0.64], ayna_u=0.755, kemer_y=1.12,
        kaput=(0.785, 0.975), bagaj=None,
        far_z=0.92, far_ebat=(0.4, 0.12), sis_z=0.5, izgara=dict(z=0.82, en=0.72, boy=0.2, cubuk=4, bicim=6.0),
        alt_giris=(0.52, 1.0, 0.12), tampon_z=0.4, plaka_z=(0.66, 0.82), stop_z=1.1, stop_x=w * 0.8, stop_ebat=(0.2, 0.26),
        tavan_bari=True, jant="y", jant_oran=0.66, sis=0.016, kemer_kaplama=True,
    ))
    s.update(kw)
    return s


def spor(L=4.5, W=1.86, H=1.3, **kw):
    w = W / 2
    s = sedan(L, W, H)
    s.update(dict(
        R=0.34, teker_gen=0.26, on_aks=0.92, arka_aks=0.98,
        ust=[(0.0, 0.62), (0.015, 0.86), (0.05, 0.95), (0.1, 0.99), (0.2, 1.06), (0.32, 1.18), (0.44, H - 0.02), (0.5, H), (0.56, H - 0.03),
             (0.64, 1.1), (0.7, 0.9), (0.8, 0.8), (0.92, 0.72), (0.98, 0.6), (1.0, 0.48)],
        alt=[(0.0, 0.32), (0.04, 0.2), (0.1, 0.16), (0.9, 0.16), (0.96, 0.18), (1.0, 0.3)],
        kemer=[(0.0, 0.88), (0.2, 0.92), (0.45, 0.88), (0.7, 0.82), (1.0, 0.72)],
        gen=[(0.0, w * 0.82), (0.03, w * 0.95), (0.18, w * 1.0), (0.3, w * 0.97), (0.55, w * 0.92), (0.72, w * 0.95), (0.9, w * 0.96),
             (0.97, w * 0.9), (1.0, w * 0.78)],
        tavan=[(0.0, w * 0.8), (0.2, w * 0.74), (0.4, w * 0.66), (0.5, w * 0.64), (0.6, w * 0.68), (0.7, w * 0.84), (1.0, w * 0.8)],
        yan_cam=(0.36, 0.66), b_direk=[0.5], on_cam=(0.56, 0.7), arka_cam=(0.18, 0.44),
        kapi_cizgi=[0.36, 0.64], kol_u=[0.42], ayna_u=0.64, kemer_y=0.86,
        kaput=(0.71, 0.97), bagaj=(0.03, 0.16),
        far_z=0.64, far_ebat=(0.26, 0.15), far_bicim=2.2, far_yan=0.25, projektor=[0.0], sis_z=0.3,
        izgara=dict(z=0.38, en=0.5, boy=0.09, cubuk=0, bicim=6.0, cerceve="siyah"), alt_giris=(0.28, 1.2, 0.1),
        tampon_z=0.24, plaka_z=(0.46, 0.66), stop_z=0.84, stop_x=w * 0.74, stop_ebat=(0.34, 0.06), stop_bicim=8.0, stop_serit=True,
        jant="cok", jant_oran=0.68, egzoz=[-1, 1], omuz_r=0.07, tavan_r=0.12, sis=0.02, anten=False,
    ))
    s.update(kw)
    return s


def klasik(L=4.45, W=1.66, H=1.4, **kw):
    w = W / 2
    s = sedan(L, W, H)
    s.update(dict(
        R=0.3, teker_gen=0.18, on_aks=0.9, arka_aks=0.98,
        ust=[(0.0, 0.62), (0.012, 0.9), (0.04, 0.95), (0.22, 0.97), (0.26, 1.02), (0.34, H - 0.03), (0.4, H), (0.6, H), (0.63, H - 0.03),
             (0.7, 1.08), (0.73, 0.97), (0.8, 0.955), (0.96, 0.94), (0.99, 0.88), (1.0, 0.62)],
        alt=[(0.0, 0.36), (0.02, 0.24), (0.06, 0.21), (0.94, 0.21), (0.98, 0.24), (1.0, 0.36)],
        kemer=[(0.0, 0.92), (0.25, 0.94), (0.7, 0.94), (1.0, 0.92)],
        gen=[(0.0, w * 0.9), (0.02, w * 0.97), (0.06, w), (0.94, w), (0.98, w * 0.97), (1.0, w * 0.9)],
        tavan=[(0.0, w * 0.92), (0.25, w * 0.92), (0.34, w * 0.84), (0.63, w * 0.84), (0.72, w * 0.93), (1.0, w * 0.93)],
        yan_cam=(0.32, 0.7), b_direk=[0.51], on_cam=(0.63, 0.73), arka_cam=(0.25, 0.34),
        kapi_cizgi=[0.33, 0.52, 0.72], kol_u=[0.42, 0.62], ayna_u=0.705, kemer_y=0.92,
        kaput=(0.74, 0.985), bagaj=(0.03, 0.235),
        far_z=0.74, far_x=w * 0.7, far_ebat=(0.32, 0.17), far_bicim=10.0, projektor=[-0.06, 0.06], drl=False, far_yan=0.0, far_malz="far",
        sis_z=0.52, izgara=dict(z=0.74, en=0.62, boy=0.17, cubuk=4, bicim=10.0, cubuk_kalin=0.016), alt_giris=None,
        krom_tampon=True, tampon_z=0.4, plaka_z=(0.56, 0.66), stop_z=0.8, stop_x=w * 0.76, stop_ebat=(0.26, 0.14), stop_bicim=10.0,
        jant="celik", jant_oran=0.6, omuz_r=0.02, tavan_r=0.05, sis=0.004, kol_malz="krom", ayna_malz="krom", mars_malz="krom",
    ))
    s.update(kw)
    return s


def van(L=4.4, W=1.8, H=1.86, **kw):
    w = W / 2
    s = suv(L, W, H)
    s.update(dict(
        R=0.32, teker_gen=0.2, on_aks=0.82, arka_aks=0.78,
        ust=[(0.0, 0.7), (0.01, 1.2), (0.025, H - 0.06), (0.06, H), (0.62, H), (0.66, H - 0.04), (0.74, 1.3), (0.8, 1.06), (0.9, 1.0),
             (0.97, 0.9), (1.0, 0.72)],
        alt=[(0.0, 0.42), (0.03, 0.27), (0.1, 0.24), (0.9, 0.24), (0.97, 0.27), (1.0, 0.44)],
        kemer=[(0.0, 1.08), (0.5, 1.06), (1.0, 1.0)],
        gen=[(0.0, w * 0.9), (0.02, w * 0.98), (0.06, w), (0.94, w), (0.98, w * 0.95), (1.0, w * 0.82)],
        tavan=[(0.0, w * 0.92), (0.06, w * 0.92), (0.62, w * 0.9), (0.78, w * 0.92), (1.0, w * 0.88)],
        yan_cam=(0.06, 0.77), b_direk=[0.56, 0.3], on_cam=(0.66, 0.79), arka_cam=(0.012, 0.03),
        kapi_cizgi=[0.12, 0.38, 0.58, 0.76], kol_u=[0.45, 0.66], ayna_u=0.75, kemer_y=1.05,
        kaput=(0.8, 0.975), far_z=0.88, far_ebat=(0.36, 0.16), izgara=dict(z=0.78, en=0.6, boy=0.16, cubuk=3, bicim=6.0),
        stop_z=1.05, stop_x=w * 0.86, stop_ebat=(0.12, 0.4), tavan_bari=True, jant="celik", jant_oran=0.6,
    ))
    s.update(kw)
    return s


def bocek(L=4.05, W=1.55, H=1.5, **kw):
    """Klasik böcek (Vosvos esinli): yuvarlak gövde, yuvarlak farlar, krom tampon."""
    w = W / 2
    s = klasik(L, W, H)
    s.update(dict(
        R=0.32, teker_gen=0.17, on_aks=0.78, arka_aks=0.82,
        ust=[(0.0, 0.62), (0.02, 0.86), (0.08, 1.0), (0.18, 1.2), (0.3, 1.38), (0.42, H), (0.55, H - 0.01), (0.62, 1.4), (0.7, 1.12),
             (0.78, 0.96), (0.9, 0.84), (0.97, 0.72), (1.0, 0.56)],
        alt=[(0.0, 0.38), (0.04, 0.28), (0.1, 0.26), (0.9, 0.26), (0.96, 0.28), (1.0, 0.4)],
        kemer=[(0.0, 0.9), (0.3, 0.96), (0.7, 0.96), (1.0, 0.86)],
        gen=[(0.0, w * 0.7), (0.05, w * 0.88), (0.15, w * 0.97), (0.5, w), (0.85, w * 0.97), (0.95, w * 0.88), (1.0, w * 0.7)],
        tavan=[(0.0, w * 0.7), (0.2, w * 0.74), (0.45, w * 0.78), (0.65, w * 0.76), (0.8, w * 0.8), (1.0, w * 0.7)],
        yan_cam=(0.33, 0.66), b_direk=[0.5], on_cam=(0.6, 0.705), arka_cam=(0.22, 0.32),
        kapi_cizgi=[0.4, 0.66], kol_u=[0.47], ayna_u=0.66, kemer_y=0.95,
        kaput=(0.72, 0.97), bagaj=(0.04, 0.2),
        far_z=0.86, far_x=w * 0.66, far_ebat=(0.17, 0.17), far_bicim=2.0, projektor=[0.0], prj_ebat=(0.1, 0.1),
        izgara=dict(z=0.6, en=0.04, boy=0.04, cubuk=0, bicim=2.0), stop_z=0.86, stop_x=w * 0.7, stop_ebat=(0.1, 0.16), stop_bicim=2.4,
        omuz_r=0.08, tavan_r=0.2, sis=0.03, alt_r=0.1,
    ))
    s.update(kw)
    return s


ARABALAR = {
    "klio": hatchback(),
    "gulf": hatchback(L=4.26, W=1.79, H=1.47, R=0.32, on_aks=0.88, arka_aks=0.72, jant="cift",
                      izgara=dict(z=0.69, en=0.6, boy=0.09, cubuk=2, bicim=8.0, cubuk_malz="krom")),
    "korolla": sedan(),
    "luks": sedan(L=4.95, W=1.88, H=1.47, R=0.34, on_aks=0.92, arka_aks=1.02, jant="cift",
                  izgara=dict(z=0.66, en=0.7, boy=0.2, cubuk=6, bicim=5.0, cubuk_kalin=0.01), far_ebat=(0.46, 0.1), stop_serit=True),
    "suv": suv(),
    "spor": spor(),
    "sahan": klasik(),
    "van": van(),
    "bocek": bocek(),
}


if __name__ == "__main__":
    # Oyundaki binek araçlar artık tools/modeller.py ile üretilir (gerçek araçlardan esinlenen tarifler).
    # Buradaki ARABALAR yalnız eski genel tarifler; adı verilirse yine üretilir.
    adlar = sys.argv[1:]
    for a in adlar:
        araba_kur(a, ARABALAR[a])
