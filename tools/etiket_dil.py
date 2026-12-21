"""Dile özel dokular: ürün etiketleri, levhalar, kartlar, sokak, zincir market, banknot ve madeni paralar.
Kullanım:  python3 tools/etiket_dil.py <kod> [<kod>...]      (kodlar: tr en es pt de id)
Çıktı:     oyun/dil/<kod>/tex/urun/<ürün>.png ve oyun/dil/<kod>/tex/<doku>.png
Metinler:  tools/ceviri/<kod>_etiket.txt  (anahtar|marka|AD|alt satır)
           tools/ceviri/<kod>_doku.txt    (anahtar|metin, <br> = alt satır; anahtarlar doku_tr.txt'de;
                                           isteğe bağlı madeni_buyuk_1 / madeni_kucuk_1 = 1 değerli paranın tekil kelimesi)
           (Türkçe başvuru: etiket_tr.txt, doku_tr.txt)
Yerleşim (UV) etiket.py ile birebir aynıdır; yalnız yazılar değişir. Uzun çeviriler kutusuna sığana dek küçültülür.
Türkçe (tr) için para üretilmez (oyun Türkçede oyun/tex'teki paraları kullanır).
Ortam: ETIKET_CEVIRI (metin klasörü), ETIKET_CIKTI (çıktı kökü, varsayılan oyun/dil), ETIKET_CHROME (varsayılan /tmp/chromium, yoksa /usr/bin/google-chrome), FONTSOURCE (fontsource klasörü)."""
import sys, os, re, html, base64, tempfile
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import etiket_ortak as E
from urunler import U
from PIL import Image
from playwright.sync_api import sync_playwright

KOK = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CEVIRI = os.environ.get('ETIKET_CEVIRI') or os.path.join(KOK, 'tools', 'ceviri')
CIKTI = os.environ.get('ETIKET_CIKTI') or os.path.join(KOK, 'oyun', 'dil')  # <CIKTI>/<kod>/tex
LEVHALAR = ['tabela', 'eski_tabela', 'afis1', 'afis2', 'veresiye', 'gazete', 'kart_0', 'kart_1', 'kart_2', 'kart_3',
            'sokak', 'zincir_insaat', 'zincir_acik', 'zincir_kapali']

# Para birimleri (dil.gd PARA ile aynı): değerler yerel en küçük birimle; kagit ve üstü banknot.
# alt: bir tam birimdeki en küçük birim (cent=100, rupiah=1); on/son: işaret; sent: kuruşlu madeni paradaki işaret
# renk: madeni para kenar renkleri, büyükten küçüğe (dil.gd "renk" ile aynı; 3B paranın kenarıyla uyuşsun)
PARA = {
    'en': dict(kupur=[2000, 1000, 500, 100, 25, 10, 5, 1], kagit=100, alt=100, on='$', son='', bin=',', sent='¢',
               renk=['8a8f94', '8a8f94', '7f878c', '9a5a32']),
    'es': dict(kupur=[20000, 10000, 5000, 2000, 1000, 500, 200, 100, 20], kagit=2000, alt=100, on='$', son='', bin=',', sent='¢',
               renk=['a87d1f', '8a8f94', '8a8f94', '8a8f94', 'a8892f']),
    'pt': dict(kupur=[5000, 2000, 1000, 500, 200, 100, 50, 10, 5], kagit=200, alt=100, on='R$', son='', bin='.', sent='',
               renk=['a87d1f', '8a8f94', 'a8892f', '9a5a32']),
    'de': dict(kupur=[2000, 1000, 500, 200, 100, 50, 10, 5, 1], kagit=500, alt=100, on='', son='€', bin='.', sent='',
               renk=['8a8f94', 'a87d1f', 'a8892f', 'a8892f', '9a5a32']),
    'id': dict(kupur=[50000, 20000, 10000, 5000, 2000, 1000, 500, 200, 100], kagit=1000, alt=1, on='Rp', son='', bin='.', sent='',
               renk=['9aa0a4', '9aa0a4', '9aa0a4']),
}
# banknot renkleri (açık, koyu), büyükten küçüğe; ilk altısı Türk lirası tasarımıyla aynı sıra
NOT_RENK = [('#c9579a', '#8d2f6b'), ('#3f7fc9', '#1f4f8f'), ('#e08a3a', '#a65614'), ('#58a86a', '#2b6e3d'),
            ('#d4574f', '#962d28'), ('#a0825c', '#6b5234'), ('#2fa3a0', '#17605e'), ('#8a6ad0', '#4f3591')]
