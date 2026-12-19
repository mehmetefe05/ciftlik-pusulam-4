"""Araç modelleri (Blender 5 bpy modülü ile).

Gövde bir kafes (kesit halkaları) olarak kurulur, alt bölümleme ile yumuşatılır,
çamurluk boşlukları boolean ile açılır. Farlar, stoplar, ızgara, plaka ve aynalar
gövde yüzeyine ışın atılarak oturtulur. Her araç üç detay seviyesiyle çıkar:
  govde0 (yakın), govde1 (orta), govde2 (uzak, tekerler dahil) + 4 teker düğümü.
Malzeme iki tane: "Boya" (araç rengi, Godot'ta ortak boya shader'ı) ve "Parca" (palet).

Kullanım: python3 tools/arac.py [arac_adı ...]
"""
import math
import os
import sys

import bpy  # noqa: I001  (bpy önce yüklenmeli)
import bmesh
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(__file__))
from palet_tanim import uv as palet_uv  # noqa: E402

CIKTI = os.path.join(os.path.dirname(__file__), "..", "galeri", "models")


# ---------------------------------------------------------------- yardımcılar
def temizle():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for m in list(bpy.data.meshes):
        bpy.data.meshes.remove(m)
    for m in list(bpy.data.materials):
        bpy.data.materials.remove(m)


_MAT = {}


def mat(ad):
    m = bpy.data.materials.get(ad)
    if m is None:
        m = bpy.data.materials.new(ad)
    return m


def obj_yap(ad, bm):
    me = bpy.data.meshes.new(ad)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(ad, me)
    bpy.context.scene.collection.objects.link(o)
    return o


def slot(o, ad):
    """Nesneye malzeme yuvası ekler, indeksini döndürür."""
    for i, m in enumerate(o.data.materials):
        if m.name == ad:
            return i
    o.data.materials.append(mat(ad))
    return len(o.data.materials) - 1


def degerlendir(o):
    """Değiştiricileri uygulanmış yeni bir mesh nesnesi döndürür."""
    dg = bpy.context.evaluated_depsgraph_get()
    ev = o.evaluated_get(dg)
    me = bpy.data.meshes.new_from_object(ev)
    yeni = bpy.data.objects.new(o.name + "_e", me)
    yeni.matrix_world = o.matrix_world.copy()
    bpy.context.scene.collection.objects.link(yeni)
    return yeni


def birlestir(nesneler, ad):
    """Nesneleri tek mesh'te birleştirir (malzemeler korunur)."""
    bpy.context.view_layer.update()
    bm = bmesh.new()
    malzemeler = []
    for o in nesneler:
        me = o.data
        harita = []
        for m in me.materials:
            mn = m.name if m else "boya"
            if mn not in malzemeler:
                malzemeler.append(mn)
            harita.append(malzemeler.index(mn))
        tmp = me.copy()
        tmp.transform(o.matrix_world)
        b2 = bmesh.new()
        b2.from_mesh(tmp)
        for f in b2.faces:
            f.material_index = harita[f.material_index] if harita else 0
        tmpme = bpy.data.meshes.new("tmp")
        b2.to_mesh(tmpme)
        b2.free()
        bm.from_mesh(tmpme)
        bpy.data.meshes.remove(tmpme)
        bpy.data.meshes.remove(tmp)
    me = bpy.data.meshes.new(ad)
    bm.to_mesh(me)
    bm.free()
    for mn in malzemeler:
        me.materials.append(mat(mn))
    o = bpy.data.objects.new(ad, me)
    bpy.context.scene.collection.objects.link(o)
    return o


def sil(o):
    me = o.data
    bpy.data.objects.remove(o, do_unlink=True)
    if me and me.users == 0:
        bpy.data.meshes.remove(me)


def son_hal(o, ad, yumusak_aci=40.0):
    """Malzemeleri Boya/Parca ikilisine indirir, palet UV'lerini yazar, normalleri düzenler."""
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
        else:
            f.material_index = 1
            u, v = palet_uv(n)
            for lp in f.loops:
                lp[uvk].uv = (u, v)
    # keskin kenarlar: malzeme sınırları ve açılı kenarlar
    for e in bm.edges:
        if len(e.link_faces) == 2:
            a, b = e.link_faces
            if a.material_index != b.material_index:
                e.smooth = False
            elif a.normal.angle(b.normal, 0) > math.radians(yumusak_aci):
                e.smooth = False
            else:
                e.smooth = True
    for f in bm.faces:
        f.smooth = True
    me.materials.clear()
    me.materials.append(mat("Boya"))
    me.materials.append(mat("Parca"))
    bm.to_mesh(me)
    bm.free()
    o.name = ad
    me.name = ad
    return o


def kutu(ad, merkez, boyut, malzeme, egim=0.0, bevel=0.0):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * boyut[0], v.co.y * boyut[1], v.co.z * boyut[2]))
    if bevel > 0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=2, affect="EDGES", profile=0.5)
    o = obj_yap(ad, bm)
    o.location = merkez
    if egim:
        o.rotation_euler = (egim, 0, 0)
    i = slot(o, malzeme)
    for p in o.data.polygons:
        p.material_index = i
    return o


