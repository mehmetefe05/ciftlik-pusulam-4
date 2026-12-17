# Poly Haven'dan (CC0, telifsiz) doku indirir: her hedef için anahtar kelimeyle en uygun dokuyu seçer.
import json, urllib.request, os, sys
OUT = 'doner-3d-godot/tex/ph'
os.makedirs(OUT, exist_ok=True)
def get(url):
    req = urllib.request.Request(url, headers={'User-Agent': 'doner-oyunu/1.0'})
    return urllib.request.urlopen(req, timeout=60).read()
assets = json.loads(get('https://api.polyhaven.com/assets?t=textures'))
TARGETS = {
    'wall_tiles': (['tile', 'tiles'], ['white', 'ceramic', 'bathroom', 'kitchen', 'square'], ['roof', 'stone', 'brick', 'floor']),
    'floor':      (['floor', 'tiles'], ['tile', 'checker', 'terrazzo', 'marble', 'ceramic'], ['wood', 'parquet', 'roof']),
    'wood':       (['wood'], ['table', 'plank', 'planks', 'oak', 'board'], ['bark', 'rough', 'log', 'floor']),
    'metal':      (['metal'], ['brushed', 'steel', 'stainless', 'plate', 'sheet'], ['rust', 'corrugated', 'rusty', 'painted', 'grate']),
    'plaster':    (['plaster', 'paint', 'painted'], ['wall', 'smooth', 'plaster'], ['brick', 'rough', 'damaged', 'stone']),
    'fabric':     (['fabric', 'cloth'], ['cotton', 'pattern', 'denim', 'linen'], ['leather', 'carpet']),
}
report = {}
for key, (must, prefer, avoid) in TARGETS.items():
    best, best_score = None, -999
    for aid, a in assets.items():
        words = ' '.join([aid.lower(), a.get('name', '').lower(), ' '.join(a.get('tags', [])).lower(), ' '.join(a.get('categories', [])).lower()])
        if not any(m in words for m in must):
            continue
        score = sum(3 for p in prefer if p in words) - sum(5 for v in avoid if v in words)
        if score > best_score:
            best, best_score = aid, score
    files = json.loads(get(f'https://api.polyhaven.com/files/{best}'))
    got = {}
    for kind, name in [('Diffuse', 'diff'), ('nor_gl', 'nor')]:
        try:
            url = files[kind]['1k']['jpg']['url']
            open(f'{OUT}/{key}_{name}.jpg', 'wb').write(get(url))
            got[name] = url
        except Exception as e:
            got[name] = f'yok: {e}'
    report[key] = {'id': best, 'puan': best_score, 'adres': f'https://polyhaven.com/a/{best}', 'dosyalar': got}
    print(key, best, best_score)
json.dump(report, open(f'{OUT}/KAYNAKLAR.json', 'w'), indent=2, ensure_ascii=False)
open(f'{OUT}/LISANS.txt', 'w').write('Bu klasördeki dokular Poly Haven (polyhaven.com) kaynaklıdır ve CC0 lisanslıdır: telifsiz, ticari kullanım serbest.\n')
