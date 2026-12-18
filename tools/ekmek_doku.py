"""Ekmek, simit kabuğu ve zemin gibi işlemsel dokular."""
import numpy as np, sys
from PIL import Image, ImageFilter
O=sys.argv[1]; rng=np.random.default_rng(3)
def gur(n,f):
    a=np.zeros((n,n))
    for i in range(5):
        k=f*2**i; im=Image.fromarray((rng.random((k,k))*255).astype('uint8')).resize((n,n),Image.BICUBIC); a+=np.asarray(im)/255/2**i
    return (a-a.min())/(a.max()-a.min())
def karis(a,b,t): return np.array(a)[None,None]*(1-t[...,None])+np.array(b)[None,None]*t[...,None]
n=512; g=gur(n,6); x=np.linspace(0,1,n)[None].repeat(n,0); y=np.linspace(0,1,n)[:,None].repeat(n,1)
# ekmek: v=çevre (0.5 üst), u=boy
ust=np.exp(-((y-.5)/.24)**2)
im=karis((236,190,120),(176,96,34),np.clip(ust*.9+g*.35-.12,0,1))
for c in(.2,.4,.6,.8):
    d=np.abs((x-c)-(y-.5)*.35); m=np.clip(1-d/.032,0,1)*(np.abs(y-.5)<.17); im=im*(1-m[...,None])+np.array((250,220,160))*m[...,None]
Image.fromarray(np.clip(im,0,255).astype('uint8')).save(f'{O}/ekmek.png')
im=karis((190,104,36),(128,58,16),g)
pic=Image.fromarray(im.astype('uint8')); from PIL import ImageDraw; d=ImageDraw.Draw(pic)
for i in range(1500):
    a,b=rng.integers(0,n,2); r=rng.integers(2,4); d.ellipse((a-r*1.8,b-r,a+r*1.8,b+r),fill=tuple(int(v) for v in np.array((248,222,160))-rng.integers(0,40)))
pic.save(f'{O}/simit.png')
# karo zemin: krem karo + köşe motifli
N=1024; k=N//4; a=np.zeros((N,N,3)); gg=gur(N,8)
for i in range(4):
    for j in range(4):
        t=rng.uniform(-6,6); base=np.array((226,208,178)) if (i+j)%2 else np.array((168,104,82))
        a[i*k:(i+1)*k,j*k:(j+1)*k]=base+t
a+=((gg-.5)*34)[...,None]
yy,xx=np.mgrid[0:N,0:N]; dx=np.minimum(xx%k,k-xx%k); dy=np.minimum(yy%k,k-yy%k); der=np.minimum(dx,dy)<4
a[der]=(146,128,108)
Image.fromarray(np.clip(a,0,255).astype('uint8')).save(f'{O}/zemin.png')
# sıva
w=karis((244,229,200),(234,214,178),gur(512,4)); w+=(rng.random((512,512))-.5)[...,None]*7
Image.fromarray(np.clip(w,0,255).astype('uint8')).save(f'{O}/siva.png')
# ahşap: tahtalar
w=np.zeros((N,N,3)); 
for i in range(6):
    y0,y1=i*N//6,(i+1)*N//6; h=y1-y0
    yy,xx=np.mgrid[0:h,0:N]; f=gur(N,3)[:h]; r=np.sin((yy/h*9+f*7)*2.2+i*3)*.5+.5; ince=np.asarray(Image.fromarray((rng.random((h,24))*255).astype('uint8')).resize((N,h),Image.BICUBIC))/255
    w[y0:y1]=karis((190,140,92),(146,98,58),np.clip(r*.55+ince*.35+rng.uniform(-.1,.15),0,1)); w[y0:y0+3]*=.45
Image.fromarray(np.clip(w,0,255).astype('uint8')).save(f'{O}/ahsap.png')
# fayans (tezgâh önü): turkuaz
a=np.zeros((512,512,3)); k=128
for i in range(4):
    for j in range(4): a[i*k:(i+1)*k,j*k:(j+1)*k]=np.array((42,124,128))+rng.uniform(-9,9)
yy,xx=np.mgrid[0:512,0:512]; dx=np.minimum(xx%k,k-xx%k); dy=np.minimum(yy%k,k-yy%k); a+=np.clip((10-np.minimum(dx,dy))*2,0,14)[...,None]
a[np.minimum(dx,dy)<3]=(214,206,190)
Image.fromarray(np.clip(a,0,255).astype('uint8')).save(f'{O}/fayans.png')

