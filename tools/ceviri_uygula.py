"""Oyun kodunu çeviriye hazırlar (tekrar çalıştırılabilir).
- Türkçe metin içeren veri sabitleri (const dizi/sözlük) static var olur; Dil açılışta onları yerinde çevirir.
- Koddaki Türkçe metinler Dil.t("...") ile sarılır.
- res://tex dokuları Dil.doku() üzerinden yüklenir (dile özel sürüm varsa o gelir).
- Metin listesi tools/ceviri/kaynak.json'a yazılır (çeviri dosyalarının anahtarları).
Kullanım: python3 tools/ceviri_uygula.py oyun
"""
import re, sys, os, glob, json
ROOT = sys.argv[1]
SC = ROOT + '/scripts'
LIT = re.compile(r'"((?:[^"\\\n]|\\.)*)"')
ATLA_DOSYA = {'test.gd', 'dil.gd'}
ATLA_SATIR = ('print(', 'prints(', 'push_warning(', 'push_error(', 'find_child(', 'get_node(', 'has_node(', 'set_meta(', 'get_meta(', '.name =', 'Dil.t(')

def coz(s):  # GDScript kaçışlarını çalışma zamanı metnine çevirir
    return re.sub(r'\\(.)', lambda m: {'n': '\n', 't': '\t', '"': '"', '\\': '\\'}.get(m.group(1), '\\' + m.group(1)), s)

def metin_mi(s):
    if len(re.findall(r'[A-Za-zÇĞİÖŞÜçğıöşü]', s)) < 2: return False
    if s.startswith(('res://', 'user://')) or ('/' in s and ' ' not in s): return False
    if re.fullmatch(r'[a-z0-9_]+', s): return False
    if re.fullmatch(r'[A-Z_0-9]+', s) and ('_' in s or len(s) < 3 or s in ('DIL', 'RGBA', 'BSDF')): return False
    if re.fullmatch(r'[a-zA-Z0-9_./%:#-]+', s) and not re.search(r'[A-Z][a-z]', s) and not re.fullmatch(r'[A-Z]{3,}', s): return False
    if re.fullmatch(r'[A-Za-z]+[0-9]*D', s) or s in ('MeshInstance3D', 'Skeleton3D'): return False
    return True

def bloklar(satirlar):
    """üst düzey const blokları: (ad, bas, son) satır aralıkları"""
    out = []; i = 0
    while i < len(satirlar):
        m = re.match(r'^const (\w+)\s*(?::\s*[\w\[\]]+\s*)?:?=\s*(.*)', satirlar[i])
        if m:
            d = 0; j = i
            while True:
                kod = LIT.sub('""', satirlar[j].split('#')[0] if '"' not in satirlar[j] else LIT.sub('""', satirlar[j]).split('#')[0])
                d += kod.count('[') + kod.count('{') + kod.count('(') - kod.count(']') - kod.count('}') - kod.count(')')
                if d <= 0: break
                j += 1
            out.append((m.group(1), i, j, m.group(2).strip()[:1]))
            i = j + 1
        else:
            i += 1
    return out

