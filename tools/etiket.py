"""Ambalaj etiketleri, banknotlar ve levhalar (HTML/SVG -> PNG). Hepsi kendi çizimimiz."""
import sys, json, os
sys.path.insert(0, os.path.dirname(__file__))
from urunler import U
from playwright.sync_api import sync_playwright
OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True)
def svg(b): return f'<svg viewBox="0 0 100 100" class=art>{b}</svg>'
R = {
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
def on(u, w, h, tip):
    """ön yüz: w x h piksel"""
    c1,c2=u['c1'],u['c2']; yatay=w>h*1.15
    t1="#fff" if koyu(c1) else "#17375e"
    t2="#fff" if koyu(c2) else (c1 if koyu(c1) else "#222")
    k=min(w,h)
    fs=min(h*.17, w*1.22/len(u['ad'])) if not yatay else min(h*.32, w*.56*1.28/len(u['ad']))
    if tip=='loft':
        f2=min(h*.34, w*.50*1.28/len(u['ad'])); a=min(h*.62,w*.2)
        ic=f'''<div style="position:absolute;left:12%;right:12%;bottom:-30%;height:62%;border-radius:50%;background:{c2}"></div>
        <div style="position:absolute;left:1%;top:{h*.2}px;width:{a}px;height:{a}px">{svg(R[u['res']])}</div><div style="position:absolute;right:1%;top:{h*.2}px;width:{a}px;height:{a}px">{svg(R[u['res']])}</div>
        <div style="position:absolute;left:0;right:0;top:8%;text-align:center;font:italic 800 {min(h*.17,w*.08)}px Lora;color:{t1}">{u['marka']}</div>
        <div style="position:absolute;left:0;right:0;top:{h*.46-f2*.55}px;text-align:center;font:900 {f2}px/1.1 Montserrat;color:{t1};text-shadow:0 2px 0 #0005">{u['ad']}</div>
        <div style="position:absolute;left:0;right:0;bottom:7%;text-align:center;font:800 {min(h*.12,w*.045)}px Montserrat;color:{t2}">{u['alt']}</div>'''
    elif yatay:
        ic=f'''<div style="position:absolute;right:-{w*.06}px;top:-{h*.1}px;width:{w*.46}px;height:{h*1.2}px;border-radius:50%;background:{c2}"></div>
        <div style="position:absolute;right:{w*.19-min(h*.8,w*.36)/2}px;top:{h/2-min(h*.8,w*.36)/2}px;width:{min(h*.8,w*.36)}px;height:{min(h*.8,w*.36)}px">{svg(R[u['res']])}</div>
        <div style="position:absolute;left:6%;top:12%;font:italic 800 {min(h*.15,w*.085)}px Lora;color:{t1}">{u['marka']}</div>
        <div style="position:absolute;left:6%;top:34%;font:900 {fs}px Montserrat;color:{t1};letter-spacing:-.02em;text-shadow:0 2px 0 #0005">{u['ad']}</div>
        <div style="position:absolute;left:6%;bottom:11%;font:700 {min(h*.1,w*.05)}px Montserrat;color:{t2};background:{c2};padding:1% 3%;border-radius:99px">{u['alt']}</div>'''
    else:
        ic=f'''<div style="position:absolute;left:-15%;right:-15%;top:40%;bottom:-6%;border-radius:50% 50% 0 0/22% 22% 0 0;background:{c2}"></div>
        <div style="position:absolute;left:0;right:0;top:6%;text-align:center;font:italic 800 {min(h*.085,w*1.5/len(u['marka']))}px Lora;color:{t1}">{u['marka']}</div>
        <div style="position:absolute;left:0;right:0;top:17%;text-align:center;font:900 {fs}px Montserrat;color:{t1};letter-spacing:-.02em;text-shadow:0 3px 0 #0005">{u['ad']}</div>
        <div style="position:absolute;left:50%;top:44%;width:{min(w*.8,h*.42)}px;transform:translateX(-50%)">{svg(R[u['res']])}</div>
        <div style="position:absolute;left:0;right:0;bottom:4%;text-align:center;font:800 {min(h*.05,w*.085)}px Montserrat;color:{t2}">{u['alt']}</div>'''
    return f'<div style="position:absolute;overflow:hidden;width:{w}px;height:{h}px;background:linear-gradient(160deg,{c1},{c1} 60%,color-mix(in srgb,{c1} 82%,#000))">{ic}</div>'
def yan(u,w,h,i):
    t="#fff" if koyu(u['c1']) else "#17375e"
    sat=''.join(f'<div style="height:2px;margin:5px 12%;background:{t};opacity:.5;width:{50+(j*37)%30}%"></div>' for j in range(int(h/46)))
    return f'''<div style="position:absolute;overflow:hidden;width:{w}px;height:{h}px;background:{u['c1']}"><div style="text-align:center;padding-top:8%;font:italic 800 {w*.14}px Lora;color:{t}">{u['marka']}</div>{sat}<div style="position:absolute;bottom:6%;left:50%;transform:translateX(-50%) scale({min(1,w*.8/120)})">{barkod(i)}</div></div>'''
CSS='<style>*{margin:0;box-sizing:border-box}body{background:transparent}.art{width:100%;height:100%;display:block}</style>'
uv={}; sayfa=[]
for i,(k,u) in enumerate(U.items()):
    if 'marka' not in u: continue
    w,h,d=u['b']; W=H=512
    def yer(x,y,s): return f'<div style="position:absolute;left:{x}px;top:{y}px">{s}</div>'
    if u['tip'] in('kutu','karton','poset','yumurta'):
        if w>h*1.0:
            if u['tip']=='yumurta':
                fw,fh=512,220; g=yer(0,0,on(u,fw,fh,''))+f'<div style="position:absolute;left:0;top:220px;width:256px;height:292px;background:{u["c1"]}"></div><div style="position:absolute;left:256px;top:220px;width:256px;height:292px;background:linear-gradient(#f6d9b4,#dcae7c)"></div>'
                uv[k]=dict(on=[0,0,fw,fh],kap=[20,260,200,200],yum=[256,220,256,292])
            else:
                fw,fh=512,int(512*h/w); sw,sh=int(512*d/w*1.0),0
                g=yer(0,0,on(u,fw,fh,''))+yer(0,fh,yan(u,int(fh*d/h) if 0 else 200,512-fh,i))+f'<div style="position:absolute;left:200px;top:{fh}px;width:312px;height:{512-fh}px;background:{u["c1"]}"><div style="padding:10% 6%;font:900 44px Montserrat;color:{"#fff" if koyu(u["c1"]) else "#17375e"}">{u["ad"]}</div></div>'
                uv[k]=dict(on=[0,0,fw,fh],yan=[0,fh,200,512-fh],ust=[200,fh,312,512-fh])
        else:
            fw,fh=min(352,int(512*w/h)),512; sw=min(512-fw,int(512*d/h)) if u['tip']!='poset' else 512-fw
            g=yer(0,0,on(u,fw,fh,''))+yer(fw,0,yan(u,512-fw,360,i))+f'<div style="position:absolute;left:{fw}px;top:360px;width:{512-fw}px;height:152px;background:{u["c1"]}"></div>'
            uv[k]=dict(on=[0,0,fw,fh],yan=[fw,0,512-fw,360],ust=[fw+10,380,512-fw-20,110])
        for a in uv[k]: uv[k][a]=[v/512 for v in uv[k][a]]
    else:
        W=1024; import math
        cev=math.pi*(w+d)/2; 
        bant={'salca':(.06,.94),'deterjan':(.22,.78),'ayran':(.02,.86),'gazoz':(.12,.52),'su':(.20,.55),'yogurt':(.03,.80)}[k]
        kap={'salca':'#cfd3d6','deterjan':'#e23b2e','ayran':'#e9eef2','gazoz':'#d8232a','su':'#0c5aa6','yogurt':'#2a7fd0'}[k]
        govde={'deterjan':'#1767d1','gazoz':'#1f7f45','su':'#a9daf4','salca':'#cfd3d6'}.get(k,'#fdfdfb')
        lh=int(512*(bant[1]-bant[0])); ly=int(512*(1-bant[1]))
        uu=dict(u)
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
# --- banknotlar (kendi tasarımımız, gerçek para değil)
RENK={200:('#c9579a','#8d2f6b'),100:('#3f7fc9','#1f4f8f'),50:('#e08a3a','#a65614'),20:('#58a86a','#2b6e3d'),10:('#d4574f','#962d28'),5:('#a0825c','#6b5234')}
def lale(c,o=1): return f'<path d="M50 88V58M50 60Q24 52 28 16Q40 22 50 12Q60 22 72 16Q76 52 50 60Z" fill="{c}" stroke="{c}" stroke-width="4" opacity="{o}"/><path d="M50 80Q30 78 24 62Q44 62 50 80Q56 62 76 62Q70 78 50 80" fill="{c}" opacity="{o}"/>'
for v,(a,b) in RENK.items():
    des=''.join(f'<circle cx="256" cy="128" r="{r}" fill="none" stroke="{b}" stroke-opacity=".22" stroke-width="3" stroke-dasharray="{6+r%9} 5"/>' for r in range(20,260,13))
    g=f'''<div style="position:absolute;width:512px;height:256px;background:linear-gradient(100deg,{a},color-mix(in srgb,{a} 45%,#fff) 55%,{a});overflow:hidden">
    <svg width=512 height=256 style="position:absolute">{des}<rect x="9" y="9" width="494" height="238" fill="none" stroke="{b}" stroke-width="5"/></svg>
    <svg viewBox="0 0 100 100" style="position:absolute;right:26px;top:38px;width:180px;height:180px">{lale(b)}</svg>
    <div style="position:absolute;left:28px;top:34px;font:900 {150 if v<100 else 124}px/1 Montserrat;color:{b};letter-spacing:-.05em">{v}</div>
    <div style="position:absolute;left:32px;bottom:24px;font:800 34px Montserrat;color:{b}">MAHALLE LİRASI</div></div>'''
    sayfa.append((f'para_{v}',512,256,g))
for v,(a,b,t) in {100:('#e9c768','#a87d1f','1'),50:('#e6cf8e','#8d7430','50'),25:('#d9dde0','#7f878c','25')}.items():
    g=f'''<div style="position:absolute;width:256px;height:256px;background:{b}"></div><svg viewBox="0 0 256 256" width=256 height=256 style="position:absolute"><defs><radialGradient id=g cx=".35" cy=".3"><stop offset="0" stop-color="#fffbe8"/><stop offset=".45" stop-color="{a}"/><stop offset="1" stop-color="{b}"/></radialGradient></defs><circle cx=128 cy=128 r=127 fill="{b}"/><circle cx=128 cy=128 r=114 fill="url(#g)"/>{'<circle cx=128 cy=128 r=80 fill="#e3e6e8" stroke="#8f979c" stroke-width=3 />' if v==100 else ''}</svg>
    <div style="position:absolute;width:256px;top:{46 if v==100 else 50}px;text-align:center;font:900 {130 if v==100 else 112}px/1 Montserrat;color:{'#5b4a1a' if v!=25 else '#4b5256'}">{t}</div><div style="position:absolute;width:256px;top:172px;text-align:center;font:800 34px/1 Montserrat;color:#4b4021">{'LİRA' if v==100 else 'KURUŞ'}</div>'''
    sayfa.append((f'madeni_{v}',256,256,g))
# --- levhalar
def cini(c): return f'<svg viewBox="0 0 100 100" style="width:100%;height:100%">{lale(c)}</svg>'
sayfa.append(('tabela',1024,256,f'''<div style="position:absolute;width:1024px;height:256px;background:linear-gradient(#b3261e,#8c1812)"></div><div style="position:absolute;inset:12px;border:5px solid #f6d27a;border-radius:16px;width:1000px;height:232px"></div>
<div style="position:absolute;width:1024px;top:34px;text-align:center;font:900 112px/1 Lora;color:#ffe9b0;text-shadow:0 5px 0 #4a0a07">Mahalle Bakkalı</div><div style="position:absolute;width:1024px;top:168px;text-align:center;font:700 40px/1 Montserrat;color:#ffd98a;letter-spacing:.14em">GIDA · EKMEK · GAZETE</div>'''))
sayfa.append(('afis1',384,512,'''<div style="position:absolute;width:384px;height:512px;background:#fdf3dc"></div><div style="position:absolute;width:384px;top:38px;text-align:center;font:900 74px/1 Montserrat;color:#b3261e">TAZE<br>EKMEK</div><div style="position:absolute;left:52px;top:214px;width:280px;height:150px;border-radius:50%;background:radial-gradient(#f3c077,#b76a24)"></div><div style="position:absolute;left:100px;top:245px;width:26px;height:92px;background:#f8dca4;border-radius:50%;transform:rotate(24deg)"></div><div style="position:absolute;left:172px;top:240px;width:26px;height:96px;background:#f8dca4;border-radius:50%;transform:rotate(24deg)"></div><div style="position:absolute;left:244px;top:245px;width:26px;height:92px;background:#f8dca4;border-radius:50%;transform:rotate(24deg)"></div><div style="position:absolute;width:384px;top:400px;text-align:center;font:800 34px/1.2 Montserrat;color:#5d3413">Sabah 08:00<br>Akşam 19:00</div>'''))
sayfa.append(('afis2',384,512,f'''<div style="position:absolute;width:384px;height:512px;background:linear-gradient(#0c7bb3,#0a4d7d)"></div><div style="position:absolute;width:384px;top:34px;text-align:center;font:900 62px/1 Montserrat;color:#fff">BUZ GİBİ<br>GAZOZ</div><div style="position:absolute;left:72px;top:180px;width:240px;height:240px">{svg(R['kopuk'])}</div><div style="position:absolute;left:40px;right:0;width:304px;top:436px;text-align:center;font:900 34px/1 Montserrat;color:#0a4d7d;background:#ffe14a;border-radius:99px;padding:10px">YAZ GELDİ</div>'''))
sayfa.append(('veresiye',256,320,'''<div style="position:absolute;width:256px;height:320px;background:#1f3d2d"></div><div style="position:absolute;left:0;width:28px;height:320px;background:#8c1812"></div><div style="position:absolute;left:52px;top:80px;width:176px;height:110px;background:#f7eed6;border-radius:6px;text-align:center;font:800 30px/1.2 Lora;color:#222;padding-top:18px">Veresiye<br>Defteri</div>'''))
sayfa.append(('gazete',256,320,'''<div style="position:absolute;width:256px;height:320px;background:#f2efe6"></div><div style="position:absolute;width:256px;top:10px;text-align:center;font:900 38px/1 Lora;color:#b3261e">Mahalle Postası</div><div style="position:absolute;left:14px;top:96px;width:228px;height:96px;background:linear-gradient(120deg,#8aa7c0,#d8c9a0)"></div>'''+''.join(f'<div style="position:absolute;left:{14+(j%2)*118}px;top:{204+(j//2)*12}px;width:{100+(j*13)%10}px;height:4px;background:#777"></div>' for j in range(18))))
sayfa.append(('kutu_etiket',256,256,f'''<div style="position:absolute;width:256px;height:256px;background:#c99a62"></div>'''+''.join(f'<div style="position:absolute;top:0;left:{i*8}px;width:3px;height:256px;background:#b98850;opacity:.5"></div>' for i in range(32))))
# --- karşı sokak (cam vitrinden görünen)
def bina(x,w,h,c,dk,ad,tc,kat=3):
    pen=''
    for k in range(kat):
        for i in range(3):
            ww=w*.2
            pen+=f'<div style="position:absolute;left:{w*(.09+i*.31)}px;top:{30+k*((h-30)/kat)}px;width:{ww}px;height:{(h-30)/kat*.62}px;background:linear-gradient(135deg,#6f93ad,#3f5d74 60%,#86a9bf);border:5px solid #f3ede0;box-shadow:0 6px 0 {dk}"></div>'
    tente=''.join(f'<div style="position:absolute;left:{i*w/12}px;width:{w/12}px;top:{h+56}px;height:44px;background:{tc if i%2 else "#fff7e8"};border-radius:0 0 12px 12px"></div>' for i in range(12))
    return f'''<div style="position:absolute;left:{x}px;bottom:0;width:{w}px;height:{h+250}px;background:linear-gradient({c},{c} 70%,{dk});box-shadow:inset -10px 0 0 #0002">{pen}
    <div style="position:absolute;left:4%;right:4%;top:{h}px;height:56px;background:{tc};color:#fff;text-align:center;font:900 34px/56px Montserrat">{ad}</div>{tente}
    <div style="position:absolute;left:6%;width:56%;top:{h+104}px;bottom:24px;background:linear-gradient(120deg,#ffe6b0,#9fb7c4 50%,#dfeaf0);border:7px solid #4a3a2c"></div><div style="position:absolute;left:68%;width:24%;top:{h+104}px;bottom:0;background:linear-gradient(120deg,#8a5a34,#6b4224);border:7px solid #4a3a2c"></div></div>'''
def agac(x,r): return f'<div style="position:absolute;left:{x-9}px;bottom:0;width:18px;height:190px;background:#5d4128"></div>'+''.join(f'<div style="position:absolute;left:{x+dx*r-r*.6}px;bottom:{170+dy*r}px;width:{r*1.2}px;height:{r*1.1}px;border-radius:50%;background:{c}"></div>' for dx,dy,c in((-.45,0,'#3f7a35'),(.45,.1,'#4a8a3c'),(0,.5,'#5c9d47'),(0,.05,'#3a7030')))
sok=bina(0,430,330,'#e9c58f','#c79c62','BERBER','#1d5fa8')+bina(430,400,400,'#d98a6a','#b36a4c','KASAP','#a3161c',3)+bina(830,450,300,'#dfe3d6','#b4bba8','ECZANE','#1f8a4c',2)+bina(1280,380,420,'#e6b7a0','#c08c72','TERZİ','#6d3f8f',4)+bina(1660,388,340,'#f1dba3','#cdb274','ÇAYCI','#8a4b1f')
sayfa.append(('sokak',2048,768,f'<div style="position:absolute;width:2048px;height:768px;background:linear-gradient(#8cc4ee,#dff0fa)"></div>{sok}{agac(425,95)}{agac(1290,105)}'))
# --- arayüz simgeleri (saydam)
IK={'kasa':'<rect x="14" y="46" width="72" height="38" rx="7"/><rect x="26" y="14" width="48" height="26" rx="5"/><rect x="44" y="38" width="12" height="12"/><rect x="24" y="66" width="52" height="7" rx="3.5" fill="#0005"/>',
'raf':'<rect x="12" y="10" width="9" height="80" rx="3"/><rect x="79" y="10" width="9" height="80" rx="3"/><rect x="12" y="38" width="76" height="8"/><rect x="12" y="74" width="76" height="8"/><rect x="26" y="16" width="14" height="22" rx="2"/><circle cx="54" cy="29" r="9"/><rect x="66" y="20" width="10" height="18" rx="2"/><rect x="28" y="56" width="22" height="18" rx="2"/><rect x="58" y="50" width="14" height="24" rx="2"/>',
'dolap':'<path d="M22 6h56a6 6 0 0 1 6 6v72a6 6 0 0 1-6 6H22a6 6 0 0 1-6-6V12a6 6 0 0 1 6-6zM26 16v22h48V16zM26 48v32h48V48z" fill-rule="evenodd"/><rect x="34" y="22" width="9" height="16" rx="2"/><rect x="50" y="26" width="16" height="12" rx="2"/><rect x="36" y="58" width="12" height="22" rx="3"/><rect x="56" y="62" width="10" height="18" rx="3"/>',
'yildiz':'<path d="M50 6l13 28 31 4-23 21 6 31-27-15-27 15 6-31L6 38l31-4z"/>',
'saat':'<path d="M50 8a42 42 0 1 0 .01 0zM50 18a32 32 0 1 1-.01 0z" fill-rule="evenodd"/><path d="M46 28h8v20l14 10-5 7-17-13z"/>',
'para':'<path d="M50 6a44 44 0 1 0 .01 0z"/><path d="M42 24v52M30 46l30-12M30 60l30-12M42 76q28 0 28-26" stroke="#0007" stroke-width="8" fill="none" stroke-linecap="round"/>',
'el':'<path d="M38 52V16a8 8 0 0 1 16 0v28l22 5q9 3 8 13l-4 24q-2 10-12 10H46q-8 0-13-8L16 64q-4-7 3-11 6-3 11 2z" stroke="#222" stroke-width="5"/>',
'poset':'<path d="M18 36h64l6 54H12z"/><path d="M32 46V24q0-14 18-14t18 14v22" fill="none" stroke="#fff" stroke-width="8"/>',
'menu':'<rect x="14" y="20" width="72" height="13" rx="6.500"/><rect x="14" y="44" width="72" height="13" rx="6.500"/><rect x="14" y="68" width="72" height="13" rx="6.500"/>'}
for k,v in IK.items(): sayfa.append(('ik_'+k,128,128,f'<svg viewBox="0 0 100 100" width=128 height=128 fill="#fff">{v}</svg>'))
with sync_playwright() as p:
    b=p.chromium.launch(executable_path='/usr/bin/google-chrome'); pg=b.new_page(viewport=dict(width=1024,height=1024))
    for k,W,H,g in sayfa:
        pg.set_content(f'<html><head>{CSS}</head><body><div id=x style="position:relative;overflow:hidden;width:{W}px;height:{H}px">{g}</div></body></html>')
        pg.locator('#x').screenshot(path=f'{OUT}/{k}.png',omit_background=True)
    b.close()
json.dump(uv,open(f'{OUT}/uv.json','w'))
