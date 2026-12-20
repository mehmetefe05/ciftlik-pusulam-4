"""Dükkân: sabit sahne (ışık haritası Cycles ile pişirilir) + kasa eşyaları."""
import bpy, math, sys, os, numpy as np
MD,TX=sys.argv[1],sys.argv[2]; HIZLI=len(sys.argv)>3; LM=1024 if HIZLI else 2048
bpy.ops.wm.read_factory_settings(use_empty=True)
# malzeme: (doku, döşeme metresi, renk)
M={'zemin':('zemin',1.7,(1,1,1)),'siva':('siva',2.0,(1,.97,.90)),'lambri':('ahsap',1.3,(.70,.64,.60)),'ahsap':('ahsap',1.1,(.92,.90,.88)),'ahsap_koyu':('ahsap',1.1,(.42,.36,.33)),
 'fayans':('fayans',.8,(1,1,1)),'yesil':(None,1,(.040,.135,.095)),'krem':(None,1,(.90,.85,.74)),'beyaz':(None,1,(.88,.90,.91)),'mavi':(None,1,(.018,.115,.36)),'metal':(None,1,(.62,.64,.66)),'koyu':(None,1,(.09,.09,.10)),
 'kirmizi':(None,1,(.45,.035,.025)),'mermer':(None,1,(.86,.83,.78)),'cuval':('siva',.5,(.72,.58,.38)),'bitki':(None,1,(.16,.36,.12)),'toprak':(None,1,(.66,.31,.18)),'patates':(None,1,(.70,.52,.28)),'sogan':(None,1,(.66,.30,.14)),'tavan':(None,1,(.93,.90,.84)),'isik':(None,1,(1,.93,.78)),'cay':(None,1,(.4,.06,.01))}
mats={}; 
def mt(k):
    if k in mats: return mats[k]
    t,s,c=M[k]; m=bpy.data.materials.new(k); m.use_nodes=True; n=m.node_tree.nodes; b=n['Principled BSDF']; b.inputs['Roughness'].default_value=.8
    b.inputs['Base Color'].default_value=(*c,1)
    if t:
        i=n.new('ShaderNodeTexImage'); i.image=bpy.data.images.load(os.path.abspath(f'{TX}/{t}.png')); u=n.new('ShaderNodeUVMap'); u.uv_map='UVMap'
        x=n.new('ShaderNodeMix'); x.data_type='RGBA'; x.blend_type='MULTIPLY'; x.inputs[0].default_value=1; x.inputs[7].default_value=(*c,1)
        L=m.node_tree.links; L.new(u.outputs[0],i.inputs[0]); L.new(i.outputs[0],x.inputs[6]); L.new(x.outputs[2],b.inputs['Base Color'])
    mats[k]=m; return m
grup='dukkan'; gr={}
def G(p): return (p[0],-p[2],p[1])
def kayit(o,k):
    o.data.materials.clear(); o.data.materials.append(mt(k)); gr.setdefault(grup,[]).append(o); return o
def kutu(x0,x1,y0,y1,z0,z1,k,pah=.008,rot=0):
    bpy.ops.mesh.primitive_cube_add(size=1); o=bpy.context.object; o.scale=(x1-x0,z1-z0,y1-y0); o.location=G(((x0+x1)/2,(y0+y1)/2,(z0+z1)/2)); o.rotation_euler[2]=rot
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    if pah:
        md=o.modifiers.new('b','BEVEL'); md.width=min(pah,.3*min(x1-x0,y1-y0,z1-z0)); md.segments=1 if pah<.012 else 3
        for p in o.data.polygons: p.use_smooth=True
        md.harden_normals=True
    return kayit(o,k)
def sil(x,y0,y1,z,r0,r1,k,seg=32,eks=None):
    bpy.ops.mesh.primitive_cone_add(vertices=seg,radius1=r0,radius2=r1,depth=y1-y0); o=bpy.context.object; o.location=G((x,(y0+y1)/2,z))
    if eks=='x': o.rotation_euler=(0,math.pi/2,0)
    if eks=='z': o.rotation_euler=(math.pi/2,0,0)
    for p in o.data.polygons: p.use_smooth=len(p.vertices)<5
    return kayit(o,k)
