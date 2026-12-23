"""Mahalleli karakterleri: yumuşak gövde (SDF) -> Blender'da sadeleştirme, AO, iskelet -> GLB.
Renkler 16'lık paletten gelir (UV.x), oyunda her müşteriye ayrı palet verilir."""
import bpy, math, sys, os, numpy as np
from skimage.measure import marching_cubes
OUT=sys.argv[1]; os.makedirs(OUT,exist_ok=True); SADECE=sys.argv[2:] 
TEN,SAC,UST,ALT,AYAK,GAK,GKO,DUDAK,AKS,BEYAZ,UST2,KAS,GOZLUK,TABAN=range(14)
K={'kalca':((0,.80,0),(0,.92,0),None),'govde':((0,.92,0),(0,1.20,0),'kalca'),'kafa':((0,1.22,0),(0,1.50,0),'govde')}
for s,n in((1,'L'),(-1,'R')):
    K[f'kol_{n}']=((s*.165,1.155,0),(s*.215,.93,0),'govde'); K[f'onkol_{n}']=((s*.215,.93,0),(s*.24,.70,.02),f'kol_{n}')
    K[f'bacak_{n}']=((s*.075,.80,0),(s*.08,.44,.005),'kalca'); K[f'baldir_{n}']=((s*.08,.44,.005),(s*.083,.06,-.01),f'bacak_{n}')
A=np.array
def ell(P,c,r):
    q=(P-A(c))/A(r); k=np.linalg.norm(q,axis=-1); return (k-1)*min(r)
def kap(P,a,b,ra,rb):
    a,b=A(a,float),A(b,float); d=b-a; t=np.clip(((P-a)@d)/(d@d),0,1); return np.linalg.norm(P-a-t[...,None]*d,axis=-1)-(ra+(rb-ra)*t)
def smin(k,*ds):
    r=ds[0]
    for d in ds[1:]:
        h=np.clip(.5+.5*(d-r)/k,0,1); r=d*(1-h)+r*h-k*h*(1-h)
    return r
parca=[]
def yuzey(f,lo,hi,adim,renk,kemik,oran=.25,hedef=None,yum=2):
    """hedef: bu parçanın üçgen bütçesi (oyunda telefon yorulmasın diye her parça sayılı)."""
    lo,hi=A(lo,float),A(hi,float); n=np.ceil((hi-lo)/adim).astype(int)+1
    g=np.stack(np.meshgrid(*[lo[i]+np.arange(n[i])*adim for i in range(3)],indexing='ij'),-1)
    V,F,_,_=marching_cubes(f(g).astype('f4'),0.0); V=V*adim+lo
    m=bpy.data.meshes.new('p'); m.from_pydata([(x,-z,y) for x,y,z in V],[],[tuple(int(i) for i in t) for t in F]); o=bpy.data.objects.new('p',m); bpy.context.collection.objects.link(o)
    md=o.modifiers.new('s','SMOOTH'); md.factor=.5; md.iterations=yum
    md=o.modifiers.new('d','DECIMATE'); md.ratio=min(1.0,hedef/max(1,len(F))) if hedef else oran*.55; md.use_symmetry=bool(abs(lo[0]+hi[0])<1e-6); md.symmetry_axis='X'
    ekle(o,renk,kemik); return o
def ekle(o,renk,kemik):
    o['renk']=renk; o['kemik']=','.join([kemik] if isinstance(kemik,str) else kemik); parca.append(o)
