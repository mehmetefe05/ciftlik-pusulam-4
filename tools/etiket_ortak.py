"""etiket.py ile etiket_dil.py'nin ortak çizim kodu (HTML/SVG). Hepsi kendi çizimimiz.
Metinler parametre: varsayılanlar bugünkü Türkçe dokuları verir. ISARET=True iken yazı kutularına
class=f / class=fw eklenir (etiket_dil.py bu kutuları sığdırır); False iken HTML etiket.py'nin eskisiyle birebir aynıdır."""
import html, math, re
ISARET = False
def F(k='f',h=None,r=None,m=None):
    """yazı kutusu işareti: k=f/fw sığdırma türü, h=en büyük yükseklik (px), r=yazının sağ sınırı (kabın genişliğine oranı), m=en büyük yazı genişliği (px)"""
    return (f' class={k}'+(f' data-h={h}' if h else '')+(f' data-r={r}' if r else '')+(f' data-m={m}' if m else '')) if ISARET else ''
def svg(b): return f'<svg viewBox="0 0 100 100" class=art>{b}</svg>'
R = {
"kahve": '<path d="M22 40H70V62Q70 84 46 84Q22 84 22 62Z" fill="#fff" stroke="#6b3a1e" stroke-width="4"/><path d="M70 46Q86 46 84 58Q82 68 70 66" fill="none" stroke="#6b3a1e" stroke-width="5"/><ellipse cx="46" cy="42" rx="22" ry="5" fill="#5a2d12"/><path d="M36 30Q30 20 38 12M50 30Q44 20 52 12" stroke="#c9a27a" stroke-width="3" fill="none"/>',
"misir": '<ellipse cx="50" cy="52" rx="16" ry="34" fill="#f6c21c" stroke="#d99a0c" stroke-width="3"/>'+''.join(f'<circle cx="{42+(i%3)*8}" cy="{26+(i//3)*9}" r="3.2" fill="#ffe46a"/>' for i in range(18))+'<path d="M50 88Q20 70 30 30Q36 64 50 88Q64 64 70 30Q80 70 50 88Z" fill="#5aa83a"/>',
"sakiz": '<rect x="18" y="30" width="64" height="40" rx="8" fill="#fff" stroke="#e8418a" stroke-width="4"/><rect x="26" y="38" width="22" height="24" rx="5" fill="#ff8fc0"/><rect x="52" y="38" width="22" height="24" rx="5" fill="#8fd9ff"/>',
"pil": '<rect x="24" y="22" width="52" height="64" rx="8" fill="#1d1d24"/><rect x="24" y="22" width="52" height="22" rx="8" fill="#e8b21f"/><rect x="42" y="14" width="16" height="8" fill="#9aa0a6"/><path d="M52 50L40 68H50L46 82L60 62H50Z" fill="#ffd21f"/>',
"kalem": '<rect x="24" y="16" width="44" height="64" rx="4" fill="#fff" stroke="#1c5fb8" stroke-width="4"/>'+''.join(f'<path d="M30 {30+i*10}H62" stroke="#9fc4ef" stroke-width="2"/>' for i in range(5))+'<path d="M74 20L82 28L56 80L46 84L48 74Z" fill="#ffd21f" stroke="#b07a10" stroke-width="2"/>',
"bebek": '<circle cx="50" cy="44" r="24" fill="#ffd9b8"/><circle cx="41" cy="42" r="3" fill="#33241a"/><circle cx="59" cy="42" r="3" fill="#33241a"/><path d="M42 54Q50 60 58 54" stroke="#c0504d" stroke-width="3" fill="none"/><path d="M30 30Q50 6 70 30Q50 22 30 30Z" fill="#8fd0ff"/><path d="M28 78Q50 64 72 78V88H28Z" fill="#8fd0ff"/>',
"pizza": '<path d="M50 14L86 80Q50 92 14 80Z" fill="#f2b84b" stroke="#c98a2a" stroke-width="4"/><path d="M50 26L78 76Q50 84 22 76Z" fill="#e8442c"/>'+''.join(f'<circle cx="{c[0]}" cy="{c[1]}" r="5" fill="#fff6d0"/>' for c in((44,52),(58,62),(38,70),(54,42)))+''.join(f'<circle cx="{c[0]}" cy="{c[1]}" r="4" fill="#8c1b16"/>' for c in((50,66),(62,74),(42,60))),
"bugday": ''.join(f'<g transform="rotate({a} 50 95)"><path d="M50 95V30" stroke="#b9771a" stroke-width="2.5"/>'+''.join(f'<ellipse cx="{50+s*6}" cy="{30+i*9}" rx="4.2" ry="7.5" transform="rotate({s*28} {50+s*6} {30+i*9})" fill="#f3b63a" stroke="#b9771a"/>' for i in range(5) for s in(-1,1))+'<ellipse cx="50" cy="20" rx="4" ry="8" fill="#f3b63a" stroke="#b9771a"/></g>' for a in(-24,0,24)),
"pirinc": '<path d="M12 50H88Q84 90 50 90T12 50Z" fill="#c8502d"/><path d="M12 50H88L86 58H14Z" fill="#f0d7a0"/><path d="M16 50Q20 20 50 20T84 50Z" fill="#fff"/>'+''.join(f'<ellipse cx="{24+(i*17)%54}" cy="{30+(i*11)%20}" rx="5" ry="2" transform="rotate({i*47} {24+(i*17)%54} {30+(i*11)%20})" fill="#e7e2d0"/>' for i in range(16)),
"cay": '<ellipse cx="50" cy="88" rx="38" ry="7" fill="#fff"/><path d="M33 18H67Q62 42 64 54Q70 70 60 84H40Q30 70 36 54Q38 42 33 18Z" fill="#fff" opacity=".45"/><path d="M34.500 26H65.500Q61.500 43 63 55Q68 70 59 82H41Q32 70 37 55Q38.500 43 34.500 26Z" fill="#b5360e"/><path d="M40 30Q42 45 41 55" stroke="#ffb27a" stroke-width="3" fill="none"/>',
"seker": ''.join(f'<g transform="translate({x} {y})"><path d="M0 8L16 0L32 8L16 16Z" fill="#fff"/><path d="M0 8L16 16V34L0 26Z" fill="#cfe0f2"/><path d="M32 8L16 16V34L32 26Z" fill="#e6eff9"/></g>' for x,y in((18,52),(50,52),(34,24),(34,62))),
"domates": '<circle cx="38" cy="56" r="28" fill="#e8301f"/><circle cx="68" cy="64" r="24" fill="#f2452e"/><path d="M38 30l-12-6 10 10-8 6 12-3 8 8-1-11 11-3-12-2z" fill="#2f8f36"/><path d="M68 42l-9-4 7 7-5 5 8-2 6 5 0-8 8-3-9-1z" fill="#2f8f36"/><ellipse cx="28" cy="50" rx="5" ry="8" fill="#fff" opacity=".4"/>',
"biskuvi": ''.join(f'<g transform="translate({x} {y}) rotate({a})"><rect x="-24" y="-17" width="48" height="34" rx="5" fill="#e9b765" stroke="#b97a2b" stroke-width="3" stroke-dasharray="5 2"/>'+''.join(f'<circle cx="{i*12-12}" cy="{j*11-5}" r="1.800" fill="#a96a20"/>' for i in range(3) for j in range(2))+'</g>' for x,y,a in((36,38,-14),(62,62,12))),
"cips": ''.join(f'<g transform="translate({x} {y}) rotate({a})"><ellipse rx="25" ry="17" fill="#f9c846" stroke="#d98f14" stroke-width="2.500"/><path d="M-17 2Q0 -12 17 2" stroke="#fff0b0" stroke-width="4" fill="none"/></g>' for x,y,a in((34,36,-25),(66,44,20),(46,70,-5))),
"cikolata": '<g transform="rotate(-10 50 50)">'+''.join(f'<rect x="{18+i*22}" y="{14+j*19}" width="20" height="17" rx="3" fill="#7d3a1c" stroke="#3b170a" stroke-width="2"/><path d="M{21+i*22} {17+j*19}h14" stroke="#b4683c" stroke-width="2"/>' for i in range(3) for j in range(4))+'</g>',
"aycicek": ''.join(f'<ellipse cx="50" cy="20" rx="8" ry="19" fill="#ffc91c" stroke="#e59a0a" transform="rotate({i*24} 50 50)"/>' for i in range(15))+'<circle cx="50" cy="50" r="21" fill="#4b2a12"/>'+''.join(f'<circle cx="{50+((i*37)%30-15)}" cy="{50+((i*23)%28-14)}" r="1.600" fill="#c08a3c"/>' for i in range(22)),
"gofret": '<g transform="rotate(-12 50 50)">'+''.join(f'<rect x="10" y="{28+i*10}" width="80" height="10" fill="{"#e8b76a" if i%2==0 else "#5b2a14"}"/>' for i in range(5))+'<path d="M10 28l8-8h80l-8 8z" fill="#f4cf8d"/></g>',
"kopuk": ''.join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#fff" opacity=".55" stroke="#fff" stroke-width="2"/><circle cx="{x-r*.35}" cy="{y-r*.35}" r="{r*.22}" fill="#fff"/>' for x,y,r in((40,56,26),(72,38,16),(70,72,13),(26,24,11),(52,16,7),(88,62,6))),
"yaprak": '<path d="M50 92Q48 50 20 18" stroke="#3c6b22" stroke-width="4" fill="none"/>'+''.join(f'<ellipse cx="{x}" cy="{y}" rx="7" ry="17" transform="rotate({a} {x} {y})" fill="#4f8c2c"/>' for x,y,a in((20,42,-70),(48,36,30),(30,64,-75),(62,58,45),(14,22,-30)))+'<ellipse cx="68" cy="36" rx="10" ry="13" fill="#8fae2c"/><ellipse cx="38" cy="82" rx="9" ry="12" fill="#7d9c22"/>',
"inek": '<path d="M0 70Q25 52 50 66T100 60V100H0Z" fill="#5db14a"/><g><rect x="28" y="38" width="44" height="26" rx="10" fill="#fff"/><path d="M34 38h16q2 16-10 14T34 38z" fill="#333"/><path d="M60 64q-4-14 8-14v12z" fill="#333"/><rect x="33" y="60" width="6" height="16" fill="#fff"/><rect x="60" y="60" width="6" height="16" fill="#fff"/><rect x="66" y="28" width="20" height="18" rx="7" fill="#fff"/><rect x="74" y="37" width="15" height="10" rx="5" fill="#f4a9a0"/><circle cx="74" cy="34" r="2" fill="#222"/><path d="M66 30l-6-5M80 28l5-6" stroke="#caa36a" stroke-width="3"/></g>',
"damla": '<path d="M50 10Q78 48 78 64A28 28 0 0 1 22 64Q22 48 50 10Z" fill="#1473c4"/><path d="M36 60a14 14 0 0 0 12 18" stroke="#fff" stroke-width="5" fill="none" stroke-linecap="round"/>',
"dag": '<path d="M2 84L34 26L52 56L66 36L98 84Z" fill="#0c5aa6"/><path d="M34 26L46 46L38 52L32 44L24 48Z" fill="#fff"/><path d="M66 36L76 52L68 54L62 48L58 49Z" fill="#fff"/><path d="M0 88q12-8 25 0t25 0 25 0 25 0" stroke="#38a3e8" stroke-width="5" fill="none"/>',
"kase": '<path d="M12 46H88Q84 86 50 86T12 46Z" fill="#2a7fd0"/><path d="M14 46Q30 28 50 34T86 46Z" fill="#fff" stroke="#d5e4f2"/><path d="M50 34q-4-14 8-18q-2 8 4 12" fill="#fff" stroke="#d5e4f2" stroke-width="2"/>',
"mercimek": ''.join(f'<ellipse cx="{50+((i*41)%66-33)}" cy="{62+((i*29)%40-20)}" rx="9" ry="6.5" transform="rotate({i*37} {50+((i*41)%66-33)} {62+((i*29)%40-20)})" fill="{"#f08a2c" if i%3 else "#d9601a"}" stroke="#b84c12"/>' for i in range(34)),
"petek": ''.join(f'<path d="M{x} {y-15}l13 7.5v15l-13 7.5l-13-7.5v-15z" fill="{c}" stroke="#a8620c" stroke-width="3"/>' for x,y,c in((37,30,'#f6b52c'),(63,30,'#e89a17'),(24,53,'#e89a17'),(50,53,'#ffc944'),(76,53,'#f6b52c'),(37,76,'#ffc944'),(63,76,'#e89a17'))),
"cilek": '<path d="M50 92Q14 66 20 40Q30 24 50 32Q70 24 80 40Q86 66 50 92Z" fill="#e5263c"/>'+''.join(f'<ellipse cx="{x}" cy="{y}" rx="2" ry="3.4" fill="#ffe08a"/>' for x,y in((36,46),(50,48),(64,46),(42,60),(58,60),(50,72),(32,56),(68,56)))+'<path d="M50 34L30 22l14 0-2-12 8 9 8-9-2 12 14 0z" fill="#3c9a3a"/>',
"limon": '<ellipse cx="46" cy="54" rx="34" ry="26" transform="rotate(-18 46 54)" fill="#ffd91c" stroke="#d9a90c" stroke-width="3"/><circle cx="66" cy="66" r="22" fill="#fff6b8" stroke="#f1c40f" stroke-width="5"/>'+''.join(f'<path d="M66 66L{66+17*__import__("math").cos(a*.785):.1f} {66+17*__import__("math").sin(a*.785):.1f}" stroke="#f1c40f" stroke-width="3"/>' for a in range(8))+'<path d="M22 34Q10 18 30 14Q40 26 22 34z" fill="#4c9a35"/>',
"dis": '<path d="M28 24Q40 14 50 22Q60 14 72 24Q82 38 70 58Q68 88 60 88Q54 88 50 64Q46 88 40 88Q32 88 30 58Q18 38 28 24Z" fill="#fff" stroke="#9fd6ea" stroke-width="3"/><path d="M78 16l3 8 8 3-8 3-3 8-3-8-8-3 8-3z" fill="#ffe14a"/>',
"gul": ''.join(f'<circle cx="{50+22*__import__("math").cos(a*1.257):.1f}" cy="{48+22*__import__("math").sin(a*1.257):.1f}" r="17" fill="#f7a8c4"/>' for a in range(5))+'<circle cx="50" cy="48" r="14" fill="#e85f8e"/><path d="M50 64v30M50 84q14-4 18-16" stroke="#4c9a35" stroke-width="5" fill="none"/>',
"rulo": ''.join(f'<g transform="translate({x} {y})"><rect x="-19" y="-14" width="38" height="30" fill="#fff" stroke="#c8d6df" stroke-width="2"/><ellipse cy="-14" rx="19" ry="9" fill="#fff" stroke="#c8d6df" stroke-width="2"/><ellipse cy="-14" rx="6" ry="3" fill="#b99468"/></g>' for x,y in((30,38),(70,38),(50,72))),
"peynir": '<path d="M10 62L70 28L90 44V78H10Z" fill="#fffdf4" stroke="#d9cfa8" stroke-width="3"/><path d="M10 62H90V78H10Z" fill="#f2ebd0"/><circle cx="36" cy="60" r="5" fill="#e0d5ae"/><circle cx="62" cy="50" r="4" fill="#e0d5ae"/><circle cx="70" cy="68" r="4" fill="#d9cfa8"/>',
"tereyagi": '<path d="M8 74H92L86 84H14Z" fill="#cfe0ea"/><path d="M18 46H66L82 38H34Z" fill="#fff1a6"/><path d="M18 46H66V74H18Z" fill="#ffd94a"/><path d="M66 46L82 38V66L66 74Z" fill="#f0be22"/>',
"portakal": '<circle cx="44" cy="56" r="30" fill="#ff8c1a"/><circle cx="68" cy="66" r="21" fill="#fff0d0" stroke="#ff8c1a" stroke-width="5"/>'+''.join(f'<path d="M68 66L{68+16*__import__("math").cos(a*.785):.1f} {66+16*__import__("math").sin(a*.785):.1f}" stroke="#ff8c1a" stroke-width="4"/>' for a in range(8))+'<path d="M44 28Q50 10 70 14Q66 30 44 28z" fill="#4c9a35"/>',
"sucuk": '<path d="M22 60A28 28 0 1 1 50 84" fill="none" stroke="#7d1b12" stroke-width="20" stroke-linecap="round"/><path d="M22 60A28 28 0 1 1 50 84" fill="none" stroke="#a8321f" stroke-width="12" stroke-linecap="round"/>'+''.join(f'<circle cx="{x}" cy="{y}" r="2" fill="#f2c9a0"/>' for x,y in((26,46),(40,34),(58,32),(72,42),(77,58),(68,76))),
"dondurma": '<path d="M32 54L50 96L68 54Z" fill="#e0a052" stroke="#b5772e" stroke-width="3"/><circle cx="37" cy="42" r="17" fill="#fff3dc"/><circle cx="63" cy="42" r="17" fill="#f49ab6"/><circle cx="50" cy="26" r="17" fill="#8a4b2a"/>',
"kiyma": '<ellipse cx="50" cy="60" rx="40" ry="26" fill="#c23a2e"/>'+''.join(f'<path d="M{20+i*9} {48+(i%3)*8}q6-8 12 0" stroke="#f08a78" stroke-width="4" fill="none"/>' for i in range(7)),
"tavuk": '<path d="M30 70Q16 40 40 26Q66 14 76 40Q84 62 58 68L44 86Q38 94 32 88Q26 82 34 76Z" fill="#e8a24a" stroke="#b8721a" stroke-width="3"/><circle cx="30" cy="88" r="7" fill="#f7efe0"/><circle cx="38" cy="94" r="6" fill="#f7efe0"/>',
"kofte": ''.join(f'<ellipse cx="{x}" cy="{y}" rx="16" ry="11" fill="#8a4220" stroke="#5a2a10" stroke-width="3"/><path d="M{x-8} {y-2}l4 2M{x+4} {y-4}l3 3" stroke="#c88a5a" stroke-width="2"/>' for x,y in((30,44),(64,40),(44,66),(76,66))),
"balik": '<path d="M12 50Q40 18 72 42L90 28V72L72 58Q40 82 12 50Z" fill="#8fc4e8" stroke="#3a7ab0" stroke-width="3"/><circle cx="26" cy="46" r="4" fill="#123"/><path d="M44 36q6 14 0 28M56 38q6 12 0 24" stroke="#3a7ab0" stroke-width="2" fill="none"/>',
"yumurta": '<ellipse cx="38" cy="54" rx="20" ry="26" fill="#f0cda4"/><ellipse cx="64" cy="58" rx="19" ry="24" fill="#fbe7cf"/>',
}
def barkod(seed, w=120, h=70):
    x=6; s=''; v=seed*7919+13
    while x<w-8:
        v=(v*1103515245+12345)&0x7fffffff; b=1+(v>>16)%4
        s+=f'<rect x="{x}" y="5" width="{b}" height="{h-18}" fill="#111"/>'; x+=b+1+(v>>20)%3
    return f'<svg width="{w}" height="{h}" viewBox="0 0 {w} {h}" style="background:#fff;border-radius:3px">{s}<text x="{w/2}" y="{h-3}" font-size="9" text-anchor="middle" font-family="DejaVu Sans Mono">869{(seed*918273)%10**9:09d}</text></svg>'