def kure(x,y,z,r,k,sx=1,sy=1,sz=1,seg=24):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg,ring_count=seg*2//3,radius=r); o=bpy.context.object; o.location=G((x,y,z)); o.scale=(sx,sz,sy)
    for p in o.data.polygons: p.use_smooth=True
    return kayit(o,k)
X0,X1,Z1,H=-4,4,2.4,3.3
BIRIM=[]
def oda(Z0):
    """Z0: ön cephenin yeri. Küçük dükkân -6, genişletilmiş -8.6"""
    z=Z0
    kutu(X0,X1,-.1,0,Z0-.2,Z1,'zemin',0)
    for s,x in((1,X0),(-1,X1)):
        a,b=(x-.15,x) if s>0 else (x,x+.15)
        kutu(a,b,0,H,Z0-.15,Z1,'siva',0); c,d=(x,x+.025) if s>0 else (x-.025,x)
        kutu(c,d,0,.95,Z0,Z1,'lambri',0); c,d=(x,x+.05) if s>0 else (x-.05,x); kutu(c,d,.95,1.0,Z0,Z1,'ahsap_koyu'); kutu(c,d,0,.12,Z0,Z1,'ahsap_koyu')
    wx0,wx1,wy0,wy1,dx0,dx1,dy=-3.5,1.2,.42,2.55,1.85,3.05,2.4
    kutu(X0,X1,wy1,H,z-.15,z,'siva',0); kutu(X0,wx0,0,wy1,z-.15,z,'siva',0); kutu(wx1,dx0,0,wy1,z-.15,z,'siva',0); kutu(dx1,X1,0,wy1,z-.15,z,'siva',0); kutu(dx0,dx1,dy,wy1,z-.15,z,'siva',0); kutu(wx0,wx1,0,wy0,z-.15,z,'lambri',0)
    kutu(wx0-.06,wx1+.06,wy0-.05,wy0+.02,z-.16,z+.16,'yesil')
    for a in(wx0,-1.95,-.40,wx1): kutu(a-.04,a+.04,wy0,wy1,z-.12,z+.02,'yesil')
    kutu(wx0,wx1,wy1-.06,wy1+.04,z-.12,z+.03,'yesil'); kutu(wx0,wx1,2.05,2.10,z-.1,z,'yesil')
    for a in(dx0,dx1): kutu(a-.05,a+.05,0,dy+.05,z-.14,z+.03,'yesil')
    kutu(dx0-.05,dx1+.05,dy,dy+.1,z-.14,z+.03,'yesil')
    kutu(X0,X1,H,H+.1,Z0,Z1,'tavan',0)
    for zz in np.arange(-.6,Z0+.5,-2.0): kutu(X0,X1,H-.16,H,zz-.08,zz+.08,'ahsap_koyu',0)
    kutu(1.95,2.95,.0,.018,z+.15,z+.85,'koyu')
    # tezgâh
    kutu(-2.05,2.05,0,.88,-.48,.50,'fayans',0); kutu(-2.12,2.12,.87,.93,-.56,.62,'mermer',.015); kutu(-2.05,2.05,0,.10,.50,.515,'ahsap_koyu',0)
    kutu(-2.04,-1.12,.12,.84,.50,.53,'ahsap'); kutu(1.12,2.04,.12,.84,.50,.53,'ahsap'); kutu(-1.10,1.10,.12,.60,.50,.53,'ahsap')
    kutu(-1.97,-.36,.925,.955,-.38,.34,'metal'); kutu(-.28,.28,.925,.950,-.38,.34,'metal'); kutu(.40,1.16,.925,.94,-.38,.34,'metal')
    # satılık sanılmasın: patates/soğan çuvalları yerine saksı çiçekleri
    for cx,cz in((-3.15,z+.55),(-2.45,z+.50)):
        sil(cx,0,.34,cz,.15,.15,'toprak',32); sil(cx,.31,.37,cz,.18,.18,'toprak',32)
        import random; random.seed(int(cx*10))
        for i in range(14): a=random.random()*6.28; r=random.random()**.5*.17; kure(cx+r*math.cos(a),.50+random.random()*.42,cz+r*math.sin(a),.10,'bitki',1.1,.9,1,16)
    kutu(.35,1.05,0,.05,z+.25,z+.6,'koyu')
    for s in(.37,1.03): kutu(s-.012,s+.012,0,1.0,z+.28,z+.31,'koyu'); kutu(s-.012,s+.012,0,.5,z+.55,z+.58,'koyu')
    for y,zz in((.30,z+.5),(.62,z+.38)): kutu(.38,1.02,y-.015,y,zz-.10,zz+.10,'koyu')
    for lx,lz in lambalar(Z0): sil(lx,H-.5,H,lz,.008,.008,'koyu',6); sil(lx,H-.68,H-.48,lz,.20,.05,'yesil',40); kure(lx,H-.66,lz,.07,'isik')
