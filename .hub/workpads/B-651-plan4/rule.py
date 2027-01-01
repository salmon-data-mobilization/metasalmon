"""The one rule for quotes in a CSV file of a package, as a reference.

A cell is in quotes when its first byte is a double quote; with trim_ws also after spaces and tabs.
In such a cell two quotes are one quote of the value, and a single quote closes the cell: after it
only spaces and tabs may come before the comma, the line end or the end of the file. Another
byte there is damage ("inner": a quote of the value that is not written twice). The end of the file in such a cell is damage
("open"). A quote in any other cell is text.
A bare carriage return ends a line only where the first line end outside quotes is one.
"""
class Damage(Exception):
    def __init__(s, reason, at): super().__init__(reason, at); s.reason, s.at = reason, at
BL = b" \t"
def parse(b, trim_ws=True):
    if b[:3] == b"\xef\xbb\xbf": b = b[3:]
    # blank lines above the header
    k = 0
    while k < len(b) and b[k:k+1] in (b" ", b"\t", b"\r", b"\n"): k += 1
    if k == len(b): return [], False
    nl = max(b[:k].rfind(b"\r"), b[:k].rfind(b"\n")); b = b[nl+1:]
    n = len(b); i = 0; rows = []; row = []; mac = None
    while True:
        # one cell, from i
        j = i
        if trim_ws:
            while j < n and b[j:j+1] in (b" ", b"\t"): j += 1
        if j < n and b[j] == 34:
            v = bytearray(); k = j + 1
            while True:
                q = b.find(b'"', k)
                if q < 0: raise Damage("open", j)
                v += b[k:q]
                if b[q+1:q+2] == b'"': v.append(34); k = q + 2; continue
                break
            k = q + 1
            while k < n and b[k:k+1] in (b" ", b"\t"): k += 1
            if k < n and b[k:k+1] not in (b",", b"\r", b"\n"): raise Damage("inner", q)
            val = bytes(v); i = k; quoted = True
        else:
            k = i
            while k < n:
                c = b[k]
                if c == 44 or c == 10: break
                if c == 13 and (b[k+1:k+2] == b"\n" or mac is not False): break
                k += 1
            val = b[i:k]; i = k; quoted = False
        if trim_ws: val = val.strip(b" \t\r")
        row.append(val)
        if i >= n: rows.append((row, quoted)); break
        c = b[i:i+1]
        if c == b",": i += 1; continue
        if b[i:i+2] == b"\r\n": i += 2; end = "crlf"
        elif c == b"\n": i += 1; end = "lf"
        else:
            if mac is False:     # a bare carriage return right after a quoted cell of a file that is no old Mac file
                raise Damage("inner", i)
            else: i += 1; end = "cr"
        if mac is None: mac = end == "cr"
        if end is None: continue
        rows.append((row, quoted)); row = []
        if i >= n: break
    w = len(rows[0][0])
    out = []
    for r, q in rows:
        blank = len(r) == 1 and r[0] == b"" and not q
        if blank and w > 1 and out: continue
        out.append(r)
    return out, bool(mac)
