"""Dükkân: sabit sahne (ışık haritası Cycles ile pişirilir) + kasa eşyaları."""
import bpy, math, sys, os, numpy as np
MD,TX=sys.argv[1],sys.argv[2]; HIZLI=len(sys.argv)>3 and sys.argv[3]=='hizli'; LM=1024 if HIZLI else 2048  # 3. argüman 'hizli': önizleme ışığı; 4.: hepsi|oda|esya
bpy.ops.wm.read_factory_settings(use_empty=True)
# malzeme: (doku, döşeme metresi, renk)
M={'zemin':('zemin',1.7,(1,1,1)),'siva':('siva',2.0,(1,.97,.90)),'lambri':('ahsap',1.3,(.70,.64,.60)),'ahsap':('ahsap',1.1,(.92,.90,.88)),'ahsap_koyu':('ahsap',1.1,(.42,.36,.33)),
 'fayans':('fayans',.8,(1,1,1)),'yesil':(None,1,(.040,.135,.095)),'krem':(None,1,(.90,.85,.74)),'beyaz':(None,1,(.88,.90,.91)),'mavi':(None,1,(.018,.115,.36)),'metal':(None,1,(.62,.64,.66)),'koyu':(None,1,(.09,.09,.10)),
 'kirmizi':(None,1,(.45,.035,.025)),'mermer':(None,1,(.86,.83,.78)),'cuval':('siva',.5,(.72,.58,.38)),'bitki':(None,1,(.16,.36,.12)),'bitki_sap':(None,1,(.22,.30,.12)),'toprak':(None,1,(.66,.31,.18)),'toprak_koyu':(None,1,(.20,.12,.07)),'patates':(None,1,(.70,.52,.28)),'sogan':(None,1,(.66,.30,.14)),'tavan':(None,1,(.93,.90,.84)),'isik':(None,1,(1,.93,.78)),'cay':(None,1,(.4,.06,.01)),
 'karton':('karton',1,(1,1,1)),'yaprak':('yaprak',1,(1,1,1)),'kagit':(None,1,(.74,.58,.38)),'karton_ic':(None,1,(.62,.45,.27))}
KORU_UV={'karton','yaprak'}  # bu malzemelerde modelin kendi UV'si kalır (kutu izdüşümü yapılmaz)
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
def sil(x,y0,y1,z,r0,r1,k,seg=20,eks=None):
    bpy.ops.mesh.primitive_cone_add(vertices=seg,radius1=r0,radius2=r1,depth=y1-y0); o=bpy.context.object; o.location=G((x,(y0+y1)/2,z))
    if eks=='x': o.rotation_euler=(0,math.pi/2,0)
    if eks=='z': o.rotation_euler=(math.pi/2,0,0)
    for p in o.data.polygons: p.use_smooth=len(p.vertices)<5
    return kayit(o,k)
def kure(x,y,z,r,k,sx=1,sy=1,sz=1,seg=14):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg,ring_count=seg*2//3,radius=r); o=bpy.context.object; o.location=G((x,y,z)); o.scale=(sx,sz,sy)
    for p in o.data.polygons: p.use_smooth=True
    return kayit(o,k)

def tup(p0,p1,r,k,seg=6,kapak=False):
    """İki nokta arasında ince boru (tel, sap). Oyun koordinatı."""
    import mathutils
    a=mathutils.Vector(G(p0)); b=mathutils.Vector(G(p1)); d=b-a; L=d.length
    if L<1e-6: return None
    z=d.normalized(); x=z.orthogonal().normalized(); y=z.cross(x)
    V=[]; F=[]
    for q in(a,b):
        for i in range(seg): t=2*math.pi*i/seg; V.append(q+(x*math.cos(t)+y*math.sin(t))*r)
    for i in range(seg): F.append((i,(i+1)%seg,seg+(i+1)%seg,seg+i))
    if kapak: F.append(tuple(range(seg-1,-1,-1))); F.append(tuple(range(seg,2*seg)))
    me=bpy.data.meshes.new('t'); me.from_pydata([tuple(v) for v in V],[],F); o=bpy.data.objects.new('t',me); bpy.context.scene.collection.objects.link(o)
    for p in me.polygons: p.use_smooth=True
    return kayit(o,k)
