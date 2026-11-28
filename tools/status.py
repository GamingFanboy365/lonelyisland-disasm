#!/usr/bin/env python3
"""Compute project completion figures and write docs/STATUS.md.

Measured (from the repository, not estimated):
  * ROM identified  -- bytes that are graphics, code, or data the game was seen reading
  * code traced     -- share of disassembled instructions actually seen executing
  * labels named    -- share of code/data labels with a real name (data/symbols)
  * RAM named       -- share of RAM addresses used by the code that have a name
Checklists (data/milestones.txt): documentation and NES conversion progress.
"""
import os, re, sys
from collections import defaultdict
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from vt03 import BANK_SIZE, NUM_BANKS, load_rom, swap56, default_rom_path
from opcodes import OPCODES, MODES_LEN

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AUTO = re.compile(r'^(L[0-9A-F]{4}|L\d\d_[0-9A-F]{4}|D[0-9A-F]{4}|D\d\d_[0-9A-F]{4})$')


def pct(a, b):
    return 100.0 * a / b if b else 0.0


def main():
    cdl = open(os.path.join(ROOT, 'cdl', 'coverage.cdl'), 'rb').read()
    banks = {}
    for line in open(os.path.join(ROOT, 'src', 'banks.txt')):
        n, kind = line.split(None, 1)
        banks[int(n)] = kind.strip()
    gfx = [b for b, k in banks.items() if k.startswith('graphics')]
    # walk the generated source: classify instruction/data bytes per bank
    code_traced = code_static = data_seen = data_unseen = 0
    labels = named = 0
    ram_used = set()
    for b, k in banks.items():
        if b in gfx:
            continue
        src = open(os.path.join(ROOT, 'src', f'bank{b:02d}.s')).read().splitlines()
        state = 'seen'
        pending_static = False
        for line in src:
            m = re.match(r'^([A-Za-z_][A-Za-z0-9_]*):(.*)$', line)
            if m:
                labels += 1
                if not AUTO.match(m.group(1)):
                    named += 1
                pending_static = 'not seen executing' in m.group(2)
                continue
            if line.startswith('; unaccessed:'):
                state = 'unseen'
                continue
            t = line.strip()
            if not t or t.startswith(';'):
                continue
            if t.startswith('.byte'):
                nb = t.split(';')[0].count('$')
                if state == 'unseen':
                    data_unseen += nb
                else:
                    data_seen += nb
                continue
            state = 'seen'
            if t.startswith('.word'):
                data_seen += 2
                continue
            # an instruction; size from operand syntax is unreliable -> count instructions
            if pending_static:
                code_static += 1
            else:
                code_traced += 1
            for mm in re.finditer(r'(?<!#)\$([0-9A-F]{2,4})\b', t.split(';')[0]):
                v = int(mm.group(1), 16)
                if v < 0x800 or 0x6000 <= v < 0x8000:
                    ram_used.add(v)
    # bytes: use the CDL for exact byte counts
    total = len(cdl)
    gfx_bytes = len(gfx) * BANK_SIZE
    cpu_flag_bytes = sum(1 for b in banks if b not in gfx
                         for v in cdl[b * BANK_SIZE:(b + 1) * BANK_SIZE] if v)
    # exact instruction counts: build/opcodes.txt lists every instruction's ROM offset
    ops = [int(l, 16) for l in open(os.path.join(ROOT, 'build', 'opcodes.txt'))]
    _, prg = load_rom(default_rom_path())
    static_code_bytes = 0
    code_traced = code_static = 0
    code_bytes = set()
    for o in ops:
        n = MODES_LEN[OPCODES[swap56(prg[o])][1]]
        code_bytes.update(range(o, o + n))
        if cdl[o] & 1:
            code_traced += 1
        else:
            code_static += 1
            static_code_bytes += sum(1 for i in range(n) if not cdl[o + i])
    # regions declared from analysis (data/regions.txt): documented data, graphics, filler
    from disasm import load_regions
    region_bytes = 0
    for (a, b, kind, name, comment) in load_regions():
        region_bytes += sum(1 for o in range(a, b + 1) if not cdl[o])
    # filler: runs of $00 or $FF (4+ bytes) not covered by anything above
    in_region = set()
    for (a, b, kind, name, comment) in load_regions():
        in_region.update(range(a, b + 1))
    filler_bytes = 0
    for b in banks:
        if b in gfx:
            continue
        o = b * BANK_SIZE
        while o < (b + 1) * BANK_SIZE:
            if cdl[o] or o in code_bytes or o in in_region:
                o += 1
                continue
            st = o
            while o < (b + 1) * BANK_SIZE and not cdl[o] and o not in code_bytes and o not in in_region:
                o += 1
            run = prg[st:o]
            if len(run) >= 4 and (run.count(0) == len(run) or run.count(0xFF) == len(run)):
                filler_bytes += len(run)
    identified = gfx_bytes + cpu_flag_bytes + static_code_bytes + region_bytes + filler_bytes
    # RAM symbols
    ram_named = set()
    for fn in os.listdir(os.path.join(ROOT, 'data', 'symbols')):
        if fn.endswith('.sym'):
            for line in open(os.path.join(ROOT, 'data', 'symbols', fn)):
                p = line.split(';')[0].split()
                if len(p) == 3 and p[0] == 'ram':
                    ram_named.add(int(p[1].lstrip('$'), 16))
    ram_total = ram_used | ram_named
    # milestones
    ms = defaultdict(list)
    for line in open(os.path.join(ROOT, 'data', 'milestones.txt')):
        if line.startswith('#') or not line.strip():
            continue
        area, w, done, desc = [x.strip() for x in line.split('|', 3)]
        ms[area].append((float(w), float(done), desc))

    def area_pct(a):
        items = ms[a]
        return sum(w * d for w, d, _ in items) / sum(w for w, _, _ in items)

    instr = code_traced + code_static
    m = {
        'rom': pct(identified, total),
        'traced': pct(code_traced, instr),
        'labels': pct(named, labels),
        'ram': pct(len(ram_named & ram_total), len(ram_total)),
    }
    disasm_overall = 0.4 * m['rom'] + 0.2 * m['traced'] + 0.2 * m['labels'] + 0.2 * m['ram']
    overall = (disasm_overall + area_pct('docs') + area_pct('nes')) / 3

    def bar(p):
        n = int(round(p / 5))
        return '`' + '#' * n + '.' * (20 - n) + '`'

    out = ['# Project status', '',
           '_Generated by `tools/status.py` from the repository contents; do not edit by hand._', '',
           '| Area | Done | |', '|---|---:|---|',
           f'| **Disassembly** (weighted: ROM 40%, traced 20%, labels 20%, RAM 20%) | **{disasm_overall:.1f}%** | {bar(disasm_overall)} |',
           f'| **Documentation** (checklist) | **{area_pct("docs"):.1f}%** | {bar(area_pct("docs"))} |',
           f'| **NES conversion** (checklist) | **{area_pct("nes"):.1f}%** | {bar(area_pct("nes"))} |',
           f'| **Overall** (average of the three) | **{overall:.1f}%** | {bar(overall)} |',
           '', '## Disassembly measurements', '',
           '| Measure | Value |', '|---|---|',
           f'| ROM bytes identified (graphics banks + code + data the game was seen reading) | {identified:,} / {total:,} = **{m["rom"]:.1f}%** |',
           f'| &nbsp;&nbsp;graphics banks ({", ".join(map(str, gfx))}) | {gfx_bytes:,} bytes |',
           f'| &nbsp;&nbsp;code/data bytes seen in traces | {cpu_flag_bytes:,} bytes |',
           f'| &nbsp;&nbsp;code found by static analysis (never seen executing) | {static_code_bytes:,} bytes |',
           f'| &nbsp;&nbsp;documented data/graphics/filler regions not read in play (`data/regions.txt`) | {region_bytes:,} bytes |',
           f'| &nbsp;&nbsp;other filler ($00/$FF runs of 4+ bytes) | {filler_bytes:,} bytes |',
           f'| &nbsp;&nbsp;still unidentified (never used in our play-throughs, not recognisable as code) | {total - identified:,} bytes |',
           f'| Instructions seen executing | {code_traced:,} / {instr:,} = **{m["traced"]:.1f}%** (rest found by static analysis / linear sweep) |',
           f'| Global labels with meaningful names (routine entries, tables, data; loop/branch targets inside a routine are local `@` labels and not counted) | {named:,} / {labels:,} = **{m["labels"]:.1f}%** |',
           f'| RAM addresses named (of those the code uses) | {len(ram_named & ram_total):,} / {len(ram_total):,} = **{m["ram"]:.1f}%** |',
           '', 'Byte-identical rebuild: run `python3 tools/build.py` (prints `OK: matches`).', '',
           '_Note: since the naming pass the label figure counts global labels only; loop and',
           'branch targets inside a routine became local `@` labels, which need no name.  This',
           'raised the label percentage (and the disassembly score) without new knowledge._', '']
    names = {'disasm': 'Disassembly milestones', 'docs': 'Documentation', 'nes': 'NES conversion'}
    for a in ('disasm', 'docs', 'nes'):
        out += [f'## {names[a]}', '', '| Done | Weight | Item |', '|---:|---:|---|']
        for w, d, desc in ms[a]:
            out.append(f'| {d:.0f}% | {w:.0f} | {desc} |')
        out.append('')
    open(os.path.join(ROOT, 'docs', 'STATUS.md'), 'w').write('\n'.join(out))
    # refresh the summary table in README.md between the status markers
    readme = os.path.join(ROOT, 'README.md')
    text = open(readme).read()
    a, b = '<!-- status:begin -->', '<!-- status:end -->'
    if a in text and b in text:
        table = '\n'.join([a, '| Area | Done |', '|---|---:|',
                           f'| Disassembly | {disasm_overall:.1f}% |',
                           f'| Documentation | {area_pct("docs"):.1f}% |',
                           f'| NES conversion | {area_pct("nes"):.1f}% |',
                           f'| **Overall** | **{overall:.1f}%** |', b])
        text = text[:text.index(a)] + table + text[text.index(b) + len(b):]
        open(readme, 'w').write(text)
    print('\n'.join(out[4:10]))


if __name__ == '__main__':
    main()
