"""Bütün ses efektleri ve mahalle müziği: tamamen sentez, telifsiz."""
import numpy as np, wave, sys, os
O=sys.argv[1]; SR=22050; rng=np.random.default_rng(5)
def yaz(ad,s,g=.7):
    s=s/max(1e-6,np.abs(s).max())*g; f=min(200,len(s)//4); s[-f:]*=np.linspace(1,0,f)
    with wave.open(f'{O}/{ad}.wav','wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((s*32767).astype('<i2').tobytes())
def T(d): return np.arange(int(SR*d))/SR
def lp(x,a):
    y=np.empty_like(x); v=0
    for i,q in enumerate(x): v+=a*(q-v); y[i]=v
    return y
def gur(d): return rng.uniform(-1,1,int(SR*d))
def zil_(f,d,h=(1,2.76,5.4)): t=T(d); return sum(np.sin(2*np.pi*f*k*t)*np.exp(-t*(6+4*i))/(i+1) for i,k in enumerate(h))
t=T(.11); yaz('bip',np.sign(np.sin(2*np.pi*2050*t))*.25*np.minimum(1,(.11-t)*60)+np.sin(2*np.pi*2050*t),.45)
t=T(.09); yaz('birak',np.sin(2*np.pi*(190-700*t)*t)*np.exp(-t*45)+lp(gur(.09),.3)*np.exp(-t*60),.6)
t=T(.07); yaz('al',np.sin(2*np.pi*(420+2600*t)*t)*np.exp(-t*35),.35)
t=T(.42); yaz('koli',lp(gur(.42),.5)*(np.exp(-((t-.1)/.07)**2)+.6*np.exp(-((t-.29)/.05)**2))*(.5+.5*np.sign(np.sin(2*np.pi*85*t))),.5)
t=T(.34); yaz('poset',(gur(.34)-lp(gur(.34),.2))*np.abs(np.sin(t*61)*np.sin(t*23+1))*np.sin(np.pi*t/.34),.4)
t=T(.16); yaz('kagit',(gur(.16)-lp(gur(.16),.4))*np.sin(np.pi*t/.16)**2,.35)
yaz('madeni',zil_(3100,.22,(1,1.51,2.2))+np.concatenate([np.zeros(len(T(.22))-len(T(.17))),zil_(3700,.17,(1,1.6,2.3))*.6]),.4)
t=T(.5); k=lp(gur(.5),.25)*np.exp(-((t-.08)/.07)**2); d=zil_(1760,.42); k[-len(d):]+=d*.5; yaz('cekmece',k,.6)
t=T(.06); yaz('tus',np.sin(2*np.pi*1300*t)*np.exp(-t*55),.4)
yaz('pos_tamam',np.concatenate([np.sin(2*np.pi*1180*T(.09)),np.zeros(400),np.sin(2*np.pi*1570*T(.16))]),.4)
yaz('mutlu',np.concatenate([zil_(f,.11,(1,2)) for f in(784,988,1175)]+[zil_(1568,.4,(1,2))]),.5)
t=T(1.5); yaz('kepenk',lp(gur(1.5),.35)*(.35+.65*np.abs(np.sin(2*np.pi*11*t*(1-.25*t))))*np.minimum(1,t*8)*np.minimum(1,(1.5-t)*5),.55)
yaz('kapi',np.concatenate([zil_(1980,.16),zil_(1568,.7)]),.4)
yaz('hata',np.concatenate([np.sign(np.sin(2*np.pi*196*T(.13))),np.zeros(600),np.sign(np.sin(2*np.pi*147*T(.24)))]),.25)
# --- müzik: Nihavent havasında sakin mahalle ezgisi (tel + akordeon dem + def)
B=60/92; bar=16; N=int(SR*B*4*bar); out=np.zeros(N+SR*3)
def ekle(s,b,g=1):
    i=int(b*B*SR); q=min(len(s),len(out)-i); out[i:i+q]+=s[:q]*g
fz=lambda n:220*2**(n/12)
def tel(n,d):
    t=T(d); f=fz(n); return sum(a*np.sin(2*np.pi*f*h*t)*np.exp(-t*(3+h*1.4)) for h,a in((1,1),(2,.5),(3,.28),(4,.14),(5,.07)))*(1-np.exp(-t*500))
def kor(n,d):
    t=T(d); f=fz(n); e=np.minimum(1,t*4)*np.minimum(1,(d-t)*4); return sum(np.sin(2*np.pi*f*h*t*(1+.0015*q)+q)/h**1.5 for h in(1,2,3,4,5) for q in(-1,1))*e
A=[0,2,3,5,7,8,11,12,14,15,17,19]
ak=[(0,3,7),(5,8,12),(-2,2,5),(3,7,10),(8,12,15),(5,8,12),(7,11,14),(0,3,7)]
ez=[[4,4,5,4,3,2],[3,3,4,3,2,1],[1,2,3,4,5,4],[4,None,2,4,7,None],[7,7,8,7,5,4],[5,4,3,5,4,3],[4,3,2,1,6,4],[0,None,2,4,0,None]]
rt=[0,1,1.5,2,3,3.5]
for b in range(bar):
    a=ak[b%8]; m=ez[b%8]
    for n in a: ekle(kor(n-12,B*4),b*4,.028)
    ekle(tel(a[0]-24,1.2),b*4,.5); ekle(tel(a[2]-24,.9),b*4+2,.38)
    for q in(1,3):
        for n in a: ekle(tel(n-12,.5),b*4+q,.10)
    for r,n in zip(rt,m):
        if n is not None: ekle(tel(A[n]+(12 if b>=8 and n<5 else 0),1.1),b*4+r,.30)
    for r,g in((0,.5),(1.5,.22),(2,.4),(3,.22),(3.5,.18)):
        t=T(.2); ekle(np.sin(2*np.pi*(120-180*t)*t)*np.exp(-t*24)+lp(gur(.2),.6)*np.exp(-t*50)*.4,b*4+r,g*.5)
out[:SR*3]+=out[N:N+SR*3]; yaz('muzik',out[:N],.6)
