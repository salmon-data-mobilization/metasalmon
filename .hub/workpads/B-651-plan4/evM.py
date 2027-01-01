import json, sys, collections; sys.path.insert(0, "/var/tmp/claude-1000/-home-brett-code-metasalmon/681ef7e8-abfd-467b-949a-b80c6263030a/scratchpad/b651/q")
from rule import *
c = collections.Counter(); ex = collections.defaultdict(list)
for l in open('/var/tmp/claude-1000/-home-brett-code-metasalmon/681ef7e8-abfd-467b-949a-b80c6263030a/scratchpad/b651/rx-read/own/data/manifest.jsonl'):
    if '"set": "Q"' not in l[:60] and '"set": "M"' not in l[:60]: continue
    d = json.loads(l); b = open(d['path'], 'rb').read(); t = d['truth']
    try:
        r, mac = parse(b); names = [x.decode() for x in r[0]] if r else []; w = len(names)
        body = [[x.decode() for x in y] for y in r[1:]]
        got = [[(y[j] if j < len(y) and y[j] != "" else None) for y in body] for j in range(w)]
        extra = any(len(y) > w and any(y[w:]) for y in body)
        if extra: res = "stop-extra"
        elif t is None: res = "reads-no-truth"
        else:
            tr = [[(None if v in (None, "") else v) for v in col] for col in t['cols']]
            res = "right" if names == t['names'] and got == tr else "WRONG"
    except Damage as e: res = "stop-" + e.reason
    k = (d['set'], 'truth' if t else ('expect ' + str(d['expect'])), res); c[k] += 1
    if len(ex[k]) < 4: ex[k].append((d['tag'], b[:90]))
for k in sorted(c): print(c[k], k); 
for k in ex:
    if k[2] not in ("right",) : print(k); [print("    ", *e) for e in ex[k]]