def kure(c,r,renk,kemik='kafa',seg=10,rot=0):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg,ring_count=max(5,seg*2//3)); o=bpy.context.object
    o.scale=(r[0],r[2],r[1]); o.location=(c[0],-c[2],c[1]); o.rotation_euler=(0,rot,0); ekle(o,renk,kemik); return o
def tup(pts,r,renk,kemik='kafa',seg=6):
    c=bpy.data.curves.new('t','CURVE'); c.dimensions='3D'; c.bevel_depth=1; c.bevel_resolution=1; c.use_fill_caps=True; s=c.splines.new('POLY'); s.points.add(len(pts)-1)
    for p,q,i in zip(s.points,pts,range(99)): p.co=(q[0],-q[2],q[1],1); p.radius=r[i] if isinstance(r,(list,tuple)) else r
    o=bpy.data.objects.new('t',c); bpy.context.collection.objects.link(o); ekle(o,renk,kemik); return o
def karakter(ad,gogus=1,gobek=1,kalca=1,kol='uzun',alt='pantolon',sac='kisa',biyik=0,gozluk=0,sapka='',basortu=0,ceket=0,canta=0,sakal=0,kadin=0,onluk=0):
    global parca; parca=[]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    g,b,kl=gogus,gobek,kalca
    import importlib.util as _iu
    _sp=_iu.spec_from_file_location('renkler',os.path.join(os.path.dirname(os.path.abspath(__file__)),'renkler.py')); _R=_iu.module_from_spec(_sp); _sp.loader.exec_module(_R)
    _h=_R.P.get(ad,_R.P['mert'])[AYAK].lstrip('#'); spor=sum(int(_h[i:i+2],16) for i in(0,2,4))/765>.5   # açık renkli ayakkabı: spor ayakkabı (bağcıklı)
    def giysi_detay():
        """Üst giysi: etek ucu bandı, yaka, kol ağzı. Hepsi ince parçalar, üçgen bütçesi küçük."""
        hy=.797 if not ceket else .701
        def bant(P):
            q=P*A([1,1,1.28]); y0,y1=(.88,.81) if not ceket else (.81,.73)
            et=kap(q,(0,y0,.01),(0,y1,0),.143*max(b,kl*.97)+.007,.150*max(b*.97,kl)+.007)
            return np.maximum(et,np.abs(P[...,1]-hy)-.0105)
        yuzey(bant,(-.3,hy-.03,-.24),(.3,hy+.03,.26),.0065,UST2,['kalca','govde'],hedef=300)
        if not basortu and not onluk and not ceket:
            if kol!='uzun':   # gömlek yakası: boyun bandı + iki sivri kanat
                def ucgen(px,py,a,b_,c):
                    """2B üçgen uzaklığı (x-y düzleminde)."""
                    import numpy as _n
                    P2=_n.stack([px,py],-1); V=[_n.array(a),_n.array(b_),_n.array(c)]; d=_n.full(px.shape,9.0)
                    for k in range(3):
                        e=V[(k+1)%3]-V[k]; w=P2-V[k]; h=_n.clip((w@e)/(e@e),0,1); q=w-h[...,None]*e; d=_n.minimum(d,_n.linalg.norm(q,axis=-1))
                    ins=_n.ones(px.shape,bool)
                    for k in range(3):
                        e=V[(k+1)%3]-V[k]; w=P2-V[k]; ins&=(e[0]*w[...,1]-e[1]*w[...,0])>=0
                    return _n.where(ins,-d,d)
                def yaka(P):
                    d=np.maximum(np.abs(ell(P,(0,1.190,-.004),(.068,.020,.062)))-.0055,np.abs(P[...,1]-1.190)-.014)
                    d=np.maximum(d,-np.maximum(np.abs(P[...,0])-.019,.02-P[...,2]))
                    for sg in(1,-1):
                        t2=ucgen(P[...,0]*sg,P[...,1],(.058,1.196),(.013,1.200),(.050,1.150))-.004
                        zc=.066*g+.010+(1.20-P[...,1])*.42
                        d=np.minimum(d,np.maximum(t2,np.abs(P[...,2]-zc)-.0045))
                    return d
                yuzey(yaka,(-.12,1.12,-.1),(.12,1.23,.14),.0035,UST,['govde','kafa'],hedef=380)
            else:             # kazak: örgü boyun
                yuzey(lambda P:np.maximum(np.abs(ell(P,(0,1.188,-.004),(.071,.017,.065)))-.0065,np.abs(P[...,1]-1.186)-.011),(-.11,1.17,-.1),(.11,1.23,.1),.0045,UST2,['govde','kafa'],hedef=240)
        for sg,nn in((1,'L'),(-1,'R')):
            if kol=='uzun': yuzey(lambda P:kap(P,(sg*.2362,.768,.0174),(sg*.2384,.746,.018),.0468,.0468),(sg*.237-.07,.69,-.06),(sg*.237+.07,.83,.09),.0045,UST2,f'onkol_{nn}',hedef=160)
            else: yuzey(lambda P:kap(P,(sg*.2125,.953,0),(sg*.2150,.931,0),.0518,.0518),(sg*.213-.07,.87,-.07),(sg*.213+.07,1.01,.07),.0045,UST2,[f'kol_{nn}',f'onkol_{nn}'],hedef=160)
    def alt_detay(kis):
        """Paça (pantolon) ya da şort ağzı: hafif kalın kıvrım."""
        for sg,nn in((1,'L'),(-1,'R')):
            if kis: yuzey(lambda P:np.maximum(kap(P,(sg*.0875,.468,.005),(sg*.088,.442,.005),.0815,.0815),.43-P[...,1]),(sg*.088-.1,.42,-.1),(sg*.088+.1,.5,.1),.005,ALT,f'bacak_{nn}',hedef=200)
            else: yuzey(lambda P:np.maximum(kap(P,(sg*.083,.118,-.008),(sg*.083,.086,-.008),.0628,.0628),.077-P[...,1]),(sg*.083-.08,.06,-.08),(sg*.083+.08,.15,.08),.005,ALT,f'baldir_{nn}',hedef=200)
    def ayakkabi(sg,nn):
        """Kalın taban; açık renkli ayakkabıda bağcık."""
        ayak=lambda P: smin(.03,ell(P,(sg*.086,.045,.045),(.048,.042,.085)),ell(P,(sg*.083,.055,-.02),(.043,.055,.052)))
        yuzey(lambda P:np.maximum(np.maximum(ayak(P)-.004,P[...,1]-.021),-P[...,1]-.0005),(sg*.085-.08,-.02,-.12),(sg*.085+.08,.05,.18),.0045,TABAN,f'baldir_{nn}',hedef=240)
        if spor:
            for zz,yy in((.052,.0885),(.070,.0868),(.088,.0835)):
                tup([(sg*.086-.019,yy-.002,zz),(sg*.086,yy+.0015,zz+.004),(sg*.086+.019,yy-.002,zz)],.0034,BEYAZ,f'baldir_{nn}')
    def yuz_detay():
        """Üst göz kapağı ve burun delikleri."""
        for sg in(1,-1):
            tup([(sg*.046+.0262*math.cos(a),1.3955+.0288*math.sin(a),.1085+.0068*math.sin(a)) for a in np.linspace(math.radians(165),math.radians(15),7)],[.0026,.0042,.0050,.0052,.0050,.0042,.0026],TEN)
            kure((sg*.0088,1.3465,.1355),(.0046,.0030,.0034),GKO,seg=8)
    # --- üst giysi
    def ust(P):
        d=smin(.07, ell(P,(0,1.07,0),(.165*g,.155,.112*g)), ell(P,(0,.92,.018*b),(.145*b,.14,.112*b)))
        if kadin: d=smin(.04,d,ell(P,(.06,1.07,.07),(.062,.06,.055)),ell(P,(-.06,1.07,.07),(.062,.06,.055)))
        d=smin(.03,d,kap(P,(0,1.14,0),(0,1.215,-.005),.075,.056))
        et=kap(P,(0,.86,.01*b),(0,.80 if not ceket else .74,.0),.148*max(b,kl*.97),.155*max(b*.97,kl))
        q=P*A([1,1,1.28]); et=kap(q,(0,.88,.01),(0,.81 if not ceket else .73,0),.143*max(b,kl*.97),.150*max(b*.97,kl))
        d=smin(.03,d,et); d=np.maximum(d,(.785 if not ceket else .69)-P[...,1])
        for s in(1,-1):
            om=(s*(.140+.02*(g-1)),1.135,0); d=smin(.045,d,kap(P,om,(s*.215,.93,0),.058,.048))
            if kol=='uzun': d=smin(.012,d,kap(P,(s*.215,.93,0),(s*.238,.745,.018),.047,.043))
        return d
    yuzey(ust,(-.36,.66,-.24),(.36,1.30,.26),.0105,UST,['govde','kalca','kol_L','kol_R','onkol_L','onkol_R'],hedef=2300,yum=3)
    giysi_detay()
    # --- alt
    if alt=='etek':
        yuzey(lambda P: np.maximum(np.maximum(kap(P*A([1,1,1.15]),(0,.86,0),(0,.14,0),.132*kl,.20*kl), .13-P[...,1]), P[...,1]-.80),(-.3,.1,-.25),(.3,.95,.25),.014,ALT,['kalca','bacak_L','bacak_R','baldir_L','baldir_R'],hedef=1300,yum=3)
        by=.16
    else:
        kis=alt=='sort'
        def alt_(P):
            d=ell(P,(0,.80,0),(.140*kl,.115,.108*kl))
            for s in(1,-1):
                d=smin(.03 if not kis else .012,d,kap(P,(s*.072,.78,0),(s*(.08 if not kis else .088),.44,.005),.080*kl**.5 if not kis else .070,.066 if not kis else .076))
                if not kis: d=smin(.015,d,kap(P,(s*.08,.44,.005),(s*.083,.085,-.008),.064,.058))
            return np.maximum(d,(.075 if not kis else .43)-P[...,1])
        yuzey(alt_,(-.26,.03,-.18),(.26,.95,.18),.0115,ALT,['kalca','bacak_L','bacak_R','baldir_L','baldir_R'],hedef=1500,yum=3)
        alt_detay(kis)
        by=.43 if kis else 0
    for s,n in((1,'L'),(-1,'R')):
        if by: yuzey(lambda P:kap(P,(s*.08,.47,.005),(s*.083,.06,-.008),.047,.034),(s*.08-.07,.02,-.08),(s*.08+.07,.54,.08),.014,TEN,[f'baldir_{n}',f'bacak_{n}'],hedef=320)
        yuzey(lambda P:np.maximum(smin(.03,ell(P,(s*.086,.045,.045),(.048,.042,.085)),ell(P,(s*.083,.055,-.02),(.043,.055,.052))),-P[...,1]+.002),(s*.085-.08,-.02,-.11),(s*.085+.08,.14,.17),.0085,AYAK,f'baldir_{n}',hedef=340,yum=3)
        ayakkabi(s,n)
        el=(s*.243,.675,.03)
        if kol!='uzun': yuzey(lambda P:kap(P,(s*.213,.94,0),(s*.238,.73,.018),.037,.029),(s*.22-.08,.68,-.07),(s*.22+.08,1.0,.08),.012,TEN,[f'onkol_{n}',f'kol_{n}'],hedef=300)
        def elf(P):
            d=smin(.012,ell(P,el,(.027,.038,.036)),kap(P,(s*.239,.735,.018),el,.026,.028))
            for i in range(4): d=smin(.007,d,kap(P,(s*.246,.66,.008+i*.015),(s*.240,.618+.004*abs(i-1.5),.014+i*.014),.0105,.009))
            return smin(.01,d,kap(P,(s*.235,.69,.05),(s*.222,.645,.068),.012,.010))
        yuzey(elf,(s*.24-.06,.59,-.04),(s*.24+.06,.78,.10),.0048,TEN,f'onkol_{n}',hedef=520)
    # --- kafa
    def kafa(P):
        d=smin(.05, ell(P,(0,1.415,-.005),(.122,.128,.128)), ell(P,(0,1.335,.022),(.096,.080,.092)))
        d=smin(.03,d,ell(P,(.055,1.345,.065),(.042,.036,.038)),ell(P,(-.055,1.345,.065),(.042,.036,.038)))
        d=smin(.02,d,kap(P,(0,1.385,.112),(0,1.352,.138),.013,.021))
        for s in(1,-1): d=smin(.012,d,ell(P,(s*.124,1.375,-.008),(.016,.036,.026)))
        return smin(.03,d,kap(P,(0,1.17,-.01),(0,1.30,-.005),.052,.050))
    yuzey(kafa,(-.18,1.12,-.18),(.18,1.58,.2),.0065,TEN,['kafa'],hedef=2800,yum=3)
    yuz_detay()
    for s in(1,-1):
        kure((s*.046,1.395,.106),(.0235,.028,.016),GAK,seg=14); kure((s*.0445,1.395,.1165),(.0150,.0185,.0085),GKO,seg=12); kure((s*.0445+.005,1.402,.1245),(.0042,.0048,.0025),BEYAZ,seg=6)
        tup([(s*.024,1.443,.1205),(s*.047,1.450,.1165),(s*.073,1.438,.097)],[.0045,.0062,.003],KAS)
        if kadin: tup([(s*.022,1.410,.117),(s*.046,1.424,.1175),(s*.071,1.407,.104)],[.002,.0036,.003],GKO)
    tup([(-.036,1.321,.101),(-.018,1.308,.112),(0,1.304,.115),(.018,1.308,.112),(.036,1.321,.101)],[.0025,.0055 if kadin else .0042,.006 if kadin else .0045,.0055 if kadin else .0042,.0025],DUDAK)
    if biyik: tup([(-.048,1.318,.098),(-.024,1.332,.118),(0,1.334,.124),(.024,1.332,.118),(.048,1.318,.098)],[.005,.0125,.011,.0125,.005],SAC)
    kafat=lambda P,i: smin(.05, ell(P,(0,1.415,-.005),(.122+i,.128+i,.128+i)), ell(P,(0,1.335,.022),(.096+i,.080+i,.092+i)))
    yuzb=lambda P,y=.0: ell(P,(0,1.345+y,.150),(.100,.105,.105))
    if sakal: yuzey(lambda P:np.maximum(np.maximum(kafat(P,.009),P[...,1]-1.335),np.maximum(.0-P[...,2],-ell(P,(0,1.315,.125),(.036,.018,.04)))),(-.15,1.22,-.05),(.15,1.36,.16),.007,SAC,'kafa',hedef=900,yum=3)
    if basortu:
        def ort(P):
            d=smin(.05,kafat(P,.020),kap(P,(0,1.30,-.02),(0,1.15,-.02),.10,.135)); d=smin(.04,d,ell(P,(0,1.17,.05),(.12,.055,.085)))
            return np.maximum(np.maximum(d,-ell(P,(0,1.365,.160),(.092,.098,.115))),1.125-P[...,1])
        yuzey(ort,(-.22,1.08,-.22),(.22,1.6,.22),.0085,AKS,['kafa','govde'],hedef=2200,yum=3)
        kure((0,1.215,.118),(.026,.022,.02),AKS,'govde')
    elif sac=='kel':
        yuzey(lambda P:np.maximum(np.maximum(kafat(P,.010),P[...,1]-1.415),np.maximum(P[...,2]-.025,1.325-P[...,1])),(-.16,1.28,-.17),(.16,1.45,.06),.0075,SAC,'kafa',hedef=700,yum=3)
    else:
        def sacf(P):
            th=np.arctan2(P[...,0],P[...,2]+.03)
            kab=.016+.0045*np.sin(P[...,0]*70)*np.sin(P[...,2]*55+1)*np.sin(P[...,1]*50)+.0048*(np.abs(np.sin(th*15+P[...,1]*10))-.55)
            d=kafat(P,.017)-(kab-.016)
            if sac in('uzun',): d=smin(.04,d,kap(P,(.075,1.36,-.055),(.085,1.17,-.05),.062,.045),kap(P,(-.075,1.36,-.055),(-.085,1.17,-.05),.062,.045),kap(P,(0,1.36,-.085),(0,1.14,-.085),.075,.06))
            if sac=='kut': d=smin(.04,d,kap(P,(.088,1.38,-.015),(.094,1.285,.0),.052,.044),kap(P,(-.088,1.38,-.015),(-.094,1.285,.0),.052,.044),ell(P,(0,1.33,-.075),(.105,.085,.07)))
            if sac=='kuyruk': d=smin(.02,d,ell(P,(.165,1.37,-.03),(.048,.085,.048)),ell(P,(-.165,1.37,-.03),(.048,.085,.048)))
            if sac=='topuz': d=smin(.02,d,ell(P,(0,1.55,-.06),(.055,.05,.055)))
            if sac=='daginik':
                for i in range(9): a=i*.7; d=smin(.018,d,kap(P,(.07*math.cos(a),1.51,.06*math.sin(a)),(.10*math.cos(a+.3),1.575,.09*math.sin(a+.3)+.02),.030,.010))
            if sac=='kisa': d=smin(.03,d,kap(P,(-.05,1.52,.075),(.055,1.535,.08),.026,.032))
            alt_s=1.375 if sac in('kisa','daginik') else (1.10 if sac=='uzun' else 1.235)
            d=np.maximum(d,-ell(P,(0,1.385,.155),(.098,.095 if sac!='kisa' else .100,.105)))
            if sac in('uzun','kut','topuz','kuyruk'): d=np.maximum(d,-ell(P,(0,1.31,.13),(.092,.155,.135)))
            if sapka: d=np.maximum(d,P[...,1]-(1.475 if sapka!='kasket' else 1.46))
            kulak=np.maximum(ell(P,(0,1.345,.06),(.2,.075,.075)),-9) if sac in('kisa','daginik') else 9+0*d
            d=np.maximum(d,-kulak) if sac in('kisa','daginik') else d
            return np.maximum(d,(alt_s if sac not in('kisa','daginik') else 1.30)-P[...,1])
        if not sapka or 1: yuzey(sacf,(-.24,1.07,-.2),(.24,1.65,.2),.0058,SAC,['kafa'] if sac!='uzun' else ['kafa','govde'],hedef=2600 if sac in('uzun','kut','topuz','kuyruk') else 2000,yum=4)
    if sapka=='kasket':
        yuzey(lambda P:np.maximum(smin(.03,ell(P,(0,1.50,-.005),(.150,.062,.155)),ell(P,(0,1.485,.085),(.11,.035,.09))),1.465-P[...,1]),(-.2,1.4,-.2),(.2,1.6,.22),.008,AKS,'kafa',hedef=700,yum=3)
        yuzey(lambda P:np.maximum(ell(P,(0,1.468,.11),(.10,.014,.095)),.05-P[...,2]),(-.14,1.43,.02),(.14,1.5,.23),.007,AKS,'kafa',hedef=300)
    if sapka=='kep':
        yuzey(lambda P:np.maximum(kafat(P,.024),1.468-P[...,1]),(-.18,1.42,-.18),(.18,1.62,.18),.008,AKS,'kafa',hedef=700,yum=3)
        yuzey(lambda P:np.maximum(ell(P,(0,1.474,.125),(.088,.012,.105)),.07-P[...,2]),(-.14,1.44,.04),(.14,1.51,.26),.007,UST2,'kafa',hedef=300)
    if sapka=='takke': yuzey(lambda P:np.maximum(kafat(P,.022),1.478-P[...,1]),(-.18,1.43,-.18),(.18,1.62,.18),.008,AKS,'kafa',hedef=650,yum=3)
    if onluk:
        def onl(P):
            d=np.minimum(smin(.07, ell(P,(0,1.07,0),(.165*g+.014,.17,.112*g+(.046 if kadin else .016))), ell(P,(0,.92,.018*b),(.145*b+.016,.16,.112*b+.018))), kap(P*A([1,1,1.28]),(0,.90,.01),(0,.52,.015),.168*max(b,kl),.178*max(b,kl)))
            en=.085+.06*np.clip((1.10-P[...,1])/.14,0,1)
            return np.maximum(np.maximum(d,np.abs(P[...,0])-en),np.maximum(np.maximum(P[...,1]-1.12,.56-P[...,1]),.02-P[...,2]))
        yuzey(onl,(-.2,.52,-.02),(.2,1.16,.24),.010,AKS,['govde','kalca','bacak_L','bacak_R'],hedef=900,yum=3)
        for s in(1,-1): tup([(s*.078,1.11,.100*g),(s*.062,1.19,.062),(s*.055,1.215,.0)],.009,AKS,'govde')
    if sapka=='fotr':
        yuzey(lambda P:smin(.015,np.maximum(ell(P,(0,1.50,-.005),(.137,.105,.145)),1.475-P[...,1]),ell(P,(0,1.478,0),(.215,.013,.22))),(-.24,1.43,-.25),(.24,1.63,.25),.009,AKS,'kafa',hedef=900,yum=3)
    if gozluk:
        for s in(1,-1):
            if gozluk==2: kure((s*.047,1.393,.130),(.033,.027,.007),GOZLUK,seg=14)
            t=[(s*.047+.034*math.cos(a),1.393+.028*math.sin(a),.134) for a in np.linspace(0,2*math.pi,15)]; tup(t,.0035,GOZLUK)
            tup([(s*.080,1.398,.132),(s*.128,1.398,.03),(s*.130,1.392,-.01)],.003,GOZLUK)
        tup([(-.014,1.397,.137),(.014,1.397,.137)],.0035,GOZLUK)
    if ceket:
        for s in(1,-1): tup([(s*.050,1.205,.052),(s*.040,1.13,.108*g),(s*.012,1.00,.130*max(g,b))],[.012,.019,.006],UST2,'govde')
        yuzey(lambda P:np.maximum(np.maximum(ell(P,(0,1.07,.012),(.162*g,.16,.112*g)),np.abs(P[...,0])-.046*np.clip((P[...,1]-.98)/.2,0,1)),.05-P[...,2]),(-.08,.97,.04),(.08,1.22,.16),.007,BEYAZ,'govde',hedef=260)
        tup([(0,1.195,.072),(0,1.15,.108*g),(0,1.02,.134*max(g,b))],[.011,.011,.015],DUDAK,'govde')
    for i in range(4 if not ceket and not basortu else 2):
        y=1.135-i*.07 if not ceket else .93-i*.07
        if ceket or kol!='uzun' : 
            zz=.2
            kure((0,y,(.112*g if y>1 else .128*b+.004)+(.006 if y<1.1 else -.006)),(.007,.007,.005),BEYAZ,'govde',6)
    if canta:
        yuzey(lambda P:np.maximum(ell(P,(0,1.03,-.155),(.125,.165,.075)),-9+0*P[...,0]),(-.16,.84,-.26),(.16,1.22,-.05),.011,AKS,'govde',hedef=700,yum=3)
        for s in(1,-1): tup([(s*.085,1.17,-.11),(s*.092,1.20,-.01),(s*.088,1.14,.095*g),(s*.092,1.0,.115*g),(s*.12,.93,.02),(s*.10,.92,-.11)],.013,AKS,'govde')
    # --- birleştir
    bpy.ops.object.select_all(action='DESELECT')
    for o in parca: o.select_set(True)
    bpy.context.view_layer.objects.active=parca[0]; bpy.ops.object.convert(target='MESH'); bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    for o in parca:
        m=o.data
        while m.uv_layers: m.uv_layers.remove(m.uv_layers[0])
        uv=m.uv_layers.new(name='UVMap').data
        for l in uv: l.uv=((o['renk']+.5)/16,.5)
        for p in m.polygons: p.use_smooth=True
        ks=o['kemik'].split(','); P=A([(v.co.x,v.co.z,-v.co.y) for v in m.vertices])
        W=[]
        for k in ks:
            a,c=A(K[k][0]),A(K[k][1]); d=np.maximum(.004,kap(P,a,c,0,0))
            w=1/d**5
            if o['renk']==ALT and alt=='etek': w=1/np.maximum(.05,d)**2
            if k.startswith(('kol_','onkol_')): s=1 if k.endswith('L') else -1; w=w*np.clip((P[:,0]*s-.105)/.07,0,1)
            if k.startswith(('bacak_','baldir_')): s=1 if k.endswith('L') else -1; w=w*np.clip((P[:,0]*s+.03)/.06,0,1)
            if o['renk']==SAC and k=='govde': w=w*np.clip((1.25-P[:,1])/.12,0,1)*.6
            W.append(w)
        W=A(W); W/=np.maximum(1e-9,W.sum(0))
        for k,w in zip(ks,W):
            vg=o.vertex_groups.new(name=k)
            for i,x in enumerate(w):
                if x>.02: vg.add([i],float(x),'REPLACE')
    bpy.ops.object.join(); o=bpy.context.object; o.name=o.data.name=ad
    # AO -> köşe rengi
    ca=o.data.color_attributes.new('Color','BYTE_COLOR','CORNER'); o.data.color_attributes.active_color=ca
    s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.samples=24; s.render.bake.target='VERTEX_COLORS'
    w=bpy.data.worlds.new('w'); s.world=w; w.light_settings.distance=.22
    mt=bpy.data.materials.new('karakter'); o.data.materials.clear(); o.data.materials.append(mt)
    bpy.ops.object.bake(type='AO')
    c=np.empty(len(ca.data)*4,'f4'); ca.data.foreach_get('color',c); c=c.reshape(-1,4); c[:,:3]=.30+.70*np.clip(c[:,:3]*1.15,0,1); c[:,3]=1
    # yüz derisinde AO yumuşak: göz ve burun çevresinde kir gibi leke kalmasın
    me=o.data; lv=np.empty(len(me.loops),'i4'); me.loops.foreach_get('vertex_index',lv); co=np.empty(len(me.vertices)*3,'f4'); me.vertices.foreach_get('co',co); co=co.reshape(-1,3)[lv]
    luv=np.empty(len(me.loops)*2,'f4'); me.uv_layers[0].data.foreach_get('uv',luv); pi=(luv.reshape(-1,2)[:,0]*16).astype(int)
    yuz=(pi==TEN)&(co[:,2]>1.25)&(-co[:,1]>.0)
    c[yuz,:3]=.62+.38*c[yuz,:3]
    ca.data.foreach_set('color',c.ravel())
    # iskelet
    ar=bpy.data.armatures.new('iskelet'); ao=bpy.data.objects.new('iskelet',ar); bpy.context.collection.objects.link(ao); bpy.context.view_layer.objects.active=ao; bpy.ops.object.mode_set(mode='EDIT')
    for k,(a,b_,p) in K.items():
        e=ar.edit_bones.new(k); e.head=(a[0],-a[2],a[1]); e.tail=(b_[0],-b_[2],b_[1])
        if p: e.parent=ar.edit_bones[p]
    bpy.ops.object.mode_set(mode='OBJECT'); o.parent=ao; md=o.modifiers.new('a','ARMATURE'); md.object=ao
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); ao.select_set(True)
    bpy.ops.export_scene.gltf(filepath=f'{OUT}/{ad}.glb',export_format='GLB',use_selection=True,export_animations=False,export_yup=True,export_vertex_color='ACTIVE',export_all_influences=False)
    print('UCGEN',ad,sum(len(p.vertices)-2 for p in o.data.polygons),flush=True)
    print('KARAKTER',ad,len(o.data.polygons))
