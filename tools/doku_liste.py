import json, urllib.request
req = urllib.request.Request('https://api.polyhaven.com/assets?t=textures', headers={'User-Agent': 'doner-oyunu/1.0'})
a = json.loads(urllib.request.urlopen(req, timeout=60).read())
keys = ['tile', 'wood', 'plank', 'metal', 'steel', 'plaster', 'fabric', 'cloth', 'paint', 'marble', 'concrete', 'leather', 'cardboard']
for aid, x in sorted(a.items()):
    w = (aid + ' ' + ' '.join(x.get('tags', []))).lower()
    if any(k in w for k in keys):
        print(aid, '|', ','.join(x.get('tags', [])[:8]))
