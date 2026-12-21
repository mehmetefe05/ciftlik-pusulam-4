import cairosvg, io, sys
from PIL import Image
src, out = sys.argv[1], sys.argv[2]
logo = Image.open(src)
def zemin(w,h):
    svg=f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}"><defs><radialGradient id="b" cx="0.5" cy="0.47" r="0.7"><stop offset="0" stop-color="#1E1F40"/><stop offset="1" stop-color="#0A0B18"/></radialGradient></defs><rect width="{w}" height="{h}" fill="url(#b)"/></svg>'
    return Image.open(io.BytesIO(cairosvg.svg2png(bytestring=svg.encode()))).convert("RGBA")
for (w,h,oran,ad) in [(1920,1080,0.6,"IMIDO_GAMES_logo_koyu_1920x1080.png"),(1024,500,0.66,"IMIDO_GAMES_tanitim_1024x500.png")]:
    z=zemin(w,h); lw=int(w*oran); l=logo.resize((lw,int(logo.height*lw/logo.width)),Image.LANCZOS)
    lh=min(l.height,int(h*0.7))
    if l.height>lh: l=logo.resize((int(logo.width*lh/logo.height),lh),Image.LANCZOS)
    z.alpha_composite(l,((w-l.width)//2,(h-l.height)//2)); z.convert("RGB").save(f"{out}/{ad}")
l=logo.resize((2000,int(logo.height*2000/logo.width)),Image.LANCZOS); l.save(f"{out}/IMIDO_GAMES_logo_seffaf.png")
# 512 simge: gradyan kare, beyaz i + altın yıldız
s=512
svg=f'''<svg xmlns="http://www.w3.org/2000/svg" width="{s}" height="{s}"><defs>
<linearGradient id="g" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#8B5CFF"/><stop offset="1" stop-color="#FF4FA3"/></linearGradient>
<linearGradient id="gold" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFE36A"/><stop offset="1" stop-color="#FFB020"/></linearGradient></defs>
<rect width="{s}" height="{s}" rx="112" fill="url(#g)"/>
<line x1="256" y1="270" x2="256" y2="410" stroke="#FFFFFF" stroke-width="84" stroke-linecap="round"/>
<path d="M256,60 Q256,135 331,135 Q256,135 256,210 Q256,135 181,135 Q256,135 256,60Z" fill="url(#gold)"/></svg>'''
open(f"{out}/IMIDO_GAMES_simge_512.png","wb").write(cairosvg.svg2png(bytestring=svg.encode()))
