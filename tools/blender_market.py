"""Halil Market: büyük market odası (ışık haritası Cycles ile pişirilir). Raf/dolap modelleri bakkalınkiler, oyunda taşınır."""
import sys,os
kaynak=open(os.path.join(os.path.dirname(__file__),'blender_dukkan.py')).read()
exec(kaynak[:kaynak.index("SADE=sys.argv[4]")])
X0,X1,Z0,Z1,H=-9.75,9.75,-15.0,2.4,3.6
def market():
    z=Z0
    kutu(X0,X1,-.1,0,Z0-.2,Z1,'zemin',0)
    for s,x in((1,X0),(-1,X1)):
        a,b=(x-.15,x) if s>0 else (x,x+.15)
        kutu(a,b,0,H,Z0-.15,Z1+.15,'siva',0); c,d=(x,x+.025) if s>0 else (x-.025,x)
        kutu(c,d,0,1.0,Z0,Z1,'lambri',0); c,d=(x,x+.05) if s>0 else (x-.05,x); kutu(c,d,1.0,1.05,Z0,Z1,'ahsap_koyu'); kutu(c,d,0,.12,Z0,Z1,'ahsap_koyu')
    # arka duvar ve depo kapısı
    kutu(X0,X1,0,H,Z1,Z1+.15,'siva',0); kutu(X0,X1,0,1.0,Z1-.025,Z1,'lambri',0)
    kutu(2.9,4.0,0,2.25,Z1-.05,Z1,'ahsap_koyu'); kutu(3.0,3.9,.05,2.15,Z1-.07,Z1-.04,'ahsap')
    # ön cephe: geniş vitrin, kapı bakkaldaki yerde
    wy0,wy1,dx0,dx1,dy=.42,2.75,1.85,3.05,2.4
    kutu(X0,X1,wy1,H,z-.15,z,'siva',0); kutu(dx0,dx1,dy,wy1,z-.15,z,'siva',0)
    for a,b in((X0,dx0),(dx1,X1)):
        kutu(a,b,0,wy0,z-.15,z,'lambri',0); kutu(a-.06,b+.06,wy0-.05,wy0+.02,z-.16,z+.16,'yesil')
        kutu(a,b,wy1-.06,wy1+.04,z-.12,z+.03,'yesil')
        n=max(2,int((b-a)/1.6))
        for i in range(n+1): xx=a+(b-a)*i/n; kutu(xx-.04,xx+.04,wy0,wy1,z-.12,z+.02,'yesil')
    for a in(dx0,dx1): kutu(a-.05,a+.05,0,dy+.05,z-.14,z+.03,'yesil')
    kutu(dx0-.05,dx1+.05,dy,dy+.1,z-.14,z+.03,'yesil')
    kutu(1.95,2.95,.0,.018,z+.15,z+.85,'koyu')
    kutu(X0,X1,H,H+.1,Z0,Z1,'tavan',0)
    # tezgâh (bakkaldakiyle aynı yer: kasa sistemi değişmeden çalışır)
    kutu(-2.05,2.05,0,.88,-.48,.50,'fayans',0); kutu(-2.12,2.12,.87,.93,-.56,.62,'mermer',.015); kutu(-2.05,2.05,0,.10,.50,.515,'ahsap_koyu',0)
    kutu(-2.04,-1.12,.12,.84,.50,.53,'ahsap'); kutu(1.12,2.04,.12,.84,.50,.53,'ahsap'); kutu(-1.10,1.10,.12,.60,.50,.53,'ahsap')
    kutu(-1.97,-.36,.925,.955,-.38,.34,'metal'); kutu(-.28,.28,.925,.950,-.38,.34,'metal'); kutu(.40,1.16,.925,.94,-.38,.34,'metal')
    # gazete standı
    kutu(.35,1.05,0,.05,z+.25,z+.6,'koyu')
    for s_ in(.37,1.03): kutu(s_-.012,s_+.012,0,1.0,z+.28,z+.31,'koyu'); kutu(s_-.012,s_+.012,0,.5,z+.55,z+.58,'koyu')
    for y,zz in((.30,z+.5),(.62,z+.38)): kutu(.38,1.02,y-.015,y,zz-.10,zz+.10,'koyu')
    # tavan panelleri
    for lx,lz in panel(): kutu(lx-.62,lx+.62,H-.04,H,lz-.16,lz+.16,'isik',0); kutu(lx-.66,lx+.66,H-.03,H,lz-.2,lz+.2,'beyaz',0)
def panel(): return [(x,zz) for zz in(-1.0,-4.3,-7.6,-10.9,-13.6) for x in(-7.2,-3.6,0,3.6,7.2)]
def isiklar_m():
    L=[alan((lx,H-.12,lz),1.2,.3,34,(1,.88,.70)) for lx,lz in panel()]
    L+=[alan((0,2.6,2.2),12,1.2,60,(1,.9,.78),(math.radians(35),0,0)),alan((-3.5,1.6,Z0-.3),12,2.3,260,(.80,.90,1),(math.radians(90),0,math.radians(180)))]
    return L
def dis_at_m(o):
    bm=bmesh.new(); bm.from_mesh(o.data)
    at=[f for f in bm.faces if (lambda c: c.x<X0-.04 or c.x>X1+.04 or c.z<-.03 or c.z>H+.04 or c.y>-Z0+.12 or c.y<-Z1-.01)(f.calc_center_median())]
    bmesh.ops.delete(bm,geom=at,context='FACES'); bm.to_mesh(o.data); bm.free()
gr.clear(); grup='dukkan'; market(); d=birles('oda_m',gr['dukkan']); dis_at_m(d); isik_uv(d,.0008)
L=isiklar_m(); pisir(d,'oda_m',LM); ver(d,'oda_m')