# madeni para: kenar rengi -> (yüz rengi, rakam rengi, kelime rengi)
MADEN = {'a87d1f': ('#e9c768', '#5b4a1a', '#4b4021'), '8d7430': ('#e6cf8e', '#5b4a1a', '#4b4021'),
         'a8892f': ('#ecd890', '#5b4a1a', '#4b4021'), '7f878c': ('#d9dde0', '#4b5256', '#3c4245'),
         '8a8f94': ('#dde1e4', '#4b5256', '#3c4245'), '9aa0a4': ('#e1e4e6', '#4b5256', '#3c4245'),
         '9a5a32': ('#e5a77c', '#5a2c12', '#4a2410')}
ALTIN = ('a87d1f', '8d7430', 'a8892f')


def _oku(yol):
    if not os.path.exists(yol):
        return None
    sat = []
    with open(yol, encoding='utf-8-sig') as f:
        for s in f:
            s = s.rstrip('\r\n')
            if s.strip() and not s.lstrip().startswith('#') and '|' in s:
                sat.append(s)
    return sat


def _kac(s, br=False):
    """HTML'e güvenli yazı; br=True ise <br> (ve <br/>) satır sonu olarak kalır"""
    s = html.escape(s.strip(), quote=False)
    if br:
        s = re.sub(r'&lt;br\s*/?&gt;', '<br>', s, flags=re.I)
    return s


def metinler(kod):
    """(ürün metinleri {k: (marka, ad, alt)}, doku metinleri {anahtar: html}, eksikler)"""
    eksik = []
    # <kod>_etiket.txt; Türkçe başvuru dosyaları etiket_tr.txt / doku_tr.txt adıyla da bulunur
    et = _oku(os.path.join(CEVIRI, f'{kod}_etiket.txt')) or _oku(os.path.join(CEVIRI, f'etiket_{kod}.txt'))
    dk = _oku(os.path.join(CEVIRI, f'{kod}_doku.txt')) or _oku(os.path.join(CEVIRI, f'doku_{kod}.txt'))
    if et is None:
        raise SystemExit(f'{kod}: tools/ceviri/{kod}_etiket.txt yok')
    if dk is None:
        raise SystemExit(f'{kod}: tools/ceviri/{kod}_doku.txt yok')
    M = {}
    for s in et:
        p = s.split('|')
        if len(p) < 4:
            print(f'  ! {kod}_etiket.txt bozuk satır: {s}'); continue
        k = p[0].strip()
        if k not in U:
            print(f'  ! {kod}_etiket.txt bilinmeyen ürün: {k}'); continue
        M[k] = (_kac(p[1]), _kac(p[2]), _kac('|'.join(p[3:])))
    for k, u in U.items():
        if 'marka' in u and k not in M:
            eksik.append(f'urun:{k}')
            M[k] = (_kac(u['marka']), _kac(u['ad']), _kac(u['alt']))
    D = {}
    for s in dk:
        k, v = s.split('|', 1)
        D[k.strip()] = _kac(v, br=True)
    for k, v in E.TR_DOKU.items():
        if k not in D:
            eksik.append(f'doku:{k}')
            D[k] = v
    return M, D, eksik


def _sayi(n, bin):
    s = f'{n:,}'
    return s.replace(',', bin)


