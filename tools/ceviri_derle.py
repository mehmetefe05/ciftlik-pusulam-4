"""tools/ceviri/<kod>.txt -> oyun/dil/<kod>.json (anahtar Türkçe metin)."""
import sys, json, os
B = os.path.dirname(os.path.abspath(__file__)); D = B + '/ceviri/'
liste = {int(l.split('|', 2)[0]): json.loads('"' + l.rstrip('\n').split('|', 2)[2] + '"') for l in open(D + 'liste.txt', encoding='utf8')}
os.makedirs(B + '/../oyun/dil', exist_ok=True)
for k in sys.argv[1:]:
    out = {}
    for l in open(D + k + '.txt', encoding='utf8'):
        if '|' not in l: continue
        i, t = l.rstrip('\n').split('|', 1)
        i = int(i)
        if i in liste: out[liste[i]] = json.loads('"' + t + '"')
    json.dump(out, open(B + f'/../oyun/dil/{k}.json', 'w', encoding='utf8'), ensure_ascii=False, indent=0, sort_keys=True)
    print(k, len(out))
