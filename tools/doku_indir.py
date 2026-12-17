# Poly Haven'dan (CC0, telifsiz) doku indirir: her hedef için anahtar kelimeyle en uygun dokuyu seçer.
import json, urllib.request, os, sys
OUT = 'doner-3d-godot/tex/ph'
os.makedirs(OUT, exist_ok=True)
def get(url):
    req = urllib.request.Request(url, headers={'User-Agent': 'doner-oyunu/1.0'})
    return urllib.request.urlopen(req, timeout=60).read()
assets = json.loads(get('https://api.polyhaven.com/assets?t=textures'))
TARGETS = {
    'wall_tiles': 'interior_tiles',
    'floor': 'floor_tiles_06',
    'wood': 'kitchen_wood',
    'marble': 'marble_01',
    'fabric': 'fabric_pattern_05',
    'counter_tiles': 'floor_tiles_08',
}
import glob
for f in glob.glob(f'{OUT}/*.jpg'):
    os.remove(f)
report = {}
for key, best in TARGETS.items():
    files = json.loads(get(f'https://api.polyhaven.com/files/{best}'))
    got = {}
    for kind, name in [('Diffuse', 'diff'), ('nor_gl', 'nor')]:
        try:
            url = files[kind]['1k']['jpg']['url']
            open(f'{OUT}/{key}_{name}.jpg', 'wb').write(get(url))
            got[name] = url
        except Exception as e:
            got[name] = f'yok: {e}'
    report[key] = {'id': best, 'adres': f'https://polyhaven.com/a/{best}', 'dosyalar': got}
    print(key, best, got)
json.dump(report, open(f'{OUT}/KAYNAKLAR.json', 'w'), indent=2, ensure_ascii=False)
open(f'{OUT}/LISANS.txt', 'w').write('Bu klasördeki dokular Poly Haven (polyhaven.com) kaynaklıdır ve CC0 lisanslıdır: telifsiz, ticari kullanım serbest.\n')
