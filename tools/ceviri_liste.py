"""kaynak.json -> liste.json: metinler dosyadaki sırasıyla, kimlik numarasıyla (çeviri dosyaları bu numaraları kullanır)."""
import json, re, os, sys
R = sys.argv[1] if len(sys.argv) > 1 else 'oyun'
k = json.load(open('tools/ceviri/kaynak.json'))
# elle eklenen kod metinleri (ceviri_yama.py)
for s in ['Dil: %s', 'Dil ve para birimi']: k.setdefault(s, 'arayuz.gd:99999')
eski = {}
if os.path.exists('tools/ceviri/liste.json'):
    for x in json.load(open('tools/ceviri/liste.json')): eski[x['tr']] = x['id']
metinler = {}
def esc(s): return json.dumps(s, ensure_ascii=False)[1:-1].replace('\\"', '\\"')
def gd(s):  # çalışma zamanı metni -> GDScript kaynak yazımı
    return s.replace('\\', '\\\\').replace('"', '\\"').replace('\n', '\\n').replace('\t', '\\t')
sira = []
for s, yer in k.items():
    f = yer.split(':')[0]
    if f not in metinler: metinler[f] = open(f'{R}/scripts/{f}', encoding='utf8').read()
    o = metinler[f].find('"' + gd(s) + '"')
    sira.append((f, o if o >= 0 else 10**9, s, yer))
sira.sort()
yeni_id = max(eski.values(), default=0)
liste = []
for f, o, s, yer in sira:
    if s in eski: i = eski[s]
    else: yeni_id += 1; i = yeni_id
    liste.append({'id': i, 'tr': s, 'yer': yer})
# öbür dalda (PC) olan metinler de kimlikleriyle kalsın
var = {x['tr'] for x in liste}
for s, i in eski.items():
    if s not in var: liste.append({'id': i, 'tr': s, 'yer': 'diger:0'})
liste.sort(key=lambda x: x['id'] if x['yer'] == 'diger:0' else -1)
json.dump(liste, open('tools/ceviri/liste.json', 'w'), ensure_ascii=False, indent=0)
with open('/home/user/is/liste.txt', 'w') as fo:
    for x in liste: fo.write(f"{x['id']}|{x['yer']}|{json.dumps(x['tr'], ensure_ascii=False)[1:-1]}\n")
print(len(liste))