def lambalar(Z0): return [(x,zz) for zz in ((-1.2,-3.8) if Z0>-7 else (-1.2,-3.9,-6.6)) for x in(-2.2,0,2.2)]
def raf(zc):
    g=.75; x0=X0+.03; x1=X0+.52
    for s in(-1,1): kutu(x0,x1,0,1.72,zc+s*g-.02,zc+s*g+.02,'ahsap')
    kutu(x0,x0+.02,0,1.72,zc-g,zc+g,'krem',0); kutu(x0,x1,0,.13,zc-g,zc+g,'ahsap_koyu')
    for y in(.16,.66,1.16): kutu(x0,x1+.005,y-.03,y,zc-g,zc+g,'ahsap'); kutu(x1,x1+.018,y-.045,y+.018,zc-g+.02,zc+g-.02,'krem',.004)
    kutu(x0,x1+.03,1.70,1.75,zc-g-.03,zc+g+.03,'ahsap_koyu'); kutu(x1-.06,x1+.01,1.75,1.98,zc-g+.04,zc+g-.04,'yesil')
def dolap(zc):
    g=1.05; x1=X1-.03; x0=X1-.72
    kutu(x1-.05,x1,0,1.95,zc-g,zc+g,'beyaz',0)
    for s in(-1,1): kutu(x0,x1,0,1.95,zc+s*g-.03,zc+s*g+.03,'beyaz',.02)
    kutu(x0-.02,x1,0,.28,zc-g,zc+g,'beyaz',.02); kutu(x0-.025,x0-.01,.05,.2,zc-g+.1,zc+g-.1,'koyu'); kutu(x0-.02,x1,1.72,1.95,zc-g-.03,zc+g+.03,'mavi',.02)
    for y in(.33,.82,1.29): kutu(x0+.06 if y>.4 else x0,x1,y-.025,y,zc-g,zc+g,'metal'); kutu(x0+.045 if y>.4 else x0-.02,x0+.06 if y>.4 else x0-.005,y-.04,y+.018,zc-g+.03,zc+g-.03,'beyaz',.004)
def ekmek():
    zc,g=-4.1,.62; x0=X1-.60; x1=X1-.03
    for s in(-1,1): kutu(x0,x1,0,1.72,zc+s*g-.025,zc+s*g+.025,'ahsap')
    kutu(x1-.02,x1,0,1.72,zc-g,zc+g,'krem',0); kutu(x0,x1,0,.34,zc-g,zc+g,'ahsap'); kutu(x0-.03,x1,1.70,1.76,zc-g-.04,zc+g+.04,'ahsap_koyu'); kutu(x0-.01,x0+.05,1.76,1.98,zc-g+.04,zc+g-.04,'kirmizi')
    for y in(.46,1.02): kutu(x0,x1,y-.03,y,zc-g,zc+g,'ahsap'); kutu(x0-.018,x0,y-.045,y+.05,zc-g+.03,zc+g-.03,'ahsap_koyu',.004)
def birles(ad,objs):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active=objs[0]; bpy.ops.object.convert(target='MESH'); bpy.ops.object.transform_apply(location=True,rotation=True,scale=True); bpy.ops.object.join()
    o=bpy.context.object; o.name=o.data.name=ad
    m=o.data
    while m.uv_layers: m.uv_layers.remove(m.uv_layers[0])
    uv=m.uv_layers.new(name='UVMap').data
    for p in m.polygons:
        s=M[m.materials[p.material_index].name][1]; n=[abs(c) for c in p.normal]; e=n.index(max(n))
        for li in p.loop_indices:
            x,y,zz=m.vertices[m.loops[li].vertex_index].co
            uv[li].uv=((y/s,zz/s) if e==0 else (x/s,zz/s) if e==1 else (x/s,y/s))
    return o
