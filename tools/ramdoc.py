#!/usr/bin/env python3
"""Regenerate the RAM tables in docs/RAM.md from src/ram.inc (the authoritative list of
RAM names since the source was frozen; see docs/TOOLCHAIN.md).

Each table sits between `<!-- ramtable:START-END -->` and `<!-- /ramtable -->`
markers (START/END in hex), so the prose around it is kept and the table always
matches the symbols the disassembly uses.
"""
import glob, os, re
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def symbols():
    rows = {}
    for line in open(os.path.join(ROOT, 'src', 'ram.inc')):
        m = re.match(r'^(\w+)\s*=\s*\$([0-9A-Fa-f]{1,4})\s*(?:;\s*(.*))?$', line.strip())
        if m:
            rows[int(m.group(2), 16)] = (m.group(1), (m.group(3) or '').strip())
    return rows


def table(rows, lo, hi):
    out = ['| Address | Name | Meaning |', '|---|---|---|']
    for a in sorted(rows):
        if lo <= a <= hi:
            nm, com = rows[a]
            out.append(f'| `${a:04X}` | `{nm}` | {com.replace("|", "/")} |')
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
