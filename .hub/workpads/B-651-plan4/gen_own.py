# gen_own.py <outdir>: files of my own for the last step, with a manifest.
# Sets: Q (a quote after white space), QL (the same at 131,071 bytes), M (line
# ends of more than one kind), Z (ZIP files), G (gzip, bzip2, xz; whole and cut).
import os, sys, json, itertools, random, gzip, bz2, lzma, zipfile, io, subprocess, zlib
OUT = sys.argv[1]
os.makedirs(OUT + '/f', exist_ok=True)
man = []
def esc(v): return '"' + v.replace('"', '""') + '"'
def C(v, raw=None, exact=True):
    return {'v': v, 'raw': v if raw is None else raw, 'exact': exact}
def Q(v): return C(v, esc(v))
def W(v, before, after=''): return C(v, before + esc(v) + after, exact=False)
EOL = {'lf': '\n', 'crlf': '\r\n', 'cr': '\r'}
def assemble(rows, ends, final, bom=False):
    # `ends`: one line end, or a list with one for each line.
    lines = [','.join(c['raw'] for c in r) for r in rows]
    if isinstance(ends, str): ends = [ends] * len(lines)
    out = ''
    for k, l in enumerate(lines):
        out += l + (ends[k] if (k < len(lines) - 1 or final) else '')
    b = out.encode('utf-8')
    return (b'\xef\xbb\xbf' + b) if bom else b
def truth(rows, drop_last_blank=False):
    names = [c['v'] for c in rows[0]]
    body = rows[1:]
    nc = len(names)
    cols = [[(r[j]['v'] if j < len(r) else None) for r in body] for j in range(nc)]
    return {'names': names, 'cols': cols, 'n': len(body), 'exact': all(c['exact'] for r in rows for c in r)}
nid = [0]
def add(set_, tag, data, ext='.csv', truth=None, twin=None, expect=None, name=None):
    nid[0] += 1
    i = nid[0]
    fn = name if name else ('c%06d%s' % (i, ext))
    d = OUT + '/f'
    if name:
        d = OUT + '/f/d%06d' % i; os.makedirs(d, exist_ok=True)
    p = d + '/' + fn
    with open(p, 'wb') as h: h.write(data)
    man.append({'id': i, 'set': set_, 'tag': tag, 'path': p, 'size': len(data), 'truth': truth, 'twin': twin, 'expect': expect})
    return i
def plain_rows(nc, nr):
    return [[C('n%d' % (c + 1)) for c in range(nc)]] + [[C('%s%d' % ('abcdefg'[c], r)) for c in range(nc)] for r in range(1, nr + 1)]

# ---- Q: a quote after white space, in each place. ---------------------------
ws = {'s': (' ', ''), 't': ('\t', ''), 'ss': ('  ', ''), 'st': (' \t', ''), 's_s': (' ', ' '), 't_t': ('\t', '\t')}
contents = {'plain': 'plain', 'comma': 'p, q', 'lf': 'l1\nl2', 'crlf': 'l1\r\nl2', 'cr': 'm\rn', 'comma_lf': 'p,\nq',
            'quote': 'say "hi"', 'empty': '', 'comma_only': ',', 'lead_in': ' in', 'NA': 'NA', 'lf_only': '\n',
            'sp_quote': 'a "b" c', 'comma_first': ',x', 'lf_mid_comma': 'x\ny,z'}
pos3 = [(0, 0), (0, 1), (0, 2), (1, 0), (1, 1), (1, 2), (2, 1), (3, 0), (3, 2)]
pos1 = [(0, 0), (1, 0), (2, 0), (3, 0)]
for nc, poss in ((3, pos3), (1, pos1)):
    for (wn, (b, a)), (cn, cv), (r, c), (en, e), final in itertools.product(ws.items(), contents.items(), poss, EOL.items(), (True, False)):
        rows = plain_rows(nc, 3)
        rows[r][c] = W(cv, b, a)
        add('Q', '|'.join(['one', wn, cn, 'r%dc%d' % (r, c), en, str(final), str(nc)]), assemble(rows, e, final), truth=truth(rows))
