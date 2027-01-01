"""The same rule with whole vectors, as R would do it: quotes() gives damage or the quotes that open and close cells."""
import numpy as np
SEP = np.zeros(256, bool); SEP[[44, 13, 10]] = True
def quotes(b, trim_ws=True):
    a = np.frombuffer(b, np.uint8); n = len(a); q = np.flatnonzero(a == 34)
    if len(q) == 0: return None, q, q, q
    # runs of quotes with nothing between them
    first = q[np.r_[True, np.diff(q) != 1]]; last = q[np.r_[np.diff(q) != 1, True]]; odd = (last - first) % 2 == 0
    blank = np.flatnonzero((a == 32) | (a == 9))
    bs = blank[np.r_[True, np.diff(blank) != 1]] if len(blank) else blank; be = blank[np.r_[np.diff(blank) != 1, True]] if len(blank) else blank
    def past(at, step):
        at = at.copy()
        if len(bs) == 0: return at
        r = np.searchsorted(bs, at, 'right') - 1; ins = (r >= 0); ins[ins] = at[ins] <= be[r[ins]]
        at[ins] = (bs[r[ins]] - 1) if step < 0 else (be[r[ins]] + 1); return at
    def edge(at):
        ok = np.ones(len(at), bool); i = (at >= 0) & (at < n); ok[i] = SEP[a[at[i]]]; return ok
    before = past(first - 1, -1) if trim_ws else first - 1
    starts = edge(before); ends = edge(past(last + 1, 1))
    # the turn of each run: open, close, whole cell, text
    opened = False; opens = []; closes = []; op = None
    # fast: the odd runs open and close in turn, and each even run outside is a whole cell
    k = np.flatnonzero(odd); inside = np.cumsum(odd) % 2 == 1    # after the run
    ok = len(k) % 2 == 0 and starts[k[0::2]].all() and ends[k[1::2]].all()
    ev = np.flatnonzero(~odd & ~inside); ok = ok and starts[ev].all() and ends[ev].all()
    if ok:
        o = np.sort(np.r_[k[0::2], ev]); c = np.sort(np.r_[k[1::2], ev])
    else:
        o = []; c = []
        for r in range(len(first)):
            if opened:
                if odd[r]:
                    if not ends[r]: return ("inner", int(last[r])), None, None, None
                    c.append(r); opened = False
            elif starts[r]:
                o.append(r)
                if odd[r]: opened = True
                elif ends[r]: c.append(r)
                else: return ("inner", int(last[r])), None, None, None
        if opened: return ("open", int(first[o[-1]])), None, None, None
        o = np.array(o, int); c = np.array(c, int)
    edges = np.sort(np.r_[first[o], last[c]]) if len(o) else np.array([], int)
    return None, edges, first[o] if len(o) else edges, before[o] + 1 if len(o) else edges
def prepare(b, trim_ws=True):
    """The text for readr: (damage, bytes)."""
    if b[:3] == b"\xef\xbb\xbf": b = b[3:]
    k = len(b) - len(b.lstrip(b" \t\r\n"))
    if k == len(b): return None, b""
    nl = max(b[:k].rfind(b"\r"), b[:k].rfind(b"\n")); b = b[nl + 1:]
    dmg, edges, op, blk = quotes(b, trim_ws)
    if dmg: return dmg, None
    a = np.frombuffer(b, np.uint8).copy(); n = len(a)
    cr = np.flatnonzero(a == 13); lf = np.flatnonzero(a == 10)
    out = lambda at: at[np.searchsorted(edges, at, 'right') % 2 == 0]
    ocr, olf = out(cr), out(lf); lone = ocr[(ocr == n - 1) | (a[np.minimum(ocr + 1, n - 1)] != 10)]
    mac = len(lone) > 0 and (len(olf) == 0 or lone[0] < olf[0])
    if mac: a[lone] = 10
    elif len(lone):
        # after a closing quote a bare carriage return is text of no cell
        c = edges[1::2]; t = a.tobytes()
        for x in lone:
            y = x - 1
            while y >= 0 and a[y] in (32, 9): y -= 1
            if y >= 0 and a[y] == 34 and y in set(c.tolist()): return ("inner", int(x)), None
    t = bytearray(a.tobytes())
    for p, s in zip(op.tolist(), blk.tolist()):
        if s < p: t[s + 1:p + 1] = t[s:p]; t[s] = 34
    if t[-1] != 10: t.append(10)
    return None, bytes(t)
