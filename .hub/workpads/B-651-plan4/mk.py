import json, glob, sys, collections, os, shutil; sys.path.insert(0, '.')
from rule import *; from vec import *
shutil.rmtree('canon', ignore_errors=True); os.makedirs('canon')
src = [('F', f['i'], f['text'].encode()) for f in json.load(open('fz.json'))]
for l in open('../rx-read/own/data/manifest.jsonl'):
    if '"set": "Q"' in l[:60] or '"set": "M"' in l[:60]:
        d = json.loads(l); src.append((d['set'], d['id'], open(d['path'], 'rb').read()))
C = collections.Counter(); out = open('canon.jsonl', 'w'); n = 0
for s, i, b in src:
    try: r, mac = parse(b); o = None
    except Damage as e: r = None; o = e.reason
    dmg, t = prepare(b); d = dmg[0] if dmg else None
    C[(s, 'same damage' if d == o else f'DIFF oracle {o} vec {d}')] += 1
    if d != o: print(b[:80], o, d)
    if r and t:
        w = max(len(x) for x in r); open(f'canon/{n}.csv', 'wb').write(b",".join([b"x"] * w) + b"\n" + t)
        out.write(json.dumps(dict(n=n, w=w, blank=len(r[0]) > 1, src=b.decode('utf8', 'replace'), rows=[[x.decode('utf8', 'replace') for x in y] + [''] * (w - len(y)) for y in r])) + "\n"); n += 1
print(C, n)