# A file written with a comma and a space between cells: each cell after the first has a space before it.
for hq, (en, e), final, kind in itertools.product((True, False), EOL.items(), (True, False), ('plain', 'comma', 'lf', 'mix', 'num')):
    vals = {'plain': ['Coho', 'wild'], 'comma': ['Coho, adult', 'wild, river'], 'lf': ['two\nlines', 'x'], 'mix': ['a, b', 'l1\nl2, l3'], 'num': ['7', '8']}[kind]
    hdr = [Q('id') if hq else C('id'), W('name', ' ') if hq else C('name', ' name', exact=False), W('note', ' ') if hq else C('note', ' note', exact=False)]
    rows = [hdr]
    for r in range(1, 4):
        rows.append([C(str(r)), W(vals[0] + str(r), ' '), W(vals[1], ' ')])
    add('Q', '|'.join(['sep_space', 'hq' if hq else 'hb', kind, en, str(final)]), assemble(rows, e, final), truth=truth(rows))
# A quote after white space that opens no cell: text with no quotes around it.
bare = {'bare_pair': 'say "hi"', 'bare_one': '6 "', 'bare_mid': 'x "y z', 'bare_tab': 'x\t"y"', 'bare_inch_sp': '5 " pipe'}
for nc, poss in ((3, pos3), (1, pos1)):
    for (cn, cv), (r, c), (en, e), final in itertools.product(bare.items(), poss, EOL.items(), (True, False)):
        rows = plain_rows(nc, 3)
        rows[r][c] = C(cv)
        add('Q', '|'.join(['bare', '-', cn, 'r%dc%d' % (r, c), en, str(final), str(nc)]), assemble(rows, e, final), truth=truth(rows))
# A cell in quotes with a quote after a space inside it (no white space outside the quotes): a clean file.
inner = {'in_sp_quote': 'a "b" c', 'in_sp_quote_end': 'say "hi"', 'in_tab_quote': 'a\t"b"', 'in_sp_quote_comma': 'a "b, c" d', 'in_sp_quote_lf': 'a "b\nc" d'}
for nc, poss in ((3, pos3), (1, pos1)):
    for (cn, cv), (r, c), (en, e), final in itertools.product(inner.items(), poss, EOL.items(), (True, False)):
        rows = plain_rows(nc, 3)
        rows[r][c] = Q(cv)
        add('Q', '|'.join(['inner', '-', cn, 'r%dc%d' % (r, c), en, str(final), str(nc)]), assemble(rows, e, final), truth=truth(rows))

