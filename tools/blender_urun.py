"""Blender (bpy) ile ürün modelleri: python3 tools/blender_urun.py ETIKET_KLASORU CIKTI"""
import bpy, math, sys, json, os, shutil
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from urunler import U
ET, OUT = sys.argv[1], sys.argv[2]; os.makedirs(OUT, exist_ok=True)
UV = json.load(open(f'{ET}/uv.json'))
def yeni():
    bpy.ops.wm.read_factory_settings(use_empty=True)
def mesh(ad, V, F, UVs, mats=None, puruz=True):
    """V: Godot koordinatı (y yukarı). UVs: yüz başına uv listesi (v aşağı doğru)."""
    m = bpy.data.meshes.new(ad); m.from_pydata([(x,-z,y) for x,y,z in V], [], F); 
    l = m.uv_layers.new(name='UVMap').data
    for p, u in zip(m.polygons, UVs):
        for li, (a,b) in zip(p.loop_indices, u): l[li].uv = (a, 1-b)
        p.use_smooth = puruz
    if mats:
        for p,i in zip(m.polygons, mats): p.material_index = i
    o = bpy.data.objects.new(ad, m); bpy.context.collection.objects.link(o); return o
def mat(ad, tex, rough=.5, renk=None):
    m = bpy.data.materials.new(ad); m.use_nodes = True; n = m.node_tree.nodes; b = n['Principled BSDF']
    b.inputs['Roughness'].default_value = rough
    if tex:
        t = n.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(os.path.abspath(tex)); m.node_tree.links.new(t.outputs[0], b.inputs['Base Color'])
    if renk: b.inputs['Base Color'].default_value = (*renk, 1)
    return m
def kutu(ad, b, uv, pah=.006):
    w,h,d = b; x,z = w/2,d/2
    V=[(-x,0,z),(x,0,z),(x,h,z),(-x,h,z),(-x,0,-z),(x,0,-z),(x,h,-z),(-x,h,-z)]
    F=[(0,1,2,3),(5,4,7,6),(1,5,6,2),(4,0,3,7),(3,2,6,7),(4,5,1,0)]
    def r(k): a,c,e,f=uv[k]; return [(a,c+f),(a+e,c+f),(a+e,c),(a,c)]
    o=mesh(ad,V,F,[r('on'),r('on'),r('yan'),r('yan'),r('ust'),r('ust')],puruz=True)
    md=o.modifiers.new('b','BEVEL'); md.width=pah; md.segments=2; md.harden_normals=True
    return o
def loft(ad, prof, seg=28, uvv=None, us=2.0):
    """prof: [(y, rx, rz, ustel, v)] ; u çevre boyunca 0..1, ön yüz u=.25/.75 ortası"""
    V=[];F=[];T=[]
    for (y,rx,rz,e,v) in prof:
        for i in range(seg):
            a=2*math.pi*i/seg; c,s=math.cos(a),math.sin(a); k=2/e
            V.append((rx*abs(c)**k*(1 if c>=0 else -1), y, rz*abs(s)**k*(1 if s>=0 else -1)))
    # a=90° -> +z (ön); etiket merkezi u=.5 -> a=90°
    def u(i): return (.5-(i/seg-.25))
    for j in range(len(prof)-1):
        for i in range(seg):
            a=j*seg+i; b=j*seg+(i+1)%seg; F.append((a,a+seg,b+seg,b)); v0,v1=prof[j][4],prof[j+1][4]
            T.append([(u(i),v0),(u(i),v1),(u(i+1),v1),(u(i+1),v0)])
    n=len(V); V.append((0,prof[-1][0],0)); t=len(prof)-1
    for i in range(seg): F.append((t*seg+i, n, t*seg+(i+1)%seg)); T.append([(.5,prof[-1][4])]*3)
    return mesh(ad,V,F,T)
