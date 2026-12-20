"""Ambalaj etiketleri, banknotlar ve levhalar (HTML/SVG -> PNG). Hepsi kendi çizimimiz.
Çizim kodu etiket_ortak.py'de (dil sürümleri için etiket_dil.py de onu kullanır)."""
import sys, json, os
sys.path.insert(0, os.path.dirname(__file__))
from urunler import U
from etiket_ortak import CSS, urun_sayfalari, para_tr, levha_sayfalari
from playwright.sync_api import sync_playwright
OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True)
sayfa, uv = urun_sayfalari(U)
sayfa += para_tr()
sayfa += levha_sayfalari()
# google-chrome yoksa (ör. bulut makinesi) ETIKET_CHROME ya da /tmp/chromium
EXE = os.environ.get('ETIKET_CHROME') or ('/usr/bin/google-chrome' if os.path.exists('/usr/bin/google-chrome') else '/tmp/chromium')
ARGS = [] if EXE == '/usr/bin/google-chrome' else ['--no-sandbox','--disable-gpu','--single-process','--no-zygote']
with sync_playwright() as p:
    b=p.chromium.launch(executable_path=EXE, args=ARGS); pg=b.new_page(viewport=dict(width=1024,height=1024))
    for k,W,H,g in sayfa:
        pg.set_content(f'<html><head>{CSS}</head><body><div id=x style="position:relative;overflow:hidden;width:{W}px;height:{H}px">{g}</div></body></html>')
        pg.locator('#x').screenshot(path=f'{OUT}/{k}.png',omit_background=True)
    b.close()
json.dump(uv,open(f'{OUT}/uv.json','w'))