# ---- QL: the same at each side of 131,071 bytes. ----------------------------
def padrow(k, nc): return [C('%s%06d' % ('abcdefg'[c], k)) for c in range(nc)]
for nc in (3, 1):
    for (cn, cv), where, (en, e), final, place, size in itertools.product(
            [(k, contents[k]) for k in ('plain', 'comma', 'lf', 'comma_lf')], ('h', 'first', 'mid', 'last'), EOL.items(), (True, False),
            ('rows_after', 'rows_before', 'in_cell'), (131070, 131071, 131072)):
        if place == 'rows_before' and where == 'h': continue
        if nc == 1 and where == 'mid': continue
        col = {'h': min(1, nc - 1), 'first': 0, 'mid': min(1, nc - 1), 'last': nc - 1}[where]
        special = W(cv, ' ')
        hdr = [C('n%d' % (c + 1)) for c in range(nc)]
        srow = padrow(0, nc)
        if where == 'h': hdr[col] = special
        else: srow[col] = special
        def build(npad, fill):
            pads = [padrow(k, nc) for k in range(1, npad + 1)]
            tail = [padrow(999999, nc)]
            if place == 'in_cell':
                sp = W(cv + 'y' * fill, ' ')
                h2 = list(hdr); s2 = list(srow)
                if where == 'h': h2[col] = sp
                else: s2[col] = sp
                rows = [h2] + ([s2] if where != 'h' else []) + pads[:2] + tail
            elif place == 'rows_after':
                pads2 = [list(p) for p in pads]
                last = tail[0]; last = list(last); last[-1] = C(last[-1]['v'] + 'y' * fill)
                rows = [hdr] + ([srow] if where != 'h' else []) + pads2 + [last]
            else:
                pads2 = [list(p) for p in pads]
                if fill and pads2: pads2[-1][-1] = C(pads2[-1][-1]['v'] + 'y' * fill)
                rows = [hdr] + pads2 + [srow]
            return rows
        one = len(assemble([padrow(1, nc)], e, True))
        base = len(assemble(build(0, 0), e, final))
        npad = 0 if place == 'in_cell' else max(1, (size - base) // one - 1)
        now = len(assemble(build(npad, 0), e, final))
        fill = size - now
        assert fill >= 0, (size, now)
        rows = build(npad, fill)
        data = assemble(rows, e, final)
        assert len(data) == size
        add('QL', '|'.join([cn, where, en, str(final), place, str(size), str(nc)]), data, truth=truth(rows))
# The quote at an exact place: byte 131,071, 131,072 or 131,073 of the file (counted from 1).
for nc, (cn, cv), (en, e), final, at in itertools.product((3, 1), [(k, contents[k]) for k in ('plain', 'comma', 'lf', 'comma_lf')], EOL.items(), (True, False), (131070, 131071, 131072, 131073)):
    hdr = [C('n%d' % (c + 1)) for c in range(nc)]
    one = len(assemble([padrow(1, nc)], e, True))
    srow = padrow(0, nc); col = min(1, nc - 1); srow[col] = W(cv, ' ')
    # Bytes of the special row before its quote.
    before = len(','.join(c['raw'] for c in srow[:col]).encode()) + (1 if col else 0) + 1
    head = len(assemble([hdr], e, True))
    npad = (at - 1 - before - head) // one - 1
    pads = [padrow(k, nc) for k in range(1, npad + 1)]
    now = head + npad * one + before
    fill = at - 1 - now
    assert fill >= 0
    pads[-1][-1] = C(pads[-1][-1]['v'] + 'y' * fill)
    rows = [hdr] + pads + [srow, padrow(999998, nc), padrow(999999, nc)]
    data = assemble(rows, e, final)
    assert data[at - 1:at] == b'"' and data[at - 2:at - 1] == b' ', (at, data[at - 3:at + 2])
    add('QL', '|'.join(['exact', cn, en, str(final), str(at), str(nc)]), data, truth=truth(rows))

# ---- M: line ends of more than one kind. ------------------------------------
patterns = {
    'cr|lf': ['cr', 'lf', 'lf', 'lf', 'lf'], 'cr|crlf': ['cr', 'crlf', 'crlf', 'crlf', 'crlf'],
    'cr|lf,crlf,cr,lf': ['cr', 'lf', 'crlf', 'cr', 'lf'], 'cr|cr,crlf,cr,crlf': ['cr', 'cr', 'crlf', 'cr', 'crlf'],
    'cr|cr,cr,lf,cr': ['cr', 'cr', 'cr', 'lf', 'cr'], 'cr|cr,cr,cr,lf': ['cr', 'cr', 'cr', 'cr', 'lf'],
    'cr|cr,lf,cr,cr': ['cr', 'cr', 'lf', 'cr', 'cr'],
    'lf|crlf': ['lf', 'crlf', 'crlf', 'crlf', 'crlf'], 'crlf|lf': ['crlf', 'lf', 'lf', 'lf', 'lf'],
    'lf|lf,crlf,lf,crlf': ['lf', 'lf', 'crlf', 'lf', 'crlf'], 'crlf|crlf,lf,crlf,lf': ['crlf', 'crlf', 'lf', 'crlf', 'lf'],
    # A carriage return alone in a file whose first line end has a line feed: text for vroom. No truth of mine.
    'lf|lf,cr,lf,lf': ['lf', 'lf', 'cr', 'lf', 'lf'], 'crlf|crlf,cr,crlf,crlf': ['crlf', 'crlf', 'cr', 'crlf', 'crlf'],
}
specials = {
    'none': None, 'inch': C('5" pipe'), 'inch_end': C('5"'), 'bare_pair': C('a"b"c'), 'inch_start': C('"5 pipe', '"5 pipe'),
    'q_plain': Q('plain'), 'q_lf': Q('l1\nl2'), 'q_crlf': Q('l1\r\nl2'), 'q_cr': Q('m\rn'), 'q_comma': Q('p, q'), 'q_quote': Q('say "hi"'),
    'sq_plain': W('plain', ' '), 'sq_lf': W('l1\nl2', ' '), 'sq_comma': W('p, q', ' '),
}
def place(rows, cell, where, nc):
    r, c = {'h1': (0, 0), 'hlast': (0, nc - 1), 'r1c1': (1, 0), 'r2last': (2, nc - 1), 'r3c1': (3, 0), 'r4last': (4, nc - 1)}[where]
    rows[r][c] = cell
for (pn, pat), nc, final in itertools.product(patterns.items(), (1, 3), (True, False)):
    known = not pn.startswith(('lf|lf,cr', 'crlf|crlf,cr'))
    ends = [EOL[x] for x in pat]
    for sn, sc in specials.items():
        for where in (['-'] if sc is None else ['h1', 'hlast', 'r1c1', 'r2last', 'r4last']):
            if nc == 1 and where in ('hlast',): continue
            rows = plain_rows(nc, 4)
            if sc is not None: place(rows, sc, where, nc)
            # An open quote at the start of a cell stops the read; white space before a quote has the rule of vroom for a read with no trim.
            t = truth(rows) if known and sn != 'inch_start' else None
            add('M', '|'.join(['one', pn, sn, where, str(nc), str(final)]), assemble(rows, ends, final), truth=t, expect='stop' if sn == 'inch_start' else None)
    # A quote that is not around a whole cell, and one more special cell.
    for s1, w1 in itertools.product(('inch', 'inch_end', 'bare_pair'), ('h1', 'r1c1', 'r3c1')):
        for s2, w2 in itertools.product(('q_plain', 'q_lf', 'q_crlf', 'q_cr', 'q_comma', 'q_quote', 'sq_plain', 'sq_lf', 'inch', 'inch_end'), ('r2last', 'r4last', 'hlast')):
            if nc == 1 and w2 == 'hlast': continue
            rows = plain_rows(nc, 4)
            place(rows, specials[s1], w1, nc); place(rows, specials[s2], w2, nc)
            # White space before a quote in a file with an inch mark: the quote opens no cell for vroom. No truth of mine.
            t = truth(rows) if known and not s2.startswith('sq_') else None
            add('M', '|'.join(['two', pn, s1 + '+' + s2, w1 + '+' + w2, str(nc), str(final)]), assemble(rows, ends, final), truth=t)

# ---- Contents for the packs. -------------------------------------------------
big_rows = ''.join('a%06d,b%06d,c%06d\n' % (k, k, k) for k in range(1, 12001))
cont = {
    'clean': b'a,b,c\n1,2,3\n4,5,6\n', 'nofinal': b'a,b,c\n1,2,3\n4,5,6', 'crlf': b'a,b,c\r\n1,2,3\r\n4,5,6\r\n',
    'bom': b'\xef\xbb\xbfa,b\n1,2\n', 'onecol': b'n1\nx\n\ny\n', 'quoted': b'"a","b"\n"x, y","l1\nl2"\n',
    'sq': b'a,b\n5, "x\ny,z"\n', 'inch_hdr': b'5" pipe,d\n1,2\n', 'openq_hdr': b'"a,b\n1,2\n', 'extra': b'a,b\n1,2,3\n',
    'blank_extra': b'a,b\n1,2,\n3,4,\n', 'short': b'a,b,c\n1,2\n4,5,6\n', 'short_last': b'a,b,c\n1,2,3\n4', 'mac': b'a,b\r1,2\r3,4\r',
    'big': ('n1,n2,n3\n' + big_rows).encode(), 'big_nofinal': ('n1,n2,n3\n' + big_rows + 'z').encode(),
    'big_mac': ('n1,n2,n3\n' + big_rows).replace('\n', '\r').encode(),
    'empty': b'', 'header_only': b'a,b,c\n', 'bzh': b'BZh,b\n1,2\n', 'utf8': 'saum\u00f3n,\u9bad\nx,y\n'.encode('utf-8'),
    'latin1': b'a,b\nsaum\xf3n,2\n', 'nul': b'a,b\n1,\x002\n', 'one_byte': b'a', 'newline_only': b'\n',
}
twins = {}
for k, v in cont.items():
    twins[k] = add('T', 'twin|' + k, v)
other = b'zz,yy\n9,9\n'
twin_other = add('T', 'twin|other', other)

# ---- Z: ZIP files. -----------------------------------------------------------
def mkzip(entries, method=zipfile.ZIP_DEFLATED, comment=None):
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, 'w', method) as z:
        for name, data in entries:
            if data is None:
                zi = zipfile.ZipInfo(name); zi.external_attr = 0o40755 << 16 | 0x10
                z.writestr(zi, b'')
            else:
                z.writestr(name, data)
        if comment: z.comment = comment
    return buf.getvalue()
