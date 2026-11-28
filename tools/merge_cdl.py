#!/usr/bin/env python3
"""Merge several CDL runs (OR the flags, union the .idx facts) into one.
    tools/merge_cdl.py OUT IN1 [IN2 ...]      (prefixes, without .cdl/.idx)"""
import sys
out, ins = sys.argv[1], sys.argv[2:]
cdl = bytearray(0x20000)
facts = set()
xref = {}
counts = {}
for p in [out] + ins if __import__('os').path.exists(out + '.cdl') else ins:
    c = open(p + '.cdl', 'rb').read()
    for i, v in enumerate(c):
        cdl[i] |= v
    for line in open(p + '.idx'):
        t = line.split()
        if len(t) != 3:
            continue
        if t[0] == 'XREF':
            xref.setdefault(int(t[1], 16), int(t[2], 16))
        elif t[0] in ('EXEC', 'READ'):
            k = (t[0], int(t[1], 16))
            counts[k] = counts.get(k, 0) + int(t[2], 16)
        else:
            facts.add((t[0], int(t[1], 16), int(t[2], 16)))
open(out + '.cdl', 'wb').write(cdl)
with open(out + '.idx', 'w') as f:
    for k, a, b in sorted(facts):
        f.write(f'{k} {a:X} {b:X}\n')
    for (k, a), n in sorted(counts.items()):
        f.write(f'{k} {a:X} {n:X}\n')
    for a in sorted(xref):
        f.write(f'XREF {a:X} {xref[a]:X}\n')
code = sum(1 for v in cdl if v & 3)
data = sum(1 for v in cdl if v & 4 and not v & 3)
print(f'merged {len(ins)} runs: code bytes {code}, data bytes {data}')
