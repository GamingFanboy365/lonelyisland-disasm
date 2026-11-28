#!/usr/bin/env python3
"""Generate a pseudo-random furb_cli --input script ("monkey testing") for trace coverage."""
import random, sys
seed = int(sys.argv[1]) if len(sys.argv) > 1 else 1
frames = int(sys.argv[2]) if len(sys.argv) > 2 else 20000
r = random.Random(seed)
items, f = [], 120
dirs = ['Up', 'Down', 'Left', 'Right']
while f < frames:
    kind = r.random()
    if kind < 0.45:
        n = r.randint(10, 90); act = r.choice(dirs)
        if r.random() < 0.3: act += '+' + r.choice(['A', 'B'])
    elif kind < 0.8:
        n = r.randint(2, 8); act = r.choice(['A', 'A', 'B'])
    elif kind < 0.88:
        n = r.randint(2, 6); act = 'Start'
    elif kind < 0.92:
        n = r.randint(2, 6); act = 'Select'
    else:
        f += r.randint(10, 120); continue
    items.append(f'{f}-{f + n - 1}:{act}')
    f += n + r.randint(1, 30)
print(';'.join(items))
