#!/usr/bin/env python3
"""Generate the ca65 disassembly of Lonely Island from the ROM and the coverage CDL.

    tools/disasm.py [--rom rom/Lonely_Island.nes] [--cdl cdl/coverage] [--out src]

Inputs
  ROM            your own dump (never committed)
  cdl/coverage.cdl/.idx   code/data log merged from emulator traces (tools/cover.sh)

How code is found
  1. Every byte the CPU executed as an opcode (CDL) is code ("traced").
  2. From traced code, static recursive descent follows branches (taken and not
     taken), JSR/JMP targets inside the same bank or the fixed banks, and the
     targets of JMP (indirect) seen in the trace ("inferred").  A path stops at an
     invalid opcode, BRK, or a byte the trace saw used differently.
  3. Everything else in a CPU-mapped bank is data.  Banks the CPU never touches are
     graphics and are .incbin'd from build/gfx (extracted from your ROM).

Opcode bytes are written *descrambled* (bits 5/6 swapped back), so the source is
plain 6502.  tools/build.py re-scrambles them after assembling, using the ca65
listing to find every instruction.
"""
import argparse, os, sys
from collections import defaultdict
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from vt03 import load_rom, swap56, default_rom_path, BANK_SIZE, NUM_BANKS
from opcodes import OPCODES, MODES_LEN

F_OPCODE, F_OPERAND, F_DATA, F_INDIRECT, F_CALL, F_PLAIN, F_INDEXED, F_DMA = 1, 2, 4, 8, 16, 32, 64, 128
FIXED = {14: 0xC000, 15: 0xE000}
# Routines called as `JSR routine` followed by an inline .word jump table
# (they pop the return address and never return to it).  A = table index.
INLINE_TABLE_ROUTINES = {0xE150: 'JumpTableDispatch'}

HW = {
    0x2000: 'PPUCTRL', 0x2001: 'PPUMASK', 0x2002: 'PPUSTATUS', 0x2003: 'OAMADDR',
    0x2004: 'OAMDATA', 0x2005: 'PPUSCROLL', 0x2006: 'PPUADDR', 0x2007: 'PPUDATA',
    0x2010: 'VT_VIDEOCTRL', 0x2011: 'VT_LCDCTRL', 0x2012: 'VT_CHRBANK_SP0',
    0x2013: 'VT_CHRBANK_SP1', 0x2014: 'VT_CHRBANK_SP2', 0x2015: 'VT_CHRBANK_SP3',
    0x2016: 'VT_CHRBANK_BG0', 0x2017: 'VT_CHRBANK_BG1', 0x2018: 'VT_CHRHIGH',
    0x2019: 'VT_GUNRESET', 0x201A: 'VT_CHRMASK',
    0x4000: 'SQ1_VOL', 0x4001: 'SQ1_SWEEP', 0x4002: 'SQ1_LO', 0x4003: 'SQ1_HI',
    0x4004: 'SQ2_VOL', 0x4005: 'SQ2_SWEEP', 0x4006: 'SQ2_LO', 0x4007: 'SQ2_HI',
    0x4008: 'TRI_LINEAR', 0x400A: 'TRI_LO', 0x400B: 'TRI_HI', 0x400C: 'NOISE_VOL',
    0x400E: 'NOISE_LO', 0x400F: 'NOISE_HI', 0x4010: 'DMC_FREQ', 0x4011: 'DMC_RAW',
    0x4012: 'DMC_START', 0x4013: 'DMC_LEN', 0x4014: 'OAMDMA', 0x4015: 'SND_CHN',
    0x4016: 'JOY1', 0x4017: 'JOY2',
    0x4020: 'SQ3_VOL', 0x4021: 'SQ3_SWEEP', 0x4022: 'SQ3_LO', 0x4023: 'SQ3_HI',
    0x4024: 'SQ4_VOL', 0x4025: 'SQ4_SWEEP', 0x4026: 'SQ4_LO', 0x4027: 'SQ4_HI',
    0x4028: 'TRI2_LINEAR', 0x402A: 'TRI2_LO', 0x402B: 'TRI2_HI', 0x402C: 'NOISE2_VOL',
    0x402E: 'NOISE2_LO', 0x402F: 'NOISE2_HI', 0x4030: 'VT_PCMCTRL', 0x4031: 'VT_PCMDATA',
    0x4034: 'VT_DMACTRL', 0x4035: 'VT_APU2_ENABLE',
    0x4100: 'VT_OUTERBANK', 0x4101: 'VT_IRQLATCH', 0x4102: 'VT_IRQRELOAD',
    0x4103: 'VT_IRQDISABLE', 0x4104: 'VT_IRQENABLE', 0x4105: 'VT_BANKCTRL',
    0x4106: 'VT_MIRRORING', 0x4107: 'VT_PRG8000', 0x4108: 'VT_PRGA000',
    0x4109: 'VT_PRGC000', 0x410A: 'VT_PRGOUTER', 0x410B: 'VT_PRGMODE',
    0x4169: 'VT_SCRAMBLE',
}


