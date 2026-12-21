"""Çeviri dosyasını denetler: python3 tools/ceviri_kontrol.py en"""
import sys, json, re, os
K = sys.argv[1]; D = os.path.dirname(os.path.abspath(__file__)) + '/ceviri/'
liste = {int(l.split('|', 2)[0]): l.rstrip('\n').split('|', 2)[2] for l in open(D + 'liste.txt', encoding='utf8')}
def coz(s): return json.loads('"' + s + '"')
TOK = re.compile(r'%%|%[-0-9.]*[sdf]')
sorun = []; ceviri = {}
for n, l in enumerate(open(D + K + '.txt', encoding='utf8'), 1):
    l = l.rstrip('\n')
    if not l.strip(): continue
    if '|' not in l: sorun.append(f'satır {n}: "|" yok'); continue
    i, t = l.split('|', 1)
    try: i = int(i)
    except: sorun.append(f'satır {n}: kimlik sayı değil'); continue
    if i in ceviri: sorun.append(f'{i}: iki kez yazılmış')
    try: ceviri[i] = coz(t)
    except Exception as e: sorun.append(f'{i}: kaçış hatası ({e})')
for i, s in liste.items():
    s = coz(s)
    if i not in ceviri: sorun.append(f'{i}: eksik'); continue
    t = ceviri[i]
    a = [x for x in TOK.findall(s) if x != '%%']; b = [x for x in TOK.findall(t) if x != '%%']
    if a != b: sorun.append(f'{i}: biçim işaretleri farklı {a} -> {b}')
    pa = s.count('%') - 2 * s.count('%%') - len(a)
    pb = t.count('%') - 2 * t.count('%%') - len(b)
    if pb != 0 and any(c != '%' for c in [t]): 
        if re.search(r'(?<!%)%(?![%sdf0-9.-])', t.replace('%%', '')): sorun.append(f'{i}: tek % işareti var (%% yazılmalı): {t!r}')
    if s.startswith(' ') != t.startswith(' ') or s.endswith(' ') != t.endswith(' '): sorun.append(f'{i}: baş/son boşluk farklı')
    if s.startswith('\n') != t.startswith('\n'): sorun.append(f'{i}: baştaki satır sonu farklı')
    if re.search(r'\d TL|TL ', s) and '{tl:' not in t: sorun.append(f'{i}: TL tutarı {{tl:N}} olmalı')
    if K != 'tr' and re.search(r'[ğışİĞŞı]', t): sorun.append(f'{i}: Türkçe harf kalmış: {t!r}')
    if len(s) <= 22 and len(t) > max(len(s) * 1.6, len(s) + 8): sorun.append(f'{i}: kısa etiket uzamış ({len(s)}->{len(t)}): {t!r}')
for i in ceviri:
    if i not in liste: sorun.append(f'{i}: listede yok')
for ad, kol in (('etiket', 4), ('doku', 2)):
    p = D + f'{K}_{ad}.txt'
    if not os.path.exists(p): sorun.append(f'{ad} dosyası yok'); continue
    tr = [l.split('|')[0] for l in open(D + f'{ad}_tr.txt', encoding='utf8') if l.strip()]
    yk = {}
    for l in open(p, encoding='utf8'):
        if not l.strip(): continue
        x = l.rstrip('\n').split('|')
        if len(x) != kol: sorun.append(f'{ad}: sütun sayısı yanlış: {l.strip()}'); continue
        yk[x[0]] = x
    for k in tr:
        if k not in yk: sorun.append(f'{ad}: {k} eksik')
print('\n'.join(sorun) if sorun else 'TAMAM')
print(len(sorun), 'sorun')
