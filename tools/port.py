#!/usr/bin/env python3
"""Build the standard-NES (MMC3) port of Lonely Island and its IPS patch.

    python3 tools/port.py            -> build/lonely_island_nes.nes
                                        build/lonely_island_nes.ips   (original -> NES port)
                                        build/port/report.txt, build/port/*.png

Steps
  1. Assemble src/ with -D NES_PORT (MMC3 header, code patches, port routines in the
     free space of bank 15; see src/port.s and docs/NES_CONVERSION.md).
  2. Convert the graphics from your ROM to standard NES formats and write them into
     the assembled PRG / a new CHR-ROM:
       * the 5 static screens: both nametables of a screen share one 256-tile set and
         one NES palette (4 sub-palettes x 3 + backdrop, chosen per 16x16 area);
         attribute tables are filled in; tile sets go to CHR 1 KiB bank = $2016 value
       * the runner's 224 metatiles: one sub-palette per metatile (stored in the
         metatile's palette byte, which the engine already copies to the attributes)
       * sprites: one shared NES sprite palette set for the whole game (the VT03 game
         also has one sprite palette); each 8x16 character gets a sub-palette, stored
         in the metasprite definitions' attribute bits 0-1; each scene gets its own
         4 KiB sprite set and a lookup table (VT03 page + tile -> NES tile)
  3. Append the CHR-ROM, set its size in the header, make the IPS patch.

This is Lonely-Island-specific (addresses and formats from docs/game/*.md).
"""
import os, subprocess, sys
from collections import Counter
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from vt03 import load_rom, default_rom_path, decode_tile_4bpp, decode_tile_2bpp, encode_tile_2bpp, HEADER_SIZE
from convert_gfx import Colours, optimise, nearest
import ips

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'build', 'port')

# ---- ROM layout (docs/game/graphics_data.md) -----------------------------------
SCREEN_TABLE = 0x1C300          # 5 pointers to 12-byte screen headers (bank 14, $C000)
NAMETABLES = 0x0A000            # raw 1 KiB nametables 0-8
RUNNER_TILES_BG = 0x20          # $2016 value of the runner (tiles in ROM bank 8)
RUNNER_SCREENS = 0x1202F        # 12 x 256 metatile indices (16 x 15 used)
RUNNER_METATILES = 0x12C2F      # 224 x 5 bytes: TL TR BL BR palette
RUNNER_PALETTE = 0x1308F        # 128-byte palette record
METASPRITE_TABLE = 0x0E001      # 99 pointers (bank 7, $8000)
SPRITE_PALETTE = 0x0F06B        # 64 bytes: 4 palettes x 16
SPRMAP_ROM = 0x0F0B0            # = PORT_SPRMAP_BASE ($90B0) in bank 7
SPRMAP_SIZE = 288
SPR_CHR_BANK = 40               # = PORT_SPR_CHR
SCENES = [('map', 0x00), ('janken', 0x04), ('shapes', 0x08), ('maze', 0x0C), ('bells', 0x10),
          ('runner', 0x20)]     # (name, VT03 $2016 value); sprite set i at SPR_CHR_BANK + 4*i
BLANK_PAIR = 127                # NES sprite pair left empty in every scene set


def run(*cmd, cwd=None):
    r = subprocess.run(cmd, cwd=cwd)
    if r.returncode:
        sys.exit(r.returncode)


def cpu_to_rom(bank, addr, base):
    return bank * 0x2000 + addr - base


# ---- tiles ---------------------------------------------------------------------
def reduce_tiles(tiles, uses, limit):
    """Merge least-used tiles into their most similar tile until len(tiles) <= limit.
    Returns (new tile list, old index -> new index)."""
    alive = list(range(len(tiles)))
    remap = {i: i for i in alive}
    pix = [bytes(sum(t, [])) for t in tiles]
    while len(alive) > limit:
        i = min(alive, key=lambda k: uses[k])
        j = min((k for k in alive if k != i),
                key=lambda k: sum(a != b for a, b in zip(pix[i], pix[k])))
        for k, v in remap.items():
            if v == i:
                remap[k] = j
        uses[j] += uses[i]
        alive.remove(i)
    order = {old: new for new, old in enumerate(alive)}
    return [tiles[k] for k in alive], {k: order[v] for k, v in remap.items()}


