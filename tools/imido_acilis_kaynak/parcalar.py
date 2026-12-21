# IMIDO GAMES logo parçaları: her parça ayrı PNG + konum (logo merkezine göre)
import cairosvg, math, io, json, sys
from PIL import Image
OUT=sys.argv[1]
sc=2.4
sw=30*sc; xh=100*sc
W,H=int(1300*sc/2),int(700*sc/2)
GRAD='<linearGradient id="gw" gradientUnits="userSpaceOnUse" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}"><stop offset="0" stop-color="#8B5CFF"/><stop offset="1" stop-color="#FF4FA3"/></linearGradient>'
GOLD='<linearGradient id="gold" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFE36A"/><stop offset="1" stop-color="#FFB020"/></linearGradient>'
PLAYG='<linearGradient id="pg" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FFC24A"/><stop offset="1" stop-color="#FF8A1F"/></linearGradient>'
def star4(cx,cy,r,fill):
    d=f"M{cx},{cy-r} "
    for k in range(1,5):
        a=-math.pi/2+k*math.pi/2
        d+=f"Q{cx},{cy} {cx+r*math.cos(a):.2f},{cy+r*math.sin(a):.2f} "
    return f'<path d="{d}Z" fill="{fill}"/>'
def play(cx,cy,s,fill):
    h=s*0.9
    p=[(cx-s*0.42,cy-h/2),(cx+s*0.55,cy),(cx-s*0.42,cy+h/2)]
    d="M"+" L".join(f"{x:.2f},{y:.2f}" for x,y in p)+"Z"
    return f'<path d="{d}" fill="{fill}" stroke="{fill}" stroke-width="{s*0.18:.2f}" stroke-linejoin="round"/>'
st=f'fill="none" stroke="url(#gw)" stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round"'
base=0; t=-xh
parts={}
x=0
parts["i1"]=f'<line x1="{x}" y1="{t+sw/2}" x2="{x}" y2="{base-sw/2}" {st}/>'; i1=x; x+=60*sc
r=26*sc
parts["m"]=f'<path d="M{x},{base-sw/2} V{t+r+sw/2} a{r},{r} 0 0 1 {2*r},0 V{base-sw/2} M{x+2*r},{t+r+sw/2} a{r},{r} 0 0 1 {2*r},0 V{base-sw/2}" {st}/>'; x+=4*r+60*sc
parts["i2"]=f'<line x1="{x}" y1="{t+sw/2}" x2="{x}" y2="{base-sw/2}" {st}/>'; i2=x; x+=60*sc
R=(xh-sw)/2; cx=x+R; cy=t+xh/2
parts["d"]=f'<circle cx="{cx}" cy="{cy}" r="{R}" {st}/><line x1="{cx+R}" y1="{t-55*sc}" x2="{cx+R}" y2="{base-sw/2}" {st}/>'
x=cx+R+30*sc+R+sw/2+18*sc
parts["o"]=f'<circle cx="{x}" cy="{cy}" r="{R}" {st}/>'
right=x+R+sw/2; left=-sw/2
dy=t-36*sc
parts["star"]=star4(i1,dy,23*sc,"url(#gold)")
parts["play"]=play(i2,dy,30*sc,"url(#pg)")
gy=base+85*sc/1.5*1.0
parts["games"]=f'<text x="{(left+right)/2}" y="{base+62*sc}" font-family="Inter Display" font-weight="700" font-size="{27*sc}" fill="#FFFFFF" letter-spacing="{19*sc}" text-anchor="middle">GAMES</text>'
# center of logo (whole composition incl. games): vertical from star top to games baseline
top=t-55*sc; bottom=base+62*sc
ox=(left+right)/2; oy=(top+bottom)/2
grad=GRAD.format(x1=left,y1=t-60*sc,x2=right,y2=base)
def render(body,fn):
    # canvas big enough, origin shifted so logo centre at canvas centre
    svg=f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}"><defs>{grad}{GOLD}{PLAYG}</defs><g transform="translate({W/2-ox},{H/2-oy})">{body}</g></svg>'
    png=cairosvg.svg2png(bytestring=svg.encode())
    im=Image.open(io.BytesIO(png)).convert("RGBA")
    return im
meta={}
pad=6
for k,b in parts.items():
    im=render(b,k)
    bb=im.getbbox(); bb=(bb[0]-pad,bb[1]-pad,bb[2]+pad,bb[3]+pad)
    c=im.crop(bb); c.save(f"{OUT}/parca/{k}.png")
    meta[k]=[(bb[0]+bb[2])/2-W/2,(bb[1]+bb[3])/2-H/2]
# special anchors: dot centres
meta["star_merkez"]=[i1-ox,dy-oy]; meta["play_merkez"]=[i2-ox,dy-oy]
meta["genislik"]=right-left; meta["yukseklik"]=bottom-top
full=render("".join(parts.values()),"tam")
full.crop(full.getbbox()).save(f"{OUT}/tam_seffaf.png")
# small sparkle particle + soft glow
sp=f'<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64">{star4(32,32,30,"#FFFFFF")}</svg>'
open(f"{OUT}/parca/kivilcim.png","wb").write(cairosvg.svg2png(bytestring=sp.encode()))
gl='<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256"><defs><radialGradient id="r"><stop offset="0" stop-color="#FFFFFF" stop-opacity="1"/><stop offset="0.35" stop-color="#FFFFFF" stop-opacity="0.35"/><stop offset="1" stop-color="#FFFFFF" stop-opacity="0"/></radialGradient></defs><circle cx="128" cy="128" r="128" fill="url(#r)"/></svg>'
open(f"{OUT}/parca/parilti.png","wb").write(cairosvg.svg2png(bytestring=gl.encode()))
with open(f"{OUT}/konumlar.gd","w") as f:
    f.write("# Otomatik üretildi (uret/parcalar.py). Logo merkezine göre piksel konumları.\nextends RefCounted\nconst K := {\n")
    for k,v in meta.items():
        if isinstance(v,list): f.write(f'\t"{k}": Vector2({v[0]:.1f}, {v[1]:.1f}),\n')
    f.write("}\n")
    f.write(f'const GENISLIK := {meta["genislik"]:.1f}\nconst YUKSEKLIK := {meta["yukseklik"]:.1f}\n')
print(json.dumps(meta,indent=0))
