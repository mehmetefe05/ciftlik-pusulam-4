"""Manav ürünleri: domates, patates, soğan, salatalık, sivri biber, limon.
Her biri birim kutuya sığar (x, z -.5..+.5; uzun eksen y). Oyun Veri.URUN[u]["b"] ölçüsüne büyütür.
Renkler köşe rengi (COLOR_0) olarak saklanır; malzeme beyaz, köşe rengi albedo.
Kullanım: python3 tools/blender_manav.py oyun/models/manav
"""
import bpy, bmesh, math, sys, os, random
import numpy as np
O = sys.argv[1]; os.makedirs(O, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene


def G(p): return (p[0], -p[2], p[1])


def gur3(x, y, z, t, k=4):
    """Basit, düzgün 3B gürültü: rastgele fazlı sinüs toplamı (-1..1)."""
    R = random.Random(t); s = 0; a = 1; top = 0
    for i in range(k):
        f = 2 ** i * 1.7
        fx, fy, fz = [R.uniform(-1, 1) for _ in range(3)]; n = math.sqrt(fx * fx + fy * fy + fz * fz) or 1
        s += a * math.sin((x * fx + y * fy + z * fz) / n * f * 6.28 + R.uniform(0, 6.28)); top += a; a *= .5
    return s / top


def kure_mesh(ad, seg=32, hal=20):
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=hal, radius=.5)
    me = bpy.data.meshes.new(ad); bm.to_mesh(me); bm.free(); return me


def nesne(ad, me):
    o = bpy.data.objects.new(ad, me); sc.collection.objects.link(o)
    for p in me.polygons: p.use_smooth = True
    return o


def boya(me, f):
    """f(x,y,z) oyun koordinatında -> (r,g,b). Köşe (nokta) rengi."""
    at = me.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT')
    for v in me.vertices:
        x, z_, y = v.co.x, -v.co.y, v.co.z
        r, g, b = f(x, y, z_); at.data[v.index].color = (r, g, b, 1)
    me.color_attributes.active_color = at


def sekil(me, f):
    """f(x,y,z) -> yeni (x,y,z) oyun koordinatında."""
    for v in me.vertices:
        x, y, z = v.co.x, v.co.z, -v.co.y
        nx, ny, nz = f(x, y, z); v.co = G((nx, ny, nz))


def birlestir(ad, objs):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1: bpy.ops.object.join()
    o = bpy.context.object; o.name = o.data.name = ad
    m = bpy.data.materials.new('manav'); m.use_nodes = True
    n = m.node_tree.nodes; c = n.new('ShaderNodeVertexColor'); c.layer_name = 'Col'
    m.node_tree.links.new(c.outputs[0], n['Principled BSDF'].inputs['Base Color'])
    o.data.materials.clear(); o.data.materials.append(m)
    # birim kutuya sığdır
    import mathutils
    V = [o.matrix_world @ v.co for v in o.data.vertices]
    mn = mathutils.Vector([min(v[i] for v in V) for i in range(3)]); mx = mathutils.Vector([max(v[i] for v in V) for i in range(3)])
    mer = (mn + mx) / 2; boy = mx - mn
    for v in o.data.vertices:
        w = o.matrix_world @ v.co
        v.co = mathutils.Vector(((w.x - mer.x) / boy.x, (w.y - mer.y) / boy.y, (w.z - mer.z) / boy.z))
    o.matrix_world = mathutils.Matrix.Identity(4)
    return o


def ver(o, ad):
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.export_scene.gltf(filepath=f'{O}/{ad}.glb', export_format='GLB', use_selection=True, export_image_format='NONE',
                              export_yup=True, export_animations=False, export_vertex_color='ACTIVE', export_all_vertex_colors=False)
    print('MANAV', ad, len(o.data.polygons), flush=True)
    bpy.data.objects.remove(o)


def lin(c): return tuple(v / 255 for v in c)  # Godot köşe rengini olduğu gibi (sRGB) albedo olarak kullanır


def kar(a, b, t): t = max(0, min(1, t)); return tuple(a[i] * (1 - t) + b[i] * t for i in range(3))


