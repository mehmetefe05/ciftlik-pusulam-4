"""Ekonomi benzetimi: makul oynayan birinin kaçıncı günde neyi alacağını yazar."""
import re,random,sys,os
src=open(os.path.join(os.path.dirname(__file__),'../oyun/scripts/veri.gd')).read()
U={m[0]:dict(alis=int(m[1]),satis=int(m[2]),yer=m[3],b=tuple(map(float,m[4].split(','))),w=int(m[5]),lis=int(m[6])) for m in re.findall(r'"(\w+)": \{"ad": "[^"]+", "alis": (\d+), "satis": (\d+), "yer": "(\w+)", "b": Vector3\(([^)]+)\), "w": (\d+), "lisans": (\d+)',src)}
G={m[0]:(int(m[1]),m[2]) for m in re.findall(r'"(\w+)": \{"ad": "[^"]+", "acik": "[^"]+", "fiyat": (\d+)([^}]*)\}',src)}
P={'cirak':(100000,6000,'raf2'),'tedarikci':(160000,8000,'cirak'),'kasiyer':(220000,10000,'pos')}
Q=[(m[0],int(m[1])) for m in re.findall(r'\{"id": "(\w+)", "ad": "[^"]+", "odul": (\d+)\}',src)]
def kap(u):
    if U[u]['yer'] in('manav','dondurucu'): return 12
    x,h,d=U[u]['b']; y=U[u]['yer']; en={'raf':.72,'dolap':.98,'ekmek':1.18}[y]; de={'raf':.43,'dolap':.52,'ekmek':.5}[y]; yu={'raf':.42,'dolap':.40,'ekmek':.40}[y]
    c=lambda v,a,b:max(a,min(b,int(v))); return min(12,c(en/(x+.008),1,6)*c(yu/h,1,3 if y=='ekmek' else 2)*c(de/(d+.008),1,2))
def oyna(seed,ustalik=.92,yaz=False):
    r=random.Random(seed); para=60000; ur=['makarna','cay','seker','biskuvi','ekmek']; gel=set(); per={}; q=0; enc=0; yil=0; it=40; gunluk=[]
    stok={'makarna':11,'cay':9,'seker':8,'biskuvi':10,'ekmek':14}
    olay=[]
    for gun in range(1,61):
        kas='kasiyer' in per
        ara=15.5-.20*len(ur)-.55*len(gel&{'cicek','boya','isik','zemin'})-.025*(it-40)-(.7 if 'pos' in gel else 0)-(.4 if 'temassiz' in gel else 0); ara=max(6.5 if kas else 8.5,min(17,ara))
        sb=max(2,min(6,1+-(-len(ur)//5))); t=0; ciro=mal=0; kac=0
        while t<210:
            h=8+13*t/210; t+=ara*r.uniform(.75,1.25)*(.6 if 18.4<h<20.2 else 1)
            n=r.randint(1,sb); al=0
            for _ in range(n):
                w=[U[u]['w']*(3 if u=='ekmek' and h>18.5 else 1) for u in ur]; u=r.choices(ur,w)[0]
                if stok.get(u,0)>0: stok[u]-=1; ciro+=U[u]['satis']; mal+=U[u]['alis']; al+=1
            if al==0: kac+=1
        ciro=int(ciro*ustalik); para+=ciro
        kira=4000+200*(min(gun,30)-1)+(9000 if 'genislet' in gel else 0); ma=sum(P[p][1]*(100+15*(s-1))//100 for p,s in per.items()); para-=kira+ma
        for u in('ekmek','simit'): para+=stok.get(u,0)*U.get(u)['alis']//2; stok[u]=0
        enc=max(enc,ciro); yil+=2 if kac==0 else 1; it=min(100,it+4)
        bit=[]
        def gorev(i):
            if i.startswith('cesit'): return len(ur)>=int(i[5:])
            if i.startswith('sat'): return enc>=int(i[3:])*100
            return i in gel or i in per or i in('ac','gun1','siparis')
        # sipariş
        def sip():
            nonlocal para
            for u in sorted(ur,key=lambda u:stok.get(u,0)/kap(u)):
                k={'ekmek':10,'manav':10}.get(U[u]['yer'],6); hd=int(kap(u)*(1.3 if k==10 else 1.25))
                while stok.get(u,0)<hd-1 and para>=U[u]['alis']*k: para-=U[u]['alis']*k; stok[u]=stok.get(u,0)+k
        sip()
        while True:
            while q<len(Q) and gorev(Q[q][0]): para+=Q[q][1]; q+=1
            goz={'raf':6*(1+('raf2'in gel)+('raf3'in gel)+('raf4'in gel)),'dolap':6*(('dolap1'in gel)+('dolap2'in gel)),'ekmek':2,'manav':3*('manav'in gel),'dondurucu':4*('dondurucu'in gel)}
            say={y:sum(U[u]['yer']==y for u in ur) for y in goz}
            ad=[('u',u,U[u]['lis']) for u in U if u not in ur and say[U[u]['yer']]<goz[U[u]['yer']]]
            for k,(f,ek) in G.items():
                s=re.search(r'"sart": "(\w+)"',ek); y=re.search(r'"yildiz": (\d+)',ek)
                if k not in gel and (not s or s[1] in gel or s[1] in per) and (not y or int(y[1])<=yil): ad.append(('g',k,f))
            for k,(f,m,s) in P.items():
                if k not in per and (s in gel or s in per): ad.append(('p',k,f))
                elif k in per and per[k]<5 and k=='kasiyer': ad.append(('e',k,f*(30+25*per[k])//100))
            if not ad: break
            tur,k,f=min(ad,key=lambda a:a[2])
            if para-f<12000: break
            para-=f; bit.append(k+('+' if tur=='e' else ''))
            if tur=='u': ur.append(k); stok[k]=10 if U[k]['yer']=='ekmek' else 6
            elif tur=='g': gel.add(k)
            elif tur=='p': per[k]=1
            else: per[k]+=1
        olay.append((gun,ciro//100,(ciro-mal-kira-ma)//100,para//100,round(ara,1),len(ur),bit))
    return olay
if __name__=='__main__':
    for o in oyna(3)[:45]: print('%2d ciro %5d kâr %5d kasa %5d ara %4.1f çeşit %2d  %s'%(*o[:6],' '.join(o[6])))
