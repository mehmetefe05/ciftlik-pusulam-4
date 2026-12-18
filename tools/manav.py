"""Manav ürünlerinin simgeleri (kasa ve tablet için)."""
import sys, math
from PIL import Image, ImageDraw, ImageFilter
O=sys.argv[1]
R={"domates":((222,48,34),(250,120,90),"#2f8f36"),"patates":((176,128,70),(214,172,112),None),"sogan":((178,82,36),(222,140,80),"#8a5a2a"),
   "salatalik":((44,98,30),(96,150,60),"#2a5a1a"),"biber":((104,170,40),(160,210,90),"#3f6a1a"),"limon":((242,204,32),(252,236,130),"#6a8a20")}
for ad,(c1,c2,sap) in R.items():
    im=Image.new('RGB',(512,512),(246,236,212)); d=ImageDraw.Draw(im)
    d.rectangle((0,330,512,512),fill=(150,104,62))
    for y in range(340,512,34): d.line((0,y,512,y),fill=(122,82,48),width=4)
    for i,(x,y,r) in enumerate([(150,280,95),(300,270,100),(225,190,92),(380,330,80),(110,360,75)]):
        if ad in ("salatalik","biber"):
            L=r*(1.5 if ad=="salatalik" else 1.25); w=r*(.42 if ad=="salatalik" else .38); a=-.5+i*.35
            ca,sa=math.cos(a),math.sin(a)
            pts=[(x+ca*t*L-sa*math.sin(math.acos(max(-1,min(1,t))))*w*(1 if ad=="salatalik" else (1.15-.5*t)),y+sa*t*L+ca*math.sin(math.acos(max(-1,min(1,t))))*w*(1 if ad=="salatalik" else (1.15-.5*t)))  for t in [k/20-1 for k in range(41)]]
            pts+= [(x+ca*t*L+sa*math.sin(math.acos(max(-1,min(1,t))))*w*(1 if ad=="salatalik" else (1.15-.5*t)),y+sa*t*L-ca*math.sin(math.acos(max(-1,min(1,t))))*w*(1 if ad=="salatalik" else (1.15-.5*t))) for t in [1-k/20 for k in range(41)]]
            d.polygon(pts,fill=c1)
            d.line([(x-ca*L*.6,y-sa*L*.6-w*.4),(x+ca*L*.5,y+sa*L*.5-w*.4)],fill=c2,width=int(w*.35))
            d.line([(x-ca*L,y-sa*L),(x-ca*(L+28),y-sa*(L+28)-8)],fill=sap,width=12)
            continue
        if ad=="limon":
            d.ellipse((x-r*1.15,y-r*.85,x+r*1.15,y+r*.85),fill=c1); d.ellipse((x+r*1.05,y-12,x+r*1.3,y+12),fill=c1); d.ellipse((x-r*.6,y-r*.6,x-r*.05,y-r*.2),fill=c2)
            continue
        if ad=="patates": d.ellipse((x-r*1.15,y-r*.8,x+r*1.15,y+r*.8),fill=c1); d.ellipse((x-r*.7,y-r*.55,x+r*.2,y-r*.05),fill=c2)
        else: d.ellipse((x-r,y-r,x+r,y+r),fill=c1); d.ellipse((x-r*.6,y-r*.65,x-r*.05,y-r*.15),fill=c2)
        if ad=="sogan": d.polygon([(x-14,y-r+8),(x+14,y-r+8),(x,y-r-30)],fill=sap)
        if ad=="domates": d.polygon([(x+math.cos(a*1.257)*r*.32,y-r*.9+math.sin(a*1.257)*r*.18) for a in range(5)],fill=sap)
        if ad=="patates":
            for k in range(4): d.ellipse((x-r*.5+k*r*.3,y+((k*37)%30)-10,x-r*.5+k*r*.3+8,y+((k*37)%30)-4),fill=(120,84,46))
    im.filter(ImageFilter.SMOOTH).save(f'{O}/{ad}.png')