def yaprakcik(cx, cy, cz, n, L, w, renk, tohum, sark=.35):
    """Çanak yaprak yıldızı (domates, biber sapı)."""
    R = random.Random(tohum); objs = []
    for i in range(n):
        a = 2 * math.pi * i / n + R.uniform(-.2, .2); ca, sa = math.cos(a), math.sin(a)
        V = []; F = []
        for j in range(5):
            t = j / 4; ww = w * math.sin(math.pi * min(1, t * 1.1 + .05)) * (1 - .3 * t)
            px, pz = cx + ca * L * t, cz + sa * L * t; py = cy - sark * L * t * t
            V += [G((px - sa * ww, py, pz + ca * ww)), G((px + sa * ww, py, pz - ca * ww))]
        for j in range(4): F.append((j * 2, j * 2 + 1, j * 2 + 3, j * 2 + 2))
        me = bpy.data.meshes.new('c'); me.from_pydata(V, [], F); o = nesne('c', me)
        md = o.modifiers.new('s', 'SOLIDIFY'); md.thickness = .02
        bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier='s')
        boya(me, lambda x, y, z: renk); objs.append(o)
    return objs


def sap(p0, p1, r, renk, seg=8):
    bpy.ops.mesh.primitive_cylinder_add(vertices=seg, radius=r, depth=1)
    o = bpy.context.object; import mathutils
    a = mathutils.Vector(G(p0)); b = mathutils.Vector(G(p1)); d = b - a
    o.location = (a + b) / 2; o.scale = (1, 1, d.length); o.rotation_euler = d.to_track_quat('Z', 'Y').to_euler()
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    for p in o.data.polygons: p.use_smooth = True
    boya(o.data, lambda x, y, z: renk); return o


# ---------------- domates: hafif basık, beş dilimli, tepesinde yeşil çanak ve sap
def domates():
    me = kure_mesh('d', 36, 22)

    def f(x, y, z):
        a = math.atan2(z, x); r = math.sqrt(x * x + z * z)
        lob = 1 + .045 * math.cos(5 * a) * (r / .5) ** 2
        y2 = y * .80 - .05 * (r / .5) ** 4 * (y > 0)   # üstte hafif çukur omuz
        return x * lob, y2, z * lob
    sekil(me, f)
    kir, kir2, ac = lin((200, 30, 18)), lin((150, 16, 10)), lin((236, 92, 52))
    boya(me, lambda x, y, z: kar(kar(kir, kir2, .5 + gur3(x, y, z, 1) * .5), ac, max(0, (-y - .25) * 1.2) * .4 + max(0, gur3(x, y, z, 2)) * .15))
    ob = [nesne('d', me)]
    ob += yaprakcik(0, .40, 0, 5, .26, .055, lin((46, 110, 30)), 3)
    ob.append(sap((0, .38, 0), (.02, .52, .01), .03, lin((60, 120, 36))))
    ver(birlestir('domates', ob), 'domates')


# ---------------- patates: yumru, çukur gözler, koyu benekler
def patates():
    me = kure_mesh('p', 28, 18); gozler = [(random.Random(i).uniform(-1, 1), random.Random(i + 9).uniform(-1, 1), random.Random(i + 19).uniform(-1, 1)) for i in range(7)]

    def f(x, y, z):
        d = 1 + .06 * gur3(x, y, z, 11, 3) + .025 * gur3(x * 2, y * 2, z * 2, 12, 2)
        for g in gozler:
            n = math.sqrt(sum(c * c for c in g)); gx, gy, gz = (c / n * .5 for c in g)
            q = (x - gx) ** 2 + (y - gy) ** 2 + (z - gz) ** 2; d -= .06 * math.exp(-q / .004)
        return x * d * 1.0, y * d * .78, z * d * .86
    sekil(me, f)
    a, b = lin((196, 150, 92)), lin((150, 106, 58))
    boya(me, lambda x, y, z: kar(kar(a, b, .5 + .5 * gur3(x, y, z, 13)), lin((92, 62, 34)), max(0, gur3(x * 3, y * 3, z * 3, 14) - .55) * 2.2))
    ver(birlestir('patates', [nesne('p', me)]), 'patates')