zkinds = ('clean', 'nofinal', 'crlf', 'bom', 'onecol', 'quoted', 'sq', 'inch_hdr', 'openq_hdr', 'extra', 'blank_extra', 'short', 'short_last',
          'mac', 'big', 'big_nofinal', 'big_mac', 'empty', 'header_only', 'utf8', 'latin1', 'nul', 'one_byte', 'newline_only')
for k in zkinds:
    c = cont[k]
    add('Z', 'one|' + k, mkzip([('data.csv', c)]), ext='.zip', twin=twins[k])
    add('Z', 'two|' + k, mkzip([('data.csv', c), ('other.csv', other)]), ext='.zip', twin=twins[k])
    add('Z', 'three|' + k, mkzip([('data.csv', c), ('other.csv', other), ('more.csv', other)]), ext='.zip', twin=twins[k])
    add('Z', 'two_rev|' + k, mkzip([('other.csv', other), ('data.csv', c)]), ext='.zip', twin=twin_other)
    add('Z', 'folder_first|' + k, mkzip([('dir/', None), ('dir/data.csv', c)]), ext='.zip', twin=twins[k])
    add('Z', 'folder_last|' + k, mkzip([('data.csv', c), ('dir/', None)]), ext='.zip', twin=twins[k])
    add('Z', 'empty_first|' + k, mkzip([('empty.csv', b''), ('data.csv', c)]), ext='.zip', twin=twins['empty'])
    add('Z', 'nonascii|' + k, mkzip([('d\u00f3nde.csv', c)]), ext='.zip', twin=twins[k])
    add('Z', 'nonascii_cjk|' + k, mkzip([('\u9bad.csv', c)]), ext='.zip', twin=twins[k])
    add('Z', 'nonascii_two|' + k, mkzip([('\u9bad.csv', c), ('other.csv', other)]), ext='.zip', twin=twins[k])
    add('Z', 'space_name_two|' + k, mkzip([("my data {x} 'q'.csv", c), ('other.csv', other)]), ext='.zip', twin=twins[k])
    add('Z', 'stored|' + k, mkzip([('data.csv', c)], zipfile.ZIP_STORED), ext='.zip', twin=twins[k])
    add('Z', 'stored_two|' + k, mkzip([('data.csv', c), ('other.csv', other)], zipfile.ZIP_STORED), ext='.zip', twin=twins[k])
    add('Z', 'subdir|' + k, mkzip([('dir/data.csv', c)]), ext='.zip', twin=twins[k])
    add('Z', 'name_csv|' + k, mkzip([('data.csv', c)]), ext='.csv', twin=twins[k])
    add('Z', 'name_csv_two|' + k, mkzip([('data.csv', c), ('other.csv', other)]), ext='.csv', twin=twins[k])
    add('Z', 'comment|' + k, mkzip([('data.csv', c)], comment=b'a comment'), ext='.zip', twin=twins[k])
    add('Z', 'path_nonascii|' + k, mkzip([('data.csv', c), ('other.csv', other)]), name='saum\u00f3n \u9bad.zip', twin=twins[k])
