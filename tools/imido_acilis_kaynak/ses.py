# IMIDO GAMES açılış sesi: tamamen burada sentezlenir (telifsiz, kendi üretimimiz)
import numpy as np, wave, sys
SR=44100; T=3.45
n=int(SR*T); out=np.zeros(n)
rng=np.random.default_rng(7)
def add(sig,t0,g=1.0):
    i=int(t0*SR); j=min(n,i+len(sig)); out[i:j]+=g*sig[:j-i]
def env(L,a,d):
    t=np.arange(int(L*SR))/SR
    return np.minimum(1,t/max(a,1e-4))*np.exp(-np.maximum(0,t-a)/d)
def tone(f,L,a,d,harm=((1,1.0),)):
    t=np.arange(int(L*SR))/SR
    s=sum(w*np.sin(2*np.pi*f*h*t) for h,w in harm)
    return s*env(L,a,d)
def onepole(x,cut):
    y=np.zeros_like(x); s=0.0
    cut=np.broadcast_to(cut,x.shape)
    k=1-np.exp(-2*np.pi*cut/SR)
    for i in range(len(x)):
        s+=k[i]*(x[i]-s); y[i]=s
    return y
# 1) whoosh 0.05-0.85
L=0.8; tt=np.arange(int(L*SR))/SR
nz=rng.standard_normal(len(tt))
cut=300+4500*(tt/L)**1.6
w=onepole(nz,cut); w=w-onepole(w,np.full(len(tt),150.0))
w*=np.sin(np.pi*np.clip(tt/L,0,1))**2
add(w/np.max(np.abs(w)),0.05,0.22)
# 2) harf "bloop"ları (yükselen pentatonik)
notes=[523.25,587.33,659.25,783.99,880.0]
for k,f in enumerate(notes):
    L=0.16; t=np.arange(int(L*SR))/SR
    fr=f*(1.35-0.35*np.minimum(1,t/0.05))
    ph=2*np.pi*np.cumsum(fr)/SR
    s=np.sin(ph)*env(L,0.004,0.045)
    add(s,0.20+k*0.09+0.10,0.22)
# 3) yıldız konunca çan + tınlama (1.12)
for k,f in enumerate([1318.5,1567.98,2093.0]):
    add(tone(f,1.4,0.003,0.35,((1,1.0),(2.01,0.25),(3.0,0.1))),1.12+k*0.045,0.16)
for k in range(10):
    f=rng.uniform(3000,6000)
    add(tone(f,0.25,0.002,0.05),1.15+rng.uniform(0,0.35),0.05)
# 4) oynat tuşu "tık" + alçak vuruş (1.48)
L=0.03; t=np.arange(int(L*SR))/SR
click=rng.standard_normal(len(t))*np.exp(-t/0.004)
add(onepole(click,np.full(len(t),5000.0)),1.48,0.5)
L=0.3; t=np.arange(int(L*SR))/SR
thump=np.sin(2*np.pi*np.cumsum(110*np.exp(-t/0.08)+55)/SR)*env(L,0.002,0.09)
add(thump,1.48,0.45)
# 5) sıcak akor (C majör), 1.48'den sonra sönerek
for f in [261.63,329.63,392.0,523.25]:
    add(tone(f,1.9,0.06,0.7,((1,1.0),(2,0.3),(3,0.12))),1.50,0.07)
# 6) parlama ışıltısı (1.55-2.05)
L=0.55; tt=np.arange(int(L*SR))/SR
nz=rng.standard_normal(len(tt)); s=nz-onepole(nz,np.full(len(tt),6000.0))
s*=np.sin(np.pi*tt/L)**2
add(s/np.max(np.abs(s)),1.55,0.05)
# basit yankı
rev=np.zeros(n)
for dl,g in [(0.031,0.35),(0.047,0.3),(0.071,0.25),(0.113,0.18),(0.167,0.12)]:
    d=int(dl*SR); rev[d:]+=g*out[:-d]
out=out+0.5*onepole(rev,np.full(n,4000.0))
# sona doğru (2.95-3.40) sön
t=np.arange(n)/SR
out*=np.clip((3.40-t)/0.45,0,1)**1.5
out/=np.max(np.abs(out))/0.85
pcm=(out*32767).astype(np.int16)
with wave.open(sys.argv[1],"wb") as f:
    f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR); f.writeframes(pcm.tobytes())