class Encoder:
    """Collects re-encoded 2bpp tiles, merging identical ones."""

    def __init__(self):
        self.tiles, self.index, self.uses = [], {}, []

    def add(self, pix):
        key = tuple(tuple(r) for r in pix)
        if key not in self.index:
            self.index[key] = len(self.tiles)
            self.tiles.append([list(r) for r in pix])
            self.uses.append(0)
        self.uses[self.index[key]] += 1
        return self.index[key]


# ---- background ------------------------------------------------------------------
def bg_palette16(prg, rec):
    """VT03 BG palette 0, pixel values 0-15, from a 128-byte record ([colour, 0] pairs)."""
    return [prg[rec + 2 * ((v >> 2) * 16 + (v & 3))] & 0x3F for v in range(16)]


def palette_hints():
    hints = {}
    path = os.path.join(ROOT, 'data', 'port_palettes.txt')
    for line in open(path) if os.path.exists(path) else []:
        p = line.split(';')[0].split('#')[0].split()
        if len(p) == 4:
            hints.setdefault(p[0], []).append([int(c, 16) for c in p[1:]])
    return hints


def recolours(scene):
    """data/port_recolour.txt rules for a scene: list of (nt, r0, r1, c0, c1, from, to)."""
    out = []
    path = os.path.join(ROOT, 'data', 'port_recolour.txt')
    for line in open(path) if os.path.exists(path) else []:
        p = line.split(';')[0].split('#')[0].split()
        if len(p) == 8 and p[0] == scene:
            out.append(tuple(int(x) for x in p[1:6]) + (int(p[6], 16), int(p[7], 16)))
    return out


def runtime_tiles():
    """data/port_runtime_tiles.txt (measured): per scene ($2016 value) a dict with
    'placed': [(nametable, cell, tile, origin)] -- tiles written over the stored screen at
    run time, origin R = copied from the ROM nametables, C = written by code -- and
    'fixed': tile numbers the code itself writes (they must keep their numbers)."""
    out = {}
    path = os.path.join(ROOT, 'data', 'port_runtime_tiles.txt')
    for line in open(path) if os.path.exists(path) else []:
        p = line.split('#')[0].split()
        if len(p) < 3:
            continue
        d = out.setdefault(int(p[0], 16), {'placed': [], 'fixed': set()})
        if p[2] == 'placed':
            for e in p[3:]:
                n, k, t, o = e.split(':')
                d['placed'].append((int(n, 16), int(k, 16), int(t, 16), o))
        elif p[2] == 'fixed':
            d['fixed'] |= {int(x, 16) for x in p[3:]}
    return out