def koyu(c):
    r,g,b=[int(c[i:i+2],16) for i in(1,3,5)]; return (r*.3+g*.59+b*.11)<150
CSS='<style>*{margin:0;box-sizing:border-box}body{background:transparent}.art{width:100%;height:100%;display:block}</style>'
def lale(c,o=1): return f'<path d="M50 88V58M50 60Q24 52 28 16Q40 22 50 12Q60 22 72 16Q76 52 50 60Z" fill="{c}" stroke="{c}" stroke-width="4" opacity="{o}"/><path d="M50 80Q30 78 24 62Q44 62 50 80Q56 62 76 62Q70 78 50 80" fill="{c}" opacity="{o}"/>'
def bina(x,w,h,c,dk,ad,tc,kat=3,m=None):
    # m: tabeladaki yazının en fazla genişliği (px); önündeki ağaç yazıyı örtmesin (yalnız sığdırmada kullanılır)
    pen=''
    for k in range(kat):
        for i in range(3):
            ww=w*.2
            pen+=f'<div style="position:absolute;left:{w*(.09+i*.31)}px;top:{30+k*((h-30)/kat)}px;width:{ww}px;height:{(h-30)/kat*.62}px;background:linear-gradient(135deg,#6f93ad,#3f5d74 60%,#86a9bf);border:5px solid #f3ede0;box-shadow:0 6px 0 {dk}"></div>'
    tente=''.join(f'<div style="position:absolute;left:{i*w/12}px;width:{w/12}px;top:{h+56}px;height:44px;background:{tc if i%2 else "#fff7e8"};border-radius:0 0 12px 12px"></div>' for i in range(12))
    return f'''<div style="position:absolute;left:{x}px;bottom:0;width:{w}px;height:{h+250}px;background:linear-gradient({c},{c} 70%,{dk});box-shadow:inset -10px 0 0 #0002">{pen}
    <div style="position:absolute;left:4%;right:4%;top:{h}px;height:56px;background:{tc};color:#fff;text-align:center;font:900 34px/56px Montserrat"{F(m=m)}>{ad}</div>{tente}
    <div style="position:absolute;left:6%;width:56%;top:{h+104}px;bottom:24px;background:linear-gradient(120deg,#ffe6b0,#9fb7c4 50%,#dfeaf0);border:7px solid #4a3a2c"></div><div style="position:absolute;left:68%;width:24%;top:{h+104}px;bottom:0;background:linear-gradient(120deg,#8a5a34,#6b4224);border:7px solid #4a3a2c"></div></div>'''