def poset(ad,b,uv):
    w,h,d=b; nx,ny=12,14; V=[];F=[];T=[]
    def sis(a,c):
        kx=1-abs(2*a-1)**2.6; ky=1-abs(2*c-1)**5; return max(0,kx)**.55*max(0,ky)
    ox,oy,ow,oh=uv['on']
    for yuz in(1,-1):
        o0=len(V)
        for j in range(ny+1):
            for i in range(nx+1):
                a,c=i/nx,j/ny; s=sis(a,c); buz=.004*math.sin(a*23+c*9)*s+.003*math.sin(c*31+a*5)*s
                dar=1-.10*(1-abs(2*c-1)**4)*1
                alt=c*h + (0 if c>.08 else 0)
                V.append(((a-.5)*w*(1.0 if c<.04 or c>.96 else dar), alt, yuz*(d/2*s+.001+buz)))
        for j in range(ny):
            for i in range(nx):
                q=[o0+j*(nx+1)+i,o0+j*(nx+1)+i+1,o0+(j+1)*(nx+1)+i+1,o0+(j+1)*(nx+1)+i]
                t=[(ox+ow*(k%(nx+1) if yuz>0 else nx-k%(nx+1))/nx, oy+oh*(1-(k//(nx+1))/ny)) for k in [x-o0 for x in q]]
                if yuz<0: q.reverse(); t.reverse()
                F.append(q); T.append(t)
    return mesh(ad,V,F,T)
def birlestir(os_):
    bpy.ops.object.select_all(action='DESELECT')
    for o in os_:
        bpy.context.view_layer.objects.active=o; o.select_set(True)
    bpy.ops.object.convert(target='MESH'); bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    bpy.context.view_layer.objects.active=os_[0]
    if len(os_)>1: bpy.ops.object.join()
    return bpy.context.view_layer.objects.active
def kaydet(o, ad, m):
    if m: o.data.materials.clear(); o.data.materials.append(m)
    o.name=ad; o.data.name=ad
    bpy.ops.export_scene.gltf(filepath=f'{OUT}/{ad}.glb', export_format='GLB', export_image_format='NONE', export_apply=True, export_yup=True, export_animations=False)
def P(h,w,d,nokta,e=2.0):
    return [(y*h, rx*w/2, rx*d/2, e, 1-vv) for y,rx,vv in nokta]
SADECE=set(os.environ.get('SADECE','').split(',')) - {''}
for k,u in U.items():
    if SADECE and k not in SADECE: continue
    yeni(); tip=u['tip']; w,h,d=u['b']; tex=f'{ET}/{k}.png'
    if tip=='kutu': o=kutu(k,u['b'],UV[k])
    elif tip=='poset': o=poset(k,u['b'],UV[k])
    elif tip=='karton':
        g=kutu(k,(w,h*.76,d),UV[k],.004); on=UV[k]['on']; un=UV[k]['ust']; x,z=w/2-.002,d/2-.002; y0,y1,y2=h*.755,h*.93,h
        s=[(un[0]+.02,un[1]+.02),(un[0]+un[2]*.8,un[1]+.02),(un[0]+un[2]*.8,un[1]+un[3]*.7),(un[0]+.02,un[1]+un[3]*.7)]
        V=[(-x,y0,z),(x,y0,z),(x,y0,-z),(-x,y0,-z),(-x,y1,.006),(x,y1,.006),(x,y1,-.006),(-x,y1,-.006),(-x,y2,.006),(x,y2,.006),(x,y2,-.006),(-x,y2,-.006)]
        F=[(0,1,5,4),(2,3,7,6),(1,2,6,5),(3,0,4,7),(4,5,9,8),(6,7,11,10),(5,6,10,9),(7,4,8,11),(8,9,10,11)]
        t=mesh('t',V,F,[s]*9,puruz=False); kp=loft('kap',[(0,.022,.022,2,.0),(.022,.022,.022,2,.0),(.023,.016,.016,2,0)],14)
        for p in kp.data.uv_layers[0].data: p.uv=(UV[k]['on'][0]+.1, 1-.96)
        kp.rotation_euler=(math.radians(52),0,0); kp.location=(0,-d*.28,h*.83); o=birlestir([g,t,kp])
    elif k=='salca':
        o=loft(k,P(h,w,d,[(0,.93,0),(.02,1,.02),(.05,.97,.055),(.06,.96,.06),(.35,.96,.35),(.65,.96,.65),(.94,.96,.94),(.95,.97,.95),(.975,1,.97),(1,.98,.985),(.985,.9,.99),(.98,.5,.995)]))
    elif k=='ayran':
        o=loft(k,P(h,w,d,[(0,.70,0),(.02,.73,.01),(.45,.86,.43),(.88,.98,.86),(.9,1.03,.975),(.94,1.03,.98),(.95,.98,.985),(.952,.5,.99)]))
    elif k=='yogurt':
        o=loft(k,P(h,w,d,[(0,.78,0),(.03,.82,.02),(.45,.90,.42),(.82,.97,.80),(.83,1.04,.97),(.95,1.04,.98),(1,1.0,.985),(.985,.9,.99)]))
    elif k=='gazoz':
        o=loft(k,P(h,w,d,[(0,.9,0),(.015,1,.01),(.12,1,.12),(.32,1,.32),(.52,1,.52),(.62,.86,.62),(.74,.46,.74),(.9,.36,.9),(.915,.46,.97),(.97,.46,.98),(1,.38,.99)]))
    elif u.get('prof')=='kavanoz':
        o=loft(k,P(h,w,d,[(0,.88,0),(.03,.98,.03),(.10,1,.10),(.45,1,.45),(.70,1,.70),(.78,.92,.75),(.80,.84,.78),(.81,.92,.97),(.97,.92,.98),(1,.84,.985),(.995,.5,.99)],2.2))
    elif u.get('prof')=='sise':
        o=loft(k,P(h,w,d,[(0,.9,0),(.02,1,.02),(.12,1,.12),(.35,1,.35),(.60,1,.60),(.72,.80,.72),(.82,.42,.82),(.88,.30,.88),(.89,.38,.97),(.98,.38,.98),(1,.30,.99)],2.3))
    elif u.get('prof')=='tup':
        o=loft(k,P(h,w,d,[(0,.86,0),(.02,.96,.02),(.12,1,.12),(.40,.98,.40),(.68,.90,.68),(.80,.66,.80),(.83,.42,.83),(.84,.46,.97),(.96,.40,.98),(1,.30,.99)],2.8))
    elif u.get('prof')=='kutukap':
        o=loft(k,P(h,w,d,[(0,.84,0),(.03,.89,.02),(.45,.94,.42),(.80,.98,.78),(.81,1.04,.97),(.95,1.04,.98),(1,1.0,.985),(.985,.9,.99)],4.0 if k=='peynir' else 2.2))
    elif k=='su':
        pr=[(0,.86,0),(.02,.97,.02),(.08,1,.08)]+[(y,.96 if i%2 else 1,y) for i,y in enumerate((.11,.14,.17,.20))]+[(.37,1,.37),(.55,1,.55)]+[(y,.96 if i%2==0 else 1,y) for i,y in enumerate((.58,.61,.64))]+[(.74,.9,.74),(.84,.55,.84),(.89,.30,.89),(.90,.34,.97),(.985,.34,.98),(1,.3,.99)]
        o=loft(k,P(h,w,d,pr,3.2)); tp=None
    elif k=='deterjan':
        pr=[(0,.9,0),(.02,.98,.02),(.22,1,.22),(.5,1,.5),(.70,.98,.70),(.80,.80,.80),(.85,.40,.85),(.86,.42,.97),(.98,.40,.98),(1,.34,.99)]
        g=loft(k,P(h,w,d,pr,3.4))
        V=[];F=[];n=10;m=8
        for i in range(n+1):
            a=math.pi*i/n; cx,cy=.036*math.cos(a)+.075,h*.80+.055*math.sin(a)
            for j in range(m):
                q=2*math.pi*j/m; r=.013; V.append((cx+r*math.cos(q)*math.cos(a),cy+r*math.cos(q)*math.sin(a),r*math.sin(q)))
        for i in range(n):
            for j in range(m): F.append((i*m+j,i*m+(j+1)%m,(i+1)*m+(j+1)%m,(i+1)*m+j))
        sp=mesh('sap',V,F,[[(.5,.9)]*4]*len(F)); o=birlestir([g,sp])
    elif tip=='yumurta':
        uv=UV[k]; kp,ym=uv['kap'],uv['yum']; hb=h*.55
        u2=dict(on=uv['on'],yan=kp,ust=kp); g=kutu(k,(w,hb,d),u2,.012); ps=[g]
        for i in range(5):
            for j in range(2):
                bpy.ops.mesh.primitive_uv_sphere_add(segments=14,ring_count=9,radius=.5); e=bpy.context.object
                e.scale=(.052,.052,.068); e.location=((i-2)*w/5.3,(j-.5)*d*.46,hb+.012)
                for p in e.data.polygons: p.use_smooth=True
                for l in e.data.uv_layers[0].data: l.uv=(ym[0]+ym[2]*(.3+.4*l.uv[0]), 1-(ym[1]+ym[3]*(1-l.uv[1])))
                ps.append(e)
        o=birlestir(ps)
    elif tip=='ekmek':
        V=[];F=[];T=[];nx,ns=20,18
        for i in range(nx+1):
            a=i/nx; r=max(.02,(1-abs(2*a-1)**2.7))**.5
            for j in range(ns+1):
                q=2*math.pi*j/ns-math.pi/2; c,s=math.cos(q),math.sin(q); yy=(s*.5+.5)
                V.append(((a-.5)*w, max(0.0,(h*.46+ h*.54*s*(1 if s>0 else .85))*(.55+.45*r) if s>-.98 else 0)*r**.35 , c*d/2*r*(1.0 if s<.2 else 1)))
        for i in range(nx):
            for j in range(ns):
                q=(i*(ns+1)+j,i*(ns+1)+j+1,(i+1)*(ns+1)+j+1,(i+1)*(ns+1)+j); F.append(q)
                T.append([(i/nx,j/ns),(i/nx,(j+1)/ns),((i+1)/nx,(j+1)/ns),((i+1)/nx,j/ns)])
        for i0 in (0,nx):
            f=[i0*(ns+1)+j for j in range(ns)]; F.append(f); T.append([(i0/nx*.9+.05,.1)]*ns)
        o=mesh(k,V,F,T)
    else:
        V=[];F=[];T=[];n,m=40,10; R=.085
        for i in range(n):
            a=2*math.pi*i/n
            for j in range(m):
                q=2*math.pi*j/m; r=.028*(1+.13*math.sin(2*q+a*9)); V.append(((R+r*math.cos(q))*math.cos(a),.027+r*math.sin(q)*.95,(R+r*math.cos(q))*math.sin(a)))
        for i in range(n):
            for j in range(m):
                F.append((i*m+j,i*m+(j+1)%m,((i+1)%n)*m+(j+1)%m,((i+1)%n)*m+j)); T.append([(i/n*3,j/m*.8),(i/n*3,(j+1)/m*.8),((i+1)/n*3,(j+1)/m*.8),((i+1)/n*3,j/m*.8)])
        o=mesh(k,V,F,T)
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
    bpy.ops.object.convert(target='MESH')
    if tip not in('kutu','karton','yumurta'):
        bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode='OBJECT')
    kaydet(o,k,mat('urun',None))
    print('URUN',k,len(o.data.polygons), [round(x,3) for x in o.dimensions])