def torna(ad, profil, seg, eksen="X", malzeme_fn=None):
    """profil: [(r, a)] noktaları; eksen etrafında döndürülür (a eksen boyunca)."""
    bm = bmesh.new()
    halkalar = []
    for s in range(seg):
        t = 2 * math.pi * s / seg
        halka = []
        for r, a in profil:
            if eksen == "X":
                co = (a, r * math.cos(t), r * math.sin(t))
            else:
                co = (r * math.cos(t), r * math.sin(t), a)
            halka.append(bm.verts.new(co))
        halkalar.append(halka)
    bm.verts.ensure_lookup_table()
    yuzler = []
    for s in range(seg):
        h1, h2 = halkalar[s], halkalar[(s + 1) % seg]
        for k in range(len(profil) - 1):
            if profil[k][0] < 1e-5 and profil[k + 1][0] < 1e-5:
                continue
            vs = [h1[k], h2[k], h2[k + 1], h1[k + 1]]
            # merkezde çakışan köşeleri at
            tekil = []
            for v in vs:
                if all((v.co - u.co).length > 1e-6 for u in tekil):
                    tekil.append(v)
            if len(tekil) >= 3:
                try:
                    f = bm.faces.new(tekil)
                    yuzler.append((f, s, k))
                except ValueError:
                    pass
    o = None
    me = bpy.data.meshes.new(ad)
    bm.normal_update()
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    o = bpy.data.objects.new(ad, me)
    bpy.context.scene.collection.objects.link(o)
    if malzeme_fn:
        # yüz sırası bmesh ile aynı
        for (f, s, k), p in zip(yuzler, o.data.polygons):
            p.material_index = slot(o, malzeme_fn(s, k))
    bm.free()
    return o


def silindir(ad, r, uzunluk, seg, malzeme):
    """X ekseninde kapalı (manifold) silindir."""
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=seg, radius1=r, radius2=r, depth=uzunluk,
                          matrix=Matrix.Rotation(math.radians(90), 4, "Y"))
    o = obj_yap(ad, bm)
    i = slot(o, malzeme)
    for p in o.data.polygons:
        p.material_index = i
    return o


