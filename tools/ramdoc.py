#!/usr/bin/env python3
"""Regenerate the symbol-derived tables in docs/RAM.md from data/symbols/*.sym.

Each table sits between `<!-- ramtable:START-END -->` and `<!-- /ramtable -->`
markers (START/END in hex), so the prose around it is kept and the table always
matches the symbols the disassembly uses.
"""
import glob, os, re
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def symbols():
    rows = {}
    for f in sorted(glob.glob(os.path.join(ROOT, 'data', 'symbols', '*.sym'))):
        for line in open(f):
            body, _, com = line.partition(';')
            p = body.split()
            if len(p) == 3 and p[0] == 'ram':
                rows[int(p[1].lstrip('$'), 16)] = (p[2], com.strip(), os.path.basename(f))
    return rows


def table(rows, lo, hi):
    out = ['| Address | Name | Meaning | Defined in |', '|---|---|---|---|']
    for a in sorted(rows):
        if lo <= a <= hi:
            nm, com, f = rows[a]
            out.append(f'| `${a:04X}` | `{nm}` | {com.replace("|", "/")} | `{f}` |')
    return '\n'.join(out)


def main():
    p = os.path.join(ROOT, 'docs', 'RAM.md')
    s = open(p).read()
    rows = symbols()
    pat = re.compile(r'(<!-- ramtable:([0-9A-F]{4})-([0-9A-F]{4}) -->\n)(.*?)(<!-- /ramtable -->)', re.S)
    s, n = pat.subn(lambda m: m.group(1) + table(rows, int(m.group(2), 16), int(m.group(3), 16)) + '\n' + m.group(5), s)
    open(p, 'w').write(s)
    print(f'{n} tables regenerated')


if __name__ == '__main__':
    main()
