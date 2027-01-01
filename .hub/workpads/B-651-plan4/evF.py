import json, glob, collections, sys; sys.path.insert(0, '.')
from rule import *
F = json.load(open('fz.json')); rd = lambda g: {(r := json.loads(l))["i"]: r for f in glob.glob(g) for l in open(f)}
R, Y = rd('fz_r.*'), rd('fz_p.*')
def rows(r):
    if r['s'] == 'stop': return None
    c = [[v.strip(" \t\r") for v in (x if isinstance(x, list) else [x])] for x in r['c']]
    return [list(x) for x in zip(*c)]
C = collections.Counter(); ex = {}
for f in F:
    b = f['text'].encode(); w = f['w']
    try:
        r, mac = parse(b); body = [[x.decode() for x in y] for y in r[1:]]
        if any(any(y[w:]) for y in body): o = 'stop-extra'; oracle = None
        else: oracle = [(y + [""] * w)[:w] for y in body]; o = 'read'
    except Damage as e: o = 'stop-' + e.reason; oracle = None
    a, p = rows(R[f['i']]), rows(Y[f['i']])
    tr = f['truth']; unk = any('?' in x for y in tr for x in y)
    j = lambda g: 'stop' if g is None else ('right' if g == tr else 'unknown' if unk else 'WRONG')
    k = (o if oracle is None else 'read ' + j(oracle), 'R ' + j(a) + ('' if oracle is None or a is None else '=' if a == oracle else '!='), 'PY ' + j(p) + ('' if oracle is None or p is None else '=' if p == oracle else '!='))
    C[k] += 1
    if k not in ex or len(b) < len(ex[k][0]): ex[k] = (b, a, p, oracle)
for k, n in sorted(C.items()): print(n, k); print('      ', *ex[k])
