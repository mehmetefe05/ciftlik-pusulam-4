#!/bin/bash
# Bütün modelleri ve dokuları baştan üretir.  ./tools/hazirla.sh [etiket|urun|karakter|dukkan|manav|hepsi]
set -e
cd "$(dirname "$0")/.."; E=${ETIKET:-/tmp/etiket}; N=${1:-hepsi}; PY=${PY:-python3}
if [ $N = hepsi ] || [ $N = etiket ]; then
$PY tools/etiket.py $E; $PY tools/ekmek_doku.py $E
$PY - "$E" <<'P'
import sys,os; sys.path.insert(0,'tools')
from urunler import U
from PIL import Image
E=sys.argv[1]; os.makedirs('oyun/tex/urun',exist_ok=True)
for f in os.listdir(E):
    n=f[:-4]
    if f.endswith('.png'): Image.open(f'{E}/{f}').convert('RGBA' if f.startswith('ik_') else 'RGB').save(('oyun/tex/urun/' if n in U else 'oyun/tex/')+f)
P
$PY tools/doku2.py oyun/tex   # yenilenmiş ahşap, karo, fayans, karton, yaprak (ekmek_doku.py'dekilerin üstüne yazar)
fi
[ $N = hepsi ] || [ $N = urun ] && $PY tools/blender_urun.py $E oyun/models/urun
[ $N = hepsi ] || [ $N = karakter ] && $PY tools/blender_karakter.py oyun/models/karakter
[ $N = hepsi ] || [ $N = dukkan ] && $PY tools/blender_dukkan.py oyun/models oyun/tex
[ $N = hepsi ] || [ $N = manav ] && $PY tools/blender_manav.py oyun/models/manav
true
