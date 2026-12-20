"""Para simgesi (ik_para) her para birimi için: daire ve içinde para işareti. python3 tools/simge_para.py"""
import os
from playwright.sync_api import sync_playwright
B = os.path.dirname(os.path.abspath(__file__)) + '/../oyun/dil/'
ISARET = {'en': ('$', 64), 'es': ('$', 64), 'pt': ('R$', 44), 'de': ('€', 62), 'id': ('Rp', 44)}
ch = os.environ.get('ETIKET_CHROME', '/tmp/chromium')
with sync_playwright() as p:
    b = p.chromium.launch(executable_path=ch, args=['--no-sandbox', '--disable-gpu', '--single-process', '--no-zygote'])
    pg = b.new_page(viewport=dict(width=128, height=128))
    for k, (s, f) in ISARET.items():
        os.makedirs(B + k + '/tex', exist_ok=True)
        svg = f'<svg viewBox="0 0 100 100" width=128 height=128><circle cx="50" cy="50" r="44" fill="#fff"/><text x="50" y="51" text-anchor="middle" dominant-baseline="central" font-family="DejaVu Sans" font-weight="bold" font-size="{f}" fill="#000" fill-opacity=".45">{s}</text></svg>'
        pg.set_content(f'<html><body style="margin:0;background:transparent"><div id=x style="width:128px;height:128px">{svg}</div></body></html>')
        pg.locator('#x').screenshot(path=B + k + '/tex/ik_para.png', omit_background=True)
    b.close()
print('ok')
