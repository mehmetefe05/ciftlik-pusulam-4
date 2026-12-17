# Döner 3D modelleri - Blender (bpy) betiği. Çıktı: models/*.glb ve önizleme png.
import bpy, math, random, os, sys
from mathutils import Vector
ROOT = os.path.dirname(os.path.abspath(__file__))
TEX = os.path.join(ROOT, "tex")
OUT = os.path.join(ROOT, "models")
os.makedirs(OUT, exist_ok=True)
R = random.Random(5)

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def material(name, img, rough=0.6, two=False):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = rough
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = bpy.data.images.load(os.path.join(TEX, img), check_existing=True)
    nt.links.new(t.outputs["Color"], bsdf.inputs["Base Color"])
    if img.startswith("fill"):
        nt.links.new(t.outputs["Alpha"], bsdf.inputs["Alpha"])
        m.blend_method = "CLIP" if hasattr(m, "blend_method") else None
    m.use_backface_culling = not two
    return m

def grid(name, nu, nv, pos, uv, mat, close_u=False, flip=False):
    verts, uvs = [], []
    cols = nu if close_u else nu + 1
    for j in range(nv + 1):
        for i in range(cols):
            verts.append(pos(i / nu, j / nv))
    faces, fuv = [], []
    for j in range(nv):
        for i in range(nu):
            i2 = (i + 1) % cols if close_u else i + 1
            a, b, c, d = j * cols + i, j * cols + i2, (j + 1) * cols + i2, (j + 1) * cols + i
            f = (a, d, c, b) if flip else (a, b, c, d)
            faces.append(f)
            def uvat(ii, jj, wrap):
                return uv((ii if not wrap else nu) / nu, jj / nv)
            corners = {a: (i, j, False), b: (i + 1, j, True), c: (i + 1, j + 1, True), d: (i, j + 1, False)}
            fuv.append([uv(corners[k][0] / nu, corners[k][1] / nv) for k in f])
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    me.update()
    uvl = me.uv_layers.new(name="UV")
    k = 0
    for fi, poly in enumerate(me.polygons):
        for li, loop in enumerate(poly.loop_indices):
            uvl.data[loop].uv = fuv[fi][li]
    for p in me.polygons:
        p.use_smooth = True
    me.materials.append(mat)
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob

