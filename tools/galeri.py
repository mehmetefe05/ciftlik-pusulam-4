"""Galeri 1 (toprak/çakıl sahalı ilk galeri) modeli: dokulu, ayrıntılı.

Bütün ölçüler Godot koordinatlarında, saha merkezine göre yereldir (x sağ, y yukarı, -z yola bakan ön).
Çıktı: galeri/models/galeri1.glb

Nesneler (Godot tarafında görünürlük mesafesi adın önekine göre ayarlanır):
  z_saha   : zemin (gölge atmaz)
  d_dis    : dış yapı ve saha eşyaları
  i_ic     : ofisin içi (yakından görünür)
Malzemeler adla eşlenir (galeri/scripts/malzeme.gd -> galeri_malzeme):
  G_Cakil G_Beton G_Oluklu G_OlukluMavi G_Siva G_Karo G_Ahsap G_AhsapKoyu G_Mermer G_Deri G_Kumas
  G_Tugla G_Tabela G_Atlas G_Cam G_Isik G_Tel Palet
Kullanım: python3 tools/galeri.py
"""
import bpy  # noqa: I001
import bmesh
import math
import os
import sys

from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(__file__))
from palet_tanim import uv as palet_uv  # noqa: E402

KOK = os.path.join(os.path.dirname(__file__), "..", "galeri")

MALZ = ["G_Cakil", "G_Beton", "G_Oluklu", "G_OlukluMavi", "G_Siva", "G_Karo", "G_Ahsap", "G_AhsapKoyu", "G_Mermer",
        "G_Deri", "G_Kumas", "G_Tugla", "G_Tabela", "G_Atlas", "G_Cam", "G_Isik", "G_Tel", "Palet"]
NESNE = {}  # ad -> bmesh
UCGEN = {}


def bm_al(ad):
    if ad not in NESNE:
        bm = bmesh.new()
        bm.loops.layers.uv.new("UVMap")
        NESNE[ad] = bm
    return NESNE[ad]


# ------------------------------------------------------------------ UV
def kutu_uv(bm, yuzler, olcek=1.0, kay=(0.0, 0.0)):
    uvl = bm.loops.layers.uv.active
    for f in yuzler:
        n = f.normal
        ax = max(range(3), key=lambda i: abs(n[i]))
        for lp in f.loops:
            p = lp.vert.co
            if ax == 0:
                u, v = p.z * (1 if n.x < 0 else -1), p.y
            elif ax == 1:
                u, v = p.x, p.z
            else:
                u, v = p.x * (1 if n.z > 0 else -1), p.y
            lp[uvl].uv = (u * olcek + kay[0], v * olcek + kay[1])


def palet_ata(bm, yuzler, renk):
    uvl = bm.loops.layers.uv.active
    u = palet_uv(renk)
    for f in yuzler:
        for lp in f.loops:
            lp[uvl].uv = u


def ekle(nesne, gecici, malz, renk=None, olcek=1.0, uv="kutu", kay=(0.0, 0.0)):
    """Geçici bmesh'i hedef nesneye ekler, malzeme ve UV atar. Dönüş: yeni yüzler."""
    bm = bm_al(nesne)
    me = bpy.data.meshes.new("gecici")
    gecici.to_mesh(me)
    gecici.free()
    once = len(bm.faces)
    bm.from_mesh(me)
    bpy.data.meshes.remove(me)
    bm.faces.ensure_lookup_table()
    yeni = [bm.faces[i] for i in range(once, len(bm.faces))]
    mi = MALZ.index(malz)
    for f in yeni:
        f.material_index = mi
        f.smooth = False
        f.normal_update()
    if malz == "Palet":
        palet_ata(bm, yeni, renk or "metal")
    elif uv == "kutu":
        kutu_uv(bm, yeni, olcek, kay)
    return yeni


def donustur(bm, konum, yaw=0.0, olcek=None, rx=0.0, rz=0.0):
    m = Matrix.Translation(Vector(konum)) @ Matrix.Rotation(yaw, 4, "Y") @ Matrix.Rotation(rz, 4, "Z") @ Matrix.Rotation(rx, 4, "X")
    if olcek is not None:
        m = m @ Matrix.Diagonal(Vector((olcek[0], olcek[1], olcek[2], 1.0)))
    bmesh.ops.transform(bm, matrix=m, verts=bm.verts)