add('Z', 'no_entries', mkzip([]), ext='.zip', twin=twins['empty'])
add('Z', 'only_folder', mkzip([('dir/', None)]), ext='.zip', twin=twins['empty'])
for k in ('clean', 'big'):
    z = mkzip([('data.csv', cont[k])]); z2 = mkzip([('data.csv', cont[k]), ('other.csv', other)])
    for nm, zz in (('one', z), ('two', z2)):
        for cut in (1, 10, 22, 100, len(zz) // 2):
            if cut < len(zz): add('Z', 'cut|%s|%s|%d' % (nm, k, cut), zz[:len(zz) - cut], ext='.zip', twin=twins[k], expect='stop')
# ZIP files made by the `zip` program, with a folder first.
d = OUT + '/ziptmp'; os.makedirs(d + '/dir', exist_ok=True)
for k in ('clean', 'nofinal', 'inch_hdr', 'big_nofinal'):
    open(d + '/dir/data.csv', 'wb').write(cont[k]); open(d + '/dir/other.csv', 'wb').write(other)
    for nm, args in (('cli_r', ['-r', 'x.zip', 'dir']), ('cli_rD', ['-r', '-D', 'x.zip', 'dir']), ('cli_j', ['-j', 'x.zip', 'dir/data.csv'])):
        if os.path.exists(d + '/x.zip'): os.remove(d + '/x.zip')
        subprocess.run(['zip', '-q', '-X'] + args, cwd=d, check=True)
        names = zipfile.ZipFile(d + '/x.zip').namelist()
        tw = twins[k] if names[0].endswith('data.csv') else (twins['empty'] if names[0].endswith('/') else twin_other)
        add('Z', '%s|%s|first=%s' % (nm, k, names[0]), open(d + '/x.zip', 'rb').read(), ext='.zip', twin=tw)

# ---- G: gzip, bzip2 and xz. --------------------------------------------------
packers = {
    'gz': lambda b: gzip.compress(b, mtime=0), 'bz2': lambda b: bz2.compress(b), 'xz': lambda b: lzma.compress(b),
}
magic_ext = {'gz': '.csv.gz', 'bz2': '.csv.bz2', 'xz': '.csv.xz'}
gkinds = list(cont.keys())
random.seed(7)
for fmt, pk in packers.items():
    ext = magic_ext[fmt]
    for k in gkinds:
        c = cont[k]
        add('G', '|'.join([fmt, 'whole', k]), pk(c), ext=ext, twin=twins[k])
        add('G', '|'.join([fmt, 'whole_name_csv', k]), pk(c), ext='.csv', twin=twins[k])
        if len(c) > 3:
            for cutname, at in (('line', c.find(b'\n') + 1 if b'\n' in c else 1), ('mid', len(c) // 2), ('first_byte', 1), ('last_byte', len(c) - 1)):
                add('G', '|'.join([fmt, 'two_members_' + cutname, k]), pk(c[:at]) + pk(c[at:]), ext=ext, twin=twins[k])
            third = len(c) // 3
            add('G', '|'.join([fmt, 'three_members', k]), pk(c[:third]) + pk(c[third:2 * third]) + pk(c[2 * third:]), ext=ext, twin=twins[k])
        add('G', '|'.join([fmt, 'empty_member_first', k]), pk(b'') + pk(c), ext=ext, twin=twins[k])
        add('G', '|'.join([fmt, 'empty_member_last', k]), pk(c) + pk(b''), ext=ext, twin=twins[k])
        add('G', '|'.join([fmt, 'empty_member_both', k]), pk(b'') + pk(c) + pk(b''), ext=ext, twin=twins[k])
    # Other names for a pack, and other packers.
    for k in ('clean', 'big', 'nofinal', 'short_last', 'big_nofinal'):
        c = cont[k]
        for other_ext in ('.gz', '.bz2', '.xz', '.txt', '.CSV.GZ', '.dat'):
            add('G', '|'.join([fmt, 'whole_ext' + other_ext, k]), pk(c), ext=other_ext, twin=twins[k])
        tool = {'gz': ['gzip'], 'bz2': ['bzip2'], 'xz': ['xz']}[fmt]
        for lev in ('-1', '-9'):
            out = subprocess.run(tool + [lev, '-c'], input=c, stdout=subprocess.PIPE, check=True).stdout
            add('G', '|'.join([fmt, 'cli' + lev, k]), out, ext=ext, twin=twins[k])
        if fmt == 'gz':
            # With the name of the file in the head of the pack, as the `gzip` program writes it.
            tmp = OUT + '/ziptmp/named file.csv'; open(tmp, 'wb').write(c)
            out = subprocess.run(['gzip', '-c', '-N', tmp], stdout=subprocess.PIPE, check=True).stdout
            add('G', '|'.join([fmt, 'cli_name', k]), out, ext=ext, twin=twins[k])
            add('G', '|'.join([fmt, 'py_level0', k]), gzip.compress(c, compresslevel=0, mtime=0), ext=ext, twin=twins[k])
            add('G', '|'.join([fmt, 'py_mtime', k]), gzip.compress(c, mtime=1798675200), ext=ext, twin=twins[k])
            # Blocks of 4,096 bytes, each a member, and an empty member last (as bgzip).
            blocks = b''.join(gzip.compress(c[i:i + 4096], mtime=0) for i in range(0, len(c), 4096)) + gzip.compress(b'', mtime=0)
            add('G', '|'.join([fmt, 'blocks_4096', k]), blocks, ext=ext, twin=twins[k])
        if fmt == 'xz':
            for chk, cn in ((lzma.CHECK_NONE, 'none'), (lzma.CHECK_CRC32, 'crc32'), (lzma.CHECK_CRC64, 'crc64'), (lzma.CHECK_SHA256, 'sha256')):
                add('G', '|'.join([fmt, 'check_' + cn, k]), lzma.compress(c, check=chk), ext=ext, twin=twins[k])
            add('G', '|'.join([fmt, 'stream_padding_4', k]), pk(c) + b'\0' * 4, ext=ext, twin=twins[k])
            add('G', '|'.join([fmt, 'stream_padding_8', k]), pk(c) + b'\0' * 8, ext=ext, twin=twins[k])
            add('G', '|'.join([fmt, 'lzma_alone', k]), lzma.compress(c, format=lzma.FORMAT_ALONE), ext='.csv.lzma', twin=twins[k])
        # Bytes after the end of the pack.
        for gn, g in (('zeros4', b'\0' * 4), ('zeros512', b'\0' * 512), ('newline', b'\n'), ('text8', b'garbage!'), ('ff8', b'\xff' * 8), ('zeros1', b'\0')):
            add('G', '|'.join([fmt, 'after_' + gn, k]), pk(c) + g, ext=ext, twin=twins[k])
        # Cut short.
        whole = pk(c); two = pk(c[:len(c) // 2]) + pk(c[len(c) // 2:])
        for nm, w in (('one', whole), ('two', two)):
            n = len(w)
            for cut in sorted(set([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 20, 100, 1000, n // 8, n // 2, n - 10, n - 17, n - 18, n - 19, n - 20, n - 1, n - 2, n - 6])):
                if 0 < cut < n:
                    add('G', '|'.join([fmt, 'cut_' + nm, k, str(cut), 'of', str(n)]), w[:n - cut], ext=ext, twin=twins[k], expect='stop')
            add('G', '|'.join([fmt, 'cut_' + nm + '_name_csv', k, str(n // 2)]), w[:n - n // 2], ext='.csv', twin=twins[k], expect='stop')
        # A pack of two members that is cut at the end of the first: a whole pack of the first half.
    # Plain text with the name of a pack.
    for k in ('clean', 'nofinal', 'bzh', 'big_nofinal', 'empty', 'short_last'):
        add('G', '|'.join([fmt, 'plain_text_pack_name', k]), cont[k], ext=ext, twin=twins[k])
# The text that starts as bzip2 does, with other names.
for ext in ('.csv', '.txt', '.csv.gz', '.csv.bz2'):
    for txt, nm in ((b'BZh,b\n1,2\n', 'bzh'), (b'BZh91AY&SY,b\n1,2\n', 'bzh_block_mark'), (b'BZh9,b\n1,2', 'bzh_nofinal'), (b'BZh\n1\n\n2\n', 'bzh_onecol')):
        t = add('T', 'twin|' + nm + ext, txt, ext='.dat')
        add('G', '|'.join(['text', 'starts_BZh', nm, ext]), txt, ext=ext, twin=t)
# bzip2: each number of fill bits at the end (0 to 7), found by the length of the pack in bits.
seen = {}
for n in range(0, 4000):
    c = ('a,b\n' + ''.join('%d,%d\n' % (random.randrange(10 ** random.randrange(1, 8)), k) for k in range(n % 97))).encode()
    p = bz2.compress(c)
    # The end mark 0x177245385090 from bit offset `o` of the last 11 bytes.
    bits = ''.join('{:08b}'.format(b) for b in p[-11:]); mark = '{:048b}'.format(0x177245385090)
    o = [i for i in range(0, len(bits) - 47) if bits[i:i + 48] == mark]
    key = tuple(o)
    if seen.get(key, 0) < 6:
        seen[key] = seen.get(key, 0) + 1
        t = add('T', 'twin|bzfill', c)
        add('G', '|'.join(['bz2', 'fill_bits', 'mark_at=' + ','.join(map(str, o)), str(len(c))]), p, ext='.csv.bz2', twin=t)
        if seen[key] == 1:
            for cut in (1, 2, 5, len(p) // 2):
                if cut < len(p): add('G', '|'.join(['bz2', 'fill_bits_cut', 'mark_at=' + ','.join(map(str, o)), str(cut)]), p[:len(p) - cut], ext='.csv.bz2', twin=t, expect='stop')
sys.stderr.write('bzip2 marks at bit offsets: %s\n' % sorted(seen))
with open(OUT + '/manifest.jsonl', 'w') as h:
    for m in man: h.write(json.dumps(m) + '\n')
import collections
sys.stderr.write(str(collections.Counter(m['set'] for m in man)) + '\n')