import bmesh,cv2
def dis_at(o,Z0):
    bm=bmesh.new(); bm.from_mesh(o.data)
    at=[f for f in bm.faces if (lambda c: c.x<-4.04 or c.x>4.04 or c.z<-.03 or c.z>3.34 or c.y>-Z0+.12 or c.y<-2.39)(f.calc_center_median())]
    bmesh.ops.delete(bm,geom=at,context='FACES'); bm.to_mesh(o.data); bm.free()
def isik_uv(o,pay):
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
    o.data.uv_layers.new(name='Isik'); o.data.uv_layers.active_index=1
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=pay,area_weight=0,margin_method='ADD'); bpy.ops.object.mode_set(mode='OBJECT')
s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.samples=24 if HIZLI else 90; s.cycles.max_bounces=6
w=bpy.data.worlds.new('w'); w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.62,.78,1,1); w.node_tree.nodes['Background'].inputs[1].default_value=1.6; s.world=w
def alan(p,sx,sy,e,c,rot=(0,0,0)):
    l=bpy.data.lights.new('l','AREA'); l.shape='RECTANGLE'; l.size=sx; l.size_y=sy; l.energy=e; l.color=c; o=bpy.data.objects.new('l',l); o.location=G(p); o.rotation_euler=rot; s.collection.objects.link(o); return o
def isiklar(Z0,mobilya):
    L=[alan((lx,H-.75,lz),.45,.45,46,(1,.80,.56)) for lx,lz in lambalar(Z0)]
    L+=[alan((0,2.4,2.1),5,1.2,40,(1,.9,.78),(math.radians(35),0,0)),alan((-1.1,1.6,Z0-.3),4.6,2.1,95,(.80,.90,1),(math.radians(90),0,math.radians(180)))]
    if mobilya:
        L+=[alan((3.35,1.68,zz),.1,1.9,16,(.85,.95,1)) for zz in(-2.25,-6.0)]
        L+=[alan((-3.2,2.3,zz),.15,1.4,12,(1,.86,.66),(0,math.radians(-25),0)) for zz in(-2.2,-3.8,-5.4,-7.0)]
    return L
def pisir(o,ad,boy):
    im=bpy.data.images.new('lm'+ad,boy,boy,float_buffer=True,alpha=False)
    for m in o.data.materials:
        n=m.node_tree.nodes; t=n.new('ShaderNodeTexImage'); t.image=im; n.active=t
        for x in n: x.select=False
        t.select=True
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
    bpy.ops.object.bake(type='DIFFUSE',pass_filter={'DIRECT','INDIRECT'},margin=6)
    a=np.empty(boy*boy*4,'f4'); im.pixels.foreach_get(a); a=a.reshape(boy,boy,4)[::-1,:,:3]
    b=np.clip(a,0,4).astype('f4'); b=cv2.bilateralFilter(b,7,.14,3); b=cv2.bilateralFilter(b,7,.09,3)
    e=np.clip(np.sqrt(b/3.0)*255+.5,0,255).astype('uint8'); cv2.imwrite(f'{TX}/isik_{ad}.png',e[:,:,::-1]); print('PISTI',ad,a.mean(),flush=True)
def ver(o,ad):
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
    bpy.ops.export_scene.gltf(filepath=f'{MD}/{ad}.glb',export_format='GLB',use_selection=True,export_image_format='NONE',export_yup=True,export_animations=False)
    print('MODEL',ad,len(o.data.polygons),flush=True)
SADE=sys.argv[4] if len(sys.argv)>4 else 'hepsi'
if SADE!='esya':
    for ad,Z0 in(('oda_a',-6),('oda_b',-8.6)):
        gr.clear(); grup='dukkan'; oda(Z0); d=birles(ad,gr['dukkan']); dis_at(d,Z0); isik_uv(d,.0012)
        L=isiklar(Z0,False); pisir(d,ad,LM); ver(d,ad)
        for l in L: bpy.data.objects.remove(l)
        if ad=='oda_a': bpy.data.objects.remove(d)
    # mobilya: büyük odanın ışığında, birim birim
    birim=[('raf1',lambda:raf(-2.2)),('raf2',lambda:raf(-3.8)),('raf3',lambda:raf(-5.4)),('raf4',lambda:raf(-7.0)),('dolap1',lambda:dolap(-2.25)),('dolap2',lambda:dolap(-6.0)),('ekmek',ekmek)]
    ob=[]
    for i,(ad,f) in enumerate(birim):
        gr.clear(); f(); o=birles(ad,gr['dukkan']); at=o.data.attributes.new('birim','INT','FACE'); at.data.foreach_set('value',[i]*len(o.data.polygons)); ob.append(o)
    bpy.ops.object.select_all(action='DESELECT')
    for o in ob: o.select_set(True)
    bpy.context.view_layer.objects.active=ob[0]; bpy.ops.object.join(); mb=bpy.context.object
    isik_uv(mb,.0016); L=isiklar(-8.6,True); pisir(mb,'mobilya',LM)
    for i,(ad,_) in enumerate(birim):
        k=mb.copy(); k.data=mb.data.copy(); s.collection.objects.link(k)
        bm=bmesh.new(); bm.from_mesh(k.data); lay=bm.faces.layers.int['birim']; bmesh.ops.delete(bm,geom=[f for f in bm.faces if f[lay]!=i],context='FACES'); bm.to_mesh(k.data); bm.free()
        ver(k,ad); bpy.data.objects.remove(k)