def agac(x,r): return f'<div style="position:absolute;left:{x-9}px;bottom:0;width:18px;height:190px;background:#5d4128"></div>'+''.join(f'<div style="position:absolute;left:{x+dx*r-r*.6}px;bottom:{170+dy*r}px;width:{r*1.2}px;height:{r*1.1}px;border-radius:50%;background:{c}"></div>' for dx,dy,c in((-.45,0,'#3f7a35'),(.45,.1,'#4a8a3c'),(0,.5,'#5c9d47'),(0,.05,'#3a7030')))
IK={'kasa':'<rect x="14" y="46" width="72" height="38" rx="7"/><rect x="26" y="14" width="48" height="26" rx="5"/><rect x="44" y="38" width="12" height="12"/><rect x="24" y="66" width="52" height="7" rx="3.5" fill="#0005"/>',
'raf':'<rect x="12" y="10" width="9" height="80" rx="3"/><rect x="79" y="10" width="9" height="80" rx="3"/><rect x="12" y="38" width="76" height="8"/><rect x="12" y="74" width="76" height="8"/><rect x="26" y="16" width="14" height="22" rx="2"/><circle cx="54" cy="29" r="9"/><rect x="66" y="20" width="10" height="18" rx="2"/><rect x="28" y="56" width="22" height="18" rx="2"/><rect x="58" y="50" width="14" height="24" rx="2"/>',
'dolap':'<path d="M22 6h56a6 6 0 0 1 6 6v72a6 6 0 0 1-6 6H22a6 6 0 0 1-6-6V12a6 6 0 0 1 6-6zM26 16v22h48V16zM26 48v32h48V48z" fill-rule="evenodd"/><rect x="34" y="22" width="9" height="16" rx="2"/><rect x="50" y="26" width="16" height="12" rx="2"/><rect x="36" y="58" width="12" height="22" rx="3"/><rect x="56" y="62" width="10" height="18" rx="3"/>',
'yildiz':'<path d="M50 6l13 28 31 4-23 21 6 31-27-15-27 15 6-31L6 38l31-4z"/>',
'saat':'<path d="M50 8a42 42 0 1 0 .01 0zM50 18a32 32 0 1 1-.01 0z" fill-rule="evenodd"/><path d="M46 28h8v20l14 10-5 7-17-13z"/>',
'para':'<path d="M50 6a44 44 0 1 0 .01 0z"/><path d="M42 24v52M30 46l30-12M30 60l30-12M42 76q28 0 28-26" stroke="#0007" stroke-width="8" fill="none" stroke-linecap="round"/>',
'el':'<path d="M38 52V16a8 8 0 0 1 16 0v28l22 5q9 3 8 13l-4 24q-2 10-12 10H46q-8 0-13-8L16 64q-4-7 3-11 6-3 11 2z" stroke="#222" stroke-width="5"/>',
'tablet':'<path d="M20 6h60a8 8 0 0 1 8 8v72a8 8 0 0 1-8 8H20a8 8 0 0 1-8-8V14a8 8 0 0 1 8-8zM22 16v60h56V16zM50 80a5 5 0 1 0 .01 0z" fill-rule="evenodd"/><rect x="30" y="52" width="9" height="16"/><rect x="45" y="40" width="9" height="28"/><rect x="60" y="26" width="9" height="42"/>',
'kamyon':'<path d="M4 24h54v44H4zM62 36h18l14 16v16H62z"/><circle cx="24" cy="74" r="11" stroke="#0006" stroke-width="5"/><circle cx="76" cy="74" r="11" stroke="#0006" stroke-width="5"/>',
'yukselt':'<path d="M50 6l36 38H64v24H36V44H14zM36 76h28v12H36z"/>',
'kisi':'<circle cx="50" cy="28" r="20"/><path d="M12 92Q12 54 50 54T88 92z"/>',
'defter':'<path d="M18 8h58a8 8 0 0 1 8 8v68a8 8 0 0 1-8 8H18zM34 26v8h36v-8zM34 44v8h36v-8zM34 62v8h24v-8z" fill-rule="evenodd"/>',
'gorev':'<path d="M20 10h60v80H20zM30 24l6 7 11-13-5-4-6 8-3-3zM54 22v8h18v-8zM30 50l6 7 11-13-5-4-6 8-3-3zM54 48v8h18v-8zM32 70v8h40v-8z" fill-rule="evenodd"/>',
'kilit':'<path d="M24 44h52v44H24z"/><path d="M34 46V30q0-18 16-18t16 18v16" fill="none" stroke="#fff" stroke-width="9"/>',
'urun':'<path d="M14 30L50 10l36 20v42L50 92 14 72z"/><path d="M14 30l36 20 36-20M50 50v42" stroke="#0005" stroke-width="5" fill="none"/>',
'arti':'<path d="M40 10h20v30h30v20H60v30H40V60H10V40h30z"/>',
'poset':'<path d="M18 36h64l6 54H12z"/><path d="M32 46V24q0-14 18-14t18 14v22" fill="none" stroke="#fff" stroke-width="8"/>',
'menu':'<rect x="14" y="20" width="72" height="13" rx="6.500"/><rect x="14" y="44" width="72" height="13" rx="6.500"/><rect x="14" y="68" width="72" height="13" rx="6.500"/>'}
IK2={'rakip':'<path d="M10 90V40l20-14v64zM36 90V20l28-14v84zM70 90V46l20 10v34z"/>','rozet':'<circle cx="50" cy="40" r="30"/><path d="M30 62L22 96l28-14 28 14-8-34z"/><circle cx="50" cy="40" r="16" fill="#0005"/>','fiyat':'<path d="M10 50L50 10h38v38L48 88zM70 22a8 8 0 1 0 .01 0z" fill-rule="evenodd"/>','gorunum':'<path d="M20 70q-10 0-10 12 0 10 14 10 18 0 20-22zM46 64L86 14l6 6-42 48z"/>','sube':'<path d="M6 44L50 10l44 34v6H6zM14 50h72v42H14z"/><rect x="40" y="62" width="20" height="30" fill="#0005"/>','olay':'<path d="M50 6L94 88H6z"/><rect x="45" y="34" width="10" height="30" fill="#0006"/><rect x="45" y="70" width="10" height="10" fill="#0006"/>'}
def n(s):
    """yazının görünen uzunluğu (HTML kaçışları/etiketleri sayılmaz)"""
    return max(1, len(html.unescape(re.sub(r'<[^>]+>', '', s))))