# ---------------------------------------------------------------- teker
def teker(ad, R, gen, seg, jant_orani=0.62, kol=5, sol=True, sade=False):
    """X ekseni boyunca duran teker. sol=True ise jant yüzü -X yönüne bakar."""
    j = R * jant_orani
    w = gen / 2
    if sade:
        profil = [(0, -w), (j, -w), (R * 0.97, -w), (R, -w * 0.6), (R, w * 0.6), (R * 0.97, w), (j, w), (0, w)]
    else:
        profil = [
            (0.0, -w * 0.55), (j * 0.18, -w * 0.62), (j * 0.25, -w * 0.5), (j * 0.8, -w * 0.62),
            (j * 0.98, -w * 0.82), (j, -w), (R * 0.9, -w), (R * 0.97, -w * 0.9), (R, -w * 0.55),
            (R, w * 0.55), (R * 0.97, w * 0.9), (R * 0.9, w), (j, w), (j * 0.6, w * 0.5), (0, w * 0.5),
        ]
    if not sol:
        profil = [(r, -a) for r, a in profil]
        profil.reverse()
    nk = len(profil)

    def renk(s, k):
        r0, r1 = profil[k][0], profil[k + 1][0]
        rm = (r0 + r1) / 2
        if rm > j * 1.001:
            a0, a1 = profil[k][1], profil[k + 1][1]
            if abs(a0 - a1) < 1e-4 and False:
                return "lastik_yan"
            if min(r0, r1) >= R * 0.89 and abs(a0) < w * 0.95 and abs(a1) < w * 0.95:
                return "lastik"
            return "lastik_yan"
        if sade:
            return "jant"
        # dış yüzde kollar: açık segmentler kol, koyular boşluk
        dis = (profil[k][1] < 0) if sol else (profil[k][1] > 0)
        if dis and k < nk // 2 + 1 and rm > j * 0.27 and rm < j * 0.97:
            per = seg // kol
            return "jant" if (s % per) < max(1, per // 3 + 1) else "jant_koyu"
        if rm <= j * 0.27:
            return "krom"
        return "jant"

    return torna(ad, profil, seg, "X", renk)


# ---------------------------------------------------------------- gövde kafesi
def govde_kafes(ad, kesitler, sertlik=0.0):
    """kesitler: sözlük listesi (arkadan öne). Her halka 14 nokta (sol 6 + sağ 6 + 2 orta).
    anahtarlar: y, zb, zs, zbelt, zt, wb, wbelt, wt, w5 (tavan iç noktası oranı),
    yan ('cam' | 'boya' | 'siyah'), ust ('cam' | 'boya'), kenar -> bir sonraki kesite kadar olan şerit
    """
    bm = bmesh.new()
    halkalar = []
    for k in kesitler:
        y = k["y"]
        wk = max(k["wb"], k["wbelt"]) * 1.012
        sol = [
            (0.0, k["zb"]),                                   # 0 alt orta
            (k["wb"] * 0.9, k["zb"]),                         # 1 alt kenar
            (k["wb"] * 0.985, k["zs"]),                       # 2 marşpiyel
            (wk, (k["zs"] + k["zbelt"]) / 2),                 # 3 kapı karnı
            (k["wbelt"] * 0.985, k["zbelt"]),                 # 4 kemer çizgisi
            (k["wt"], k["zt"] - k.get("r", 0.05)),            # 5 tavan kenarı
            (k["wt"] * k.get("w5", 0.6), k["zt"]),            # 6 tavan iç
            (0.0, k["zt"] + k.get("tepe", 0.0)),              # 7 tepe orta
        ]
        noktalar = list(sol) + [(-x, z) for x, z in reversed(sol[1:-1])]
        halkalar.append([bm.verts.new((x, y, z)) for x, z in noktalar])
    n = len(halkalar[0])  # 14
    yarim = n // 2  # 7
    cl = bm.edges.layers.float.get("crease_edge") or bm.edges.layers.float.new("crease_edge")
    for i in range(len(halkalar) - 1):
        a, b = halkalar[i], halkalar[i + 1]
        k = kesitler[i]
        for j in range(n):
            j2 = (j + 1) % n
            f = bm.faces.new([a[j], a[j2], b[j2], b[j]])
            s = j if j < yarim else (n - 1 - j)  # 0..6
            if s == 0:
                m = "siyah"
            elif s == 1:
                m = k.get("etek", "boya")
            elif s in (2, 3):
                m = "boya"
            elif s == 4:
                m = k.get("yan", "boya")
            elif s == 5:
                m = k.get("kenar", "boya")
            else:
                m = k.get("ust", "boya")
            f.material_index = {"boya": 0, "cam": 1, "siyah": 2}.get(m, 0)
    on = bm.faces.new(list(reversed(halkalar[-1])))
    arka = bm.faces.new(halkalar[0])
    on.material_index = 0
    arka.material_index = 0
    bm.normal_update()
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if sertlik > 0:
        for i in range(len(halkalar) - 1):
            for j, kat in ((2, 0.6), (4, 1.0), (5, 0.8)):
                for jj in (j, n - j):
                    e = bm.edges.get([halkalar[i][jj], halkalar[i + 1][jj]])
                    if e:
                        e[cl] = sertlik * kat
        for h in (halkalar[0], halkalar[-1]):
            for j in range(n):
                e = bm.edges.get([h[j], h[(j + 1) % n]])
                if e:
                    e[cl] = sertlik * 0.7
    for h, k in zip(halkalar, kesitler):
        if k.get("keskin"):
            for j in range(n):
                s_ = j if j < yarim else (n - 1 - j)
                if s_ >= 4:  # yalnız üst bölüm
                    e = bm.edges.get([h[j], h[(j + 1) % n]])
                    if e:
                        e[cl] = k["keskin"]
    o = obj_yap(ad, bm)
    for m in ("boya", "cam", "siyah"):
        o.data.materials.append(mat(m))
    return o


def ara(kesitler, sayi):
    """Kesitleri doğrusal ara değerlerle sıklaştırır (kafes çözünürlüğü)."""
    return kesitler


# ---------------------------------------------------------------- araç tarifi
def kesit(y, zb, zs, zbelt, zt, wb, wbelt, wt, **kw):
    d = dict(y=y, zb=zb, zs=zs, zbelt=zbelt, zt=zt, wb=wb, wbelt=wbelt, wt=wt)
    d.update(kw)
    return d


def onden(L, W, satirlar):
    """satırlar: (önden mesafe x, zb, zs, zbelt, zt, wb, wbelt, wt, {seçenekler}) -> arkadan öne kesitler"""
    w = W / 2
    K = []
    for r in satirlar:
        x, zb, zs, zbelt, zt, wb, wbelt, wt = r[:8]
        kw = r[8] if len(r) > 8 else {}
        K.append(kesit(L / 2 - x, zb, zs, zbelt, zt, w * wb, w * wbelt, w * wt, **kw))
    K.reverse()
    return K


# not: bir satırdaki "yan"/"ust"/"kenar" seçenekleri, o kesit ile ARKASINDAKİ kesit arasındaki şeridi boyar
CAM_YAN = {"yan": "cam"}


def tarif_hatchback(L=4.05, W=1.74, H=1.45, kaput=1.12, cam=0.8, yer=0.16, arka_cam=0.38, **_):
    zb = yer
    cw = kaput  # ön cam tabanı
    rf = cw + cam  # tavan başı
    rr = L - 0.62 - arka_cam * 0.6  # tavan sonu
    bp = (rf + rr) / 2 + 0.05
    return onden(L, W, [
        (0.0, zb + 0.17, zb + 0.26, 0.62, 0.66, 0.76, 0.78, 0.7, dict(w5=0.6, r=0.03)),
        (0.06, zb + 0.06, zb + 0.18, 0.72, 0.76, 0.92, 0.93, 0.85, dict(w5=0.6, r=0.03)),
        (0.3, zb, zb + 0.14, 0.82, 0.85, 0.975, 0.98, 0.92, dict(w5=0.6, r=0.03)),
        (0.7, zb, zb + 0.14, 0.88, 0.9, 0.99, 0.995, 0.92, dict(w5=0.6, r=0.03)),
        (cw, zb, zb + 0.14, 0.92, 0.95, 1.0, 1.0, 0.9, dict(w5=0.6, r=0.03)),
        (cw + cam * 0.5, zb, zb + 0.14, 0.94, 1.22, 1.0, 1.0, 0.84, dict(w5=0.86, r=0.05, ust="cam", yan="cam", kenar="boya")),
        (rf, zb, zb + 0.14, 0.95, H - 0.02, 1.0, 1.0, 0.79, dict(w5=0.86, r=0.06, ust="cam", yan="cam", kenar="boya")),
        (bp - 0.04, zb, zb + 0.14, 0.96, H, 1.0, 1.0, 0.79, dict(w5=0.6, r=0.06, yan="cam")),
        (bp + 0.04, zb, zb + 0.14, 0.965, H, 1.0, 1.0, 0.79, dict(w5=0.6, r=0.06, yan="siyah")),
        (rr, zb, zb + 0.14, 0.98, H - 0.03, 1.0, 1.0, 0.78, dict(w5=0.6, r=0.06, yan="cam")),
        (L - 0.2, zb, zb + 0.15, 0.98, 1.06, 0.995, 0.99, 0.86, dict(w5=0.84, r=0.05, ust="cam")),
        (L - 0.09, zb + 0.03, zb + 0.18, 0.93, 1.0, 0.97, 0.97, 0.88, dict(w5=0.6, r=0.04)),
        (L - 0.02, zb + 0.08, zb + 0.22, 0.85, 0.92, 0.9, 0.91, 0.84, dict(w5=0.6, r=0.04)),
        (L, zb + 0.16, zb + 0.26, 0.7, 0.8, 0.8, 0.8, 0.74, dict(w5=0.6, r=0.03)),
    ])


def tarif_sedan(L=4.6, W=1.78, H=1.45, kaput=1.25, cam=0.85, arka_cam=0.68, bagaj=0.62, yer=0.16, kutu=False, **_):
    zb = yer
    cw = kaput
    rf = cw + cam
    tr = L - bagaj  # bagaj kapağı başı (arka cam tabanı)
    rr = tr - arka_cam
    bp = (rf + rr) / 2 + 0.05
    kb = 0.0 if not kutu else 0.0
    zbel = 0.9
    return onden(L, W, [
        (0.0, zb + 0.17, zb + 0.26, 0.58, 0.62, 0.78, 0.8, 0.72, dict(w5=0.6, r=0.03)),
        (0.06, zb + 0.06, zb + 0.18, 0.68, 0.72, 0.93, 0.94, 0.86, dict(w5=0.6, r=0.03)),
        (0.3, zb, zb + 0.14, 0.77, 0.8, 0.975, 0.98, 0.92, dict(w5=0.6, r=0.03)),
        (0.8, zb, zb + 0.14, 0.84, 0.865, 0.99, 0.995, 0.93, dict(w5=0.6, r=0.03)),
        (cw, zb, zb + 0.14, zbel, 0.93, 1.0, 1.0, 0.9, dict(w5=0.6, r=0.03)),
        (cw + cam * 0.5, zb, zb + 0.14, zbel + 0.01, 1.19, 1.0, 1.0, 0.84, dict(w5=0.86, r=0.05, ust="cam", yan="cam")),
        (rf, zb, zb + 0.14, zbel + 0.02, H - 0.02, 1.0, 1.0, 0.79, dict(w5=0.86, r=0.06, ust="cam", yan="cam")),
        (bp - 0.04, zb, zb + 0.14, zbel + 0.03, H, 1.0, 1.0, 0.79, dict(w5=0.6, r=0.06, yan="cam")),
        (bp + 0.04, zb, zb + 0.14, zbel + 0.03, H, 1.0, 1.0, 0.79, dict(w5=0.6, r=0.06, yan="siyah")),
        (rr, zb, zb + 0.14, zbel + 0.04, H - 0.03, 1.0, 1.0, 0.78, dict(w5=0.6, r=0.06, yan="cam")),
        (rr + arka_cam * 0.55, zb, zb + 0.14, zbel + 0.05, 1.24, 1.0, 1.0, 0.82, dict(w5=0.86, r=0.05, ust="cam")),
        (tr, zb, zb + 0.14, zbel + 0.05, zbel + 0.1, 1.0, 1.0, 0.9, dict(w5=0.86, r=0.04, ust="cam")),
        (L - 0.08, zb + 0.03, zb + 0.18, zbel + 0.02, zbel + 0.07, 0.97, 0.98, 0.9, dict(w5=0.6, r=0.03)),
        (L, zb + 0.14, zb + 0.24, 0.8, 0.86, 0.82, 0.84, 0.78, dict(w5=0.6, r=0.03)),
    ])


def tarif_pikap(L=4.9, W=1.76, H=1.62, kaput=1.3, cam=0.42, kabin=1.0, kasa=1.75, yer=0.24, **_):
    zb = yer
    zbel = 1.02
    cw = kaput
    rf = cw + cam
    kb = L - kasa  # kabin arka duvarı
    return onden(L, W, [
        (0.0, zb + 0.16, zb + 0.26, zbel - 0.2, zbel - 0.16, 0.92, 0.94, 0.88, dict(w5=0.6, r=0.02)),
        (0.05, zb + 0.06, zb + 0.2, zbel - 0.11, zbel - 0.08, 0.99, 0.99, 0.95, dict(w5=0.6, r=0.02)),
        (0.5, zb + 0.06, zb + 0.18, zbel - 0.06, zbel - 0.04, 1.0, 1.0, 0.96, dict(w5=0.6, r=0.02)),
        (cw, zb + 0.06, zb + 0.18, zbel, zbel + 0.02, 1.0, 1.0, 0.95, dict(w5=0.6, r=0.02)),
        (rf, zb + 0.06, zb + 0.18, zbel, H - 0.03, 1.0, 1.0, 0.87, dict(w5=0.86, r=0.04, ust="cam", yan="cam")),
        (kb - 0.12, zb + 0.06, zb + 0.18, zbel, H, 1.0, 1.0, 0.87, dict(w5=0.6, r=0.04, yan="cam")),
        (kb - 0.04, zb + 0.06, zb + 0.18, zbel, H - 0.02, 1.0, 1.0, 0.87, dict(w5=0.6, r=0.04, keskin=0.9)),
        (kb, zb + 0.06, zb + 0.18, zbel, zbel + 0.03, 1.0, 1.0, 0.98, dict(w5=0.6, r=0.02, ust="cam", keskin=1.0)),
        (kb + 0.08, zb + 0.06, zb + 0.18, zbel, zbel + 0.03, 1.0, 1.0, 0.98, dict(w5=0.6, r=0.02, keskin=0.6)),
        (L - 0.05, zb + 0.08, zb + 0.2, zbel, zbel + 0.03, 1.0, 1.0, 0.98, dict(w5=0.6, r=0.02)),
        (L, zb + 0.18, zb + 0.28, zbel - 0.04, zbel, 0.97, 0.97, 0.95, dict(w5=0.6, r=0.02)),
    ])


# araç tanımları --------------------------------------------------------------
ARACLAR = {
    # oyuncunun eski pikabı (köşeli, eski tarz)
    "pikap": dict(tip="pikap", L=4.85, W=1.74, H=1.68, kaput=1.42, cam=0.4, kasa=1.8, yer=0.26,
                  R=0.37, teker_gen=0.23, on_aks=0.92, arka_aks=0.98, sertlik=0.85, bolum=2,
                  far="yuvarlak", izgara="krom_cubuk", tampon="krom"),
    "klio": dict(tip="hatchback", L=4.05, W=1.73, H=1.47, kaput=1.0, cam=0.8, arka_cam=0.38, yer=0.16,
                 R=0.31, teker_gen=0.2, on_aks=0.82, arka_aks=0.66, sertlik=0.35, bolum=2,
                 far="ince", izgara="petek", tampon="govde"),
    "gulf": dict(tip="hatchback", L=4.26, W=1.79, H=1.46, kaput=1.15, cam=0.72, arka_cam=0.3, yer=0.16,
                 R=0.32, teker_gen=0.21, on_aks=0.88, arka_aks=0.72, sertlik=0.6, bolum=2,
                 far="ince", izgara="cubuk", tampon="govde"),
    "korolla": dict(tip="sedan", L=4.62, W=1.78, H=1.45, kaput=1.25, cam=0.85, arka_cam=0.68, bagaj=0.62,
                    yer=0.15, R=0.32, teker_gen=0.21, on_aks=0.95, arka_aks=0.98, sertlik=0.4, bolum=2,
                    far="ince", izgara="petek", tampon="govde"),
    "sahan": dict(tip="sedan", L=4.45, W=1.64, H=1.42, kaput=1.2, cam=0.6, arka_cam=0.5, bagaj=0.9,
                  yer=0.17, R=0.3, teker_gen=0.18, on_aks=0.9, arka_aks=0.98, sertlik=0.85, bolum=2,
                  far="kare", izgara="krom_cubuk", tampon="krom"),
}


def tarif(s):
    f = {"hatchback": tarif_hatchback, "sedan": tarif_sedan, "pikap": tarif_pikap}[s["tip"]]
    return f(**s)


# ---------------------------------------------------------------- yüzeye oturtma
class Yuzey:
    def __init__(self, o):
        dg = bpy.context.evaluated_depsgraph_get()
        self.bvh = BVHTree.FromObject(o, dg)

    def vur(self, basla, yon):
        hit = self.bvh.ray_cast(Vector(basla), Vector(yon).normalized(), 20.0)
        if hit[0] is None:
            return None, None
        return hit[0], hit[1]


def yuzey_parca(ad, yz, x, z, yon, boyut, malzeme, gom=0.012, bevel=0.01, egim_kilit=False, yaw=0.0, bicim="kutu"):
    """Yüzeyin (x,z) noktasına, yon (+1 ön, -1 arka) tarafından bakan yassı bir parça koyar.
    boyut: (genişlik x, kalınlık, yükseklik z)"""
    basla = (x, yon * 10.0, z)
    p, n = yz.vur(basla, (0, -yon, 0))
    if p is None:
        return None
    if bicim == "disk":
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=20, radius1=boyut[0] / 2, radius2=boyut[0] / 2 * 0.94,
                              depth=boyut[1], matrix=Matrix.Rotation(math.radians(-90), 4, "X"))
        o = obj_yap(ad, bm)
        i = slot(o, malzeme)
        for pp in o.data.polygons:
            pp.material_index = i
    else:
        o = kutu(ad, (0, 0, 0), (boyut[0], boyut[1], boyut[2]), malzeme, bevel=bevel)
    # kutunun +Y yüzü normale bakacak şekilde döndür
    hedef = Vector((n.x * yaw, n.y, n.z)).normalized() if not egim_kilit else Vector((0, yon, 0))
    if hedef.y * yon < 0.2:  # neredeyse yatay yüzey: düz bakmaya zorla
        hedef = Vector((0, yon, 0))
    taban = Matrix.Identity(4) if yon > 0 else Matrix.Rotation(math.pi, 4, "Z")
    rot = Vector((0, yon, 0)).rotation_difference(hedef).to_matrix().to_4x4() @ taban
    o.matrix_world = Matrix.Translation(p - hedef * (boyut[1] / 2 - gom) * 1.0) @ rot
    return o