def convert_screen(prg, col, name, bg_bank, nt_indexes, rec, report):
    """Convert one static screen (1 or 2 nametables). Returns (chr 4 KiB, nametables, pal16)."""
    tiles4 = [decode_tile_4bpp(prg, bg_bank * 0x800 + t * 32) for t in range(256)]
    pal = [col.canon(c) for c in bg_palette16(prg, rec)]
    backdrop = pal[0]
    rules = recolours(name)

    def cell(n, ty, tx, nt):
        """4bpp pixel values of one nametable cell, after recolour rules."""
        t = tiles4[nt[ty * 32 + tx]]
        for (rn, r0, r1, c0, c1, a, b) in rules:
            if rn == n and r0 <= ty <= r1 and c0 <= tx <= c1:
                t = [[b if v == a else v for v in row] for row in t]
        return t
    units, keys = [], []
    for n in nt_indexes:
        nt = prg[NAMETABLES + n * 0x400:NAMETABLES + (n + 1) * 0x400]
        for ay in range(15):
            for ax in range(16):
                h = Counter()
                for ty in (2 * ay, 2 * ay + 1):
                    for tx in (2 * ax, 2 * ax + 1):
                        for row in cell(n, ty, tx, nt):
                            for v in row:
                                h[pal[v]] += col.salience[pal[v]]
                units.append(h)
                keys.append((n, ay, ax))
    # tiles the code draws here at run time count towards the area's colours too
    rt = runtime_tiles().get(bg_bank, {'placed': [], 'fixed': set()})
    placed, fixed = rt['placed'], rt['fixed']
    unit_of = {k: i for i, k in enumerate(keys)}
    for (n, k, t) in sorted({(n, k, t) for (n, k, t, o) in placed}):   # once per cell+tile
        u = unit_of.get((n, (k // 32) // 2, (k % 32) // 2))
        if u is not None:
            for row in tiles4[t]:
                for v in row:
                    units[u][pal[v]] += col.salience[pal[v]]
    water = None
    if name == 'map':
        # The map animates its water by swapping palette_buf $0401/$0402 (VT03 colours 1
        # and 2).  Keep that exact: areas containing those pixels use NES sub-palette 0 =
        # [colour 1, colour 2, best third colour]; their other pixels may only use the
        # backdrop or the third colour (so nothing else flickers); all other areas are
        # converted with sub-palettes 1-3.
        # Only areas that are almost all water (>= 90% wave or sea pixels) use it, so coasts
        # keep their colours (their few wave pixels just do not animate).
        w1, w2 = pal[1], pal[2]
        area_vals = []
        for (n, ay, ax) in keys:
            nt = prg[NAMETABLES + n * 0x400:NAMETABLES + (n + 1) * 0x400]
            area_vals.append([v for ty in (2 * ay, 2 * ay + 1) for tx in (2 * ax, 2 * ax + 1)
                              for row in cell(n, ty, tx, nt) for v in row])
        sea = Counter(pal[v] for vals in area_vals if {1, 2} & set(vals) for v in vals
                      if v not in (0, 1, 2)).most_common(1)[0][0]
        is_water = [bool({1, 2} & set(vals)) and
                    sum(1 for v in vals if v in (1, 2) or pal[v] == sea) >= 0.9 * len(vals)
                    for vals in area_vals]
        dry = [u for u, w in zip(units, is_water) if not w]
        pals3, assign3, _ = optimise(dry, [backdrop], col.d, npal=3, frozen=palette_hints().get(name, []))
        wet_other = Counter()
        for (n, ay, ax), w in zip(keys, is_water):
            if not w:
                continue
            nt = prg[NAMETABLES + n * 0x400:NAMETABLES + (n + 1) * 0x400]
            for ty in (2 * ay, 2 * ay + 1):
                for tx in (2 * ax, 2 * ax + 1):
                    for row in cell(n, ty, tx, nt):
                        for v in row:
                            if v not in (0, 1, 2):
                                wet_other[pal[v]] += 1
        third = min(range(64), key=lambda c: sum(n * min(col.d[k][backdrop], col.d[k][c])
                                                 for k, n in wet_other.items()))
        pals = [[w1, w2, third]] + [list(p) for p in pals3]
        it = iter(assign3)
        area = {k: (0 if w else 1 + next(it)) for k, w in zip(keys, is_water)}
        water = third
    else:
        pals, assign, cost = optimise(units, [backdrop], col.d, frozen=palette_hints().get(name, []))
        pals = [list(p) for p in pals]
        area = dict(zip(keys, assign))
    def encode(src, a):
        opts = [backdrop] + pals[a]
        if water is not None and a == 0:
            pix = [[1 if v == 1 else 2 if v == 2 else
                    (0 if col.d[pal[v]][backdrop] <= col.d[pal[v]][water] else 3) for v in row]
                   for row in src]
        else:
            pix = [[nearest(pal[v], opts, col.d) for v in row] for row in src]
        return pix, encode_tile_2bpp(pix), opts

    # Tile numbers.  The code writes some tile numbers itself (the timer, strawberries,
    # VRAM clearing...): those keep their numbers ('fixed', measured).  Every other tile
    # only reaches the screen through the nametable data, which the port rewrites, so it
    # can be renumbered: each distinct (tile, colouring) gets its own number.
    # Placements copied at run time from a parts sheet (origin R) show whatever the parts
    # sheet cell holds, so parts-sheet cells are encoded for the areas they are copied to.
    dest = {}                                   # tile -> Counter(encoding) where copied to
    fixed_use = {}                              # fixed tile -> Counter(encoding) as drawn
    code_use = {}                               # the code's own placements only
    for (n, k, t, o) in placed:
        a = area.get((n, (k // 32) // 2, (k % 32) // 2))
        if a is None:
            continue
        e = encode(tiles4[t], a)[1]
        (fixed_use if o == 'C' else dest).setdefault(t, Counter())[e] += 1
        if o == 'C':
            code_use.setdefault(t, Counter())[e] += 1
    parts = set(nt_indexes[1:])
    cells, err, attrs = [], [], {}
    for n in nt_indexes:
        nt = prg[NAMETABLES + n * 0x400:NAMETABLES + (n + 1) * 0x400]
        for ty in range(30):
            for tx in range(32):
                a = area[(n, ty // 2, tx // 2)]
                src = cell(n, ty, tx, nt)
                t = nt[ty * 32 + tx]
                pix, e, opts = encode(src, a)
                if n in parts and t in dest:
                    e = dest[t].most_common(1)[0][0]
                elif n not in parts:
                    err += [col.de[pal[v]][opts[i]] for row, prow in zip(src, pix) for v, i in zip(row, prow)]
                cells.append((n, ty * 32 + tx, t, e))
                if t in fixed:
                    fixed_use.setdefault(t, Counter())[e] += 1
        attr = bytearray(64)
        for y in range(8):
            for x in range(8):
                v = 0
                for q, (dx, dy) in enumerate(((0, 0), (1, 0), (0, 1), (1, 1))):
                    ay, ax = 2 * y + dy, 2 * x + dx
                    if ay < 15:
                        v |= area[(n, ay, ax)] << (2 * q)
                attr[y * 8 + x] = v
        attrs[n] = attr
    chr4k = bytearray(4096)
    tile_of = {}                                # encoding -> tile number
    fixed_enc, rt_mismatch = {}, 0
    for t in sorted(fixed):
        use = fixed_use.get(t) or Counter({encode(tiles4[t], 1 if water is not None else 0)[1]: 1})
        e = use.most_common(1)[0][0]
        rt_mismatch += sum(c for x, c in code_use.get(t, {}).items() if x != e)
        fixed_enc[t] = e
        chr4k[t * 16:(t + 1) * 16] = e
        tile_of.setdefault(e, t)
    need = Counter(e for (n, k, t, e) in cells if e not in tile_of)
    pool = [i for i in range(256) if i not in fixed]
    merged = 0
    remap = {}
    if len(need) > len(pool):                   # too many: merge the least used look-alikes
        encs = list(need)
        pix = [decode_tile_2bpp(e, 0) for e in encs]
        kept, idx = reduce_tiles(pix, [need[e] for e in encs], len(pool))
        merged = len(encs) - len(kept)
        remap = {encs[i]: encode_tile_2bpp(kept[idx[i]]) for i in range(len(encs))}
    # prefer giving a tile its original number when that number is free
    want = {}
    for (n, k, t, e) in cells:
        e = remap.get(e, e)
        if e not in tile_of:
            want.setdefault(e, Counter())[t] += 1
    free = set(pool)
    for e, ts in sorted(want.items(), key=lambda kv: -sum(kv[1].values())):
        t = ts.most_common(1)[0][0]
        if t in free:
            tile_of[e] = t
            free.discard(t)
    rest = sorted(free)
    for e in want:
        if e not in tile_of:
            tile_of[e] = rest.pop(0)
    for e, i in tile_of.items():
        if i not in fixed:
            chr4k[i * 16:(i + 1) * 16] = e
    ids = {n: bytearray(960) for n in nt_indexes}
    for n, k, t, e in cells:
        ids[n][k] = tile_of[remap.get(e, e)]
    nts = [(n, bytes(ids[n]) + bytes(attrs[n])) for n in nt_indexes]
    used = len(set(tile_of.values()) | set(fixed))
    pal16 = [backdrop] + pals[0] + [backdrop] + pals[1] + [backdrop] + pals[2] + [backdrop] + pals[3]
    report.append(f'{name:7s} BG: VT03 {len(set(pal))} colours -> NES backdrop ${backdrop:02X}, '
                  + ' / '.join(' '.join(f'${c:02X}' for c in p) for p in pals)
                  + f'; {used} tiles ({len(fixed)} with fixed numbers, written by code)'
                  + (f', {merged} look-alikes merged to fit 256' if merged else '')
                  + (f'; {rt_mismatch} code-drawn placements in areas needing other colours' if rt_mismatch else '')
                  + f'; mean dE {sum(err) / len(err):.2f} (visible screen)'
                  + ('; water animation kept (sub-palette 0)' if water is not None else ''))
    return chr4k, nts, pal16, tiles4, pal


def convert_runner(prg, col, report):
    tiles4 = [decode_tile_4bpp(prg, RUNNER_TILES_BG * 0x800 + t * 32) for t in range(256)]
    pal = [col.canon(c) for c in bg_palette16(prg, RUNNER_PALETTE)]
    backdrop = pal[0]
    use = Counter(prg[RUNNER_SCREENS + s * 256 + i] for s in range(12) for i in range(240))
    units = []
    for m in range(224):
        h = Counter()
        for k in range(4):
            for row in tiles4[prg[RUNNER_METATILES + m * 5 + k]]:
                for v in row:
                    h[pal[v]] += max(1, use[m])
        units.append(h)
    pals, assign, cost = optimise(units, [backdrop], col.d, frozen=palette_hints().get('runner', []))
    enc = Encoder()
    mt = []
    for m in range(224):
        opts = [backdrop] + list(pals[assign[m]])
        ids = []
        for k in range(4):
            src = tiles4[prg[RUNNER_METATILES + m * 5 + k]]
            ids.append(enc.add([[nearest(pal[v], opts, col.d) for v in row] for row in src]))
        mt.append((ids, assign[m]))
    tiles, remap = enc.tiles, {i: i for i in range(len(enc.tiles))}
    merged = 0
    if len(tiles) > 256:
        merged = len(tiles) - 256
        tiles, remap = reduce_tiles(tiles, list(enc.uses), 256)
    chr4k = bytearray(4096)
    for i, t in enumerate(tiles):
        chr4k[i * 16:(i + 1) * 16] = encode_tile_2bpp(t)
    mtbytes = bytearray()
    for ids, a in mt:
        mtbytes += bytes(remap[i] for i in ids) + bytes([a])
    pal16 = [backdrop] + list(pals[0]) + [backdrop] + list(pals[1]) + [backdrop] + list(pals[2]) + [backdrop] + list(pals[3])
    report.append(f'runner  BG: VT03 {len(set(pal))} colours -> NES backdrop ${backdrop:02X}, '
                  + ' / '.join(' '.join(f'${c:02X}' for c in p) for p in pals)
                  + f'; {len(enc.tiles)} tiles' + (f' ({merged} merged to fit 256)' if merged else ''))
    return chr4k, mtbytes, pal16


# ---- sprites ---------------------------------------------------------------------
def metasprites(prg):
    out = []
    for i in range(99):
        a = prg[METASPRITE_TABLE + 2 * i] | prg[METASPRITE_TABLE + 2 * i + 1] << 8
        o = cpu_to_rom(7, a, 0x8000)
        spr = []
        for k in range(prg[o + 0x13]):
            p = o + 0x14 + 4 * k
            t, at = prg[p + 2], prg[p + 3]
            page = 8 if t & 0x40 else (at >> 2) & 7
            spr.append((p + 3, page, (t & 0x3E) >> 1))     # (attr byte offset, page, pair)
        out.append(spr)
    return out


def pair_tiles(prg, page, pair):
    base = 0x1C000 if page == 8 else 0x18000 + page * 0x800
    return (decode_tile_4bpp(prg, base + (2 * pair) * 32), decode_tile_4bpp(prg, base + (2 * pair + 1) * 32))


def scene_sprite_ids():
    ids = {}
    for line in open(os.path.join(ROOT, 'data', 'port_scene_sprites.txt')):
        if line.startswith('#') or not line.strip():
            continue
        p = line.split()
        ids[int(p[0], 16)] = [int(x, 16) for x in p[2:]]
    return ids


def convert_sprites(prg, col, report):
    ms = metasprites(prg)
    spal = [prg[SPRITE_PALETTE + v] & 0x3F for v in range(16)]
    spal = [None] + [col.canon(c) for c in spal[1:]]
    pairs = sorted({(pg, pr) for spr in ms for (_, pg, pr) in spr})
    units = []
    for pg, pr in pairs:
        h = Counter()
        for t in pair_tiles(prg, pg, pr):
            for row in t:
                for v in row:
                    if v:
                        h[spal[v]] += 1
        units.append(h)
    pals, assign, cost = optimise(units, [], col.d, seed=2)
    sub = dict(zip(pairs, assign))
    enc = {}
    for (pg, pr) in pairs:
        opts = list(pals[sub[(pg, pr)]])
        enc[(pg, pr)] = [encode_tile_2bpp([[0 if v == 0 else 1 + nearest(spal[v], opts, col.d) for v in row]
                                           for row in t]) for t in pair_tiles(prg, pg, pr)]
    # metasprite definitions: attribute bits 0-1 = sub-palette of the sprite's character
    attr_patch = {}
    for spr in ms:
        for (off, pg, pr) in spr:
            attr_patch[off] = (prg[off] & 0xFC) | sub[(pg, pr)]
    # per-scene sets
    scene_ids = scene_sprite_ids()
    chr_sets, maps = [], []
    for name, bg in SCENES:
        used = sorted({(pg, pr) for i in scene_ids.get(bg, []) for (_, pg, pr) in ms[i]})
        if len(used) > BLANK_PAIR:
            sys.exit(f'{name}: {len(used)} sprite characters do not fit a 4 KiB set')
        cs = bytearray(4096)
        lookup = bytearray([(BLANK_PAIR << 1) | 1] * SPRMAP_SIZE)
        for slot, (pg, pr) in enumerate(used):
            cs[slot * 32:slot * 32 + 16] = enc[(pg, pr)][0]
            cs[slot * 32 + 16:slot * 32 + 32] = enc[(pg, pr)][1]
            lookup[pg * 32 + pr] = (slot << 1) | 1
        chr_sets.append(cs)
        maps.append(lookup)
        report.append(f'{name:7s} sprites: {len(scene_ids.get(bg, []))} metasprites, {len(used)} 8x16 characters')
    sp_record = bytearray(prg[SPRITE_PALETTE:SPRITE_PALETTE + 64])
    for q in range(4):
        sp_record[q * 16 + 1:q * 16 + 4] = bytes(pals[q])
    report.append('sprites: shared NES sub-palettes ' + ' / '.join(' '.join(f'${c:02X}' for c in p) for p in pals))
    return chr_sets, maps, attr_patch, sp_record


# ---- preview ----------------------------------------------------------------------
def preview(path, col, chr4k, nt, pal16):
    img = Image.new('RGB', (256, 240))
    px = img.load()
    for ty in range(30):
        for tx in range(32):
            t = nt[ty * 32 + tx]
            a = nt[960 + (ty // 4) * 8 + tx // 4] >> (((ty & 2) << 1) | (tx & 2)) & 3
            for y in range(8):
                lo, hi = chr4k[t * 16 + y], chr4k[t * 16 + 8 + y]
                for x in range(8):
                    v = ((lo >> (7 - x)) & 1) | ((hi >> (7 - x)) & 1) << 1
                    px[tx * 8 + x, ty * 8 + y] = col.rgb[pal16[a * 4 + v] if v else pal16[0]]
    img.resize((512, 480), Image.NEAREST).save(path)


def main():
    os.makedirs(OUT, exist_ok=True)
    src = os.path.join(ROOT, 'src')
    run('ca65', '-D', 'NES_PORT', '-o', os.path.join(OUT, 'main.o'), 'main.s', cwd=src)
    run('ld65', '-C', 'lonely_island.cfg', '-o', os.path.join(OUT, 'prg.nes'), os.path.join(OUT, 'main.o'), cwd=src)
    header, orig = load_rom(default_rom_path())
    rom = bytearray(open(os.path.join(OUT, 'prg.nes'), 'rb').read())
    prg = rom[HEADER_SIZE:]
    col = Colours()
    report = []
    chr_rom = bytearray(64 * 1024)

    # static screens
    for i in range(5):
        h = cpu_to_rom(14, orig[SCREEN_TABLE + 2 * i] | orig[SCREEN_TABLE + 2 * i + 1] << 8, 0xC000)
        layout, bg = orig[h], orig[h + 4]
        first = orig[h + 8] | orig[h + 9] << 8
        rec = cpu_to_rom(14, orig[h + 10] | orig[h + 11] << 8, 0xC000)
        nts = [first, first + 1] if layout in (1, 2) else [first]
        name = [s for s, b in SCENES if b == bg][0]
        chr4k, new_nts, pal16, _, _ = convert_screen(orig, col, name, bg, nts, rec, report)
        chr_rom[bg * 1024:bg * 1024 + 4096] = chr4k
        for n, data in new_nts:
            prg[NAMETABLES + n * 0x400:NAMETABLES + (n + 1) * 0x400] = data
        for a in range(16):
            prg[rec + 2 * a] = pal16[a]
        preview(os.path.join(OUT, f'{name}_bg.png'), col, chr4k, new_nts[0][1], pal16)

    # runner
    chr4k, mtbytes, pal16 = convert_runner(orig, col, report)
    chr_rom[RUNNER_TILES_BG * 1024:RUNNER_TILES_BG * 1024 + 4096] = chr4k
    prg[RUNNER_METATILES:RUNNER_METATILES + len(mtbytes)] = mtbytes
    for a in range(16):
        prg[RUNNER_PALETTE + 2 * a] = pal16[a]

    # sprites
    chr_sets, maps, attr_patch, sp_record = convert_sprites(orig, col, report)
    for i, cs in enumerate(chr_sets):
        o = (SPR_CHR_BANK + 4 * i) * 1024
        chr_rom[o:o + 4096] = cs
    for i, m in enumerate(maps):
        prg[SPRMAP_ROM + i * SPRMAP_SIZE:SPRMAP_ROM + (i + 1) * SPRMAP_SIZE] = m
    for off, v in attr_patch.items():
        prg[off] = v
    prg[SPRITE_PALETTE:SPRITE_PALETTE + 64] = sp_record

    rom = bytearray(rom[:HEADER_SIZE]) + prg
    rom[5] = len(chr_rom) // 8192
    rom += chr_rom
    out = os.path.join(ROOT, 'build', 'lonely_island_nes.nes')
    open(out, 'wb').write(rom)
    patch = ips.make(header + orig, bytes(rom))
    assert ips.apply(header + orig, patch) == bytes(rom)
    open(os.path.join(ROOT, 'build', 'lonely_island_nes.ips'), 'wb').write(patch)
    open(os.path.join(OUT, 'report.txt'), 'w').write('\n'.join(report) + '\n')
    print('\n'.join(report))
    print(f'build/lonely_island_nes.nes ({len(rom)} bytes), build/lonely_island_nes.ips ({len(patch)} bytes)')


if __name__ == '__main__':
    main()