def load_symbols(directory):
    """data/symbols/*.sym:  `ram $0030 name ; comment`  or  `rom $1E191 Name ; comment`
    (rom = ROM offset without header).  Returns (ram dict, rom dict, comments dict)."""
    ram, rom, com = {}, {}, {}
    if not os.path.isdir(directory):
        return ram, rom, com
    seen = {}
    for fn in sorted(os.listdir(directory)):
        if not fn.endswith('.sym'):
            continue
        for ln, line in enumerate(open(os.path.join(directory, fn)), 1):
            body, _, comment = line.partition(';')
            parts = body.split()
            if not parts or parts[0].startswith('#'):
                continue
            if len(parts) != 3 or parts[0] not in ('ram', 'rom'):
                raise SystemExit(f'{fn}:{ln}: expected "ram|rom $ADDR Name"')
            kind, addr, name = parts[0], int(parts[1].lstrip('$'), 16), parts[2]
            if name in seen and seen[name] != (kind, addr):
                raise SystemExit(f'{fn}:{ln}: duplicate symbol {name}')
            seen[name] = (kind, addr)
            table = ram if kind == 'ram' else rom
            if addr in table and table[addr] != name:
                raise SystemExit(f'{fn}:{ln}: ${addr:04X} is already named {table[addr]}')
            table[addr] = name
            if comment.strip():
                com[(kind, addr)] = comment.strip()
            if kind == 'ram':
                n = symbol_size(comment.strip())
                if n > 1:
                    RAM_SIZE[addr] = n
    return ram, rom, com


RAM_SIZE = {}


def symbol_size(comment):
    """Size of a RAM symbol from its comment: "[n] ...", "... ([n])", "N-byte ...",
    "16-bit ..." or "... (16-bit)".  Accesses inside the range are written as name+offset."""
    import re
    m = re.match(r'\[(\d+)\]', comment) or re.search(r'\(\[(\d+)\]\)', comment)
    if m:
        return int(m.group(1))
    m = re.match(r'(\d+)-byte\b', comment)
    if m:
        return int(m.group(1))
    m = re.match(r'(\d+) tiles\b', comment)
    if m:
        return int(m.group(1))
    if re.match(r'16-bit\b', comment) or '(16-bit)' in comment:
        return 2
    return 1


ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REGION_KINDS = ('gfx', 'words', 'data', 'mixed', 'pad')


def load_regions(path=os.path.join(ROOT, 'data', 'regions.txt')):
    """data/regions.txt: `START END KIND [Name] ; comment` (ROM offsets, END inclusive).
    gfx = graphics in a code/data bank (.incbin from your ROM), words = table of 16-bit
    pointers, data = documented data without pointers, mixed = documented data that
    contains pointer tables (pointer detection stays on), pad = filler."""
    out = []
    if not os.path.exists(path):
        return out
    for ln, line in enumerate(open(path), 1):
        body, _, comment = line.partition(';')
        p = body.split('#')[0].split()
        if not p:
            continue
        if len(p) not in (3, 4) or p[2] not in REGION_KINDS:
            raise SystemExit(f'regions.txt:{ln}: expected "START END KIND [Name]"')
        out.append((int(p[0], 16), int(p[1], 16), p[2], p[3] if len(p) == 4 else None,
                    comment.strip()))
    return sorted(out)