def para_sayfalari(kod, D):
    c = PARA[kod]
    notlar = [v for v in c['kupur'] if v >= c['kagit']]
    madenler = [v for v in c['kupur'] if v < c['kagit']]
    sayfa = []
    on = f'<span style="font-size:.42em;vertical-align:.98em;letter-spacing:0;margin-right:.03em">{html.escape(c["on"])}</span>' if c['on'] else ''
    son = f'<span style="font-size:.42em;letter-spacing:0;margin-left:.1em">{html.escape(c["son"])}</span>' if c['son'] else ''
    for i, v in enumerate(notlar):
        a, b = NOT_RENK[i % len(NOT_RENK)]
        sy = _sayi(v // c['alt'], c['bin'])
        fb = 150 if len(sy) <= 2 else 124 if len(sy) == 3 else 110
        sayfa.append((f'para_{v}', 512, 256, E.banknot(a, b, (on + sy + son, fb, 'width:290px;white-space:nowrap;'), D['para_ad'])))
    for i, v in enumerate(madenler):
        kenar = c['renk'][min(i, len(c['renk']) - 1)]
        yuz, yc, kc = MADEN[kenar]
        tam = v >= c['alt']
        sy = str(v // c['alt']) if tam else str(v)
        yazi = sy + (f'<span style="font-size:.5em;letter-spacing:0">{html.escape(c["sent"])}</span>' if (not tam and c['sent']) else '')
        fb, ust = {1: (130, 46), 2: (112, 50)}.get(len(sy), (92, 62))
        ic = ''
        if i == 0 and tam and c['alt'] > 1 and len(madenler) > 1:  # en büyük madeni para iki madenli
            ic = ('<circle cx=128 cy=128 r=80 fill="#e3e6e8" stroke="#8f979c" stroke-width=3 />' if kenar in ALTIN
                  else '<circle cx=128 cy=128 r=80 fill="#ecd27a" stroke="#a87d1f" stroke-width=3 />')
        kelime = D['madeni_buyuk'] if tam else D['madeni_kucuk']
        if v // (c['alt'] if tam else 1) == 1:  # isteğe bağlı tekil: madeni_buyuk_1 / madeni_kucuk_1 (ör. 1 CENT)
            kelime = D.get(('madeni_buyuk_1' if tam else 'madeni_kucuk_1'), kelime)
        sayfa.append((f'madeni_{v}', 256, 256, E.madeni(yuz, '#' + kenar, ic, yazi, fb, ust, kelime, yc, kc)))
    return sayfa


def font_css():
    """Montserrat ve Lora'yı (latin + latin-ext) @font-face ile göm; sistemde kurulu olmasalar da aynı görünsün."""
    kok = os.environ.get('FONTSOURCE', '/tmp/chr/node_modules/@fontsource')
    css = []
    for aile, dosyalar in (('montserrat', [f'{w}' for w in (400, 500, 600, 700, 800, 900)] + [f'{w}-italic' for w in (700, 800, 900)]),
                           ('lora', [f'{w}' for w in (400, 500, 600, 700)] + [f'{w}-italic' for w in (400, 500, 600, 700)])):
        for d in dosyalar:
            yol = os.path.join(kok, aile, d + '.css')
            if not os.path.exists(yol):
                continue
            for blok in re.findall(r'/\* ([\w-]+) \*/\s*(@font-face\s*\{[^}]*\})', open(yol).read()):
                ad, govde = blok
                if not re.search(r'-latin(-ext)?-\d+-', ad):
                    continue
                m = re.search(r'url\(\./files/([^)]+\.woff2)\)', govde)
                veri = base64.b64encode(open(os.path.join(kok, aile, 'files', m.group(1)), 'rb').read()).decode()
                govde = re.sub(r'src:[^;]*;', f"src: url(data:font/woff2;base64,{veri}) format('woff2');", govde)
                css.append(govde.replace('font-display: swap;', 'font-display: block;'))
    if not css:
        print('  ! fontsource bulunamadı: Montserrat/Lora sistem fontlarından gelecek')
    return '<style>' + '\n'.join(css) + '</style>'


# Yazı kutularını sığdır: .f = taşarsa (ya da istenmeden satır kırılırsa) tek satıra al ve küçült;
# .fw = kendiliğinden satır kırılabilir, yalnız tek bir kelime kutudan taşarsa (ya da data-h yüksekliğini aşarsa) küçült.
SIGDIR = r"""async () => {
  await document.fonts.ready;
  const X = document.getElementById('x');
  for (const el of X.querySelectorAll('.f, .fw')) {
    const cs = getComputedStyle(el);
    let fs = parseFloat(cs.fontSize);
    const kucult = () => { fs *= 0.96; el.style.fontSize = fs + 'px'; };
    if (el.classList.contains('fw')) {
      if (parseFloat(cs.paddingLeft) + parseFloat(cs.paddingRight) === 0) {  // kenara yapışmasın
        el.style.paddingLeft = el.style.paddingRight = Math.round(el.clientWidth * 0.04) + 'px';
      }
      const h = parseFloat(el.dataset.h || '1e9');
      for (let n = 0; n < 80 && (el.scrollWidth > el.clientWidth + 1 || el.offsetHeight > h); n++) kucult();
      continue;
    }
    let kap = X;
    for (let p = el.parentElement; p && p !== X; p = p.parentElement)
      if (getComputedStyle(p).overflow === 'hidden') { kap = p; break; }
    const r = document.createRange(); r.selectNodeContents(el);
    const satir = () => {
      const t = [...r.getClientRects()].filter(q => q.width > 0).map(q => q.top).sort((a, b) => a - b);
      let s = 0, son = -1e9;
      for (const y of t) { if (y - son > fs * 0.5) { s++; son = y; } }
      return s;
    };
    const istenen = el.querySelectorAll('br').length + 1;
    if (satir() > istenen) el.style.whiteSpace = 'nowrap';
    const sabit = el.style.right !== '' || el.style.width !== '' || cs.position === 'static';
    const yer = () => {
      if (sabit) {
        const g = el.clientWidth - parseFloat(cs.paddingLeft) - parseFloat(cs.paddingRight);
        return el.dataset.m ? Math.min(g, parseFloat(el.dataset.m)) : g;
      }
      const K = kap.getBoundingClientRect(), e = el.getBoundingClientRect();
      if (el.dataset.r) return K.left + K.width * parseFloat(el.dataset.r) - e.left - parseFloat(cs.paddingLeft) - parseFloat(cs.paddingRight);
      const pay = Math.max(e.left - K.left, 4);
      return K.right - e.left - pay - parseFloat(cs.paddingLeft) - parseFloat(cs.paddingRight);
    };
    // sığıyorsa dokunma (Türkçe bugünkü gibi kalır); taşıyorsa sabit kutuda iki yana %5 boşluk bırakarak küçült
    if (r.getBoundingClientRect().width > yer() + 0.5) {
      const pay = sabit && !el.dataset.m ? 2 * Math.max(4, el.clientWidth * 0.05) : 0;
      for (let n = 0; n < 80 && r.getBoundingClientRect().width > yer() - pay + 0.5; n++) kucult();
    }
  }
}"""


def calistir(kodlar):
    E.ISARET = True
    exe = os.environ.get('ETIKET_CHROME') or ('/tmp/chromium' if os.path.exists('/tmp/chromium') else '/usr/bin/google-chrome')
    args = [] if exe == '/usr/bin/google-chrome' else ['--no-sandbox', '--disable-gpu', '--single-process', '--no-zygote']
    fcss = font_css()
    gecici = tempfile.mkdtemp()
    with sync_playwright() as p:
        b = p.chromium.launch(executable_path=exe, args=args)
        pg = b.new_page(viewport=dict(width=2048, height=1024))
        pg.set_content(f'<html><head>{E.CSS}{fcss}</head><body><div id=x style="position:relative;overflow:hidden;width:16px;height:16px"></div></body></html>')
        pg.evaluate("async () => { await Promise.all([...document.fonts].map(f => f.load())); }")
        for kod in kodlar:
            M, D, eksik = metinler(kod)
            if eksik:
                print(f'  ! {kod}: {len(eksik)} metin çevrilmemiş, Türkçesi kullanıldı: {", ".join(eksik[:12])}{" …" if len(eksik) > 12 else ""}')
            cik = os.path.join(CIKTI, kod, 'tex')
            os.makedirs(os.path.join(cik, 'urun'), exist_ok=True)
            urunler, _ = E.urun_sayfalari(U, M)
            levha = {k: (k, W, H, g) for k, W, H, g in E.levha_sayfalari(D)}
            # etiket.py'de aynı adlı levha ürün etiketinin üstüne yazılır (gazete): oyundaki doku odur, aynısını yap
            is_ = [(os.path.join('urun', k), *(levha[k][1:] if k in levha else (W, H, g))) for k, W, H, g in urunler]
            is_ += [(k, *levha[k][1:]) for k in LEVHALAR]
            if kod != 'tr' and kod in PARA:
                is_ += [(k, W, H, g) for k, W, H, g in para_sayfalari(kod, D)]
            for ad, W, H, g in is_:
                pg.evaluate("([w, h, g]) => { const x = document.getElementById('x'); x.style.width = w + 'px'; x.style.height = h + 'px'; x.innerHTML = g; }", [W, H, g])
                pg.evaluate(SIGDIR)
                t = os.path.join(gecici, 'x.png')
                pg.locator('#x').screenshot(path=t, omit_background=True)
                Image.open(t).convert('RGB').save(os.path.join(cik, ad + '.png'))
            print(f'{kod}: {len(is_)} doku -> {cik}')
        b.close()


if __name__ == '__main__':
    if len(sys.argv) < 2:
        print(__doc__); sys.exit(1)
    calistir(sys.argv[1:])