T={
 'fatma':dict(gogus=1.10,gobek=1.22,kalca=1.2,alt='etek',basortu=1,kadin=1),
 'riza':dict(gobek=1.16,sac='kel',biyik=1,gozluk=1,sapka='kasket',ceket=1),
 'mert':dict(gogus=.95,gobek=.92,sac='daginik',canta=1),
 'ayse':dict(gogus=.92,gobek=.84,kalca=1.02,kol='kisa',sac='uzun',kadin=1),
 'hasan':dict(gogus=1.08,gobek=1.3,kalca=1.05,kol='kisa',sac='kel',biyik=1),
 'zeynep':dict(gogus=.95,gobek=.9,alt='etek',sac='kut',kadin=1,gozluk=1),
 'can':dict(gogus=.9,gobek=.92,kol='kisa',alt='sort',sac='kisa',sapka='kep'),
 'kemal':dict(gogus=1.12,gobek=1.02,sac='kisa',sakal=1),
 'nine':dict(gogus=1.0,gobek=1.12,kalca=1.15,alt='etek',sac='topuz',kadin=1,gozluk=1),
 'kiz':dict(gogus=.88,gobek=.9,kol='kisa',alt='sort',sac='kuyruk'),
 'bekci':dict(gogus=1.08,gobek=1.06,sac='kisa',biyik=1,sapka='kep'),
 'osman':dict(gogus=1.05,gobek=1.22,kol='kisa',sac='kel',biyik=1,onluk=1),
 'selin':dict(gogus=.9,gobek=.84,kalca=1.0,sac='topuz',kadin=1,canta=1),
 'derya':dict(gogus=.95,gobek=.88,sac='kut',kadin=1,ceket=1),
 'ismail':dict(gogus=.98,gobek=1.05,sac='kel',sakal=1,biyik=1,sapka='takke',ceket=1),
 'burak':dict(gogus=1.12,gobek=.94,kol='kisa',alt='sort',sac='kisa'),
 'cemal':dict(gogus=1.12,gobek=1.34,kalca=1.08,sac='kel',gozluk=1),
 'kurye':dict(gogus=1.0,gobek=.96,sac='kisa',sapka='kep',canta=1),
 'kasiyer':dict(gogus=.94,gobek=.88,sac='uzun',kadin=1,onluk=1),
 'cirak':dict(gogus=.95,gobek=.92,kol='kisa',sac='daginik',onluk=1),
 'dede':dict(gogus=1.0,gobek=1.08,kalca=1.02,sac='kel',biyik=1,gozluk=1,sapka='kasket',ceket=1),
 'mudur':dict(gogus=1.04,gobek=1.14,sac='kisa',gozluk=1,ceket=1),
 'zabita':dict(gogus=1.06,gobek=1.02,sac='kisa',biyik=1,sapka='kep',ceket=1),
 'turist':dict(gobek=1.05,kol='kisa',alt='sort',sac='kisa',gozluk=2,sapka='fotr',canta=1),
}
for k,v in T.items():
    if not SADECE or k in SADECE: karakter(k,**v)