gr.clear()
# ---------------- kasa eşyaları (merkez: kendi orijini)
def model(ad,f):
    global grup; grup=ad; f(); ver(birles(ad,gr[ad]),ad)
def yazarkasa():
    kutu(-.24,.24,0,.10,-.16,.18,'krem',.02); kutu(-.2,.2,.10,.115,-.02,.15,'koyu')
    for i in range(5):
        for j in range(4): kutu(-.18+i*.062,-.13+i*.062,.115,.130,-.005+j*.037,.025+j*.037,'kirmizi' if (i,j)==(4,3) else 'beyaz' if i<3 else 'mavi',.004)
    kutu(.14,.19,.115,.132,-.005,.065,'yesil',.004); kutu(-.03,.03,.1,.30,-.13,-.10,'koyu')
    o=kutu(-.21,.21,.26,.52,-.135,-.105,'koyu',.012)
def pos():
    kutu(-.055,.055,0,.035,-.10,.11,'koyu',.015); kutu(-.048,.048,.03,.05,-.09,.10,'mavi',.01); kutu(-.04,.04,.05,.054,-.08,-.015,'krem',0)
    for i in range(3):
        for j in range(4): kutu(-.038+i*.027,-.016+i*.027,.05,.058,-.002+j*.023,.014+j*.023,'beyaz',.003)
def cekmece():
    w,d_=.94,.52
    kutu(-w,w,-.13,-.11,0,d_,'koyu'); kutu(-w-.03,w+.03,-.15,.035,d_,d_+.03,'ahsap',.01); kutu(-.14,.14,-.05,-.03,d_+.03,d_+.05,'metal',.006)
    for x in(-w,w-.015): kutu(x,x+.015,-.13,.02,0,d_,'koyu')
    for i in range(7): x=-.93+i*1.86/6; kutu(x-.006,x+.006,-.12,-.01,.0,.30,'metal',.002)
    kutu(-w,w,-.12,-.01,.295,.307,'metal',.002)
    for i in(1,2): x=-.93+i*1.86/3; kutu(x-.006,x+.006,-.12,-.02,.30,d_,'metal',.002)
def koli():
    k='cuval'; w,h,d_=.19,.22,.15; t=.008
    kutu(-w,w,0,t,-d_,d_,k,0); 
    for s in(-1,1): kutu(s*w-t/2,s*w+t/2,0,h,-d_,d_,k,0); kutu(-w,w,0,h,s*d_-t/2,s*d_+t/2,k,0)
def araba():
    kutu(-1.62,1.62,.52,.56,-.22,.22,'ahsap',.01); kutu(-1.62,1.62,.44,.52,.20,.22,'yesil',.006)
    for s in(-1,1):
        for q in(-1,1): kutu(s*1.5-.03,s*1.5+.03,.08,.52,q*.17-.03,q*.17+.03,'ahsap_koyu'); sil(s*1.5,-.03,.03,q*.17,.06,.06,'koyu',24,'z').location=G((s*1.5,.06,q*.17))
    kutu(-1.55,1.55,.2,.23,-.2,.2,'ahsap_koyu')
def posetlik():
    kutu(-.10,.10,0,.02,-.07,.07,'metal'); 
    for s in(-1,1): kutu(s*.085-.006,s*.085+.006,0,.22,-.006,.006,'metal')
    for i in range(6): kutu(-.075,.075,.03+.0*i,.20,-.035+i*.011,-.029+i*.011,'beyaz',.002)