def on(u, w, h, tip):
    """ön yüz: w x h piksel"""
    c1,c2=u['c1'],u['c2']; yatay=w>h*1.15
    t1="#fff" if koyu(c1) else "#17375e"
    t2="#fff" if koyu(c2) else (c1 if koyu(c1) else "#222")
    k=min(w,h)
    fs=min(h*.17, w*1.22/n(u['ad'])) if not yatay else min(h*.32, w*.56*1.28/n(u['ad']))
    if tip=='loft':
        f2=min(h*.34, w*.50*1.28/n(u['ad'])); a=min(h*.62,w*.2)
        ic=f'''<div style="position:absolute;left:12%;right:12%;bottom:-30%;height:62%;border-radius:50%;background:{c2}"></div>
        <div style="position:absolute;left:1%;top:{h*.2}px;width:{a}px;height:{a}px">{svg(R[u['res']])}</div><div style="position:absolute;right:1%;top:{h*.2}px;width:{a}px;height:{a}px">{svg(R[u['res']])}</div>
        <div style="position:absolute;left:0;right:0;top:8%;text-align:center;font:italic 800 {min(h*.17,w*.08)}px Lora;color:{t1}"{F()}>{u['marka']}</div>
        <div style="position:absolute;left:0;right:0;top:{h*.46-f2*.55}px;text-align:center;font:900 {f2}px/1.1 Montserrat;color:{t1};text-shadow:0 2px 0 #0005"{F()}>{u['ad']}</div>
        <div style="position:absolute;left:0;right:0;bottom:7%;text-align:center;font:800 {min(h*.12,w*.045)}px Montserrat;color:{t2}"{F()}>{u['alt']}</div>'''
    elif yatay:
        ic=f'''<div style="position:absolute;right:-{w*.06}px;top:-{h*.1}px;width:{w*.46}px;height:{h*1.2}px;border-radius:50%;background:{c2}"></div>
        <div style="position:absolute;right:{w*.19-min(h*.8,w*.36)/2}px;top:{h/2-min(h*.8,w*.36)/2}px;width:{min(h*.8,w*.36)}px;height:{min(h*.8,w*.36)}px">{svg(R[u['res']])}</div>
        <div style="position:absolute;left:6%;top:12%;font:italic 800 {min(h*.15,w*.085)}px Lora;color:{t1}"{F(r=.6)}>{u['marka']}</div>
        <div style="position:absolute;left:6%;top:34%;font:900 {fs}px Montserrat;color:{t1};letter-spacing:-.02em;text-shadow:0 2px 0 #0005"{F(r=.6)}>{u['ad']}</div>
        <div style="position:absolute;left:6%;bottom:11%;font:700 {min(h*.1,w*.05)}px Montserrat;color:{t2};background:{c2};padding:1% 3%;border-radius:99px"{F(r=.6)}>{u['alt']}</div>'''
    else:
        ic=f'''<div style="position:absolute;left:-15%;right:-15%;top:40%;bottom:-6%;border-radius:50% 50% 0 0/22% 22% 0 0;background:{c2}"></div>
        <div style="position:absolute;left:0;right:0;top:6%;text-align:center;font:italic 800 {min(h*.085,w*1.5/n(u['marka']))}px Lora;color:{t1}"{F()}>{u['marka']}</div>
        <div style="position:absolute;left:0;right:0;top:17%;text-align:center;font:900 {fs}px Montserrat;color:{t1};letter-spacing:-.02em;text-shadow:0 3px 0 #0005"{F()}>{u['ad']}</div>
        <div style="position:absolute;left:50%;top:44%;width:{min(w*.8,h*.42)}px;transform:translateX(-50%)">{svg(R[u['res']])}</div>
        <div style="position:absolute;left:0;right:0;bottom:4%;text-align:center;font:800 {min(h*.05,w*.085)}px Montserrat;color:{t2}"{F()}>{u['alt']}</div>'''
    return f'<div style="position:absolute;overflow:hidden;width:{w}px;height:{h}px;background:linear-gradient(160deg,{c1},{c1} 60%,color-mix(in srgb,{c1} 82%,#000))">{ic}</div>'