def yol(pts,r,k,seg=6):
    for p,q in zip(pts,pts[1:]): tup(p,q,r,k,seg)
def yaprak(kok,yon,boy,en,egim,k,kivrim=.35,n=7):
    """Tek yaprak: oval, ortadan hafif katlanmış, ucuna doğru sarkan. kok: sap ucu, yon: yatay açı.
    UV: u boy boyunca (kök 0, uç 1), v en boyunca (.5 orta damar)."""
    V=[];F=[];UV=[]
    ca,sa=math.cos(yon),math.sin(yon)
    for i in range(n+1):
        t=i/n; w=en*math.sin(math.pi*min(1,t*1.08))**.8*(1-.15*t)
        # yaprak ekseni: önce eğimle yükselir, sonra sarkar
        ileri=boy*t; yuk=boy*(math.sin(egim)*t-kivrim*t*t)
        cx,cy,cz=kok[0]+ca*ileri*math.cos(egim*.5),kok[1]+yuk,kok[2]+sa*ileri*math.cos(egim*.5)
        for j,s_ in enumerate((-1,0,1)):
            kat=.22*w*(abs(s_))  # orta damardan yanlara hafif yükselen V
            px,pz=cx-sa*s_*w,cz+ca*s_*w
            V.append(G((px,cy+kat,pz))); UV.append((t,.5+.5*s_))
    for i in range(n):
        for j in range(2): a=i*3+j; F.append((a,a+1,a+4,a+3))
    me=bpy.data.meshes.new('y'); me.from_pydata(V,[],F); uvl=me.uv_layers.new(name='UVMap')
    for p in me.polygons:
        p.use_smooth=True
        for li in p.loop_indices: uvl.data[li].uv=UV[me.loops[li].vertex_index]
    o=bpy.data.objects.new('y',me); bpy.context.scene.collection.objects.link(o)
    md=o.modifiers.new('s','SOLIDIFY'); md.thickness=.004; md.offset=0
    return kayit(o,k)