def join(objs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    objs[0].name = name
    return objs[0]

def export(name):
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB", export_apply=True)

def lerp(a, b, t):
    return a + (b - a) * t

# ---------------- DÖNER ----------------
def doner():
    reset()
    L, HH, RT, RB = 28, 1.12, 0.32, 0.19
    ph = [(R.uniform(0, 6.28), R.uniform(0, 6.28), R.uniform(-0.02, 0.02), R.uniform(0.015, 0.05), R.uniform(0, 6.28)) for _ in range(L + 1)]
    def rad(u, v):
        th = u * 2 * math.pi
        f = (v * L) % 1.0
        k = min(int(v * L), L)
        a, b, o, amp, c = ph[k]
        bump = math.sin(math.pi * f) ** 0.7
        lump = 0.025 * math.sin(2 * th + a) + 0.015 * math.sin(3 * th + b) + 0.008 * math.sin(7 * th + c) + o
        return lerp(RT, RB, v) * (1 + amp * bump + lump)
    def pos(u, v):
        th = u * 2 * math.pi
        r = rad(u, v)
        return (r * math.cos(th), r * math.sin(th), HH / 2 - v * HH)
    cone = grid("doner", 96, L * 6, pos, lambda u, v: (u * 2, 1 - v), material("doner_yuzey", "doner_cone.png", 0.45), close_u=True, flip=True)
    mt = material("doner_kesit", "doner_top.png", 0.6)
    def cap(z, v, down):
        def p(u, w):
            th = u * 2 * math.pi
            r = rad(u, v) * (1 - w)
            dz = 0.02 * (1 - (r / RT) ** 2) * (-1 if down else 1)
            return (r * math.cos(th), r * math.sin(th), z + dz)
        def q(u, w):
            th = u * 2 * math.pi
            return (0.5 + 0.5 * (1 - w) * math.cos(th), 0.5 + 0.5 * (1 - w) * math.sin(th))
        return grid("kapak", 96, 6, p, q, mt, close_u=True, flip=down)
    t = cap(HH / 2, 0.0, False)
    b = cap(-HH / 2, 1.0, True)
    join([cone, t, b], "doner")
    export("doner")

# ---------------- KESİLMİŞ ET ----------------
def kiyma(n):
    reset()
    r = random.Random(n * 11 + 3)
    Ln, Wd = r.uniform(0.06, 0.08), r.uniform(0.026, 0.036)
    curl, tw = r.uniform(0.005, 0.011), r.uniform(-0.6, 0.6)
    e = [r.uniform(0.75, 1.1) for _ in range(9)]
    def edge(u):
        x = u * 8
        i = min(int(x), 7)
        return lerp(e[i], e[i + 1], x - i)
    def pos(u, w):
        x = (u - 0.5) * Ln
        wd = (w * 2 - 1) * Wd / 2 * edge(u) * max(0.45, math.sin(math.pi * u) ** 0.2)
        z = curl * math.sin(math.pi * u) + 0.004 * math.sin(u * 9 + w * 3) + wd * tw * 0.4
        return (x, wd, z)
    grid("kiyma", 24, 6, pos, lambda u, w: (u, w), material("et", "shaving.png", 0.5, two=True))
    export("kiyma%d" % n)

# ---------------- EKMEK ----------------
ZC = 0.026
def bread_sec(s, t):
    a = abs(s)
    W = 0.056 * max(0.0, 1 - a ** 2.2) ** 0.55
    H = 0.072 * max(0.0, 1 - a ** 2.4) ** 0.5
    y = W * math.cos(t)
    st = math.sin(t)
    if st >= 0:
        z = H * st - 0.011 * math.exp(-(y / 0.011) ** 2) * (1 - a ** 2) * st
    else:
        z = H * 0.2 * st
    return y, z, W, H

def bread_part(kind):
    reset()
    crust = material("ekmek_kabuk", "bread_crust.png", 0.7)
    crumb = material("ekmek_ici", "bread_crumb.png", 0.9)
    LEN = 0.15
    def sv(u):
        return -math.cos(u * math.pi)  # uçlarda sık
    def pos(u, v):
        s = sv(u)
        t = v * 2 * math.pi
        y, z, _, _ = bread_sec(s, t)
        if kind == "alt":
            z = min(z, ZC)
        elif kind == "ust":
            z = max(z, ZC)
        return (s * LEN, y, z)
    objs = [grid("ekmek", 64, 48, pos, lambda u, v: ((sv(u) + 1) / 2, 1 - v), crust, close_u=False, flip=False)]
    if kind != "tam":
        def cpos(u, w):
            s = sv(u)
            _, _, W, H = bread_sec(s, 0)
            yc = W * math.sqrt(max(0.0, 1 - (ZC / H) ** 2)) if H > ZC else 0.0
            dz = 0.0004 if kind == "alt" else -0.0004
            return (s * LEN, (w * 2 - 1) * yc * 0.995, ZC + dz)
        objs.append(grid("ic", 64, 8, cpos, lambda u, w: ((sv(u) + 1) / 2, w), crumb, flip=(kind == "ust")))
    o = join(objs, "ekmek_" + kind)
    export("ekmek_" + kind)

# ---------------- LAVAŞ ----------------
def lavas():
    reset()
    ph = [R.uniform(0, 6.28) for _ in range(4)]
    def pos(u, w):
        th = u * 2 * math.pi
        rr = 0.17 * (1 + 0.025 * math.sin(5 * th + ph[0]) + 0.02 * math.sin(9 * th + ph[1])) * w
        z = 0.006 * (w ** 2) * math.sin(3 * th + ph[2]) + 0.002 * math.sin(th * 7 + w * 9)
        return (rr * math.cos(th), rr * math.sin(th), z)
    grid("lavas", 72, 10, pos, lambda u, w: (0.5 + 0.5 * w * math.cos(u * 6.283), 0.5 + 0.5 * w * math.sin(u * 6.283)),
         material("lavas", "lavas2.png", 0.8, two=True), close_u=True)
    export("lavas")

# ---------------- DÜRÜM (sarılmış) ----------------
def durum():
    reset()
    HL, TH = 0.12, 2 * math.pi * 1.55
    def rr(x, th):
        return (0.024 + 0.0055 * th / (2 * math.pi)) * (1 + 0.1 * (1 - (x / HL) ** 2))
    def pos(u, v):
        x = (u * 2 - 1) * HL
        th = v * TH
        r = rr(x, th)
        return (x, r * math.cos(th), r * math.sin(th))
    sheet = grid("durum", 40, 80, pos, lambda u, v: (u, v * 1.6), material("lavas", "lavas2.png", 0.8, two=True))
    fm = material("dolgu", "fill_et.png", 0.8)
    def capf(x):
        def p(u, w):
            th = u * 2 * math.pi
            r = rr(x, 0) * 0.98 * w
            return (x, r * math.cos(th), r * math.sin(th))
        return grid("dolgu", 32, 3, p, lambda u, w: (0.5 + 0.45 * w * math.cos(u * 6.283), 0.5 + 0.45 * w * math.sin(u * 6.283)), fm, close_u=True, flip=x < 0)
    caps = [capf(HL - 0.004), capf(-HL + 0.004)]
    pm = material("kagit", "paper.png", 0.9, two=True)
    def ppos(u, v):
        th = u * 2 * math.pi
        x0 = -HL - 0.006
        x1 = -0.01 + 0.035 * math.cos(th - 0.6)
        x = lerp(x0, x1, v)
        r = rr(x, TH) + 0.003 + 0.002 * math.sin(th * 11) * v
        return (x, r * math.cos(th), r * math.sin(th))
    paper = grid("kagit", 64, 6, ppos, lambda u, v: (u * 2, v), pm, close_u=True, flip=True)
    def pend(u, w):
        th = u * 2 * math.pi
        x = -HL - 0.006
        r = (rr(x, TH) + 0.003) * w
        return (x, r * math.cos(th), r * math.sin(th))
    pe = grid("kagit_son", 64, 3, pend, lambda u, w: (u, w), pm, close_u=True)
    join([sheet] + caps + [paper, pe], "durum")
    export("durum")

def preview(files, out):
    reset()
    sc = bpy.context.scene
    x = 0.0
    for f, scale in files:
        bpy.ops.import_scene.gltf(filepath=os.path.join(OUT, f + ".glb"))
        for o in bpy.context.selected_objects:
            o.scale = (scale, scale, scale)
            o.location.x += x
        x += 0.55
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    cx = (x - 0.55) / 2
    cam.location = (cx, -1.15 - x * 0.35, 0.7)
    cam.rotation_euler = (math.radians(62), 0, 0)
    sc.camera = cam
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 3.5
    sun.rotation_euler = (math.radians(40), math.radians(20), math.radians(30))
    sc.collection.objects.link(sun)
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.5, 0.5, 0.52, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = 0.8
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 24
    sc.cycles.device = "CPU"
    sc.render.resolution_x, sc.render.resolution_y = 1000, 560
    sc.render.filepath = os.path.join(ROOT, out)
    bpy.ops.render.render(write_still=True)

if __name__ == "__main__":
    doner()
    for n in range(3):
        kiyma(n)
    for k in ("tam", "alt", "ust"):
        bread_part(k)
    lavas()
    durum()
    if "onizleme" in sys.argv:
        preview([("doner", 0.6), ("ekmek_tam", 2.0), ("ekmek_alt", 2.0), ("lavas", 1.5), ("durum", 2.0), ("kiyma0", 4.0)], "onizleme.png")
    print("MODELLER OK")