def poset():
    import bmesh
    V=[];F=[]; n,m=24,9
    for j in range(m):
        t=j/(m-1); r=.145*(1-.12*t)+.012*math.sin(t*9)
        for i in range(n):
            a=2*math.pi*i/n; k=2/3.2; c,q=math.cos(a),math.sin(a); rr=r*(1+.04*math.sin(5*a+t*6)*(.3+t))
            V.append((rr*1.25*abs(c)**k*(1 if c>0 else -1), -rr*.85*abs(q)**k*(1 if q>0 else -1), .30*t))
    for j in range(m-1):
        for i in range(n): F.append((j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i))
    F.append(tuple(range(n-1,-1,-1)))
    me=bpy.data.meshes.new('p'); me.from_pydata(V,[],F); o=bpy.data.objects.new('p',me); s.collection.objects.link(o)
    for p in me.polygons: p.use_smooth=True
    kayit(o,'beyaz')
    for q in(-1,1):
        pts=[(-.06,.28),(-.055,.36),(-.02,.41),(.02,.41),(.055,.36),(.06,.28)]
        for (a,b),(c,d_) in zip(pts,pts[1:]):
            L=math.hypot(c-a,d_-b); o=kutu(-.014,.014,0,L+.006,-.003,.003,'beyaz',0); o.location=G(((a+c)/2,(b+d_)/2,q*.10*(1-(b+d_)/2*.9+.1))); o.rotation_euler=(0,math.atan2(c-a,d_-b),0)
def suslu():
    # tezgâh üstü: çay bardağı + tabak
    sil(0,0,.008,0,.040,.050,'beyaz'); sil(0,.008,.035,0,.024,.025,'cay'); sil(0,.035,.058,0,.025,.017,'cay'); sil(0,.058,.085,0,.017,.025,'cay'); sil(0,.085,.098,0,.025,.028,'beyaz')
def sepet():
    w,d_,h=.16,.11,.13
    kutu(-w,w,0,.012,-d_,d_,'kirmizi',0)
    for q in(-1,1): kutu(q*w-.006,q*w+.006,0,h,-d_,d_,'kirmizi',0); kutu(-w,w,0,h,q*d_-.006,q*d_+.006,'kirmizi',0)
    kutu(-w-.012,w+.012,h-.012,h+.006,-d_-.012,d_+.012,'kirmizi',.003).scale=(1,1,1)
def bitki():
    sil(0,0,.30,0,.13,.18,'toprak')
    for i in range(22): a=i*2.4; r=.05+.012*i; kure(r*math.cos(a),.62+.035*i,r*math.sin(a),.12,'bitki',1.3,.35,.8,16)
    sil(0,.28,.8,0,.02,.015,'ahsap_koyu',12)
def tablet():
    kutu(-.17,.17,0,.018,-.12,.12,'koyu',.008); kutu(-.05,.05,-.04,0,-.10,-.06,'metal',.004)
def pos2():
    # büyük POS: sağ yanda kart yuvası (x=.135), üstte ekran
    kutu(-.12,.12,0,.055,-.22,.24,'koyu',.022); kutu(-.108,.108,.045,.070,-.205,.225,'mavi',.016)
    kutu(-.088,.088,.066,.075,-.185,-.055,'koyu',.006)
    for i in range(3):
        for j in range(4): kutu(-.085+i*.060,-.035+i*.060,.068,.084,-.020+j*.044,.014+j*.044,'beyaz',.006)
    for i,k in enumerate(('kirmizi','krem','yesil')): kutu(-.085+i*.060,-.035+i*.060,.068,.084,.160,.194,k,.006)
    kutu(.120,.132,.0,.085,-.24,.24,'koyu',.004); kutu(.146,.162,.0,.085,-.24,.24,'koyu',.004); kutu(.120,.162,.0,.030,-.24,.24,'koyu',.004)
    kutu(-.06,.06,.06,.095,-.26,-.215,'krem',.006)
for ad,f in(('bitki',bitki),('tablet',tablet),('pos2',pos2),('sepet',sepet),('yazarkasa',yazarkasa),('pos',pos),('cekmece',cekmece),('koli',koli),('araba',araba),('posetlik',posetlik),('poset',poset),('cay_bardagi',suslu)): model(ad,f)