def yan_parca(ad, yz, y, z, taraf, boyut, malzeme, cikinti=0.0, bevel=0.005):
    basla = (taraf * 5.0, y, z)
    p, n = yz.vur(basla, (-taraf, 0, 0))
    if p is None:
        return None
    o = kutu(ad, (0, 0, 0), boyut, malzeme, bevel=bevel)
    rot = Matrix.Identity(4) if taraf > 0 else Matrix.Rotation(math.pi, 4, "Z")
    o.matrix_world = Matrix.Translation(p + Vector((taraf * (boyut[0] / 2 - 0.004 + cikinti), 0, 0))) @ rot
    return o


# ---------------------------------------------------------------- araç kurulumu
def arac_kur(ad, s):
    temizle()
    K = tarif(s)
    L, W = s["L"], s["W"]
    w = W / 2
    R = s["R"]
    y_on = L / 2 - s["on_aks"]
    y_arka = -L / 2 + s["arka_aks"]
    zaks = R  # teker merkezi yüksekliği (zemin z=0)

    kafes = govde_kafes(ad + "_kafes", K, sertlik=s.get("sertlik", 0.0))
    ss = kafes.modifiers.new("ss", "SUBSURF")
    ss.levels = s.get("bolum", 2)
    ss.render_levels = ss.levels
    # çamurluk boşlukları
    kesiciler = []
    for yy in (y_on, y_arka):
        c = silindir(ad + "_kes", R * 1.17, W + 0.6, 40, "siyah")
        c.location = (0, yy, zaks + 0.02)
        kesiciler.append(c)
    kes = birlestir(kesiciler, ad + "_kesici")
    for c in kesiciler:
        sil(c)
    b = kafes.modifiers.new("cam", "BOOLEAN")
    b.operation = "DIFFERENCE"
    b.object = kes
    b.solver = "EXACT"
    b.material_mode = "TRANSFER"
    kes.hide_set(True)

    parcalar = []
    if s["tip"] == "pikap":
        # kasa boşluğu
        y_kabin = -L / 2 + s["kasa"]
        kasa_kes = kutu(ad + "_kasakes", (0, -L / 2 + s["kasa"] / 2 + 0.02, 1.02 + 0.3), (W - 0.14, s["kasa"] - 0.14, 0.82), "kasa_ic")
        b2 = kafes.modifiers.new("kasa", "BOOLEAN")
        b2.operation = "DIFFERENCE"
        b2.object = kasa_kes
        b2.solver = "EXACT"
        kasa_kes.hide_set(True)

    govde0 = degerlendir(kafes)
    # LOD1: daha düşük bölüm
    ss.levels = 1
    govde1 = degerlendir(kafes)
    # LOD2: bölümsüz
    ss.levels = 0
    govde2 = degerlendir(kafes)
    sil(kafes)
    sil(kes)
    if s["tip"] == "pikap":
        sil(bpy.data.objects[ad + "_kasakes"])

    yz = Yuzey(govde0)
    detay = []  # tüm LOD'larda olacak parçalar
    detay0 = []  # sadece yakın LOD

    # farlar
    zf = s.get("zfar", None)
    on_yz = K[-2]
    z_far = (on_yz["zbelt"] + on_yz["zs"]) / 2 + 0.06 if s["tip"] != "pikap" else on_yz["zbelt"] - 0.18
    zf = z_far
    for t in (-1, 1):
        xf = t * w * 0.68
        if s["far"] == "yuvarlak":
            o = yuzey_parca(ad + "_far", yz, xf, zf, 1, (0.19, 0.07, 0.19), "far", bicim="disk")
            o2 = yuzey_parca(ad + "_farc", yz, xf, zf, 1, (0.23, 0.05, 0.23), "krom", gom=0.0, bicim="disk")
            o3 = yuzey_parca(ad + "_sin", yz, t * w * 0.88, zf - 0.13, 1, (0.1, 0.04, 0.06), "sinyal", bevel=0.01)
            detay0 += [x for x in (o3,) if x]
            detay += [x for x in (o, o2) if x]
        elif s["far"] == "kare":
            o = yuzey_parca(ad + "_far", yz, xf, zf, 1, (0.3, 0.05, 0.15), "far_ic", bevel=0.012)
            o2 = yuzey_parca(ad + "_farc", yz, xf, zf, 1, (0.34, 0.03, 0.19), "krom", gom=0.0, bevel=0.012)
            o3 = yuzey_parca(ad + "_sin", yz, t * w * 0.9, zf - 0.13, 1, (0.12, 0.04, 0.06), "sinyal", bevel=0.008)
            detay += [x for x in (o, o2, o3) if x]
        else:
            o = yuzey_parca(ad + "_far", yz, t * w * 0.66, zf + 0.04, 1, (0.4, 0.07, 0.12), "far", bevel=0.025, yaw=0.5)
            o2 = yuzey_parca(ad + "_fari", yz, t * w * 0.72, zf + 0.04, 1, (0.14, 0.075, 0.07), "far_ic", gom=0.004, bevel=0.02)
            o3 = yuzey_parca(ad + "_sin", yz, t * w * 0.52, zf + 0.04, 1, (0.08, 0.075, 0.05), "sinyal", gom=0.004, bevel=0.01)
            detay += [x for x in (o, o2) if x]
            detay0 += [x for x in (o3,) if x]
    # ızgara
    gi = 0.5 if s["far"] != "yuvarlak" else 0.42
    if s["izgara"] in ("petek", "cubuk"):
        o = yuzey_parca(ad + "_izg", yz, 0, zf - 0.02, 1, (w * 0.75, 0.06, 0.13), "izgara", bevel=0.02)
        detay.append(o)
        if s["izgara"] == "cubuk":
            o = yuzey_parca(ad + "_izgc", yz, 0, zf + 0.02, 1, (w * 0.75, 0.065, 0.018), "krom", gom=0.008, bevel=0.005)
            detay0.append(o)
        # alt hava girişi
        o = yuzey_parca(ad + "_alt", yz, 0, K[-2]["zs"] + 0.05, 1, (w * 0.95, 0.06, 0.12), "siyah_parlak", bevel=0.02)
        detay.append(o)
        # amblem
        o = yuzey_parca(ad + "_amb", yz, 0, zf + 0.08, 1, (0.09, 0.06, 0.06), "krom", gom=0.0, bevel=0.025)
        detay0.append(o)
    else:  # krom çubuklu klasik ızgara
        o = yuzey_parca(ad + "_izg", yz, 0, zf, 1, (w * 0.95 if s["far"] == "kare" else w * 0.6, 0.06, 0.2), "izgara", bevel=0.015)
        detay.append(o)
        for i in range(3):
            o = yuzey_parca(ad + "_izgc", yz, 0, zf - 0.07 + i * 0.07, 1, (w * 0.95 if s["far"] == "kare" else w * 0.6, 0.065, 0.02),
                            "krom", gom=0.006, bevel=0.004)
            detay0.append(o)
    # tamponlar
    for yon in (1, -1):
        kk = K[-2] if yon == 1 else K[1]
        zt = kk["zs"] + 0.02
        if s["tampon"] == "krom":
            o = yuzey_parca(ad + "_tmp", yz, 0, zt, yon, (W * 1.0, 0.12, 0.11), "krom", gom=0.03, bevel=0.035, egim_kilit=True)
            detay.append(o)
        else:
            o = yuzey_parca(ad + "_tmp", yz, 0, zt - 0.04, yon, (W * 0.86, 0.07, 0.07), "siyah", gom=0.02, bevel=0.025)
            detay.append(o)
    # plakalar
    for yon in (1, -1):
        kk = K[-2] if yon == 1 else K[1]
        zp = kk["zs"] + 0.16 if yon == -1 else kk["zs"] + 0.1
        if s["tip"] == "pikap" and yon == -1:
            zp = kk["zs"] + 0.25
        o = yuzey_parca(ad + "_plk", yz, 0, zp, yon, (0.5, 0.03, 0.11), "plaka", gom=0.004, bevel=0.006, egim_kilit=False)
        o2 = yuzey_parca(ad + "_plkm", yz, -0.22, zp, yon, (0.05, 0.034, 0.105), "plaka_mavi", gom=0.004, bevel=0.003)
        detay += [x for x in (o,) if x]
        detay0 += [x for x in (o2,) if x]
    # stoplar
    arka_k = K[1]
    zs_ = (arka_k["zbelt"] + arka_k["zt"]) / 2 - 0.05 if s["tip"] != "pikap" else arka_k["zbelt"] - 0.15
    for t in (-1, 1):
        if s["tip"] == "pikap":
            o = yuzey_parca(ad + "_stp", yz, t * w * 0.9, zs_, -1, (0.1, 0.06, 0.3), "stop", bevel=0.015)
        elif s["far"] == "kare":
            o = yuzey_parca(ad + "_stp", yz, t * w * 0.72, zs_, -1, (0.34, 0.06, 0.12), "stop", bevel=0.012)
        else:
            o = yuzey_parca(ad + "_stp", yz, t * w * 0.74, zs_, -1, (0.36, 0.07, 0.13), "stop", bevel=0.03, yaw=0.5)
            o2 = yuzey_parca(ad + "_stpk", yz, t * w * 0.74, zs_ - 0.01, -1, (0.16, 0.072, 0.05), "stop_koyu", gom=0.004, bevel=0.01)
            detay0.append(o2)
        detay.append(o)
    # yan aynalar ve kapı kolları
    # ön cam tabanının hemen arkası
    i_cam = max(i for i, k in enumerate(K) if k.get("ust") == "cam" and k.get("yan") == "cam")
    k_cam = K[i_cam]
    y_ayna = k_cam["y"] - 0.12
    z_ayna = k_cam["zbelt"] + 0.1
    for t in (-1, 1):
        o = yan_parca(ad + "_ayna", yz, y_ayna, z_ayna, t, (0.16, 0.18, 0.11), "boya", cikinti=0.06, bevel=0.03)
        if o:
            detay.append(o)
            o2 = yan_parca(ad + "_aynac", yz, y_ayna - 0.07, z_ayna, t, (0.13, 0.02, 0.08), "siyah_parlak", cikinti=0.075, bevel=0.005)
            detay0.append(o2)
        for yk in ([k_cam["y"] - 0.55] + ([k_cam["y"] - 1.45] if s["tip"] != "pikap" else [])):
            o = yan_parca(ad + "_kol", yz, yk, k_cam["zbelt"] - 0.08, t, (0.025, 0.16, 0.03), "krom" if s["tampon"] == "krom" else "boya",
                          cikinti=0.0, bevel=0.008)
            if o:
                detay0.append(o)
    # kapı çizgileri (ince koyu yarıklar) ve marşpiyel
    k_bel = k_cam["zbelt"]
    kapilar = [y_on - R * 1.25, (k_cam["y"] - 0.62 + y_arka) / 2 + 0.25 if s["tip"] != "pikap" else None]
    if s["tip"] != "pikap":
        kapilar.append(y_arka + R * 1.3)
    else:
        kapilar.append(-L / 2 + s["kasa"] + 0.08)
    for t in (-1, 1):
        for yk in [k for k in kapilar if k is not None]:
            for zz in (s["yer"] + 0.22, (s["yer"] + 0.22 + k_bel) / 2, k_bel - 0.04):
                o = yan_parca(ad + "_kc", yz, yk, zz, t, (0.012, 0.012, (k_bel - s["yer"] - 0.22) / 3 + 0.02), "siyah", cikinti=-0.004,
                              bevel=0.0)
                if o:
                    detay0.append(o)
        o = yan_parca(ad + "_mars", yz, (y_on + y_arka) / 2, s["yer"] + 0.1, t, (0.05, (y_on - y_arka) - R * 2.5, 0.1), "siyah",
                      cikinti=0.0, bevel=0.02)
        if o:
            detay.append(o)
    # silecekler
    k_ws = K[i_cam + 1]
    for t in (-0.35, 0.25):
        o = yuzey_parca(ad + "_sil", yz, t, k_ws["zt"] + 0.06, 1, (0.5, 0.02, 0.015), "siyah", gom=0.0, bevel=0.003)
        if o:
            detay0.append(o)
    # pikap: kasa kenarı ve kasa tabanı
    if s["tip"] == "pikap":
        o = kutu(ad + "_kasataban", (0, -L / 2 + s["kasa"] / 2 + 0.03, 0.62), (W - 0.16, s["kasa"] - 0.14, 0.04), "kasa_ic")
        detay.append(o)
        # kasa kapağı çizgisi ve stop arası kol
        o = yuzey_parca(ad + "_kapak", yz, 0, 0.92, -1, (0.22, 0.03, 0.05), "krom", gom=0.0, bevel=0.01)
        if o:
            detay0.append(o)
        # arka cam arkasında korumalık
        o = kutu(ad + "_koruma", (0, -L / 2 + s["kasa"] - 0.08, 1.2), (W - 0.2, 0.05, 0.36), "siyah", bevel=0.01)
        detay0.append(o)
        # basamak
        for t in (-1, 1):
            o = kutu(ad + "_bas", (t * (w + 0.03), y_on - 1.45, s["yer"] + 0.02), (0.12, 1.1, 0.04), "siyah", bevel=0.01)
            detay.append(o)

    detay = [d for d in detay if d]
    detay0 = [d for d in detay0 if d]

    # teker düğümleri (LOD0 / LOD1 ortak, orta kalite), LOD2 için sade teker gövdeye eklenir
    tekerler = []
    for isim, yy, t in (("teker_on_sol", y_on, -1), ("teker_on_sag", y_on, 1), ("teker_arka_sol", y_arka, -1), ("teker_arka_sag", y_arka, 1)):
        tk = teker(isim, R, s["teker_gen"], 30, sol=(t < 0))
        tk.location = (t * (w - s["teker_gen"] / 2 - 0.02), yy, zaks)
        tekerler.append(tk)
    sade = []
    for yy in (y_on, y_arka):
        for t in (-1, 1):
            tk = teker("sade", R, s["teker_gen"], 10, sol=(t < 0), sade=True)
            tk.location = (t * (w - s["teker_gen"] / 2 - 0.02), yy, zaks)
            sade.append(tk)

    # gövde LOD'larını birleştir
    g0 = birlestir([govde0] + detay + detay0, "govde0")
    g1 = birlestir([govde1] + detay, "govde1")
    # LOD2: gövde + büyük parçalar + sade tekerler, sonra sadeleştir
    g2 = birlestir([govde2] + [d for d in detay if d.name.split("_")[-1] not in ("astar",)] + sade, "govde2")
    for o in [govde0, govde1, govde2] + detay + detay0 + sade:
        sil(o)
    dc = g2.modifiers.new("dc", "DECIMATE")
    dc.ratio = 0.6
    g2b = degerlendir(g2)
    sil(g2)
    g2b.name = "govde2"

    son = []
    for o, n in ((g0, "govde0"), (g1, "govde1"), (g2b, "govde2")):
        son.append(son_hal(o, n))
    for tk in tekerler:
        # teker kendi merkezinde dönsün diye mesh'i merkezle
        loc = tk.location.copy()
        son_hal(tk, tk.name)
        tk.location = loc
        son.append(tk)

    # boya malzemesinde cam/şerit gibi yüzleri ayırt etmek için kafes malzemeleri doğru eşlenmeli
    # (cam ve siyah kafes şeritleri palet hücrelerine gider)
    kok = bpy.data.objects.new(ad, None)
    bpy.context.scene.collection.objects.link(kok)
    for o in son:
        o.parent = kok

    # bilgi
    for o in son:
        o.data.update()
    ucgen = {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in son}
    print(ad, "üçgen:", ucgen)

    os.makedirs(CIKTI, exist_ok=True)
    yol = os.path.join(CIKTI, f"arac_{ad}.glb")
    for o in bpy.data.objects:
        o.select_set(False)
    kok.select_set(True)
    for o in son:
        o.select_set(True)
        o.hide_set(False)
    bpy.ops.export_scene.gltf(filepath=yol, export_format="GLB", use_selection=True, export_apply=True, export_yup=True,
                              export_materials="EXPORT", export_normals=True, export_texcoords=True,
                              export_animations=False, export_extras=False)
    return yol


if __name__ == "__main__":
    adlar = sys.argv[1:] or list(ARACLAR)
    for a in adlar:
        arac_kur(a, ARACLAR[a])