# --- dededen kalma hâl: dökülmüş sıva, yıpranmış beton zemin
def catlak(a,n,renk,adet,tohum):
    r=np.random.default_rng(tohum); im=Image.fromarray(np.clip(a,0,255).astype('uint8')); d=ImageDraw.Draw(im)
    for _ in range(adet):
        x,y=r.uniform(0,n,2); ang=r.uniform(0,6.28)
        for _ in range(r.integers(14,38)):
            ang+=r.normal(0,.45); x2,y2=x+math.cos(ang)*n*.013,y+math.sin(ang)*n*.013
            for ox in(-n,0,n):
                for oy in(-n,0,n): d.line((x+ox,y+oy,x2+ox,y2+oy),fill=renk,width=int(r.integers(1,4)))
            x,y=x2,y2
    return np.asarray(im).astype(float)
import math
from PIL import ImageDraw
def cev(n,f):  # döşenebilir gürültü
    a=np.zeros((n,n))
    for i in range(5):
        k=f*2**i; q=rng.random((k,k)); q=np.pad(q,((0,2),(0,2)),mode='wrap'); im=Image.fromarray((q*255).astype('uint8')).resize((int(n*(k+2)/k),)*2,Image.BICUBIC); a+=np.asarray(im)[:n,:n]/255/2**i
    return (a-a.min())/(a.max()-a.min())
n=1024; g1,g2=cev(n,3),cev(n,6)
w=karis((206,196,170),(176,164,136),g1); w-=np.clip(g2-.62,0,1)[...,None]*np.array((120,110,90))
dk=cev(n,4); m=np.clip((dk-.70)*22,0,1)[...,None]
yy,xx=np.mgrid[0:n,0:n]; sira=yy//32; tx=(xx+(sira%2)*36)%73; harc=((yy%32)<4)|(tx<4)
tug=np.where(harc[...,None],np.array((168,158,140)),np.array((158,88,62))+((cev(n,16)-.5)*50)[...,None])
w=w*(1-m)+tug*m; ken=np.clip(1-np.abs(dk-.70)*60,0,1)[...,None]; w=w*(1-ken*.35)
w=catlak(w,n,(120,108,88),7,4); Image.fromarray(np.clip(w,0,255).astype('uint8')).save(f'{O}/siva_eski.png')
g1,g2=cev(n,4),cev(n,9); w=karis((150,144,134),(112,106,98),g1); w-=np.clip(g2-.6,0,1)[...,None]*70
for _ in range(2600):
    x,y=rng.integers(0,n,2); w[y:y+rng.integers(1,4),x:x+rng.integers(1,4)]+=rng.uniform(-28,34)
for q in range(0,n,512): w[q:q+5]*=.6; w[:,q:q+5]*=.6
w=catlak(w,n,(70,64,58),9,8); Image.fromarray(np.clip(w,0,255).astype('uint8')).save(f'{O}/zemin_eski.png')

# --- kozmetik: tezgâh fayansı ve karo zemin renkleri
def fayans(ad,renk):
    a=np.zeros((512,512,3)); k=128
    for i in range(4):
        for j in range(4): a[i*k:(i+1)*k,j*k:(j+1)*k]=np.array(renk)+rng.uniform(-9,9)
    yy,xx=np.mgrid[0:512,0:512]; dx=np.minimum(xx%k,k-xx%k); dy=np.minimum(yy%k,k-yy%k); a+=np.clip((10-np.minimum(dx,dy))*2,0,14)[...,None]
    a[np.minimum(dx,dy)<3]=(214,206,190); Image.fromarray(np.clip(a,0,255).astype('uint8')).save(f'{O}/{ad}.png')
for ad,r in(('fayans_kirmizi',(168,46,38)),('fayans_lacivert',(36,58,112)),('fayans_zumrut',(28,112,72)),('fayans_krem',(222,206,170))): fayans(ad,r)
def karo(ad,c1,c2):
    N=1024; k=N//4; a=np.zeros((N,N,3)); gg=gur(N,8)
    for i in range(4):
        for j in range(4): a[i*k:(i+1)*k,j*k:(j+1)*k]=np.array(c1 if (i+j)%2 else c2)+rng.uniform(-6,6)
    a+=((gg-.5)*30)[...,None]; yy,xx=np.mgrid[0:N,0:N]; dx=np.minimum(xx%k,k-xx%k); dy=np.minimum(yy%k,k-yy%k); a[np.minimum(dx,dy)<4]=(146,128,108)
    Image.fromarray(np.clip(a,0,255).astype('uint8')).save(f'{O}/{ad}.png')
karo('zemin_sb',(226,222,214),(38,38,42)); karo('zemin_mavi',(226,218,200),(52,96,150)); karo('zemin_yesil',(226,214,186),(60,110,70))
