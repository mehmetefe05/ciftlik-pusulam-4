"""Karakter paletleri -> oyun/scripts/renkler.gd.  Sıra: ten saç üst alt ayakkabı göz-ak göz-koyu dudak aksesuar beyaz üst2 kaş gözlük"""
G='#fbf8f2'; K='#2a1a14'
P={
 'fatma': ['#e9b58f','#8a8078','#7d5a86','#4a4458','#3a2b26',G,K,'#b5534a','#c8464f','#f2e9d8','#5d3f66','#6f645c','#333333'],
 'riza':  ['#e3a981','#d9d6d0','#5a4a3a','#47403a','#2b2320',G,K,'#8e2f2a','#6b5a45','#f4efe2','#463829','#c9c4bb','#5a4632'],
 'mert':  ['#e8b48c','#3a251a','#e0772f','#3d5a80','#f0f0ee',G,K,'#b8604f','#2f5d4a','#f6f3ea','#b85a1c','#3a251a','#222222'],
 'ayse':  ['#f0c19c','#6b3a1f','#2f9e93','#4a6fa5','#f4f1ea',G,K,'#c94f52','#d9b23c','#f6f3ea','#1f7a72','#5a3018','#222222'],
 'hasan': ['#d99a6c','#2b211c','#4f86b8','#5a5048','#33261e',G,K,'#9a4a3c','#8c1812','#f4efe2','#3a6a96','#2b211c','#222222'],
 'zeynep':['#edbd98','#231815','#c24a5e','#33384a','#7a2f3a',G,K,'#b83a44','#d9b23c','#f6f3ea','#8f3042','#231815','#7a2f3a'],
 'can':   ['#ecb78f','#5a3a22','#f2c230','#3567a8','#d8432f',G,K,'#c0675a','#d8432f','#ffffff','#a82d1c','#5a3a22','#222222'],
 'kemal': ['#d49b72','#1d1714','#2f3f5c','#3b3f46','#24201d',G,K,'#94483c','#8c1812','#c9cdd3','#22304a','#1d1714','#222222'],
 'turist':['#f4c9ab','#d9a441','#4fb3a0','#d9c7a0','#8a5a34',G,K,'#c9655a','#e6d3a3','#ffffff','#c25b3a','#c08a35','#1c1c22'],
}
if __name__=='__main__':
    import sys
    s='class_name Renkler\n## tools/renkler.py tarafından üretildi\nconst P := {\n'
    for k,v in P.items(): s+=f'\t"{k}": '+str([x[1:] for x in v]).replace("'",'"')+',\n'
    open(sys.argv[1],'w').write(s+'}\n')