def yan(u,w,h,i):
    t="#fff" if koyu(u['c1']) else "#17375e"
    sat=''.join(f'<div style="height:2px;margin:5px 12%;background:{t};opacity:.5;width:{50+(j*37)%30}%"></div>' for j in range(int(h/46)))
    return f'''<div style="position:absolute;overflow:hidden;width:{w}px;height:{h}px;background:{u['c1']}"><div style="text-align:center;padding-top:8%;font:italic 800 {w*.14}px Lora;color:{t}"{F()}>{u['marka']}</div>{sat}<div style="position:absolute;bottom:6%;left:50%;transform:translateX(-50%) scale({min(1,w*.8/120)})">{barkod(i)}</div></div>'''

def urun_sayfalari(U, M=None):
    """Ürün etiketleri. M: {anahtar: (marka, ad, alt)} (HTML'e hazır). Döner: (sayfa listesi, uv)"""
    uv={}; sayfa=[]
    for i,(k,u) in enumerate(U.items()):
        if 'marka' not in u: continue
        if M and k in M: u=dict(u); u['marka'],u['ad'],u['alt']=M[k]
        w,h,d=u['b']; W=H=512
        def yer(x,y,s): return f'<div style="position:absolute;left:{x}px;top:{y}px">{s}</div>'
        if u['tip'] in('kutu','karton','poset','yumurta'):
            if w>h*1.0:
                if u['tip']=='yumurta':
                    fw,fh=512,220; g=yer(0,0,on(u,fw,fh,''))+f'<div style="position:absolute;left:0;top:220px;width:256px;height:292px;background:{u["c1"]}"></div><div style="position:absolute;left:256px;top:220px;width:256px;height:292px;background:linear-gradient(#f6d9b4,#dcae7c)"></div>'
                    uv[k]=dict(on=[0,0,fw,fh],kap=[20,260,200,200],yum=[256,220,256,292])
                else:
                    fw,fh=512,int(512*h/w); sw,sh=int(512*d/w*1.0),0
                    g=yer(0,0,on(u,fw,fh,''))+yer(0,fh,yan(u,int(fh*d/h) if 0 else 200,512-fh,i))+f'<div style="position:absolute;left:200px;top:{fh}px;width:312px;height:{512-fh}px;background:{u["c1"]}"><div style="padding:10% 6%;font:900 44px Montserrat;color:{"#fff" if koyu(u["c1"]) else "#17375e"}"{F("fw")}>{u["ad"]}</div></div>'
                    uv[k]=dict(on=[0,0,fw,fh],yan=[0,fh,200,512-fh],ust=[200,fh,312,512-fh])
            else:
                fw,fh=min(352,int(512*w/h)),512; sw=min(512-fw,int(512*d/h)) if u['tip']!='poset' else 512-fw
                g=yer(0,0,on(u,fw,fh,''))+yer(fw,0,yan(u,512-fw,360,i))+f'<div style="position:absolute;left:{fw}px;top:360px;width:{512-fw}px;height:152px;background:{u["c1"]}"></div>'
                uv[k]=dict(on=[0,0,fw,fh],yan=[fw,0,512-fw,360],ust=[fw+10,380,512-fw-20,110])
            for a in uv[k]: uv[k][a]=[v/512 for v in uv[k][a]]
        else:
            W=1024
            cev=math.pi*(w+d)/2;
            bant={'salca':(.06,.94),'deterjan':(.22,.78),'ayran':(.02,.86),'gazoz':(.12,.52),'su':(.20,.55),'yogurt':(.03,.80)}.get(k) or u['bant']
            kap={'salca':'#cfd3d6','deterjan':'#e23b2e','ayran':'#e9eef2','gazoz':'#d8232a','su':'#0c5aa6','yogurt':'#2a7fd0'}.get(k) or u['kap']
            govde={'deterjan':'#1767d1','gazoz':'#1f7f45','su':'#a9daf4','salca':'#cfd3d6'}.get(k) or u.get('gov','#fdfdfb')
            lh=int(512*(bant[1]-bant[0])); ly=int(512*(1-bant[1]))
            uu=dict(u)
            if 'l1' in u: uu['c1'],uu['c2']=u['l1'],u['l2']
            if k=='gazoz': uu['c1'],uu['c2']='#ffe14a','#2f9e56'
            if k=='su': uu['c1'],uu['c2']='#0c5aa6','#e8f6ff'
            if k=='ayran': uu['c1'],uu['c2']='#1473c4','#f7f9fb'
            if k=='yogurt': uu['c1'],uu['c2']='#2a7fd0','#ffe28a'
            # fiziksel oran: genişlik cev/2, yükseklik lh
            fh=h*(bant[1]-bant[0]); ew=int(512); eh=int(512*fh/(cev/2));
            lab=on(uu,ew,max(eh,60),'loft')
            sc=lh/max(eh,60)
            g=f'<div style="position:absolute;width:1024px;height:512px;background:{govde}"></div><div style="position:absolute;width:1024px;height:{max(2,int(512*.035))}px;top:0;background:{kap}"></div>'
            for x in(-256,256,768): g+=f'<div style="position:absolute;left:{x}px;top:{ly}px;transform-origin:0 0;transform:scale(1,{sc})">{lab}</div>'
            uv[k]=dict(bant=bant)
        sayfa.append((k,W,H,g))
    return sayfa, uv

