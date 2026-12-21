"""3B dokular: mipmap + VRAM sıkıştırma (telefonda net ve hafif). Arayüz simgeleri ve ışık haritası hariç."""
import glob,re
for f in glob.glob('oyun/tex/**/*.png.import',recursive=True)+glob.glob('oyun/dil/**/*.png.import',recursive=True):
    s=open(f).read(); ad=f.split('/')[-1]
    if ad.startswith('ik_') or ad.startswith('tabela'): continue
    if ad.startswith('isik'): k={'compress/mode':'1','compress/lossy_quality':'0.92','mipmaps/generate':'false','detect_3d/compress_to':'0'}
    # dil dokuları: APK küçük kalsın diye kayıplı (WebP) saklanır, açılışta belleğe açılır
    elif '/dil/' in f: k={'compress/mode':'1','compress/lossy_quality':'0.75','mipmaps/generate':'true','detect_3d/compress_to':'0'}
    else: k={'compress/mode':'2','mipmaps/generate':'true','detect_3d/compress_to':'0','compress/high_quality':'false'}
    for a,b in k.items(): s=re.sub(re.escape(a)+r'=.*',f'{a}={b}',s)
    open(f,'w').write(s)
f='oyun/ses/muzik.wav.import'; s=open(f).read(); open(f,'w').write(re.sub(r'compress/mode=.*','compress/mode=2',s))

# Mali ekran kartlarında sıkıştırılmış (özellikle iskeletli) modeller bozuk renkle çiziliyor: sıkıştırma kapalı
for f in glob.glob('oyun/models/**/*.glb.import',recursive=True):
    s=open(f).read(); s=re.sub(r'meshes/force_disable_compression=.*','meshes/force_disable_compression=true',s); open(f,'w').write(s)