kaynak = {}; agac = []; tekil = []
dosyalar = sorted(glob.glob(SC + '/*.gd'))
for f in dosyalar:
    ad = os.path.basename(f)
    if ad in ATLA_DOSYA: continue
    s = open(f, encoding='utf8').read().split('\n')
    cn = re.search(r'^class_name (\w+)', '\n'.join(s), re.M)
    cn = cn.group(1) if cn else None
    veri_satir = set()
    for (n, a, b, ilk) in bloklar(s):
        icerik = '\n'.join(s[a:b + 1])
        if not any(metin_mi(x) for x in LIT.findall(icerik)): continue
        for x in LIT.findall(icerik):
            if metin_mi(x): kaynak.setdefault(coz(x), f'{ad}:{a+1}')
        if ilk in '[{' and cn:
            s[a] = re.sub(r'^const ', 'static var ', s[a])
            agac.append(f'{cn}.{n}')
            veri_satir.update(range(a, b + 1))
        elif ilk == '"' and cn:
            tekil.append((cn, n))
            veri_satir.update(range(a, b + 1))
        else:
            veri_satir.update(range(a, b + 1))
    # koddaki metinleri sar
    for i, line in enumerate(s):
        if i in veri_satir: continue
        st = line.strip()
        if st.startswith('#') or any(k in line for k in ATLA_SATIR): continue
        if re.match(r'^\s*(static )?func ', line) and '=' in line.split('->')[0]:  # varsayılan parametre
            pass
        def sar(m):
            x = m.group(1)
            if not metin_mi(x): return m.group(0)
            once = line[:m.start()]; sonra = line[m.end():]
            if sonra.lstrip().startswith(':') and not sonra.lstrip().startswith(':='): return m.group(0)  # sözlük anahtarı / match
            if once.rstrip().endswith('[') and sonra.startswith(']'): return m.group(0)  # dizinleme
            if re.search(r'(==|!=)\s*$', once) or re.match(r'\s*(==|!=)', sonra): return m.group(0)
            if once.rstrip().endswith(('.get(', '.has(', '.erase(')): return m.group(0)
            kaynak.setdefault(coz(x), f'{ad}:{i+1}')
            return f'Dil.t({m.group(0)})'
        yeni = LIT.sub(sar, line)
        # yorumdaki tırnaklar sarılmasın
        if '#' in line and yeni != line:
            kod, _, yor = line.partition(' #')
            if '"' not in yor: yeni = LIT.sub(sar, kod) + (' #' + yor if yor else '')
        s[i] = yeni
    t = '\n'.join(s)
    # dokular
    t = re.sub(r'load\("res://tex/%s\.png" % ([^)]+?)\)', r'load(Dil.doku(\1))', t)
    t = re.sub(r'load\("res://tex/urun/%s\.png" % ([^)]+?)\)', r'load(Dil.doku("urun/" + \1))', t)
    t = re.sub(r'load\("res://tex/ik_%s\.png" % ([^)]+?)\)', r'load(Dil.doku("ik_" + \1))', t)
    t = re.sub(r'load\("res://tex/zincir_%s\.png" % ([^)]+?)\)', r'load(Dil.doku("zincir_" + \1))', t)
    t = re.sub(r'load\("res://tex/([\w/]+)\.png"\)', r'load(Dil.doku("\1"))', t)
    t = re.sub(r'"res://tex/portre/%s\.png" % (\w+)', r'Dil.doku("portre/" + \1)', t)
    t = re.sub(r'load\("res://tex/foto_dede\.png" if', r'load(Dil.doku("foto_dede") if', t)
    open(f, 'w', encoding='utf8').write(t)

# tekil metin sabitlerinin kullanımlarını sar
for f in dosyalar:
    if os.path.basename(f) in ATLA_DOSYA: continue
    t = open(f, encoding='utf8').read().split('\n')
    for i, line in enumerate(t):
        if line.startswith('const '): continue
        for cn, n in tekil:
            line = re.sub(r'(?<![\w.(])(%s\.)?%s\b(?!\s*:?=)' % (cn, n), lambda m: f'Dil.t({m.group(0)})' if not line[:m.start()].endswith('Dil.t(') else m.group(0), line)
        t[i] = line
    open(f, 'w', encoding='utf8').write('\n'.join(t))

# Dil.agac_listesi
dp = SC + '/dil.gd'
d = open(dp, encoding='utf8').read()
liste = ', '.join(agac)
d = re.sub(r'(static func agac_listesi\(\) -> Array:\n\treturn \[)[^\]]*(\])', lambda m: m.group(1) + liste + m.group(2), d, flags=re.S)
open(dp, 'w', encoding='utf8').write(d)
os.makedirs(os.path.dirname(os.path.abspath(ROOT)) + '/tools/ceviri', exist_ok=True)
json.dump(kaynak, open(os.path.dirname(os.path.abspath(ROOT)) + '/tools/ceviri/kaynak.json', 'w'), ensure_ascii=False, indent=1, sort_keys=True)
print(len(kaynak), 'metin;', len(agac), 'veri sabiti;', len(tekil), 'tekil sabit')