# --- banknotlar ve madeni paralar, Türkçe (kendi tasarımımız, gerçek para değil)
RENK={200:('#c9579a','#8d2f6b'),100:('#3f7fc9','#1f4f8f'),50:('#e08a3a','#a65614'),20:('#58a86a','#2b6e3d'),10:('#d4574f','#962d28'),5:('#a0825c','#6b5234')}
def banknot(a,b,buyuk,ad):
    """512x256 banknot; buyuk: (yazı HTML, yazı boyu px, ek stil)"""
    des=''.join(f'<circle cx="256" cy="128" r="{r}" fill="none" stroke="{b}" stroke-opacity=".22" stroke-width="3" stroke-dasharray="{6+r%9} 5"/>' for r in range(20,260,13))
    yazi,fb,ek=buyuk
    return f'''<div style="position:absolute;width:512px;height:256px;background:linear-gradient(100deg,{a},color-mix(in srgb,{a} 45%,#fff) 55%,{a});overflow:hidden">
    <svg width=512 height=256 style="position:absolute">{des}<rect x="9" y="9" width="494" height="238" fill="none" stroke="{b}" stroke-width="5"/></svg>
    <svg viewBox="0 0 100 100" style="position:absolute;right:26px;top:38px;width:180px;height:180px">{lale(b)}</svg>
    <div style="position:absolute;left:28px;top:34px;{ek}font:900 {fb}px/1 Montserrat;color:{b};letter-spacing:-.05em"{F()}>{yazi}</div>
    <div style="position:absolute;left:32px;bottom:24px;{'width:448px;white-space:nowrap;' if ISARET else ''}font:800 34px Montserrat;color:{b}"{F()}>{ad}</div></div>'''
def madeni(a,b,ic,yazi,fb,ust,kelime,yc,kc):
    """256x256 madeni para; ic: ortadaki ikinci maden (svg) ya da ''"""
    gen='width:200px;left:28px;white-space:nowrap;' if ISARET else 'width:256px;'
    gen2='width:180px;left:38px;white-space:nowrap;' if ISARET else 'width:256px;'
    return f'''<div style="position:absolute;width:256px;height:256px;background:{b}"></div><svg viewBox="0 0 256 256" width=256 height=256 style="position:absolute"><defs><radialGradient id=g cx=".35" cy=".3"><stop offset="0" stop-color="#fffbe8"/><stop offset=".45" stop-color="{a}"/><stop offset="1" stop-color="{b}"/></radialGradient></defs><circle cx=128 cy=128 r=127 fill="{b}"/><circle cx=128 cy=128 r=114 fill="url(#g)"/>{ic}</svg>
    <div style="position:absolute;{gen}top:{ust}px;text-align:center;font:900 {fb}px/1 Montserrat;color:{yc}"{F()}>{yazi}</div><div style="position:absolute;{gen2}top:172px;text-align:center;font:800 34px/1 Montserrat;color:{kc}"{F()}>{kelime}</div>'''