# ------------------------------------------------------------------ ilkel şekiller
def kutu(nesne, malz, merkez, boyut, yaw=0.0, pah=0.0, renk=None, olcek=1.0, alt=True, kay=(0.0, 0.0), rx=0.0, rz=0.0):
    """merkez: (x, y_alt, z) taban ortası. boyut: (sx, sy, sz). pah: kenar yuvarlatma."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * boyut[0], v.co.y * boyut[1] + boyut[1] / 2, v.co.z * boyut[2]))
    if pah > 0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(pah, min(boyut) * 0.45), segments=2, affect="EDGES", profile=0.5)
    if not alt:
        alt_yuz = [f for f in bm.faces if f.normal.y < -0.99 and all(v.co.y < 1e-4 for v in f.verts)]
        bmesh.ops.delete(bm, geom=alt_yuz, context="FACES_ONLY")
    donustur(bm, merkez, yaw, rx=rx, rz=rz)
    return ekle(nesne, bm, malz, renk, olcek, kay=kay)


def silindir(nesne, malz, merkez, r, h, kenar=12, r2=None, renk=None, olcek=1.0, yaw=0.0, rx=0.0, rz=0.0, kapak=True):
    """Dikey silindir/koni; merkez taban ortası."""
    bm = bmesh.new()
    r2 = r if r2 is None else r2
    alt = [bm.verts.new((math.cos(2 * math.pi * i / kenar) * r, 0, math.sin(2 * math.pi * i / kenar) * r)) for i in range(kenar)]
    ust = [bm.verts.new((math.cos(2 * math.pi * i / kenar) * r2, h, math.sin(2 * math.pi * i / kenar) * r2)) for i in range(kenar)]
    for i in range(kenar):
        j = (i + 1) % kenar
        bm.faces.new((alt[i], ust[i], ust[j], alt[j]))
    if kapak:
        bm.faces.new(list(reversed(alt)))
        if r2 > 1e-4:
            bm.faces.new(ust)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    donustur(bm, merkez, yaw, rx=rx, rz=rz)
    return ekle(nesne, bm, malz, renk, olcek)


def simit(nesne, malz, merkez, R, r, seg=16, kesit=8, renk=None, rx=0.0, yaw=0.0):
    """Torus (lastik). Eksen y."""
    bm = bmesh.new()
    vs = []
    for i in range(seg):
        a = 2 * math.pi * i / seg
        hal = []
        for j in range(kesit):
            b = 2 * math.pi * j / kesit
            rr = R + r * math.cos(b)
            hal.append(bm.verts.new((math.cos(a) * rr, r * math.sin(b), math.sin(a) * rr)))
        vs.append(hal)
    for i in range(seg):
        for j in range(kesit):
            a, b = vs[i][j], vs[(i + 1) % seg][j]
            c, d = vs[(i + 1) % seg][(j + 1) % kesit], vs[i][(j + 1) % kesit]
            bm.faces.new((a, d, c, b))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    donustur(bm, merkez, yaw, rx=rx)
    return ekle(nesne, bm, malz, renk)


def kure(nesne, malz, merkez, r, olcek=(1, 1, 1), renk=None, seg=10):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=max(4, seg // 2 + 1), radius=r)
    for v in bm.verts:
        v.co = Vector((v.co.x * olcek[0], v.co.y * olcek[1], v.co.z * olcek[2]))
    donustur(bm, merkez)
    return ekle(nesne, bm, malz, renk)


def dortgen(nesne, malz, koseler, uvler=None, renk=None, cift=False):
    """Serbest dörtgen (koseler saat yönü tersine, önden bakınca). uvler verilirse aynen kullanılır."""
    bm = bmesh.new()
    vs = [bm.verts.new(k) for k in koseler]
    bm.faces.new(vs)
    if cift:
        vs2 = [bm.verts.new(k) for k in reversed(koseler)]
        bm.faces.new(vs2)
    yeni = ekle(nesne, bm, malz, renk, uv="yok" if uvler else "kutu")
    if uvler:
        uvl = bm_al(nesne).loops.layers.uv.active
        for f_i, f in enumerate(yeni):
            liste = uvler if f_i == 0 else list(reversed(uvler))
            for lp, uv in zip(f.loops, liste):
                lp[uvl].uv = (uv[0], 1.0 - uv[1])
    return yeni


def levha(nesne, malz, merkez, gen, yuk, yon, uv_dikdortgen=(0, 0, 1, 1), renk=None):
    """Dikey levha (duvara yapışık süs, tabela yüzü). yon: bakış yönü ('-z','+z','-x','+x').
    uv_dikdortgen: görüntü koordinatı (u0, v0, u1, v1), v aşağı doğru."""
    cx, cy, cz = merkez
    hw, hh = gen / 2, yuk / 2
    # bakan kişiye göre: sol alt, sağ alt, sağ üst, sol üst
    if yon == "-z":
        k = [(cx + hw, cy - hh, cz), (cx - hw, cy - hh, cz), (cx - hw, cy + hh, cz), (cx + hw, cy + hh, cz)]
    elif yon == "+z":
        k = [(cx - hw, cy - hh, cz), (cx + hw, cy - hh, cz), (cx + hw, cy + hh, cz), (cx - hw, cy + hh, cz)]
    elif yon == "+x":
        k = [(cx, cy - hh, cz + hw), (cx, cy - hh, cz - hw), (cx, cy + hh, cz - hw), (cx, cy + hh, cz + hw)]
    else:
        k = [(cx, cy - hh, cz - hw), (cx, cy - hh, cz + hw), (cx, cy + hh, cz + hw), (cx, cy + hh, cz - hw)]
    u0, v0, u1, v1 = uv_dikdortgen
    uv = [(u0, v1), (u1, v1), (u1, v0), (u0, v0)]
    if malz == "Palet":
        return dortgen(nesne, malz, k, renk=renk)
    return dortgen(nesne, malz, k, uv)


def atlas(i, en=1):
    """ofis atlası hücresi (4x4, glTF uv: v aşağı doğru)."""
    x, y = i % 4, i // 4
    return (x / 4 + 0.004, y / 4 + 0.004, (x + en) / 4 - 0.004, (y + 1) / 4 - 0.004)


# ------------------------------------------------------------------ saha
W, D = 30.0, 26.0
X0, X1, Z0, Z1 = -W / 2, W / 2, -D / 2, D / 2


def saha():
    # çakıl zemin
    dortgen("z_saha", "G_Cakil", [(X0, 0.05, Z1), (X1, 0.05, Z1), (X1, 0.05, Z0), (X0, 0.05, Z0)])
    # giriş beton rampası (yoldan sahaya)
    kutu("z_saha", "G_Beton", (2.0, 0.0, Z0 - 1.2), (12.0, 0.08, 2.6), olcek=0.5)
    # sergi platformları: 2 beton zemin, araba başına
    for px in SERGI:
        kutu("z_saha", "G_Beton", (px, 0.0, 1.5), (3.6, 0.1, 6.0), olcek=0.5, pah=0.03)
        # beyaz çizgiler
        for s in (-1.75, 1.75):
            kutu("z_saha", "Palet", (px + s, 0.1, 1.5), (0.1, 0.012, 5.8), renk="cizgi_beyaz")
        # tekerlek takozu (sarı-siyah)
        kutu("d_dis", "Palet", (px, 0.1, 4.0), (1.7, 0.12, 0.25), pah=0.04, renk="cizgi_sari")
    # oyuncunun park yeri çizgileri
    for s in (-1.6, 1.6):
        kutu("z_saha", "Palet", (PARK[0] + s, 0.05, PARK[1]), (0.12, 0.012, 5.2), renk="cizgi_beyaz")
    # beton bordür (yan ve arka)
    for (a, b) in [((X0, Z1), (X1, Z1)), ((X1, Z0), (X1, Z1)), ((X0, Z0), (X0, Z1))]:
        L = math.hypot(b[0] - a[0], b[1] - a[1])
        yw = math.atan2(-(b[1] - a[1]), b[0] - a[0])
        mx, mz = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
        kutu("d_dis", "G_Beton", (mx, 0.0, mz), (L + 0.3, 0.22, 0.3), yaw=yw, olcek=0.5)


def duvar_ve_cit():
    """Yan ve arka: alçak tuğla duvar + tel çit; ön: tuğla duvar parçaları ve demir korkuluk."""
    parcalar = [((X0, Z1), (X1, Z1)), ((X1, Z0), (X1, Z1)), ((X0, Z0), (X0, Z1)),
                ((X0, Z0), (-5.5, Z0)), ((9.5, Z0), (X1, Z0))]
    for i, (a, b) in enumerate(parcalar):
        L = math.hypot(b[0] - a[0], b[1] - a[1])
        yw = math.atan2(-(b[1] - a[1]), b[0] - a[0])
        mx, mz = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
        on = i >= 3
        h = 0.55 if on else 0.6
        kutu("d_dis", "G_Tugla", (mx, 0.0, mz), (L, h, 0.24), yaw=yw, olcek=1.0)
        kutu("d_dis", "G_Beton", (mx, h, mz), (L + 0.04, 0.06, 0.3), yaw=yw, olcek=0.5)
        dx, dz = (b[0] - a[0]) / L, (b[1] - a[1]) / L
        adet = max(1, int(L / 2.5))
        for k in range(adet + 1):
            t = k / adet
            px, pz = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
            if on:
                silindir("d_dis", "Palet", (px, h + 0.06, pz), 0.035, 0.6, 8, renk="metal_koyu")
            else:
                silindir("d_dis", "Palet", (px, h + 0.06, pz), 0.04, 1.35, 8, renk="metal_koyu")
        if on:
            # ön: demir korkuluk (üst ve orta boru + dikmeler)
            for yy in (h + 0.62, h + 0.3):
                kutu("d_dis", "Palet", (mx, yy, mz), (L, 0.05, 0.05), yaw=yw, renk="metal_koyu")
            n = int(L / 0.25)
            for k in range(n):
                t = (k + 0.5) / n
                px, pz = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
                kutu("d_dis", "Palet", (px, h + 0.06, pz), (0.025, 0.56, 0.025), yaw=yw, renk="metal_koyu")
        else:
            # tel çit: alfa dokulu iki yüzlü dörtgen
            y0, y1 = h + 0.08, h + 1.38
            ka = (a[0], y0, a[1])
            kb = (b[0], y0, b[1])
            uz = L / 1.0
            dortgen("d_dis", "G_Tel", [ka, kb, (b[0], y1, b[1]), (a[0], y1, a[1])],
                    uvler=[(0, 1.3), (uz, 1.3), (uz, 0), (0, 0)], cift=True)
            kutu("d_dis", "Palet", (mx, y1, mz), (L, 0.04, 0.04), yaw=yw, renk="metal")
        _ = dx, dz


def tabela():
    """Yol kenarında iki direkli, ışıklı büyük tabela."""
    tx, tz = TABELA
    for s in (-2.9, 2.9):
        kutu("d_dis", "G_Beton", (tx + s, 0.0, tz), (0.6, 0.35, 0.6), pah=0.04, olcek=0.5)
        kutu("d_dis", "Palet", (tx + s, 0.35, tz), (0.22, 3.2, 0.22), pah=0.02, renk="metal_koyu")
    # kasa
    kutu("d_dis", "Palet", (tx, 3.4, tz), (6.6, 2.12, 0.34), pah=0.05, renk="metal_koyu")
    # ön yüz (yola, -z) ve arka yüz (sahaya, +z) tabela dokusu
    levha("d_dis", "G_Tabela", (tx, 4.46, tz - 0.175), 6.3, 1.92, "-z")
    levha("d_dis", "G_Tabela", (tx, 4.46, tz + 0.175), 6.3, 1.92, "+z")
    # üst spot lambaları
    for s in (-2.2, 0.0, 2.2):
        kutu("d_dis", "Palet", (tx + s, 5.52, tz - 0.1), (0.06, 0.06, 0.5), renk="metal_koyu")
        kutu("d_dis", "Palet", (tx + s, 5.45, tz - 0.42), (0.34, 0.12, 0.16), pah=0.02, renk="metal_koyu")
        kutu("d_dis", "G_Isik", (tx + s, 5.43, tz - 0.42), (0.28, 0.01, 0.12))


def bayraklar():
    # yelken bayraklar girişte (dikey uzun bayrak)
    for i, (bx, bz) in enumerate([(-4.8, Z0 + 0.8), (8.8, Z0 + 0.8), (-14.2, -3.0), (14.2, -3.0)]):
        silindir("d_dis", "Palet", (bx, 0.0, bz), 0.035, 3.8, 6, renk="metal")
        silindir("d_dis", "Palet", (bx, 0.0, bz), 0.25, 0.08, 10, renk="metal_koyu")
        renk = ["bayrak_kirmizi", "bayrak_mavi", "bayrak_sari", "bayrak_kirmizi"][i]
        # bayrak bezi: hafif kavisli 4 parça
        prc = 4
        for k in range(prc):
            y0, y1 = 1.4 + k * 0.6, 1.4 + (k + 1) * 0.6
            gen0 = 0.62 - 0.06 * k
            gen1 = 0.62 - 0.06 * (k + 1)
            dortgen("d_dis", "Palet", [(bx, y0, bz), (bx + gen0, y0 + 0.05, bz + 0.05), (bx + gen1, y1 + 0.05, bz + 0.05), (bx, y1, bz)],
                    renk=renk, cift=True)
    # renkli üçgen bayrak ipi (yüksekte)
    renkler = ["bayrak_kirmizi", "bayrak_sari", "bayrak_mavi", "bayrak_yesil"]
    for (a, b) in [((-14.6, Z0 + 0.4), (-5.4, Z0 + 0.4)), ((9.4, Z0 + 0.4), (14.6, Z0 + 0.4)), ((-6.0, 7.0), (12.0, 7.0))]:
        for p in (a, b):
            silindir("d_dis", "Palet", (p[0], 0.0, p[1]), 0.05, 6.7, 6, renk="metal")
        L = abs(b[0] - a[0])
        adet = int(L / 0.6)
        for i in range(adet):
            t0, t1 = i / adet, (i + 0.75) / adet

            def sark(t):
                return 6.55 - math.sin(t * math.pi) * 0.55
            p0 = (a[0] + (b[0] - a[0]) * t0, sark(t0), a[1])
            p1 = (a[0] + (b[0] - a[0]) * t1, sark(t1), a[1])
            alt = ((p0[0] + p1[0]) / 2, (p0[1] + p1[1]) / 2 - 0.32, a[1])
            bm = bmesh.new()
            v = [bm.verts.new(p0), bm.verts.new(p1), bm.verts.new(alt)]
            bm.faces.new(v)
            v2 = [bm.verts.new(alt), bm.verts.new(p1), bm.verts.new(p0)]
            bm.faces.new(v2)
            ekle("d_dis", bm, "Palet", renkler[i % 4])


def golgelik():
    """Sergi yerlerinin üstünde çelik direkli gölgelik (bez tente)."""
    x0, x1 = SERGI[0] - 2.4, SERGI[-1] + 2.4
    z0, z1 = -1.6, 4.6
    for px in (x0, x1):
        for pz in (z0, z1):
            kutu("d_dis", "Palet", (px, 0.05, pz), (0.12, 3.0, 0.12), renk="metal")
            kutu("d_dis", "G_Beton", (px, 0.0, pz), (0.35, 0.12, 0.35), olcek=0.5)
    for pz in (z0, z1):
        kutu("d_dis", "Palet", (0.5 * (x0 + x1), 2.95, pz), (x1 - x0 + 0.1, 0.1, 0.1), renk="metal")
    for px in (x0, 0.5 * (x0 + x1), x1):
        kutu("d_dis", "Palet", (px, 3.0, 0.5 * (z0 + z1)), (0.08, 0.08, z1 - z0), renk="metal")
    # bez (öne doğru hafif eğimli, iki yüzlü)
    bez = [(x0 - 0.1, 3.08, z0 - 0.2), (x1 + 0.1, 3.08, z0 - 0.2), (x1 + 0.1, 3.3, z1 + 0.2), (x0 - 0.1, 3.3, z1 + 0.2)]
    dortgen("d_dis", "G_Kumas", list(reversed(bez)), cift=True)
    # saçak (kenar şeridi, kırmızı)
    for pz, yy in ((z0 - 0.2, 3.08), (z1 + 0.2, 3.3)):
        kutu("d_dis", "Palet", (0.5 * (x0 + x1), yy - 0.18, pz), (x1 - x0 + 0.2, 0.18, 0.02), renk="tente_kirmizi")


def direkler():
    for (px, pz, yon) in [(-14.4, -12.4, 1), (14.4, -12.4, -1), (14.4, 12.4, -1), (-1.0, 12.4, 1)]:
        kutu("d_dis", "G_Beton", (px, 0.0, pz), (0.5, 0.4, 0.5), pah=0.04, olcek=0.5)
        silindir("d_dis", "Palet", (px, 0.4, pz), 0.09, 6.0, 10, r2=0.06, renk="metal")
        # iki projektör
        for s in (-0.35, 0.35):
            kutu("d_dis", "Palet", (px + s, 6.25, pz), (0.42, 0.28, 0.3), pah=0.03, renk="metal_koyu", rx=-0.5 * yon)
            kutu("d_dis", "G_Isik", (px + s, 6.22, pz + 0.12 * yon), (0.34, 0.2, 0.08), rx=-0.5 * yon)
        kutu("d_dis", "Palet", (px, 6.3, pz), (0.9, 0.06, 0.06), renk="metal")


def lastik_yigini(px, pz, adet=4):
    for i in range(adet):
        simit("d_dis", "Palet", (px, 0.15 + i * 0.22, pz), 0.3, 0.11, 16, 8, renk="lastik")
        silindir("d_dis", "Palet", (px, 0.05 + i * 0.22, pz), 0.2, 0.2, 12, renk="lastik", kapak=False)


def varil(px, pz, renk):
    silindir("d_dis", "Palet", (px, 0.05, pz), 0.29, 0.88, 14, renk=renk)
    for yy in (0.3, 0.62):
        silindir("d_dis", "Palet", (px, 0.05 + yy, pz), 0.3, 0.04, 14, renk=renk)
    silindir("d_dis", "Palet", (px, 0.93, pz), 0.27, 0.01, 14, renk="metal_koyu")


def saksi(nesne, px, pz, y0=0.05, boy=0.9, buyuk=True):
    silindir(nesne, "G_Beton" if buyuk else "Palet", (px, y0, pz), 0.28 if buyuk else 0.16, 0.42 if buyuk else 0.25, 12,
             r2=0.34 if buyuk else 0.19, renk="turuncu", olcek=0.6)
    silindir(nesne, "Palet", (px, y0 + (0.4 if buyuk else 0.23), pz), 0.3 if buyuk else 0.17, 0.02, 12, renk="toprak_koyu")
    # yapraklar: üst üste küreler
    for i, (dx, dy, dz, r) in enumerate([(0, .35, 0, .32), (.15, .6, .05, .24), (-.12, .7, -.06, .22), (.02, .92, .02, .17)]):
        f = boy / 0.9 * (1.0 if buyuk else 0.6)
        kure(nesne, "Palet", (px + dx * f, y0 + 0.4 + dy * f, pz + dz * f), r * f, renk=["yaprak", "yaprak_koyu", "yaprak", "yaprak_koyu"][i], seg=8)


def bank(px, pz, yaw):
    for s in (-0.7, 0.7):
        kutu("d_dis", "Palet", (px, 0.05, pz), (0.08, 0.42, 0.4), yaw=yaw, renk="metal_koyu")
    _ = s
    for k in range(3):
        kutu("d_dis", "G_AhsapKoyu", (px, 0.47, pz - 0.15 + k * 0.15), (1.7, 0.04, 0.12), yaw=yaw, olcek=1.0)
    for k in range(2):
        kutu("d_dis", "G_AhsapKoyu", (px, 0.62 + k * 0.17, pz + 0.24), (1.7, 0.12, 0.035), yaw=yaw)


def saha_esyalari():
    lastik_yigini(12.4, 11.0, 4)
    lastik_yigini(13.2, 11.6, 3)
    lastik_yigini(12.6, 12.1, 5)
    varil(10.6, 11.9, "konteyner_mavi")
    varil(11.3, 12.2, "turuncu")
    # yıkama köşesi: hortum makarası, kova
    kutu("d_dis", "G_Beton", (13.6, 0.0, 5.0), (1.2, 0.08, 3.0), olcek=0.5)
    kutu("d_dis", "Palet", (14.4, 0.6, 5.0), (0.1, 0.6, 0.6), renk="metal_koyu")
    simit("d_dis", "Palet", (14.25, 0.9, 5.0), 0.22, 0.05, 14, 6, renk="cit_yesil", rx=math.pi / 2, yaw=math.pi / 2)
    silindir("d_dis", "Palet", (13.4, 0.08, 4.4), 0.15, 0.28, 10, r2=0.18, renk="cizgi_sari")
    saksi("d_dis", -2.6, Z0 + 1.0, boy=1.0)
    saksi("d_dis", 7.6, Z0 + 1.0, boy=1.0)
    saksi("d_dis", -4.6, 7.2, boy=0.8)
    bank(-3.0, 8.3, 0.0)
    # çöp kutusu
    silindir("d_dis", "Palet", (-2.0, 0.05, 8.6), 0.22, 0.75, 12, renk="cit_yesil")
    silindir("d_dis", "Palet", (-2.0, 0.8, 8.6), 0.24, 0.06, 12, renk="metal_koyu")


# ------------------------------------------------------------------ ofis (prefabrik)
OX, OZ = -9.5, 9.0  # ofis merkezi
OW, OD, OH = 8.0, 3.6, 2.75
OY = 0.32  # döşeme yüksekliği


def ofis_dis():
    x0, x1 = OX - OW / 2, OX + OW / 2
    on, arka = OZ - OD / 2, OZ + OD / 2
    y0, y1 = OY, OY + OH
    # beton kaide ve ayaklar
    kutu("d_dis", "G_Beton", (OX, 0.0, OZ), (OW + 0.3, OY, OD + 0.3), olcek=0.5)
    # duvarlar: dışta oluklu sac (beyaz), içte sıva. Ön duvarda kapı ve 2 pencere.
    kalin = 0.1
    # boşluklar (ön): pencere1 x[-12.9,-11.1], pencere2 x[-9.0,-7.4] y[1.2,2.35]; kapı x[-6.75,-5.85] y[0,2.15]
    pen = [(-12.9, -11.1), (-9.2, -7.4)]
    kapi = (-6.85, -5.85)
    py0, py1 = OY + 0.95, OY + 2.1
    ky1 = OY + 2.12

    def duvar_parca(a, b, ya, yb, z, nz):
        """Ön/arka duvardan bir dikdörtgen parça: dış oluklu, iç sıva, kalınlık ve uçlar."""
        kutu("d_dis", "G_Oluklu", ((a + b) / 2, ya, z + nz * 0.0), (b - a, yb - ya, 0.06), olcek=1.0, alt=False)
        kutu("i_ic", "G_Siva", ((a + b) / 2, ya, z - nz * (kalin - 0.02)), (b - a, yb - ya, 0.02), olcek=0.5)

    # ön duvar parçaları
    xs = [x0, pen[0][0], pen[0][1], pen[1][0], pen[1][1], kapi[0], kapi[1], x1]
    duvar_parca(x0, pen[0][0], y0, y1, on, -1)
    duvar_parca(pen[0][1], pen[1][0], y0, y1, on, -1)
    duvar_parca(pen[1][1], kapi[0], y0, y1, on, -1)
    duvar_parca(kapi[1], x1, y0, y1, on, -1)
    for (a, b) in pen:
        duvar_parca(a, b, y0, py0, on, -1)
        duvar_parca(a, b, py1, y1, on, -1)
    duvar_parca(kapi[0], kapi[1], ky1, y1, on, -1)
    _ = xs
    # arka ve yan duvarlar
    duvar_parca(x0, x1, y0, y1, arka, 1)
    for xx, s in ((x0, -1), (x1, 1)):
        kutu("d_dis", "G_Oluklu", (xx, y0, OZ), (0.06, OH, OD), alt=False)
        kutu("i_ic", "G_Siva", (xx - s * (kalin - 0.02), y0, OZ), (0.02, OH, OD - 0.04), olcek=0.5)
    # köşe dikmeleri ve üst/alt kuşak (mavi)
    for xx in (x0, x1):
        for zz in (on, arka):
            kutu("d_dis", "G_OlukluMavi", (xx, 0.05, zz), (0.16, OH + OY - 0.05 + 0.1, 0.16), pah=0.01)
    for zz in (on, arka):
        kutu("d_dis", "G_OlukluMavi", (OX, y1 - 0.02, zz), (OW + 0.16, 0.16, 0.16), pah=0.01)
        kutu("d_dis", "G_OlukluMavi", (OX, OY - 0.08, zz), (OW + 0.16, 0.16, 0.16), pah=0.01)
    for xx in (x0, x1):
        kutu("d_dis", "G_OlukluMavi", (xx, y1 - 0.02, OZ), (0.16, 0.16, OD), pah=0.01)
    # çatı (hafif eğimli sac + saçak)
    kutu("d_dis", "G_OlukluMavi", (OX, y1 + 0.12, OZ), (OW + 0.5, 0.1, OD + 0.5), pah=0.02, olcek=0.6)
    # yağmur oluğu
    kutu("d_dis", "Palet", (OX, y1 + 0.02, arka + 0.3), (OW + 0.5, 0.12, 0.1), renk="metal")
    silindir("d_dis", "Palet", (x1 + 0.2, 0.05, arka + 0.3), 0.04, y1 + 0.05, 8, renk="metal")
    # pencereler: alüminyum çerçeve, cam, iç jaluzi, dış denizlik
    for (a, b) in pen:
        cx = (a + b) / 2
        for yy in (py0 - 0.03, py1 - 0.02):
            kutu("d_dis", "Palet", (cx, yy, on), (b - a + 0.06, 0.05, 0.14), renk="metal")
        for xx in (a, cx, b):
            kutu("d_dis", "Palet", (xx, py0, on), (0.05, py1 - py0, 0.14), renk="metal")
        kutu("d_dis", "G_Cam", (cx, py0, on), (b - a, py1 - py0, 0.01))
        kutu("d_dis", "G_Beton", (cx, py0 - 0.08, on - 0.1), (b - a + 0.2, 0.05, 0.2), olcek=0.5)
        # jaluzi (yarı açık, üstte)
        levha("i_ic", "G_Atlas", (cx, py1 - 0.22, on + 0.09), b - a - 0.06, 0.4, "+z", atlas(11))
    # kapı: çerçeve + kanat (yarım cam) + kol
    kx = (kapi[0] + kapi[1]) / 2
    kutu("d_dis", "Palet", (kx, ky1 - 0.02, on), (kapi[1] - kapi[0] + 0.1, 0.07, 0.16), renk="metal")
    for xx in kapi:
        kutu("d_dis", "Palet", (xx, OY, on), (0.06, ky1 - OY, 0.16), renk="metal")
    # kanat içe açık (menteşe sağda), 70 derece
    ac = math.radians(70)
    kw = kapi[1] - kapi[0] - 0.04
    hx, hz = kapi[1] - 0.03, on + 0.05
    merkez = (hx - math.cos(ac) * kw / 2, OY + 0.01, hz + math.sin(ac) * kw / 2)
    kutu("d_dis", "G_OlukluMavi", merkez, (kw, 1.0, 0.05), yaw=ac)
    kutu("d_dis", "Palet", (merkez[0], OY + 1.95, merkez[2]), (kw, 0.13, 0.05), yaw=ac, renk="konteyner_mavi")
    kutu("d_dis", "G_Cam", (merkez[0], OY + 1.01, merkez[2]), (kw - 0.12, 0.94, 0.02), yaw=ac)
    for s in (-1, 1):
        kutu("d_dis", "Palet", (merkez[0], OY + 1.01, merkez[2]), (0.05, 0.94, 0.06), yaw=ac, renk="konteyner_mavi")
        _ = s
    # kapı plakası
    levha("d_dis", "G_Atlas", (kx, ky1 + 0.22, on - 0.035), 0.5, 0.26, "-z", atlas(14))
    # basamak ve tutamak
    kutu("d_dis", "G_Beton", (kx, 0.0, on - 0.55), (1.5, 0.17, 0.8), pah=0.02, olcek=0.5)
    kutu("d_dis", "G_Beton", (kx, 0.0, on - 0.95), (1.5, 0.08, 0.4), pah=0.02, olcek=0.5)
    silindir("d_dis", "Palet", (kapi[1] + 0.25, 0.17, on - 0.7), 0.025, 0.95, 8, renk="metal")
    kutu("d_dis", "Palet", (kapi[1] + 0.25, 1.1, on - 0.4), (0.04, 0.04, 0.65), renk="metal")
    # sundurma (kapı ve pencereler üstünde tente)
    kutu("d_dis", "Palet", (OX + 0.5, y1 - 0.3, on - 0.55), (OW - 0.5, 0.06, 1.1), renk="metal_koyu", rx=-0.12)
    for xx in (x0 + 0.6, x1 - 0.4):
        kutu("d_dis", "Palet", (xx, y1 - 0.5, on - 0.5), (0.05, 0.05, 1.0), renk="metal", rx=-0.6)
    # klima dış ünitesi (yan duvarda)
    kutu("d_dis", "Palet", (x1 + 0.38, 0.5, OZ + 0.6), (0.55, 0.62, 0.86), pah=0.03, renk="duvar_beyaz")
    simit("d_dis", "Palet", (x1 + 0.66, 0.81, OZ + 0.6), 0.2, 0.018, 16, 4, renk="metal_koyu", rx=0.0, yaw=0.0)
    kutu("d_dis", "Palet", (x1 + 0.33, 0.35, OZ + 0.6), (0.5, 0.15, 0.6), renk="metal")
    # elektrik panosu
    kutu("d_dis", "Palet", (x0 - 0.12, 1.2, OZ - 0.6), (0.14, 0.5, 0.36), pah=0.02, renk="metal")


def ofis_ic():
    x0, x1 = OX - OW / 2 + 0.1, OX + OW / 2 - 0.1
    on, arka = OZ - OD / 2 + 0.1, OZ + OD / 2 - 0.1
    y0 = OY
    yt = OY + OH - 0.02
    # zemin: karo, süpürgelik, tavan
    dortgen("i_ic", "G_Karo", [(x0, y0 + 0.005, arka), (x1, y0 + 0.005, arka), (x1, y0 + 0.005, on), (x0, y0 + 0.005, on)])
    dortgen("i_ic", "G_Siva", [(x0, yt, on), (x1, yt, on), (x1, yt, arka), (x0, yt, arka)])
    for (a, b, z, yaw) in [(x0, x1, arka - 0.005, 0.0), (x0, x1, on + 0.005, 0.0)]:
        kutu("i_ic", "G_AhsapKoyu", ((a + b) / 2, y0, z), (b - a, 0.09, 0.02))
    for xx in (x0 + 0.005, x1 - 0.005):
        kutu("i_ic", "G_AhsapKoyu", (xx, y0, OZ), (0.02, 0.09, arka - on))
    # tavan lambaları (panel)
    for lx in (OX - 2.2, OX + 0.6):
        kutu("i_ic", "Palet", (lx, yt - 0.04, OZ), (1.0, 0.04, 0.5), renk="duvar_beyaz")
        kutu("i_ic", "G_Isik", (lx, yt - 0.045, OZ), (0.92, 0.01, 0.42))
    # halı (masanın önü)
    dortgen("i_ic", "G_Atlas", [(OX - 1.1, y0 + 0.012, OZ + 0.4), (OX + 1.1, y0 + 0.012, OZ + 0.4), (OX + 1.1, y0 + 0.012, on + 0.25),
                                (OX - 1.1, y0 + 0.012, on + 0.25)],
            uvler=[(0.254, 1.0), (0.496, 1.0), (0.496, 0.754), (0.254, 0.754)])
    masa(OX, OZ + 0.45)
    koltuk_ofis(OX, OZ + 1.12)
    for s in (-0.45, 0.45):
        sandalye(OX + s, OZ - 0.45)
    # sol: kanepe + sehpa + saksı
    kanepe(x0 + 0.48, OZ + 0.1)
    kutu("i_ic", "G_AhsapKoyu", (x0 + 1.35, y0, OZ + 0.1), (0.55, 0.38, 0.9), pah=0.02)
    kutu("i_ic", "G_Mermer", (x0 + 1.35, y0 + 0.38, OZ + 0.1), (0.6, 0.03, 0.95), pah=0.01, olcek=0.7)
    silindir("i_ic", "Palet", (x0 + 1.35, y0 + 0.41, OZ - 0.1), 0.05, 0.08, 10, renk="cay_kirmizi")
    saksi("i_ic", x0 + 0.35, arka - 0.35, y0, boy=1.1)
    # su sebili (ön sol köşe)
    sx, sz = x0 + 0.3, on + 0.3
    kutu("i_ic", "Palet", (sx, y0, sz), (0.32, 0.95, 0.32), pah=0.02, renk="duvar_beyaz")
    silindir("i_ic", "G_Cam", (sx, y0 + 0.95, sz), 0.14, 0.42, 12)
    kutu("i_ic", "Palet", (sx + 0.0, y0 + 0.62, sz + 0.17), (0.12, 0.06, 0.04), renk="cay_kirmizi")
    # sağ: dosya dolabı, para kasası, çay köşesi
    kutu("i_ic", "Palet", (x1 - 0.3, y0, arka - 0.32), (0.5, 1.32, 0.6), pah=0.015, renk="metal")
    for k in range(4):
        kutu("i_ic", "Palet", (x1 - 0.3, y0 + 0.16 + k * 0.31, arka - 0.625), (0.42, 0.26, 0.012), renk="duvar_gri")
        kutu("i_ic", "Palet", (x1 - 0.3, y0 + 0.36 + k * 0.31, arka - 0.635), (0.14, 0.025, 0.02), renk="metal_koyu")
    # çelik kasa (masanın sağında, galericinin elinin altında)
    kx, kz = OX + 1.35, OZ + 1.05
    kutu("i_ic", "Palet", (kx, y0, kz), (0.58, 0.72, 0.55), pah=0.02, renk="jant_koyu")
    kutu("i_ic", "Palet", (kx - 0.005, y0 + 0.06, kz - 0.28), (0.5, 0.6, 0.02), pah=0.005, renk="metal_koyu")
    silindir("i_ic", "Palet", (kx + 0.08, y0 + 0.44, kz - 0.3), 0.06, 0.03, 14, renk="metal", rx=math.pi / 2)
    kutu("i_ic", "Palet", (kx - 0.12, y0 + 0.25, kz - 0.31), (0.05, 0.14, 0.03), renk="metal")
    # çay köşesi tezgâh (sağ duvar)
    cx_, cz_ = x1 - 0.35, OZ - 0.55
    kutu("i_ic", "G_AhsapKoyu", (cx_, y0, cz_), (0.6, 0.86, 1.1), pah=0.015)
    kutu("i_ic", "G_Mermer", (cx_, y0 + 0.86, cz_), (0.64, 0.04, 1.14), olcek=0.7)
    silindir("i_ic", "Palet", (cx_, y0 + 0.9, cz_ + 0.25), 0.11, 0.2, 12, renk="metal")  # semaver/çaydanlık
    silindir("i_ic", "Palet", (cx_, y0 + 1.1, cz_ + 0.25), 0.08, 0.12, 12, r2=0.05, renk="metal")
    for k in range(4):
        silindir("i_ic", "G_Cam", (cx_ - 0.1 + (k % 2) * 0.12, y0 + 0.9, cz_ - 0.25 + (k // 2) * 0.12), 0.03, 0.08, 8, r2=0.035)
    # duvar süsleri
    levha("i_ic", "G_Atlas", (OX - 2.4, y0 + 1.6, arka - 0.004), 0.9, 0.62, "-z", atlas(1))       # takvim yerine poster? takvim
    levha("i_ic", "G_Atlas", (OX + 0.0, y0 + 1.75, arka - 0.004), 1.6, 0.8, "-z", atlas(2, 2))    # poster
    levha("i_ic", "G_Atlas", (OX + 2.2, y0 + 1.6, arka - 0.004), 0.5, 0.6, "-z", atlas(6))        # belge
    levha("i_ic", "G_Atlas", (OX + 1.6, y0 + 2.2, on + 0.004), 0.36, 0.36, "+z", atlas(0))        # saat (kapı yakını)
    levha("i_ic", "G_Atlas", (x1 - 0.004, y0 + 1.55, OZ + 0.55), 0.5, 0.5, "-x", atlas(7))        # anahtar panosu
    levha("i_ic", "G_Atlas", (x0 + 0.004, y0 + 1.6, OZ + 0.1), 1.0, 0.75, "+x", atlas(10))       # kasaba haritası
    # çerçeveler
    for (cx2, cy2, g2, h2) in [(OX - 2.4, y0 + 1.6, 0.9, 0.62), (OX + 0.0, y0 + 1.75, 1.6, 0.8), (OX + 2.2, y0 + 1.6, 0.5, 0.6)]:
        for dy in (-h2 / 2, h2 / 2):
            kutu("i_ic", "G_AhsapKoyu", (cx2, cy2 + dy - 0.02, arka - 0.012), (g2 + 0.06, 0.04, 0.02))
        for dx in (-g2 / 2, g2 / 2):
            kutu("i_ic", "G_AhsapKoyu", (cx2 + dx, cy2 - h2 / 2, arka - 0.012), (0.04, h2, 0.02))
    # klima iç ünitesi
    kutu("i_ic", "Palet", (OX - 0.6, y0 + 2.2, arka - 0.13), (0.95, 0.3, 0.22), pah=0.03, renk="duvar_beyaz")
    # tavan pervazı (duvar-tavan birleşimi)
    for (a, b, z) in [(x0, x1, arka - 0.03), (x0, x1, on + 0.03)]:
        kutu("i_ic", "Palet", ((a + b) / 2, yt - 0.07, z), (b - a, 0.07, 0.06), pah=0.01, renk="duvar_beyaz")
    for xx in (x0 + 0.03, x1 - 0.03):
        kutu("i_ic", "Palet", (xx, yt - 0.07, OZ), (0.06, 0.07, arka - on), pah=0.01, renk="duvar_beyaz")
    # sağ duvarda raf: maket arabalar, kupa, klasörler
    rx_, rz_ = x1 - 0.13, OZ - 0.55
    ry = y0 + 1.5
    kutu("i_ic", "G_AhsapKoyu", (rx_, ry, rz_), (0.24, 0.035, 1.2), pah=0.006)
    for dz in (-0.45, 0.45):
        kutu("i_ic", "Palet", (rx_ + 0.04, ry - 0.12, rz_ + dz), (0.03, 0.12, 0.03), renk="metal_koyu")
    for k, (dz, renk) in enumerate([(-0.42, "stop"), (-0.2, "plaka_mavi"), (0.02, "tabela_sari")]):
        cz2 = rz_ + dz
        kutu("i_ic", "Palet", (rx_, ry + 0.05, cz2), (0.08, 0.045, 0.17), pah=0.012, renk=renk)
        kutu("i_ic", "Palet", (rx_, ry + 0.095, cz2 - 0.01), (0.07, 0.035, 0.08), pah=0.012, renk="cam")
        for (ex, ez) in ((-0.035, -0.055), (0.035, -0.055), (-0.035, 0.055), (0.035, 0.055)):
            silindir("i_ic", "Palet", (rx_ + ex, ry + 0.035 + 0.017, cz2 + ez), 0.017, 0.012, 8, renk="lastik", rz=math.pi / 2)
    # kupa
    silindir("i_ic", "Palet", (rx_, ry + 0.035, rz_ + 0.27), 0.05, 0.04, 10, renk="mermer_koyu" if False else "metal_koyu")
    silindir("i_ic", "Palet", (rx_, ry + 0.075, rz_ + 0.27), 0.012, 0.08, 8, renk="amblem")
    silindir("i_ic", "Palet", (rx_, ry + 0.155, rz_ + 0.27), 0.06, 0.1, 12, r2=0.035, renk="amblem")
    # klasörler
    for k, renk in enumerate(["plaka_mavi", "stop", "tabela_yesil", "plaka_mavi"]):
        kutu("i_ic", "Palet", (rx_, ry + 0.035, rz_ + 0.4 + k * 0.05), (0.2, 0.26, 0.045), renk=renk)
    # dosya dolabının üstünde yazıcı
    kutu("i_ic", "Palet", (x1 - 0.3, y0 + 1.32, arka - 0.32), (0.42, 0.2, 0.36), pah=0.025, renk="duvar_gri")
    kutu("i_ic", "Palet", (x1 - 0.3, y0 + 1.52, arka - 0.36), (0.3, 0.012, 0.22), renk="plaka")
    kutu("i_ic", "Palet", (x1 - 0.42, y0 + 1.5, arka - 0.15), (0.12, 0.025, 0.05), renk="metal_koyu")
    # kapı yanında askılık ve ceket
    ax, az = OX + 2.3, on + 0.28
    silindir("i_ic", "Palet", (ax, y0, az), 0.16, 0.03, 12, renk="metal_koyu")
    silindir("i_ic", "Palet", (ax, y0 + 0.03, az), 0.022, 1.72, 8, renk="metal_koyu")
    silindir("i_ic", "Palet", (ax, y0 + 1.75, az), 0.035, 0.04, 8, renk="metal_koyu")
    for k in range(4):
        a = k * math.pi / 2 + 0.4
        kutu("i_ic", "Palet", (ax + math.cos(a) * 0.08, y0 + 1.66, az + math.sin(a) * 0.08), (0.16, 0.02, 0.02), yaw=-a,
             renk="metal_koyu")
    kutu("i_ic", "G_Kumas", (ax + 0.06, y0 + 0.92, az + 0.02), (0.08, 0.72, 0.42), pah=0.03, olcek=0.6)
    kutu("i_ic", "G_Kumas", (ax + 0.07, y0 + 1.5, az + 0.02), (0.07, 0.14, 0.26), pah=0.03, olcek=0.6)


def masa(mx, mz):
    y0 = OY
    # ahşap masa: tabla, iki çekmeceli ayak, ön panel
    kutu("i_ic", "G_Ahsap", (mx, y0 + 0.72, mz), (1.7, 0.045, 0.82), pah=0.012, olcek=1.0)
    for s in (-1, 1):
        kutu("i_ic", "G_AhsapKoyu", (mx + s * 0.62, y0, mz), (0.42, 0.72, 0.74), pah=0.008)
        for k in range(3):
            kutu("i_ic", "G_Ahsap", (mx + s * 0.62, y0 + 0.06 + k * 0.22, mz + 0.371), (0.38, 0.19, 0.01))
            kutu("i_ic", "Palet", (mx + s * 0.62, y0 + 0.17 + k * 0.22, mz + 0.38), (0.12, 0.018, 0.018), renk="metal")
    kutu("i_ic", "G_AhsapKoyu", (mx, y0 + 0.2, mz - 0.36), (0.84, 0.5, 0.025))
    ust = y0 + 0.765
    # monitör sağ köşede, galericiye dönük (ekranı +z), müşteriyi kapatmasın
    sx = mx + 0.52
    kutu("i_ic", "Palet", (sx, ust, mz - 0.12), (0.24, 0.015, 0.18), pah=0.005, renk="siyah")
    kutu("i_ic", "Palet", (sx, ust, mz - 0.14), (0.05, 0.26, 0.04), renk="siyah")
    kutu("i_ic", "Palet", (sx, ust + 0.2, mz - 0.12), (0.58, 0.36, 0.03), pah=0.006, renk="siyah_parlak")
    levha("i_ic", "G_Atlas", (sx, ust + 0.38, mz - 0.103), 0.53, 0.31, "+z", atlas(4))
    # klavye ve fare
    kx = mx + 0.42
    kutu("i_ic", "Palet", (kx, ust, mz + 0.2), (0.44, 0.02, 0.15), pah=0.005, renk="siyah")
    dortgen("i_ic", "G_Atlas", [(kx - 0.21, ust + 0.022, mz + 0.27), (kx + 0.21, ust + 0.022, mz + 0.27),
                                (kx + 0.21, ust + 0.022, mz + 0.13), (kx - 0.21, ust + 0.022, mz + 0.13)],
            uvler=[(0.254, 0.496), (0.496, 0.496), (0.496, 0.33), (0.254, 0.33)])
    kure("i_ic", "Palet", (mx + 0.75, ust + 0.012, mz + 0.2), 0.04, olcek=(0.7, 0.4, 1.0), renk="siyah")
    # para sayma makinesi (masanın solunda; ekranı galericiye bakar)
    px, pz = mx - 0.5, mz + 0.08
    kutu("i_ic", "Palet", (px, ust, pz), (0.3, 0.16, 0.28), pah=0.03, renk="duvar_beyaz")
    kutu("i_ic", "Palet", (px, ust + 0.16, pz - 0.05), (0.28, 0.05, 0.16), pah=0.02, renk="duvar_gri", rx=0.35)
    kutu("i_ic", "Palet", (px, ust + 0.03, pz + 0.15), (0.22, 0.03, 0.06), renk="siyah")
    levha("i_ic", "G_Atlas", (px, ust + 0.105, pz + 0.141), 0.15, 0.06, "+z", atlas(8))
    # sözleşme kâğıtları, kalem, telefon, çay bardağı
    for k in range(3):
        kutu("i_ic", "Palet", (mx - 0.05 + k * 0.01, ust + k * 0.003, mz + 0.02 + k * 0.01), (0.21, 0.003, 0.3), renk="duvar_beyaz",
             yaw=0.08 * k)
    silindir("i_ic", "Palet", (mx - 0.05, ust + 0.01, mz + 0.08), 0.006, 0.14, 6, renk="tabela_lacivert", rx=math.pi / 2, yaw=0.6)
    kutu("i_ic", "Palet", (mx - 0.72, ust, mz - 0.25), (0.18, 0.06, 0.2), pah=0.02, renk="siyah_parlak")
    kutu("i_ic", "Palet", (mx - 0.72, ust + 0.06, mz - 0.25), (0.05, 0.04, 0.2), pah=0.02, renk="siyah")
    silindir("i_ic", "G_Cam", (mx + 0.15, ust, mz + 0.3), 0.03, 0.09, 10, r2=0.036)
    silindir("i_ic", "Palet", (mx + 0.15, ust + 0.01, mz + 0.3), 0.028, 0.06, 10, r2=0.032, renk="cay_kirmizi")
    silindir("i_ic", "Palet", (mx + 0.15, ust, mz + 0.3), 0.05, 0.006, 10, renk="duvar_beyaz")


def koltuk_ofis(cx, cz):
    """Galericinin döner koltuğu: deri, yıldız ayak."""
    y0 = OY
    for k in range(5):
        a = 2 * math.pi * k / 5
        kutu("i_ic", "Palet", (cx + math.cos(a) * 0.15, y0 + 0.06, cz + math.sin(a) * 0.15), (0.3, 0.035, 0.04), yaw=-a,
             renk="metal_koyu")
        kure("i_ic", "Palet", (cx + math.cos(a) * 0.29, y0 + 0.03, cz + math.sin(a) * 0.29), 0.03, renk="siyah", seg=6)
    silindir("i_ic", "Palet", (cx, y0 + 0.08, cz), 0.025, 0.32, 8, renk="metal")
    kutu("i_ic", "G_Deri", (cx, y0 + 0.4, cz), (0.52, 0.1, 0.5), pah=0.04, olcek=2.0)
    kutu("i_ic", "G_Deri", (cx, y0 + 0.5, cz + 0.24), (0.5, 0.72, 0.1), pah=0.045, olcek=2.0, rx=-0.12)
    for s in (-0.27, 0.27):
        kutu("i_ic", "Palet", (cx + s, y0 + 0.5, cz), (0.04, 0.2, 0.04), renk="metal_koyu")
        kutu("i_ic", "G_Deri", (cx + s, y0 + 0.68, cz - 0.02), (0.07, 0.04, 0.32), pah=0.015, olcek=2.0)


def sandalye(cx, cz):
    """Müşteri sandalyesi: metal iskelet, kumaş minder."""
    y0 = OY
    for dx in (-0.2, 0.2):
        for dz in (-0.2, 0.2):
            silindir("i_ic", "Palet", (cx + dx, y0, cz + dz), 0.013, 0.39, 6, renk="metal_koyu")
    kutu("i_ic", "G_Kumas", (cx, y0 + 0.39, cz), (0.46, 0.07, 0.46), pah=0.03, olcek=2.0)
    for dx in (-0.2, 0.2):
        silindir("i_ic", "Palet", (cx + dx, y0 + 0.39, cz - 0.21), 0.012, 0.5, 6, renk="metal_koyu")
    kutu("i_ic", "G_Kumas", (cx, y0 + 0.58, cz - 0.23), (0.44, 0.3, 0.05), pah=0.02, olcek=2.0, rx=0.1)


def kanepe(cx, cz):
    """Bekleme kanepesi (sol duvara yaslı, +x'e bakar)."""
    y0 = OY
    L = 1.7
    kutu("i_ic", "Palet", (cx + 0.05, y0, cz), (0.7, 0.1, L), renk="metal_koyu")
    kutu("i_ic", "G_Deri", (cx + 0.05, y0 + 0.1, cz), (0.72, 0.26, L + 0.04), pah=0.05, olcek=2.0)
    for s in (-0.42, 0.42):
        kutu("i_ic", "G_Deri", (cx + 0.08, y0 + 0.36, cz + s), (0.6, 0.12, 0.82), pah=0.05, olcek=2.0)
        kutu("i_ic", "G_Deri", (cx - 0.24, y0 + 0.42, cz + s), (0.18, 0.46, 0.8), pah=0.07, olcek=2.0, rz=0.12)
    for s in (-1, 1):
        kutu("i_ic", "G_Deri", (cx + 0.05, y0 + 0.1, cz + s * (L / 2 + 0.06)), (0.72, 0.5, 0.14), pah=0.05, olcek=2.0)


# ------------------------------------------------------------------ yerleşim ve çıktı
SERGI = [-1.2, 4.6]       # iki sergi yeri (x), araçlar burnu yola (-z) bakacak
PARK = (8.0, -5.0)        # oyuncunun aracını bıraktığı yer (girişin sağında)
TABELA = (2.0, Z0 - 0.4)


def disari_aktar():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    malzemeler = [bpy.data.materials.get(m) or bpy.data.materials.new(m) for m in MALZ]
    donus = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))  # godot -> blender
    nesneler = []
    for ad, bm in NESNE.items():
        bmesh.ops.transform(bm, matrix=donus, verts=bm.verts)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0002)
        me = bpy.data.meshes.new(ad)
        for m in malzemeler:
            me.materials.append(m)
        UCGEN[ad] = sum(len(f.verts) - 2 for f in bm.faces)
        bm.to_mesh(me)
        bm.free()
        o = bpy.data.objects.new(ad, me)
        bpy.context.scene.collection.objects.link(o)
        nesneler.append(o)
    bpy.context.view_layer.update()
    for o in nesneler:
        o.select_set(True)
    yol = os.path.join(KOK, "models", "galeri1.glb")
    bpy.ops.export_scene.gltf(filepath=yol, export_format="GLB", use_selection=True, export_apply=True, export_yup=True,
                              export_materials="EXPORT", export_normals=True, export_texcoords=True, export_animations=False)
    print("üçgen:", UCGEN, "toplam:", sum(UCGEN.values()))


if __name__ == "__main__":
    saha()
    duvar_ve_cit()
    tabela()
    bayraklar()
    golgelik()
    direkler()
    saha_esyalari()
    ofis_dis()
    ofis_ic()
    disari_aktar()