# ---------------- soğan: tepesi sivri, altı köklü, boyuna damarlı parlak kabuk
def sogan():
    me = kure_mesh('s', 32, 22)

    def f(x, y, z):
        r = math.sqrt(x * x + z * z); k = 1.0
        if y > 0: k = 1 - .55 * (y / .5) ** 1.6
        else: k = 1 - .12 * (-y / .5) ** 3
        return x * k, y * .95 + (.06 if y > .45 else 0), z * k
    sekil(me, f)
    a, b, c = lin((196, 104, 40)), lin((150, 62, 22)), lin((226, 160, 90))
    boya(me, lambda x, y, z: kar(kar(a, b, .5 + .22 * math.sin(math.atan2(z, x) * 14 + gur3(x, y, z, 21) * 2) + .25 * gur3(x, y, z, 23)), c, max(0, gur3(x * 2, y * 2, z * 2, 22) - .45) * .6))
    ob = [nesne('s', me)]
    ob.append(sap((0, .45, 0), (.03, .62, .01), .035, lin((150, 96, 40)), 6))
    for i in range(7):
        a_ = i * .9; ob.append(sap((0, -.47, 0), (math.cos(a_) * .10, -.56, math.sin(a_) * .10), .008, lin((214, 196, 160)), 4))
    ver(birlestir('sogan', ob), 'sogan')


# ---------------- salatalık: uzun, hafif kavisli, kabarcıklı, açık çizgili
def salatalik():
    me = kure_mesh('sa', 24, 28)
    tum = [(random.Random(i).uniform(-.45, .45), random.Random(i + 50).uniform(0, 6.28)) for i in range(40)]

    def f(x, y, z):
        a = math.atan2(z, x); r = 1.0
        for ty, ta in tum:
            da = (a - ta + math.pi) % (2 * math.pi) - math.pi
            r += .07 * math.exp(-((y - ty) ** 2 / .0015 + da ** 2 / .05))
        uc = 1 - .25 * max(0, abs(y) - .38) / .12
        k = r * uc
        return x * k + .06 * (y / .5) ** 2, y, z * k
    sekil(me, f)
    a, b, c = lin((40, 92, 26)), lin((22, 58, 14)), lin((120, 160, 60))
    boya(me, lambda x, y, z: kar(kar(a, b, .5 + .5 * gur3(x, y, z, 31)), c, max(0, math.sin(math.atan2(z, x) * 6) - .5) * .5 + max(0, y - .35) * 1.5))
    ob = [nesne('sa', me), sap((0, .49, 0), (.0, .56, .0), .05, lin((90, 110, 40)), 6)]
    ver(birlestir('salatalik', ob), 'salatalik')


# ---------------- sivri biber: ince uzun, ucu sivri, kıvrık; tepede sap
def biber():
    me = kure_mesh('b', 20, 30)

    def f(x, y, z):
        t = (y + .5)   # 0 alt uç, 1 sap
        k = (min(1, t * 1.3) ** .45) * (1 - .10 * t) * (1 + .06 * math.sin(t * 9))
        bk = .9 * (1 - t) ** 2.2
        return x * k + bk, y, z * k * .9
    sekil(me, f)
    a, b = lin((120, 176, 46)), lin((74, 130, 26))
    boya(me, lambda x, y, z: kar(a, b, .5 + .5 * gur3(x, y, z, 41)))
    ob = [nesne('b', me)]
    ob += yaprakcik(0, .48, 0, 4, .13, .05, lin((60, 110, 30)), 43, .8)
    ob.append(sap((0, .48, 0), (-.08, .62, 0), .045, lin((70, 120, 36)), 6))
    ver(birlestir('biber', ob), 'biber')


# ---------------- limon: iki ucu meme gibi sivri, gözenekli
def limon():
    me = kure_mesh('l', 30, 22)

    def f(x, y, z):
        uc = math.exp(-((math.sqrt(x * x + z * z)) ** 2) / .02) * .14
        d = 1 + .012 * gur3(x * 6, y * 6, z * 6, 51, 2)
        return x * d, (y + (uc if y > 0 else -uc)) * d, z * d
    sekil(me, f)
    a, b = lin((246, 210, 40)), lin((222, 176, 16))
    boya(me, lambda x, y, z: kar(a, b, .5 + .5 * gur3(x, y, z, 52)))
    ver(birlestir('limon', [nesne('l', me)]), 'limon')


for f in (domates, patates, sogan, salatalik, biber, limon): f()
