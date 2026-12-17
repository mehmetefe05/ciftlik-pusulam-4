"""Uygulama simgesi ve Android uyarlanabilir simge katmanları."""
from playwright.sync_api import sync_playwright
import sys
O=sys.argv[1]
def dukkan():
    t=''.join(f'<path d="M{56+i*50} 150h50l{(i-3.5)*5+2.5} 92a25 25 0 0 1-{50} 0z" fill="{"#d8332a" if i%2==0 else "#fff6e3"}" stroke="#7d140e" stroke-width="5"/>' for i in range(8))
    return f'''<rect x="82" y="200" width="348" height="236" rx="10" fill="#f6dfae" stroke="#5a2c14" stroke-width="10"/>
    <rect x="108" y="262" width="176" height="112" rx="8" fill="#8fd0ea" stroke="#5a2c14" stroke-width="9"/><path d="M122 350l60-76h34l-60 76z" fill="#fff" opacity=".45"/>
    <rect x="312" y="256" width="92" height="180" rx="8" fill="#2c7a52" stroke="#5a2c14" stroke-width="9"/><rect x="330" y="276" width="56" height="70" rx="6" fill="#bfe6f2"/><circle cx="388" cy="372" r="8" fill="#ffd25a"/>
    <ellipse cx="196" cy="382" rx="78" ry="30" fill="#c97a2c" stroke="#5a2c14" stroke-width="8"/><path d="M152 366l14 26M188 360l14 30M224 364l12 26" stroke="#ffe2a6" stroke-width="11" stroke-linecap="round"/>
    <rect x="60" y="96" width="392" height="62" rx="16" fill="#8c1812" stroke="#5a0c08" stroke-width="7"/><text x="256" y="143" text-anchor="middle" font-family="Montserrat" font-weight="900" font-size="46" fill="#ffe9b0">BAKKAL</text>{t}'''
BG='<defs><radialGradient id="g" cx=".5" cy=".35" r=".8"><stop offset="0" stop-color="#ffd76a"/><stop offset="1" stop-color="#f08a24"/></radialGradient></defs><rect width="512" height="512" fill="url(#g)"/>'
with sync_playwright() as p:
    b=p.chromium.launch(executable_path='/usr/bin/google-chrome')
    for ad,n,s in(('icon',512,f'{BG}<g transform="translate(0 -8)">{dukkan()}</g>'),('simge_arka',432,BG),('simge_on',432,f'<g transform="translate(97 92) scale(.62)">{dukkan()}</g>')):
        pg=b.new_page(viewport=dict(width=n,height=n)); pg.set_content(f'<body style="margin:0;background:transparent"><svg viewBox="0 0 512 512" width="{n}" height="{n}">{s}</svg></body>'); pg.screenshot(path=f'{O}/{ad}.png',omit_background=True)