def para_tr():
    sayfa=[]
    for v,(a,b) in RENK.items():
        sayfa.append((f'para_{v}',512,256,banknot(a,b,(v,150 if v<100 else 124,''),'MAHALLE LİRASI')))
    for v,(a,b,t) in {100:('#e9c768','#a87d1f','1'),50:('#e6cf8e','#8d7430','50'),25:('#d9dde0','#7f878c','25')}.items():
        sayfa.append((f'madeni_{v}',256,256,madeni(a,b,'<circle cx=128 cy=128 r=80 fill="#e3e6e8" stroke="#8f979c" stroke-width=3 />' if v==100 else '',t,130 if v==100 else 112,46 if v==100 else 50,'LİRA' if v==100 else 'KURUŞ','#5b4a1a' if v!=25 else '#4b5256','#4b4021')))
    return sayfa

# --- levhalar; D: doku metinleri (doku_tr.txt anahtarları)
TR_DOKU={'tabela_ust':'Mahalle Bakkalı','tabela_alt':'GIDA · EKMEK · GAZETE','eski_tabela':'Halil Bakkal','afis1_ust':'TAZE<br>EKMEK','afis1_alt':'Sabah 08:00<br>Akşam 19:00','afis2_ust':'BUZ GİBİ<br>GAZOZ','afis2_alt':'YAZ GELDİ','veresiye':'Veresiye<br>Defteri','gazete':'Mahalle Postası','banka_0':'MAHALLE BANK','banka_1':'ÇINAR BANK','banka_2':'LALE BANK','banka_3':'ANADOLU KART','kart_sahibi':'MAHALLE SAKİNİ','sokak_berber':'BERBER','sokak_kasap':'KASAP','sokak_eczane':'ECZANE','sokak_terzi':'TERZİ','sokak_cayci':'ÇAYCI','zincir_ad':'UCUZ ZİNCİR','zincir_kiralik':'KİRALIK','zincir_indirim':'%20<br>İNDİRİM','zincir_ucuz':'HER ŞEY<br>UCUZ!','zincir_yakinda':'ÇOK YAKINDA','para_ad':'MAHALLE LİRASI','madeni_buyuk':'LİRA','madeni_kucuk':'KURUŞ'}
def zincir(hal,D=TR_DOKU):
    cam=''.join(f'<div style="position:absolute;left:{60+i*230}px;top:330px;width:200px;height:330px;background:linear-gradient(120deg,#e8f4ff,#9cc3de 50%,#dfeefa);border:8px solid #c7cdd2"></div>' for i in range(4))
    if hal=='kapali':
        cam=''.join(f'<div style="position:absolute;left:50px;top:{330+i*24}px;width:924px;height:20px;background:#9aa2a8;border-bottom:4px solid #7a8288"></div>' for i in range(15))+f'<div style="position:absolute;left:300px;top:420px;width:424px;height:150px;background:#fff6d0;border:6px solid #c81e1e;text-align:center;font:900 64px/150px Montserrat;color:#c81e1e;transform:rotate(-4deg)"{F()}>{D["zincir_kiralik"]}</div>'
    tabela=f'<div style="position:absolute;left:40px;top:200px;width:944px;height:110px;background:{"#f0c419" if hal!="insaat" else "#9aa2a8"};border-radius:10px;text-align:center;font:900 82px/110px Montserrat;color:{"#c81e1e" if hal!="insaat" else "#5a6268"};letter-spacing:.04em"{F()}>{D["zincir_ad"]}</div>'
    afis='' if hal!='acik' else f'<div style="position:absolute;left:70px;top:350px;width:190px;height:170px;background:#c81e1e;color:#fff;text-align:center;font:900 44px/1.15 Montserrat;padding-top:22px;transform:rotate(-6deg)"{F()}>{D["zincir_indirim"]}</div><div style="position:absolute;left:760px;top:360px;width:190px;height:150px;background:#f0c419;color:#c81e1e;text-align:center;font:900 40px/1.2 Montserrat;padding-top:20px"{F()}>{D["zincir_ucuz"]}</div>'
    iskele='' if hal!='insaat' else ''.join(f'<div style="position:absolute;left:{i*128}px;top:120px;width:12px;height:648px;background:#d9a441"></div>' for i in range(9))+''.join(f'<div style="position:absolute;left:0;top:{180+i*150}px;width:1024px;height:12px;background:#d9a441"></div>' for i in range(4))+f'<div style="position:absolute;left:280px;top:450px;width:460px;height:140px;background:#fff;border:6px solid #222;text-align:center;font:900 46px/1.4 Montserrat;color:#222"{F()}>{D["zincir_yakinda"]}<br><span style="color:#c81e1e">{D["zincir_ad"]}</span></div>'
    return f'<div style="position:absolute;width:1024px;height:768px;background:linear-gradient(#8cc4ee,#dff0fa)"></div><div style="position:absolute;left:20px;top:120px;width:984px;height:648px;background:linear-gradient(#e9ecef,#cfd5da)"></div>{tabela}{cam}{afis}{iskele}'