def saksi_bitki(cx,y0,cz,tohum,boy=.9,adet=22,k='yaprak',kok_r=.09,sap_k='bitki_sap'):
    """Kauçuk bitkisi gibi: topraktan çıkan saplar, saplarda sırayla oval yapraklar."""
    import random; R=random.Random(tohum)
    sap=[]
    for i in range(3):
        a=i*2.1+R.random(); r=kok_r*.4
        p0=(cx+r*math.cos(a),y0,cz+r*math.sin(a)); h=boy*(.75+.25*R.random()); egik=.10+.06*R.random()
        p1=(p0[0]+math.cos(a)*egik,y0+h,p0[2]+math.sin(a)*egik); orta=(p0[0]+(p1[0]-p0[0])*.35+R.uniform(-.03,.03),y0+h*.5,p0[2]+(p1[2]-p0[2])*.35+R.uniform(-.03,.03)); yol([p0,orta,p1],.009,sap_k,6); sap.append((p0,p1))
    for i in range(adet):
        p0,p1=sap[i%3]; t=.18+.82*(i//3)/max(1,(adet-1)//3)
        kp=(p0[0]+(p1[0]-p0[0])*t,p0[1]+(p1[1]-p0[1])*t,p0[2]+(p1[2]-p0[2])*t)
        yon=i*2.4+R.uniform(-.3,.3); L=(.24+.10*R.random())*(1.15-.40*t)*boy/.9
        yaprak(kp,yon,L,L*.36,math.radians(R.uniform(20,55)),k,kivrim=R.uniform(.25,.45))
    # tepede küçük, dik yeni yaprak
    p0,p1=sap[0]; yaprak(p1,R.random()*6.28,.11*boy/.9,.03,math.radians(70),k,kivrim=.1)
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
        sil(cx,0,.34,cz,.15,.15,'toprak',18); sil(cx,.31,.37,cz,.18,.18,'toprak',18)
        sil(cx,.33,.345,cz,.165,.165,'koyu',18)
        saksi_bitki(cx,.34,cz,int(cx*10),boy=.62,adet=27,k='bitki',kok_r=.13,sap_k='bitki')
    kutu(.35,1.05,0,.05,z+.25,z+.6,'koyu')
    for s in(.37,1.03): kutu(s-.012,s+.012,0,1.0,z+.28,z+.31,'koyu'); kutu(s-.012,s+.012,0,.5,z+.55,z+.58,'koyu')
    for y,zz in((.30,z+.5),(.62,z+.38)): kutu(.38,1.02,y-.015,y,zz-.10,zz+.10,'koyu')
    for lx,lz in lambalar(Z0): sil(lx,H-.5,H,lz,.008,.008,'koyu',6); sil(lx,H-.68,H-.48,lz,.20,.05,'yesil',24); kure(lx,H-.66,lz,.07,'isik')
def lambalar(Z0): return [(x,zz) for zz in ((-1.2,-3.8) if Z0>-7 else (-1.2,-3.9,-6.6)) for x in(-2.2,0,2.2)]
def raf(zc):
    g=.75; x0=X0+.03; x1=X0+.52
    for s in(-1,1): kutu(x0,x1,0,1.72,zc+s*g-.02,zc+s*g+.02,'ahsap')
    kutu(x0,x0+.02,0,1.72,zc-g,zc+g,'krem',0); kutu(x0,x1,0,.13,zc-g,zc+g,'ahsap_koyu')
    for y in(.16,.66,1.16): kutu(x0,x1+.005,y-.03,y,zc-g,zc+g,'ahsap'); kutu(x1,x1+.018,y-.045,y+.018,zc-g+.02,zc+g-.02,'krem',.004)
    kutu(x0,x1+.03,1.70,1.75,zc-g-.03,zc+g+.03,'ahsap_koyu'); kutu(x1-.06,x1+.01,1.75,1.98,zc-g+.04,zc+g-.04,'yesil')
    # ayrıntı: yan dikmelerde koyu ön çıta, kademeli taç pervazı, süpürgelikte gölge boşluğu, raf altı destekleri
    for q in(-1,1): kutu(x1-.006,x1+.008,.13,1.70,zc+q*g-.026,zc+q*g+.026,'ahsap_koyu',.004)
    kutu(x0,x1+.045,1.675,1.70,zc-g-.045,zc+g+.045,'ahsap',.012)
    kutu(x1-.03,x1-.012,0,.02,zc-g+.02,zc+g-.02,'koyu',0)
    for y in(.16,.66,1.16):
        for q in(-1,1): kutu(x0+.04,x1-.04,y-.07,y-.03,zc+q*(g-.035)-.008,zc+q*(g-.035)+.008,'ahsap_koyu',.003)
def dolap(zc):
    g=1.05; x1=X1-.03; x0=X1-.72
    kutu(x1-.05,x1,0,1.95,zc-g,zc+g,'beyaz',0)
    for s in(-1,1): kutu(x0,x1,0,1.95,zc+s*g-.03,zc+s*g+.03,'beyaz',.02)
    kutu(x0-.02,x1,0,.28,zc-g,zc+g,'beyaz',.02); kutu(x0-.025,x0-.01,.05,.2,zc-g+.1,zc+g-.1,'koyu'); kutu(x0-.02,x1,1.72,1.95,zc-g-.03,zc+g+.03,'mavi',.02)
    for y in(.33,.82,1.29): kutu(x0+.06 if y>.4 else x0,x1,y-.025,y,zc-g,zc+g,'metal'); kutu(x0+.045 if y>.4 else x0-.02,x0+.06 if y>.4 else x0-.005,y-.04,y+.018,zc-g+.03,zc+g-.03,'beyaz',.004)
    # ayrıntı: başlık altında ışık şeridi, alt ızgara çıtaları, yan kenarlarda metal pervaz
    kutu(x0+.02,x0+.06,1.705,1.718,zc-g+.06,zc+g-.06,'isik',0)
    for i in range(5): yy=.075+i*.028; kutu(x0-.028,x0-.022,yy,yy+.010,zc-g+.12,zc+g-.12,'metal',.002)
    for q in(-1,1): kutu(x0-.012,x0+.004,.28,1.72,zc+q*g-.034,zc+q*g+.034,'metal',.006)
def ekmek():
    zc,g=-4.1,.62; x0=X1-.60; x1=X1-.03
    for s in(-1,1): kutu(x0,x1,0,1.72,zc+s*g-.025,zc+s*g+.025,'ahsap')
    kutu(x1-.02,x1,0,1.72,zc-g,zc+g,'krem',0); kutu(x0,x1,0,.34,zc-g,zc+g,'ahsap'); kutu(x0-.03,x1,1.70,1.76,zc-g-.04,zc+g+.04,'ahsap_koyu'); kutu(x0-.01,x0+.05,1.76,1.98,zc-g+.04,zc+g-.04,'kirmizi')
    for y in(.46,1.02): kutu(x0,x1,y-.03,y,zc-g,zc+g,'ahsap'); kutu(x0-.018,x0,y-.045,y+.05,zc-g+.03,zc+g-.03,'ahsap_koyu',.004)
    # ayrıntı: raflarda ekmek tutan pirinç çubuk, üstte kademeli pervaz, yan dikmelerde koyu çıta
    for y in(.46,1.02):
        L=2*g-.10; sil(x0-.035,y+.085-L/2,y+.085+L/2,zc,.006,.006,'metal',10,'z')
        for zz in(zc-g+.05,zc+g-.05): kutu(x0-.040,x0-.030,y+.04,y+.09,zz-.006,zz+.006,'metal',.002)
    kutu(x0-.045,x1,1.675,1.70,zc-g-.055,zc+g+.055,'ahsap',.012)
    for q in(-1,1): kutu(x0-.008,x0+.006,.34,1.70,zc+q*g-.03,zc+q*g+.03,'ahsap_koyu',.004)
def birles(ad,objs):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active=objs[0]; bpy.ops.object.convert(target='MESH'); bpy.ops.object.transform_apply(location=True,rotation=True,scale=True); bpy.ops.object.join()
    o=bpy.context.object; o.name=o.data.name=ad
    m=o.data
    eski=[tuple(l.uv) for l in m.uv_layers['UVMap'].data] if 'UVMap' in m.uv_layers else None
    while m.uv_layers: m.uv_layers.remove(m.uv_layers[0])
    uv=m.uv_layers.new(name='UVMap').data
    for p in m.polygons:
        mad=m.materials[p.material_index].name
        if mad in KORU_UV and eski:
            for li in p.loop_indices: uv[li].uv=eski[li]
            continue
        s=M[mad][1]; n=[abs(c) for c in p.normal]; e=n.index(max(n))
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
if SADE in('hepsi','oda'):
    for ad,Z0 in(('oda_a',-6),('oda_b',-8.6)):
        gr.clear(); grup='dukkan'; oda(Z0); d=birles(ad,gr['dukkan']); dis_at(d,Z0); isik_uv(d,.0012)
        L=isiklar(Z0,False); pisir(d,ad,LM); ver(d,ad)
        for l in L: bpy.data.objects.remove(l)
        if ad=='oda_a': bpy.data.objects.remove(d)
# mobilya: büyük odanın ışığında, birim birim ('oda' seçeneği yalnız odaları pişirir)
if SADE=='hepsi':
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
def dortgen(P,UV,k):
    """Oyun koordinatında tek dörtgen yüz, kendi UV'siyle."""
    me=bpy.data.meshes.new('q'); me.from_pydata([G(p) for p in P],[],[(0,1,2,3)]); u=me.uv_layers.new(name='UVMap')
    for li,l in enumerate(me.loops): u.data[li].uv=UV[l.vertex_index]
    o=bpy.data.objects.new('q',me); bpy.context.scene.collection.objects.link(o); return kayit(o,k)
def koli():
    """Oluklu mukavva koli: dış yüz kartonu (ok baskılı), iç yüz düz, kenarlarda mukavva kalınlığı."""
    w,h,d_=.19,.22,.15; t=.007
    # dış yanlar: dokunun üst yarısı (v .5..1 Godot'ta üst yarı = Blender v 1..0.5)
    def yan(P,gen):
        dortgen(P,[(0,1),(gen,1),(gen,.5),(0,.5)],'karton')
    yan([(-w,h,d_),(w,h,d_),(w,0,d_),(-w,0,d_)],1)            # ön
    yan([(w,h,-d_),(-w,h,-d_),(-w,0,-d_),(w,0,-d_)],1)        # arka
    yan([(w,h,d_),(w,h,-d_),(w,0,-d_),(w,0,d_)],.8)           # sağ
    yan([(-w,h,-d_),(-w,h,d_),(-w,0,d_),(-w,0,-d_)],.8)       # sol
    dortgen([(-w,0,d_),(w,0,d_),(w,0,-d_),(-w,0,-d_)],[(0,.5),(1,.5),(1,.0),(0,.0)],'karton')  # alt
    # iç: biraz koyu, düz (dış yüzün 1,5 mm içinde)
    e=.0015
    kutu(-w+e,w-e,e,t,-d_+e,d_-e,'karton_ic',0)
    kutu(-w+e,w-e,0,h-.002,d_-t,d_-e,'karton_ic',0); kutu(-w+e,w-e,0,h-.002,-d_+e,-d_+t,'karton_ic',0)
    kutu(w-t,w-e,0,h-.002,-d_+e,d_-e,'karton_ic',0); kutu(-w+e,-w+t,0,h-.002,-d_+e,d_-e,'karton_ic',0)
    # üst kenar: mukavva kesiti
    kutu(-w,w,h-.002,h,d_-t,d_,'kagit',0); kutu(-w,w,h-.002,h,-d_,-d_+t,'kagit',0)
    kutu(w-t,w,h-.002,h,-d_,d_,'kagit',0); kutu(-w,-w+t,h-.002,h,-d_,d_,'kagit',0)
def araba():
    kutu(-1.62,1.62,.52,.56,-.22,.22,'ahsap',.01); kutu(-1.62,1.62,.44,.52,.20,.22,'yesil',.006)
    for s in(-1,1):
        for q in(-1,1): kutu(s*1.5-.03,s*1.5+.03,.08,.52,q*.17-.03,q*.17+.03,'ahsap_koyu'); sil(s*1.5,-.03,.03,q*.17,.06,.06,'koyu',14,'z').location=G((s*1.5,.06,q*.17))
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
    """Delikli plastik market sepeti, iki siyah sap. Ölçüler eskisiyle aynı."""
    w0,d0,w1,d1,h=.15,.10,.16,.11,.13; t=.008
    kutu(-w0,w0,0,.012,-d0,d0,'kirmizi',.003)
    def ara(a,b,u): return a+(b-a)*u
    # alt ve üst kuşak dolu, aradaki duvar dikey çubuklar (delikler arada kalır)
    for y0,y1 in((0,.035),(.105,.13)):
        u0,u1=y0/h,y1/h
        for q in(-1,1):
            kutu(-ara(w0,w1,u1),ara(w0,w1,u1),y0,y1,q*ara(d0,d1,u1)-t/2,q*ara(d0,d1,u1)+t/2,'kirmizi',0)
            kutu(q*ara(w0,w1,u1)-t/2,q*ara(w0,w1,u1)+t/2,y0,y1,-ara(d0,d1,u1),ara(d0,d1,u1),'kirmizi',0)
    um=.07/h; wm,dm=ara(w0,w1,um),ara(d0,d1,um)
    for q in(-1,1):
        n=13
        for i in range(n+1):
            x=-wm+2*wm*i/n; kutu(x-.0045,x+.0045,.035,.105,q*dm-t/2,q*dm+t/2,'kirmizi',0)
        n=9
        for i in range(n+1):
            zz=-dm+2*dm*i/n; kutu(q*wm-t/2,q*wm+t/2,.035,.105,zz-.0045,zz+.0045,'kirmizi',0)
    # üst kenar: dışa kıvrık dudak
    for q in(-1,1):  # dışa kıvrık dudak (çerçeve, içi açık)
        kutu(-w1-.008,w1+.008,h-.006,h+.004,q*d1-.008,q*d1+.008,'kirmizi',.003)
        kutu(q*w1-.008,q*w1+.008,h-.006,h+.004,-d1-.008,d1+.008,'kirmizi',.003)
    # saplar: iki uzun kenardan kalkıp ortada buluşan kemer
    for q in(-1,1):
        P=[]
        for i in range(25):
            a=math.pi*i/24; x=-.105*math.cos(a); y=h+.005+.12*math.sin(a); zz=q*(d1-.005-(d1-.012)*math.sin(a)*.92)
            P.append((x,y,zz))
        yol(P,.0075,'koyu',8)

def bitki():
    """Saksıda kauçuk bitkisi: pişmiş toprak saksı, toprak, saplar ve dokulu oval yapraklar."""
    sil(0,0,.26,0,.13,.17,'toprak',32); sil(0,.24,.31,0,.185,.185,'toprak',32); sil(0,.29,.30,0,.165,.165,'toprak_koyu',32)
    sil(0,-.001,.012,0,.15,.15,'toprak',32)
    saksi_bitki(0,.30,0,7,boy=1.0,adet=36)
def market_araba():
    """Tel market arabası: tel sepet, kırmızı plastik tutamak, alt raf, dört tekerlek. Eski kutu arabayla aynı ölçüler."""
    r=.0042; m='metal'
    zb0,zb1,zt0,zt1=-.20,.30,-.22,.33; yb,yt=.50,.77
    def wb(z): return .185 if z<.1 else .185-(z-.1)*.10
    def wt(z): return .205 if z<.1 else .205-(z-.1)*.08
    # çerçeveler: alt, orta, üst
    for y,z0,z1,fw,rr in((yb,zb0,zb1,wb,r),(.64,-.21,.315,lambda z:(wb(z)+wt(z))/2,r),(yt,zt0,zt1,wt,.007)):
        P=[(-fw(z0),y,z0),(fw(z0),y,z0),(fw(.1),y,.1),(fw(z1),y,z1),(-fw(z1),y,z1),(-fw(.1),y,.1),(-fw(z0),y,z0)]
        yol(P,rr,m,6)
    # yan teller (dikey)
    n=14
    for i in range(n+1):
        u=i/n; zb=zb0+(zb1-zb0)*u; zt=zt0+(zt1-zt0)*u
        for q in(-1,1): tup((q*wb(zb),yb,zb),(q*wt(zt),yt,zt),r,m,5)
    # ön ve arka panel
    for zb,zt in((zb1,zt1),(zb0,zt0)):
        n=9
        for i in range(n+1):
            u=-1+2*i/n; tup((u*wb(zb),yb,zb),(u*wt(zt),yt,zt),r,m,5)
    # taban ızgarası
    for i in range(1,8):
        x=-.17+.34*i/8; tup((x,yb,zb0),(x*((wb(zb1))/.185),yb,zb1),r,m,5)
    for i in range(1,10):
        zz=zb0+(zb1-zb0)*i/10; tup((-wb(zz),yb,zz),(wb(zz),yb,zz),r,m,5)
    # tutamak kolları ve kırmızı tutamak
    for q in(-1,1): yol([(q*wt(zt0),yt,zt0),(q*.21,.83,-.25),(q*.215,.86,-.262)],.008,m,8)
    tup((-.235,.86,-.262),(.235,.86,-.262),.017,'kirmizi',14,True)
    # şasi: arka dikmeler, alt çerçeve, alt raf
    yf=.10
    for q in(-1,1):
        yol([(q*.17,yb,zb0+.01),(q*.17,yf,-.17)],.009,m,8)
        yol([(q*.13,yb,zb1-.03),(q*.15,yf,.26)],.007,m,8)
        tup((q*.17,yf,-.17),(q*.15,yf,.26),.009,m,8)
    tup((-.17,yf,-.17),(.17,yf,-.17),.009,m,8); tup((-.15,yf,.26),(.15,yf,.26),.009,m,8)
    for i in range(1,8):
        u=i/8; tup((-.17+(.02)*u*0-.0,yf+.012,-.17+.43*u),(.17,yf+.012,-.17+.43*u),r,m,5)
    # tekerlekler: çatal + teker
    for x,zz in((-.17,-.17),(.17,-.17),(-.15,.26),(.15,.26)):
        kutu(x-.018,x+.018,.055,yf,zz-.012,zz+.012,'metal',.003)
        for q in(-1,1): kutu(x+q*.017-.003,x+q*.017+.003,.035,.06,zz-.022,zz+.008,'metal',0)
        sil(x,-.0125,.0125,.035,.035,.035,'koyu',16,'x').location=G((x,.035,zz-.008))
    # ön köşelerde kırmızı plastik koruma
    for q in(-1,1): kutu(q*wt(zt1)-.012,q*wt(zt1)+.012,yt-.03,yt+.012,zt1-.012,zt1+.012,'kirmizi',.006)
def koli_kapak():
    """Kolinin üst kapakları ve koli bandı (raf.gd açılış animasyonu bu düğümü taşır)."""
    w,d_,y=.195,.155,.222
    dortgen([(-w,y+.006,-d_),(w,y+.006,-d_),(w,y+.006,d_),(-w,y+.006,d_)],[(0,.5),(1,.5),(1,0),(0,0)],'karton')
    kutu(-w,w,y-.006,y+.0055,-d_,d_,'karton_ic',0)
def kesekagidi():
    """Kesekâğıdı: hafif şişkin kâğıt torba, ağzı dışa kıvrık. Merkez orijinde, yükseklik .15."""
    import bmesh
    V=[];F=[]; n,m_=24,10; w,d_,h=.08,.055,.15
    for j in range(m_):
        t=j/(m_-1); sis=1+.10*math.sin(math.pi*min(1,t*1.1))
        if j==m_-1: sis*=1.08
        for i in range(n):
            a=2*math.pi*i/n; c,q=math.cos(a),math.sin(a); k=.35
            x=w*sis*(abs(c)**k)*(1 if c>=0 else -1); zz=d_*sis*(abs(q)**k)*(1 if q>=0 else -1)
            kr=1+.03*math.sin(i*2.7+j*1.9)*(t>.15)  # buruşukluk
            V.append(G((x*kr,-h/2+h*t,zz*kr)))
    for j in range(m_-1):
        for i in range(n): F.append((j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i))
    F.append(tuple(range(n-1,-1,-1)))
    me=bpy.data.meshes.new('k'); me.from_pydata(V,[],F); o=bpy.data.objects.new('k',me); s.collection.objects.link(o)
    for p in me.polygons: p.use_smooth=True
    md=o.modifiers.new('s','SOLIDIFY'); md.thickness=.003
    kayit(o,'kagit')

def tablet():
    kutu(-.17,.17,0,.018,-.12,.12,'koyu',.008); kutu(-.05,.05,-.04,0,-.10,-.06,'metal',.004)
    kutu(-.155,.155,.017,.0195,-.105,.105,'mavi',0); kutu(-.003,.003,.017,.0192,-.115,-.109,'metal',0)
def pos2():
    # büyük POS: sağ yanda kart yuvası (x=.135), üstte ekran
    kutu(-.12,.12,0,.055,-.22,.24,'koyu',.022); kutu(-.108,.108,.045,.070,-.205,.225,'mavi',.016)
    kutu(-.088,.088,.066,.075,-.185,-.055,'koyu',.006)
    for i in range(3):
        for j in range(4): kutu(-.085+i*.060,-.035+i*.060,.068,.084,-.020+j*.044,.014+j*.044,'beyaz',.006)
    for i,k in enumerate(('kirmizi','krem','yesil')): kutu(-.085+i*.060,-.035+i*.060,.068,.084,.160,.194,k,.006)
    kutu(.120,.132,.0,.085,-.24,.24,'koyu',.004); kutu(.146,.162,.0,.085,-.24,.24,'koyu',.004); kutu(.120,.162,.0,.030,-.24,.24,'koyu',.004)
    kutu(-.06,.06,.06,.095,-.26,-.215,'krem',.006)
for ad,f in(('bitki',bitki),('market_araba',market_araba),('koli_kapak',koli_kapak),('kesekagidi',kesekagidi),('tablet',tablet),('pos2',pos2),('sepet',sepet),('yazarkasa',yazarkasa),('pos',pos),('cekmece',cekmece),('koli',koli),('araba',araba),('posetlik',posetlik),('poset',poset),('cay_bardagi',suslu)): model(ad,f)