class Rom:
    def __init__(self, prg, cdl, idx, symbols=({}, {}, {}), regions=None):
        self.ram_sym, self.rom_sym, self.sym_comment = symbols
        self.regions = load_regions() if regions is None else regions
        self.reserved = set()       # no code discovery here
        self.opaque = set()         # gfx/pad: no pointer-table detection either
        self.region_start = {}
        for (a, b, kind, name, comment) in self.regions:
            for o in range(a, b + 1):
                if self.cdl_is_code(cdl, o):
                    raise SystemExit(f'regions.txt: ${a:05X}-${b:05X} contains traced code at ${o:05X}')
                self.reserved.add(o)
                if kind in ('gfx', 'pad', 'data'):
                    self.opaque.add(o)
            self.region_start[a] = (b, kind, name, comment)
        self.prg, self.cdl = prg, cdl
        self.windows = defaultdict(set)
        self.indirect = defaultdict(set)
        self.xref = {}
        self.usage = {}
        for line in idx:
            p = line.split()
            if len(p) != 3:
                continue
            a, b = int(p[1], 16), int(p[2], 16)
            if p[0] == 'WIN':
                self.windows[a].add(b)
            elif p[0] == 'IND':
                self.indirect[a].add(b)
            elif p[0] == 'XREF':
                self.xref[a] = b
            elif p[0] in ('EXEC', 'READ'):
                self.usage[(p[0], a >> 4, 0x8000 + (a & 3) * BANK_SIZE)] = b
        # A bank is CPU-mapped if the trace touched it in any way.
        self.base = {}
        for b in range(NUM_BANKS):
            seg = cdl[b * BANK_SIZE:(b + 1) * BANK_SIZE]
            if b in FIXED:
                self.base[b] = FIXED[b]
            elif any(c & (F_OPCODE | F_OPERAND) for c in seg) or sum(1 for c in seg if c) >= 16:
                # base = the window its code executes in (else where its data is read)
                def score(w):
                    return (self.usage.get(('EXEC', b, w), 0), self.usage.get(('READ', b, w), 0))
                wins = sorted((w for w in self.windows[b] if w < 0xC000), key=score, reverse=True)
                self.base[b] = wins[0] if wins else 0x8000
                if len([w for w in wins if any(score(w))]) > 1:
                    print(f'note: bank {b} is used in several windows: ' +
                          ', '.join(f'${w:04X} exec {score(w)[0]} read {score(w)[1]}' for w in wins),
                          file=sys.stderr)
        self.code = {}          # offset -> 'traced' | 'inferred'
        self.labels = {}        # offset -> name
        self.words = set()      # offsets that start a .word pointer
        self.table_owner = set()  # .word entries that claimed bytes in self.owner

    @staticmethod
    def cdl_is_code(cdl, o):
        return bool(cdl[o] & (F_OPCODE | F_OPERAND))

    # ---------------------------------------------------------- addressing
    def cpu(self, off):
        b = off // BANK_SIZE
        return self.base[b] + (off % BANK_SIZE)

    def resolve(self, src_off, addr):
        """ROM offset that CPU address `addr`, referenced from `src_off`, means (or None)."""
        if addr < 0x8000:
            return None
        if src_off in self.xref:
            t = self.xref[src_off]
            if t // BANK_SIZE in self.base and self.cpu(t) == addr:
                return t
        if addr >= 0xC000:
            return (14 if addr < 0xE000 else 15) * BANK_SIZE + (addr & 0x1FFF)
        sb = src_off // BANK_SIZE
        if src_off >= 0 and sb not in FIXED and self.base[sb] <= addr < self.base[sb] + BANK_SIZE:
            return sb * BANK_SIZE + (addr - self.base[sb])
        return None

    def resolve_any(self, addr):
        """A switchable-window address with no context: the unique bank based there
        whose byte at that address was seen executing as an opcode (else None)."""
        if addr >= 0xC000:
            return self.resolve(-1, addr)
        cands = [b * BANK_SIZE + (addr - self.base[b]) for b in self.base
                 if b not in FIXED and self.base[b] <= addr < self.base[b] + BANK_SIZE
                 and self.cdl[b * BANK_SIZE + (addr - self.base[b])] & F_OPCODE]
        return cands[0] if len(cands) == 1 else None

    def decode(self, off):
        op = swap56(self.prg[off])
        if op not in OPCODES:
            return None
        m, mode = OPCODES[op]
        n = MODES_LEN[mode]
        if (off + n - 1) // BANK_SIZE != off // BANK_SIZE:
            return None
        v = None
        if n == 2:
            v = self.prg[off + 1]
        elif n == 3:
            v = self.prg[off + 1] | self.prg[off + 2] << 8
        return op, m, mode, n, v

    def branch_target(self, off, v):
        rel = v - 256 if v >= 128 else v
        return off + 2 + rel

    # ---------------------------------------------------------- code discovery
    def find_code(self):
        cdl = self.cdl
        for off in range(len(cdl)):
            if cdl[off] & F_OPCODE and off // BANK_SIZE in self.base:
                if self.decode(off) is None:
                    print(f'warning: traced opcode at ${off:05X} does not decode', file=sys.stderr)
                    continue
                self.code[off] = 'traced'
        owner = {}  # byte offset -> instruction start, for overlap checks
        for off in self.code:
            n = self.decode(off)[3]
            for i in range(n):
                owner[off + i] = off
        self.owner = owner
        work = list(self.code)
        for pc, tg in self.indirect.items():
            for t in tg:
                o = self.resolve_any(t)
                if o is not None:
                    work.append(o)
        work += self.declared_tables()
        work += self.declared_entries()
        self.descend(work, 'inferred')
        # Linear sweep of untouched gaps that directly follow a flow-ending
        # instruction (RTS/RTI/JMP): routines nothing traced ever called.
        for _ in range(4):
            found = self.sweep()
            if not found:
                break
            self.descend(found, 'swept')

    def declared_entries(self):
        """data/code_entries.txt: entry points of unreferenced code found by reading."""
        path = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                            'data', 'code_entries.txt')
        out = []
        if os.path.exists(path):
            for line in open(path):
                body = line.split(';')[0].split('#')[0].split()
                if body:
                    out.append(int(body[0], 16))
        self.entries = set(out)
        return out

    def declared_tables(self):
        """data/code_pointers.txt: code-pointer tables declared by analysis."""
        path = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                            'data', 'code_pointers.txt')
        targets = []
        if not os.path.exists(path):
            return targets
        for line in open(path):
            body = line.split(';')[0].split('#')[0].split()
            if len(body) < 2:
                continue
            off, n = int(body[0], 16), int(body[1])
            for i in range(n):
                o = off + 2 * i
                a = self.prg[o] | self.prg[o + 1] << 8
                t = self.resolve(o, a)
                if t is None:
                    raise SystemExit(f'code_pointers.txt: entry at ${o:05X} (${a:04X}) does not resolve')
                self.words.add(o)
                self.owner[o] = self.owner[o + 1] = o
                self.table_owner.add(o)
                targets.append(t)
        return targets

    def inline_table(self, off):
        """Words after a JSR to a jump-table routine: mark them, return their targets."""
        targets = []
        hi = (off // BANK_SIZE + 1) * BANK_SIZE
        while off + 1 < hi and len(targets) < 64:
            if off in self.owner or off + 1 in self.owner or self.cdl[off] & (F_OPCODE | F_OPERAND):
                break
            a = self.prg[off] | self.prg[off + 1] << 8
            t = self.resolve(off, a) if a >= 0x8000 else None
            if t is None or t // BANK_SIZE not in self.base:
                break
            if t in self.owner and t not in self.code:
                break
            self.words.add(off)
            self.owner[off] = self.owner[off + 1] = off
            self.table_owner.add(off)
            targets.append(t)
            off += 2
        return targets

    def plausible(self, off, m, mode, n, v, gap_end):
        if m == 'BRK' or off + n > gap_end:
            return False
        if mode in ('abs', 'abx', 'aby', 'ind'):
            if v < 0x100 and mode != 'aby':
                return False          # ca65/any assembler would have used zero page
            ok = v < 0x800 or 0x2000 <= v <= 0x2007 or 0x2010 <= v <= 0x201F or \
                0x4000 <= v <= 0x4035 or 0x4100 <= v <= 0x41FF or 0x6000 <= v <= 0x7FFF or v >= 0x8000
            if not ok:
                return False
            if m in ('JSR', 'JMP') and mode == 'abs':
                t = self.resolve(off, v)
                if t is not None and t // BANK_SIZE in self.base and t in self.owner and t not in self.code:
                    return False      # jumps into the middle of an instruction
        if mode == 'rel':
            t = self.branch_target(off, v)
            if t in self.owner and t not in self.code:
                return False
        return True

    def sweep(self):
        found = []
        cdl = self.cdl
        for b in self.base:
            lo, hi = b * BANK_SIZE, (b + 1) * BANK_SIZE
            off = lo
            while off < hi:
                prev = self.owner.get(off - 1)
                at_start = off - lo < 4 and all(o not in self.owner and not cdl[o] for o in range(lo, off + 1))
                if off in self.owner or cdl[off] or off in self.reserved or (not at_start and (prev is None or
                        self.decode(prev)[1] not in ('RTS', 'RTI', 'JMP'))):
                    off += 1
                    continue
                gap_end = off
                while gap_end < hi and gap_end not in self.owner and not cdl[gap_end] \
                        and gap_end not in self.reserved:
                    gap_end += 1
                seq, p, last = [], off, 0
                while p < gap_end:
                    d = self.decode(p)
                    if d is None or not self.plausible(p, d[1], d[2], d[3], d[4], gap_end):
                        break
                    seq.append(p)
                    p += d[3]
                    if d[1] in ('RTS', 'RTI', 'JMP'):
                        last = len(seq)
                if last < 3 and at_start:
                    off += 1
                    continue
                if last >= 3:
                    for q in seq[:last]:
                        self.code[q] = 'swept'
                        for i in range(self.decode(q)[3]):
                            self.owner[q + i] = q
                    found.extend(seq[:last])
                    off = seq[last - 1] + self.decode(seq[last - 1])[3]
                else:
                    off = gap_end
        return found

    def descend(self, work, kind):
        cdl, owner = self.cdl, self.owner
        seen = set()
        while work:
            off = work.pop()
            if off in seen:
                continue
            seen.add(off)
            d = self.decode(off)
            if d is None:
                continue
            op, m, mode, n, v = d
            if off not in self.code:
                if m == 'BRK':
                    continue
                bad = False
                for i in range(n):
                    o2 = off + i
                    if o2 in self.reserved:
                        bad = True
                    elif o2 in owner and owner[o2] != off:
                        bad = True
                    elif cdl[o2] & (F_DATA | F_DMA) or (i == 0 and cdl[o2] & F_OPERAND) \
                            or (i > 0 and cdl[o2] & F_OPCODE):
                        bad = True
                if bad:
                    continue
                self.code[off] = kind
                for i in range(n):
                    owner[off + i] = off
            succ = []
            if m == 'JSR' and v in INLINE_TABLE_ROUTINES:
                succ.extend(self.inline_table(off + 3))
            elif m not in ('RTS', 'RTI', 'JMP', 'BRK'):
                succ.append(off + n)
            if mode == 'rel':
                succ.append(self.branch_target(off, v))
            elif m in ('JSR', 'JMP') and mode == 'abs':
                t = self.resolve(off, v)
                if t is not None:
                    succ.append(t)
            for s in succ:
                if s // BANK_SIZE == off // BANK_SIZE or (s // BANK_SIZE in FIXED and s >= 0):
                    if s // BANK_SIZE in self.base:
                        work.append(s)

    # ---------------------------------------------------------- labels
    def name(self, off, kind):
        b = off // BANK_SIZE
        a = self.cpu(off)
        pfx = 'L' if kind == 'code' else 'D'
        return f'{pfx}{a:04X}' if b in FIXED else f'{pfx}{b:02d}_{a:04X}'

    def add_label(self, off, kind=None):
        """Label `off`; if it is inside an instruction, label the instruction start."""
        if off // BANK_SIZE not in self.base:
            return None
        start = self.owner.get(off, off)
        if start not in self.labels:
            k = kind or ('code' if start in self.code else 'data')
            self.labels[start] = self.rom_sym.get(start) or self.name(start, k)
        return start

    def make_labels(self):
        for a, (b, kind, name, comment) in self.region_start.items():
            if a // BANK_SIZE not in self.base:
                continue
            if name and a not in self.rom_sym:
                self.rom_sym[a] = name
            if name or a in self.rom_sym:        # unnamed regions get no label
                self.labels.setdefault(a, self.rom_sym[a])
            if kind == 'words':
                for w in range(a, b, 2):
                    self.words.add(w)
                    self.owner[w] = self.owner[w + 1] = w   # refs to w+1 become Label+1
        for off in self.rom_sym:
            if off // BANK_SIZE in self.base and self.owner.get(off, off) == off:
                self.labels[off] = self.rom_sym[off]
        for off in sorted(self.code):
            op, m, mode, n, v = self.decode(off)
            if mode == 'rel':
                self.add_label(self.branch_target(off, v), 'code')
            elif mode in ('abs', 'abx', 'aby', 'ind') and v >= 0x8000:
                t = self.resolve(off, v)
                if t is not None:
                    self.add_label(t)
        for pc, tg in self.indirect.items():
            for t in tg:
                o = self.resolve_any(t)
                if o is not None:
                    self.add_label(o, 'code')
        for vec in (0x1FFFA, 0x1FFFC, 0x1FFFE):
            a = self.prg[vec] | self.prg[vec + 1] << 8
            self.add_label(self.resolve(-1, a), 'code')
            self.words.add(vec)
        for e in getattr(self, 'entries', ()):
            if e in self.code:
                self.add_label(e, 'code')
        for w in sorted(self.words):
            a = self.prg[w] | self.prg[w + 1] << 8
            t = self.resolve(w, a)
            if t is not None:
                self.add_label(t, 'code' if t in self.code else None)
        self.find_pointer_tables()

    def find_pointer_tables(self):
        """Data words that point at code instruction starts -> .word label."""
        for b in self.base:
            lo, hi = b * BANK_SIZE, (b + 1) * BANK_SIZE
            off = lo
            while off < hi - 1:
                if off in self.owner or (off + 1) in self.owner or off in self.opaque:
                    off += 1
                    continue
                run = []
                o = off
                while o < hi - 1 and o not in self.owner and (o + 1) not in self.owner:
                    a = self.prg[o] | self.prg[o + 1] << 8
                    t = self.resolve(o if b not in FIXED else o, a) if a >= 0x8000 else None
                    # the target must be a real entry point (jumped to / called, or a
                    # named routine), not merely somewhere inside code: byte tables can
                    # look like addresses by accident (e.g. $C8,$C8 -> $C8C8)
                    if t is None or t not in self.code or not self.cdl[o] & F_DATA or \
                            not (self.cdl[t] & (F_CALL | F_INDIRECT) or t in self.rom_sym):
                        break
                    run.append((o, t))
                    o += 2
                if len(run) >= 2:
                    for (o, t) in run:
                        self.words.add(o)
                        self.add_label(t, 'code')
                    self.add_label(off, 'data')
                    off = o
                else:
                    off += 1

    def make_locals(self):
        """Turn auto-named code labels that are only reached by branches/JMPs from
        within their own routine into ca65 cheap local labels (@name).  A label stays
        global if anything outside its scope (the span between two global labels)
        refers to it, or it is referenced by JSR, a pointer, an indirect jump or data."""
        import bisect, re
        auto = re.compile(r'^(L[0-9A-F]{4}|L\d\d_[0-9A-F]{4})$')
        refs = defaultdict(list)          # label offset -> [(source offset, local-ok?)]
        for off in self.code:
            op, m, mode, n, v = self.decode(off)
            if mode == 'rel':
                refs[self.branch_target(off, v)].append((off, True))
            elif mode in ('abs', 'abx', 'aby', 'ind') and v >= 0x8000:
                t = self.resolve(off, v)
                if t is not None:
                    st = self.owner.get(t, t)
                    refs[st].append((off, m == 'JMP' and mode == 'abs' and st == t))
        for w in self.words:
            t = self.resolve(w, self.prg[w] | self.prg[w + 1] << 8)
            if t is not None:
                refs[self.owner.get(t, t)].append((w, False))
        for pc, tg in self.indirect.items():
            for t in tg:
                o = self.resolve_any(t)
                if o is not None:
                    refs[o].append((-1, False))
        cand = {o for o, nm in self.labels.items()
                if o in self.code and auto.match(nm) and o not in self.rom_sym
                and refs[o] and all(ok for _, ok in refs[o])
                and all(src // BANK_SIZE == o // BANK_SIZE for src, _ in refs[o])}
        changed = True
        while changed:
            changed = False
            glob = defaultdict(list)
            for o in self.labels:
                if o not in cand:
                    glob[o // BANK_SIZE].append(o)
            for b in glob:
                glob[b].sort()

            def scope(o):
                g = glob.get(o // BANK_SIZE, [])
                return bisect.bisect_right(g, o)
            for o in sorted(cand):
                if any(scope(src) != scope(o) for src, _ in refs[o]):
                    cand.discard(o)
                    changed = True
        for o in cand:
            self.labels[o] = '@L' + self.labels[o][-4:]
        self.locals = cand

    def ram_name(self, v):
        """Name for a RAM address: its own symbol, or base+offset inside a sized symbol."""
        if v in self.ram_sym:
            return self.ram_sym[v]
        best = None
        for base, n in RAM_SIZE.items():
            if base < v < base + n and base in self.ram_sym:
                if best is None or base > best:
                    best = base
        return f'{self.ram_sym[best]}+{v - best}' if best is not None else None

    # ---------------------------------------------------------- output
    def operand(self, off, mode, v, m):
        def addr_text(abs_mode):
            if abs_mode and v in HW:
                return HW[v]
            if abs_mode and v >= 0x8000:
                t = self.resolve(off, v)
                if t is not None:
                    s = self.owner.get(t, t)
                    if s in self.labels:
                        d = t - s
                        return self.labels[s] + (f'+{d}' if d else '')
            nm = self.ram_name(v)
            if nm:
                return ('a:' if abs_mode and v < 0x100 else '') + nm
            if abs_mode:
                return f'a:${v:04X}' if v < 0x100 else f'${v:04X}'
            return f'${v:02X}'
        if mode in ('imp',):
            return ''
        if mode == 'acc':
            return 'a'
        if mode == 'imm':
            return f'#${v:02X}'
        if mode == 'zp':
            return addr_text(False)
        if mode == 'zpx':
            return addr_text(False) + ',x'
        if mode == 'zpy':
            return addr_text(False) + ',y'
        if mode == 'izx':
            return f'({self.ram_name(v) or "$%02X" % v},x)'
        if mode == 'izy':
            return f'({self.ram_name(v) or "$%02X" % v}),y'
        if mode == 'abs':
            return addr_text(True)
        if mode == 'abx':
            return addr_text(True) + ',x'
        if mode == 'aby':
            return addr_text(True) + ',y'
        if mode == 'ind':
            return f'({self.ram_sym.get(v, "$%04X" % v)})' if v < 0x8000 else '(' + addr_text(True) + ')'
        if mode == 'rel':
            t = self.branch_target(off, v)
            return self.labels.get(t, f'*+{t - off}')
        raise ValueError(mode)

    def emit_bank(self, b):
        lo, hi = b * BANK_SIZE, (b + 1) * BANK_SIZE
        base = self.base[b]
        out = [f'; Bank {b:02d} (ROM ${lo:05X}-${hi - 1:05X}), mapped at ${base:04X}',
               '; Generated by tools/disasm.py -- regenerate rather than hand-edit until the',
               '; disassembly is promoted to hand-maintained source (see docs/STATUS.md).',
               '', f'.segment "BANK{b:02d}"', '']
        off = lo
        data_run = []
        region_end = [-1]

        def flush():
            if not data_run:
                return
            start = data_run[0]
            kind = 'unaccessed' if not any(self.cdl[o] for o in data_run) and \
                start > region_end[0] else None
            if kind:
                out.append(f'; unaccessed: ${self.cpu(start):04X}-${self.cpu(data_run[-1]):04X} '
                           f'({len(data_run)} bytes)')
            for i in range(0, len(data_run), 16):
                chunk = data_run[i:i + 16]
                out.append('\t.byte ' + ','.join(f'${self.prg[o]:02X}' for o in chunk))
            data_run.clear()

        while off < hi:
            if off in self.region_start:
                flush()
                end, kind, name, comment = self.region_start[off]
                region_end[0] = end
                out.append(f'; ---- {kind}: ${self.cpu(off):04X}-${self.cpu(end):04X} ({end - off + 1} bytes)'
                           + (f' -- {comment}' if comment else '') + '  [data/regions.txt]')
            if off <= region_end[0] and self.region_start.get(
                    max(k for k in self.region_start if k <= off))[1] == 'gfx':
                # graphics: .incbin slices of the ROM, split where labels fall
                if off in self.labels:
                    out.append(f'{self.labels[off]}:')
                nxt = off + 1
                while nxt <= region_end[0] and nxt not in self.labels:
                    nxt += 1
                out.append(f'\t.incbin "../build/gfx/prg.bin", ${off:05X}, ${nxt - off:X}')
                off = nxt
                continue
            if off in self.labels:
                flush()
                tag = ''
                if off in self.code:
                    tag = {'traced': '', 'inferred': '  ; (not seen executing; reached by static analysis)',
                           'swept': '  ; (not seen executing; found by linear sweep)'}[self.code[off]]
                c = self.sym_comment.get(('rom', off))
                if c:
                    out.append(f'; {c}')
                out.append(f'{self.labels[off]}:{tag}')
            if off in self.code:
                flush()
                op, m, mode, n, v = self.decode(off)
                text = f'\t{m.lower()}'
                opnd = self.operand(off, mode, v, m)
                if opnd:
                    text += ' ' + opnd
                if mode == 'rel' and opnd.startswith('*'):
                    # branch into the middle of something: keep bytes exact
                    text = f'\t.byte ${op:02X},${v:02X}  ; {m} (odd target), descrambled opcode'
                    out.append(text)
                    off += n
                    continue
                out.append(text)
                off += n
                continue
            if off in self.words and off + 1 not in self.labels:
                flush()
                a = self.prg[off] | self.prg[off + 1] << 8
                t = self.resolve(off, a)
                out.append(f'\t.word {self.labels.get(t, "$%04X" % a)}')
                off += 2
                continue
            # data byte; break runs where flag class changes (accessed/unaccessed)
            if data_run and (bool(self.cdl[off]) != bool(self.cdl[data_run[-1]])):
                flush()
            data_run.append(off)
            off += 1
        flush()
        return '\n'.join(out) + '\n'


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--rom', default=default_rom_path())
    ap.add_argument('--cdl', default=os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'cdl', 'coverage'))
    ap.add_argument('--out', default=os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'src'))
    ap.add_argument('--force', action='store_true', help='overwrite a frozen (hand-maintained) src/')
    a = ap.parse_args()
    if os.path.exists(os.path.join(a.out, 'FROZEN')) and not a.force:
        raise SystemExit(f'{a.out} is hand-maintained (see {a.out}/FROZEN); regenerate into another '
                         'directory with --out to compare, or pass --force to overwrite your edits')
    header, prg = load_rom(a.rom)
    cdl = open(a.cdl + '.cdl', 'rb').read()
    idx = open(a.cdl + '.idx').read().splitlines()
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    r = Rom(prg, cdl, idx, load_symbols(os.path.join(root, 'data', 'symbols')))
    r.find_code()
    r.make_labels()
    r.make_locals()
    os.makedirs(a.out, exist_ok=True)

    # hardware register definitions
    with open(os.path.join(a.out, 'hardware.inc'), 'w') as f:
        f.write('; NES + VT03 (OneBus) hardware registers.  See docs/VT03.md.\n\n')
        for addr, nm in sorted(HW.items()):
            f.write(f'{nm:<16} = ${addr:04X}\n')

    with open(os.path.join(a.out, 'ram.inc'), 'w') as f:
        f.write('; RAM variables.  See docs/RAM.md.\n\n')
        for addr, nm in sorted(r.ram_sym.items()):
            c = r.sym_comment.get(('ram', addr))
            f.write(f'{nm:<24} = ${addr:04X}' + (f'  ; {c}' if c else '') + '\n')

    gfx_banks = [b for b in range(NUM_BANKS) if b not in r.base]
    for b in gfx_banks:  # drop stale files from earlier classifications
        stale = os.path.join(a.out, f'bank{b:02d}.s')
        if os.path.exists(stale):
            os.remove(stale)
    for b in sorted(r.base):
        with open(os.path.join(a.out, f'bank{b:02d}.s'), 'w') as f:
            f.write(r.emit_bank(b))

    with open(os.path.join(a.out, 'main.s'), 'w') as f:
        f.write('; Lonely Island (VT03 / OneBus) -- top-level assembly file.\n')
        f.write('; Build with tools/build.py (assembles, links, re-scrambles opcodes, verifies).\n\n')
        f.write('.listbytes unlimited\n.include "hardware.inc"\n.include "ram.inc"\n\n.segment "HEADER"\n')
        f.write('\t.byte ' + ','.join(f'${x:02X}' for x in header) + '\n\n')
        for b in range(NUM_BANKS):
            if b in r.base:
                f.write(f'.include "bank{b:02d}.s"\n')
            else:
                f.write(f'.segment "BANK{b:02d}"\n\t.incbin "../build/gfx/bank{b:02d}.bin"  ; graphics (4bpp), extracted by tools/extract.py\n')
    with open(os.path.join(a.out, 'lonely_island.cfg'), 'w') as f:
        f.write('# ld65 configuration: 16-byte NES 2.0 header + 16 banks of 8 KiB.\nMEMORY {\n')
        f.write('    HDR: start = $0000, size = $0010, fill = yes, file = %O;\n')
        for b in range(NUM_BANKS):
            st = r.base.get(b, 0x0000)
            f.write(f'    B{b:02d}: start = ${st:04X}, size = $2000, fill = yes, fillval = $FF, file = %O;\n')
        f.write('}\nSEGMENTS {\n    HEADER: load = HDR, type = ro;\n')
        for b in range(NUM_BANKS):
            f.write(f'    BANK{b:02d}: load = B{b:02d}, type = ro;\n')
        f.write('}\n')
    with open(os.path.join(a.out, 'banks.txt'), 'w') as f:
        for b in range(NUM_BANKS):
            f.write(f'{b:02d} {"code/data @ $%04X" % r.base[b] if b in r.base else "graphics"}\n')

    kinds = {k: sum(1 for v in r.code.values() if v == k) for k in ('traced', 'inferred', 'swept')}
    print(f'banks: cpu {sorted(r.base)} gfx {gfx_banks}; instructions {kinds}; '
          f'labels {len(r.labels) - len(r.locals)} global + {len(r.locals)} local; '
          f'pointer words {len(r.words)}')


if __name__ == '__main__':
    main()