def levha_sayfalari(D=TR_DOKU):
    """etiket.py'deki sırayla: levhalar, kartlar, sokak, simgeler, eski tabela, zincir"""
    sayfa=[]
    sayfa.append(('tabela',1024,256,f'''<div style="position:absolute;width:1024px;height:256px;background:linear-gradient(#b3261e,#8c1812)"></div><div style="position:absolute;inset:12px;border:5px solid #f6d27a;border-radius:16px;width:1000px;height:232px"></div>
<div style="position:absolute;width:1024px;top:34px;text-align:center;font:900 112px/1 Lora;color:#ffe9b0;text-shadow:0 5px 0 #4a0a07"{F()}>{D['tabela_ust']}</div><div style="position:absolute;width:1024px;top:168px;text-align:center;font:700 40px/1 Montserrat;color:#ffd98a;letter-spacing:.14em"{F()}>{D['tabela_alt']}</div>'''))
    sayfa.append(('afis1',384,512,f'''<div style="position:absolute;width:384px;height:512px;background:#fdf3dc"></div><div style="position:absolute;width:384px;top:38px;text-align:center;font:900 74px/1 Montserrat;color:#b3261e"{F()}>{D['afis1_ust']}</div><div style="position:absolute;left:52px;top:214px;width:280px;height:150px;border-radius:50%;background:radial-gradient(#f3c077,#b76a24)"></div><div style="position:absolute;left:100px;top:245px;width:26px;height:92px;background:#f8dca4;border-radius:50%;transform:rotate(24deg)"></div><div style="position:absolute;left:172px;top:240px;width:26px;height:96px;background:#f8dca4;border-radius:50%;transform:rotate(24deg)"></div><div style="position:absolute;left:244px;top:245px;width:26px;height:92px;background:#f8dca4;border-radius:50%;transform:rotate(24deg)"></div><div style="position:absolute;width:384px;top:400px;text-align:center;font:800 34px/1.2 Montserrat;color:#5d3413"{F()}>{D['afis1_alt']}</div>'''))
    sayfa.append(('afis2',384,512,f'''<div style="position:absolute;width:384px;height:512px;background:linear-gradient(#0c7bb3,#0a4d7d)"></div><div style="position:absolute;width:384px;top:34px;text-align:center;font:900 62px/1 Montserrat;color:#fff"{F()}>{D['afis2_ust']}</div><div style="position:absolute;left:72px;top:180px;width:240px;height:240px">{svg(R['kopuk'])}</div><div style="position:absolute;left:40px;right:0;width:304px;top:436px;text-align:center;font:900 34px/1 Montserrat;color:#0a4d7d;background:#ffe14a;border-radius:99px;padding:10px"{F()}>{D['afis2_alt']}</div>'''))
    sayfa.append(('veresiye',256,320,f'''<div style="position:absolute;width:256px;height:320px;background:#1f3d2d"></div><div style="position:absolute;left:0;width:28px;height:320px;background:#8c1812"></div><div style="position:absolute;left:52px;top:80px;width:176px;height:110px;background:#f7eed6;border-radius:6px;text-align:center;font:800 30px/1.2 Lora;color:#222;padding-top:18px"{F()}>{D['veresiye']}</div>'''))
    sayfa.append(('gazete',256,320,f'''<div style="position:absolute;width:256px;height:320px;background:#f2efe6"></div><div style="position:absolute;width:256px;top:10px;text-align:center;font:900 38px/1 Lora;color:#b3261e"{F('fw',84)}>{D['gazete']}</div><div style="position:absolute;left:14px;top:96px;width:228px;height:96px;background:linear-gradient(120deg,#8aa7c0,#d8c9a0)"></div>'''+''.join(f'<div style="position:absolute;left:{14+(j%2)*118}px;top:{204+(j//2)*12}px;width:{100+(j*13)%10}px;height:4px;background:#777"></div>' for j in range(18))))
    for i,(a,b) in enumerate((('#1f4fa8','#0f2c66'),('#1a7a55','#0c4330'),('#7a2a8c','#43124f'),('#c2571a','#7d300a'))):
        ad=D[f'banka_{i}']
        sayfa.append((f'kart_{i}',512,324,f'''<div style="position:absolute;width:512px;height:324px;background:linear-gradient(125deg,{a},{b})"></div><svg viewBox="0 0 100 100" style="position:absolute;right:-30px;top:20px;width:300px;height:300px;opacity:.16">{lale('#ffffff')}</svg><div style="position:absolute;left:30px;top:24px;font:900 36px Montserrat;color:#fff"{F()}>{ad}</div><div style="position:absolute;left:34px;top:104px;width:78px;height:60px;border-radius:10px;background:linear-gradient(135deg,#f3d98a,#b98a2c)"></div><div style="position:absolute;left:136px;top:100px;font:900 52px Montserrat;color:#fff;letter-spacing:-8px">)))</div><div style="position:absolute;left:32px;top:196px;font:700 38px DejaVu Sans Mono;color:#fff">•••• •••• •••• {1974+i*11}</div><div style="position:absolute;left:34px;bottom:22px;font:700 24px Montserrat;color:#ffffffcc"{F()}>{D['kart_sahibi']}</div>'''))
    sayfa.append(('foto_dede',384,480,'''<div style="position:absolute;width:384px;height:480px;background:#6b4a30"></div><div style="position:absolute;inset:22px;width:340px;height:436px;background:linear-gradient(#d9c39a,#b89a6a)"></div><svg viewBox="0 0 340 436" style="position:absolute;left:22px;top:22px;width:340px;height:436px"><rect y="60" width="340" height="60" fill="#8c6a44"/><path d="M20 120h300v30H20z" fill="#a88455"/><path d="M60 436Q70 290 170 286T280 436Z" fill="#5b4330"/><path d="M140 290l30 60 30-60z" fill="#e8dcc0"/><circle cx="170" cy="222" r="62" fill="#cda67c"/><path d="M104 196Q110 140 170 140T236 196Q170 172 104 196z" fill="#5f4a36"/><path d="M96 200Q170 168 244 200L250 210Q170 182 90 210z" fill="#4a3828"/><circle cx="148" cy="222" r="5" fill="#33241a"/><circle cx="192" cy="222" r="5" fill="#33241a"/><path d="M134 208q14-8 24 0M182 208q10-8 24 0" stroke="#efe6d3" stroke-width="6" fill="none"/><path d="M136 250Q170 236 204 250Q196 266 170 256Q144 266 136 250z" fill="#f2ead8"/><path d="M152 268q18 12 36 0" stroke="#7d4a30" stroke-width="4" fill="none"/></svg>'''))
    sayfa.append(('kutu_etiket',256,256,f'''<div style="position:absolute;width:256px;height:256px;background:#c99a62"></div>'''+''.join(f'<div style="position:absolute;top:0;left:{i*8}px;width:3px;height:256px;background:#b98850;opacity:.5"></div>' for i in range(32))))
    sok=bina(0,430,330,'#e9c58f','#c79c62',D['sokak_berber'],'#1d5fa8',m=210)+bina(430,400,400,'#d98a6a','#b36a4c',D['sokak_kasap'],'#a3161c',3,m=200)+bina(830,450,300,'#dfe3d6','#b4bba8',D['sokak_eczane'],'#1f8a4c',2,m=240)+bina(1280,380,420,'#e6b7a0','#c08c72',D['sokak_terzi'],'#6d3f8f',4,m=130)+bina(1660,388,340,'#f1dba3','#cdb274',D['sokak_cayci'],'#8a4b1f')
    sayfa.append(('sokak',2048,768,f'<div style="position:absolute;width:2048px;height:768px;background:linear-gradient(#8cc4ee,#dff0fa)"></div>{sok}{agac(425,95)}{agac(1290,105)}'))
    for k,v in IK.items(): sayfa.append(('ik_'+k,128,128,f'<svg viewBox="0 0 100 100" width=128 height=128 fill="#fff">{v}</svg>'))
    sayfa.append(('eski_tabela',1024,230,f'<div style="position:absolute;width:1024px;height:230px;background:linear-gradient(#7a4a26,#5a3216)"></div><div style="position:absolute;inset:14px;width:996px;height:202px;border:6px solid #d9b26a;border-radius:10px"></div><div style="position:absolute;width:1024px;top:30px;text-align:center;font:italic 900 104px/1 Lora;color:#f3d79a;text-shadow:0 4px 0 #2a1408"{F()}>{D["eski_tabela"]}</div><div style="position:absolute;width:1024px;top:150px;text-align:center;font:800 40px/1 Montserrat;color:#e0b86a;letter-spacing:.3em">· 1974 ·</div>'))
    for h in('insaat','acik','kapali'): sayfa.append((f'zincir_{h}',1024,768,zincir(h,D)))
    for k,v in IK2.items():
        sayfa.append(('ik_'+k,128,128,f'<svg viewBox="0 0 100 100" width=128 height=128 fill="#fff">{v}</svg>'))
    return sayfa
