#!/usr/bin/env python3
"""Convert VT03 16-colour (4bpp) graphics to standard NES 4-colour (2bpp) graphics.

The VT03 lets every background tile use 15 colours + backdrop (and every sprite 15
+ transparent).  A standard NES PPU allows, per screen:

  background: 4 sub-palettes x 3 colours + 1 shared backdrop, chosen per 16x16 area
  sprites:    4 sub-palettes x 3 colours (+ transparent), chosen per sprite

This tool takes a captured scene (a furb_cli savestate: VRAM, OAM, palette RAM and
VT registers), and finds the NES palettes and 2bpp tiles that reproduce it with the
least visible colour error (CIELAB distance, measured on the emulator's own NTSC
palette, data/nes_palette.txt).

    tools/convert_gfx.py scene.sav --out out/map          # writes out/map.*

Outputs (PREFIX = --out):
  PREFIX_compare.png   original | NES conversion | per-area sub-palette map (2x)
  PREFIX_bg.chr        unique 2bpp background tiles (16 bytes each, NES format)
  PREFIX_spr.chr       unique 2bpp sprite tiles (8x16 = 2 tiles each)
  PREFIX_nt.bin        1024-byte nametable+attribute table for the visible screen
  PREFIX_pal.bin       32-byte NES palette ($3F00-$3F1F)
  PREFIX_report.txt    colour error, tile counts, palettes chosen

The algorithm (per layer):
  1. Split the picture into units: 16x16 areas for the background (the NES
     attribute granularity), one hardware sprite (8x16) for sprites.  Each unit
     becomes a histogram of NES colours.
  2. Pick 4 sub-palettes of 3 colours.  Start from the most frequent colour sets,
     then alternate: assign each unit to the sub-palette that draws it with the
     least error; re-choose each sub-palette's 3 colours by trying every 3-colour
     combination of the colours its units use.  Several restarts; keep the best.
  3. Map every pixel to the nearest colour of its unit's sub-palette (or the
     backdrop / transparency) and encode 2bpp tiles; identical tiles are merged.
"""
import argparse, itertools, os, random, sys
from collections import Counter
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from vtstate import State, Renderer
from vt03 import load_rom, default_rom_path, encode_tile_2bpp

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


# ------------------------------------------------------------------ colour
def load_nes_rgb():
    rgb = {}
    for line in open(os.path.join(ROOT, 'data', 'nes_palette.txt')):
        if line.startswith('#') or not line.strip():
            continue
        n, h = line.split()
        rgb[int(n, 16)] = tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
    return [rgb[i] for i in range(64)]


def to_lab(c):
    def lin(u):
        u /= 255.0
        return u / 12.92 if u <= 0.04045 else ((u + 0.055) / 1.055) ** 2.4
    r, g, b = (lin(x) for x in c)
    x = (0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047
    y = 0.2126 * r + 0.7152 * g + 0.0722 * b
    z = (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883

    def f(t):
        return t ** (1 / 3) if t > 0.008856 else 7.787 * t + 16 / 116
    fx, fy, fz = f(x), f(y), f(z)
    return (116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz))


class Colours:
    def __init__(self, power=2.0):
        self.rgb = load_nes_rgb()
        lab = [to_lab(c) for c in self.rgb]
        self.lab = lab
        # perceptual salience: saturated colours (high CIELAB chroma) matter more than
        # their pixel count suggests -- a small orange flame vs. a large grey cliff
        self.salience = [1.0 + 3.0 * min(1.0, (l[1] ** 2 + l[2] ** 2) ** 0.5 / 80.0) for l in lab]
        self.de = [[sum((a - b) ** 2 for a, b in zip(lab[i], lab[j])) ** 0.5 for j in range(64)]
                   for i in range(64)]
        # Optimisation cost: dE ** power.  power > 1 makes a few badly wrong pixels
        # (a red roof turned brown) cost more than many slightly-off ones.
        self.d = [[v ** power for v in row] for row in self.de]

    def canon(self, c):
        """Colours $0D/$1D-ish duplicates: map every black to $0F, white $20/$30 kept."""
        c &= 0x3F
        if c in (0x0D, 0x0E, 0x1E, 0x2E, 0x3E, 0x1F, 0x2F, 0x3F):
            return 0x0F
        return c


# ------------------------------------------------------------------ palette search
def unit_cost(hist, pal, fixed, dist):
    """Error of drawing a histogram with colours pal + fixed (backdrop)."""
    choices = list(pal) + list(fixed)
    tot = 0.0
    for c, n in hist.items():
        if c is None:          # transparent sprite pixel
            continue
        tot += n * min(dist[c][p] for p in choices)
    return tot


def optimise(units, fixed, dist, npal=4, ncol=3, restarts=12, seed=1, frozen=()):
    """units: list of Counter(colour -> pixels).  Returns (palettes, assignment, cost).
    frozen: sub-palettes chosen by hand; they come first and are never changed (npal
    counts them)."""
    frozen = [list(p) for p in frozen]
    nfree = npal - len(frozen)
    rnd = random.Random(seed)
    allc = Counter()
    for u in units:
        for c, n in u.items():
            if c is not None and c not in fixed:
                allc[c] += n
    if not allc:
        return [[0x0F] * ncol] * npal, [0] * len(units), 0.0
    # candidate start palettes: the most common colour sets of units
    sets = Counter()
    for u in units:
        cs = tuple(sorted((c for c in u if c is not None and c not in fixed), key=lambda c: -u[c])[:ncol])
        if cs:
            sets[cs] += sum(u.values())
    common = [list(s) for s, _ in sets.most_common()]

    def fill(p):
        p = list(dict.fromkeys(p))[:ncol]
        for c, _ in allc.most_common():
            if len(p) >= ncol:
                break
            if c not in p:
                p.append(c)
        while len(p) < ncol:
            p.append(p[-1])
        return p

    best = None
    for r in range(restarts):
        if r == 0:
            pals = frozen + [fill(common[i]) if i < len(common) else fill([]) for i in range(nfree)]
        else:
            pick = rnd.sample(common, min(nfree, len(common)))
            pals = frozen + [fill(p) for p in pick] + [fill([]) for _ in range(nfree - len(pick))]
        prev = None
        for _ in range(20):
            assign = [min(range(npal), key=lambda k: unit_cost(u, pals[k], fixed, dist)) for u in units]
            cost = sum(unit_cost(u, pals[a], fixed, dist) for u, a in zip(units, assign))
            if prev is not None and cost >= prev - 1e-9:
                break
            prev = cost
            for k in range(len(frozen), npal):
                mine = [u for u, a in zip(units, assign) if a == k]
                if not mine:
                    continue
                cand = Counter()
                for u in mine:
                    for c, n in u.items():
                        if c is not None and c not in fixed:
                            cand[c] += n
                cands = [c for c, _ in cand.most_common(14)]
                if len(cands) <= ncol:
                    pals[k] = fill(cands)
                    continue
                pals[k] = list(min(itertools.combinations(cands, ncol),
                                   key=lambda p: sum(unit_cost(u, p, fixed, dist) for u in mine)))
        assign = [min(range(npal), key=lambda k: unit_cost(u, pals[k], fixed, dist)) for u in units]
        cost = sum(unit_cost(u, pals[a], fixed, dist) for u, a in zip(units, assign))
        if best is None or cost < best[2]:
            best = ([list(p) for p in pals], assign, cost)
    return local_search(units, best[0], fixed, dist, list(allc), nfrozen=len(frozen))


def local_search(units, pals, fixed, dist, colours, nfrozen=0):
    """Hill-climb: replace one colour of one sub-palette at a time while that lowers
    the total cost (every unit re-picks its best sub-palette each time)."""
    cache = {}

    def uc(i, p):
        key = (i, p)
        if key not in cache:
            cache[key] = unit_cost(units[i], p, fixed, dist)
        return cache[key]

    def total(ps):
        return sum(min(uc(i, p) for p in ps) for i in range(len(units)))

    pals = [tuple(p) if k < nfrozen else tuple(sorted(p)) for k, p in enumerate(pals)]
    cur = total(pals)
    improved = True
    while improved:
        improved = False
        for k in range(nfrozen, len(pals)):
            for slot in range(len(pals[k])):
                for c in colours:
                    if c in pals[k]:
                        continue
                    trial = list(pals)
                    q = list(trial[k])
                    q[slot] = c
                    trial[k] = tuple(sorted(q))
                    t = total(trial)
                    if t < cur - 1e-9:
                        pals, cur, improved = trial, t, True
                        break
    assign = [min(range(len(pals)), key=lambda k: uc(i, pals[k])) for i in range(len(units))]
    return [list(p) for p in pals], assign, cur


def nearest(c, options, dist):
    return min(range(len(options)), key=lambda i: dist[c][options[i]])


# ------------------------------------------------------------------ main conversion
def convert(st, prg, col, out, weights=None):
    weights = weights or {}
    rnd = Renderer(prg)
    dist = col.d
    # Background layer only (sprites rendered separately)
    bg_tc = rnd.render(st, show_sprites=False)
    full_tc = rnd.render(st)
    backdrop = col.canon(st.palette[0])
    bg = [col.canon(st.palette[t]) for t in bg_tc]

    # ---- background units = 16x16 screen areas (aligned to the scroll grid)
    t = st.t
    sx = ((t & 0x1F) << 3 | st.fine_x) & 15
    sy = (((t >> 5) & 0x1F) << 3 | (t >> 12) & 7) & 15
    # screen pixel (x,y) belongs to area ((x+sx)//16, (y+sy)//16)
    areas = {}
    for y in range(240):
        for x in range(256):
            k = ((x + sx) >> 4, (y + sy) >> 4)
            c = bg[y * 256 + x]
            areas.setdefault(k, Counter())[c] += weights.get(c, 1)
    keys = sorted(areas)
    units = [areas[k] for k in keys]
    # The backdrop is shared by all four sub-palettes, so it need not be the original
    # backdrop: try the most common colours and keep the cheapest result.
    freq = Counter(bg)
    cands = list(dict.fromkeys([backdrop] + [c for c, _ in freq.most_common(6)]))
    best = None
    for bd in cands:
        r = optimise(units, [bd], dist)
        if best is None or r[2] < best[1][2]:
            best = (bd, r)
    backdrop, (pals, assign, cost) = best
    area_pal = dict(zip(keys, assign))

    # new BG picture
    nes_bg = [0] * (256 * 240)
    bg_index = [0] * (256 * 240)
    for y in range(240):
        for x in range(256):
            k = ((x + sx) >> 4, (y + sy) >> 4)
            opts = [backdrop] + pals[area_pal[k]]
            i = nearest(bg[y * 256 + x], opts, dist)
            bg_index[y * 256 + x] = i
            nes_bg[y * 256 + x] = opts[i]

    # tiles of the visible screen on the 8x8 grid (fine scroll aligned)
    tiles, tile_id, nt = [], {}, []
    for ty in range(30):
        for tx in range(32):
            pix = []
            for r in range(8):
                y = ty * 8 + r - (sy & 7)
                row = []
                for c in range(8):
                    x = tx * 8 + c - (sx & 7)
                    row.append(bg_index[y * 256 + x] if 0 <= x < 256 and 0 <= y < 240 else 0)
                pix.append(row)
            enc = encode_tile_2bpp(pix)
            if enc not in tile_id:
                tile_id[enc] = len(tiles)
                tiles.append(enc)
            nt.append(tile_id[enc])
    attrs = bytearray(64)
    for ay in range(8):
        for ax in range(8):
            v = 0
            for q, (dx, dy) in enumerate(((0, 0), (1, 0), (0, 1), (1, 1))):
                v |= (area_pal.get((ax * 2 + dx, ay * 2 + dy), 0) & 3) << (q * 2)
            attrs[ay * 8 + ax] = v

    # ---- sprites: one unit per OAM entry (8x16 or 8x8)
    tall = bool(st.ppuctrl & 0x20)
    h = 16 if tall else 8
    spr_units, spr_px = [], []
    sprite_layer = [None] * (256 * 240)
    for y in range(240):
        for x in range(256):
            if full_tc[y * 256 + x] & 0x10:
                sprite_layer[y * 256 + x] = col.canon(st.palette[full_tc[y * 256 + x]])
    for s in range(64):
        sy0, tile, at, sx0 = st.oam[s * 4:s * 4 + 4]
        if sy0 >= 0xEF:
            continue
        u, px = Counter(), []
        for r in range(h):
            for c in range(8):
                x, y = sx0 + c, sy0 + 1 + r
                if x < 256 and y < 240 and sprite_layer[y * 256 + x] is not None:
                    u[sprite_layer[y * 256 + x]] += 1
                    px.append((x, y))
        if u:
            spr_units.append(u)
            spr_px.append(px)
    if spr_units:
        spals, sassign, scost = optimise(spr_units, [], dist, seed=2)
    else:
        spals, sassign, scost = [[0x0F] * 3] * 4, [], 0.0
    final = list(nes_bg)
    spr_tiles = set()
    taken = set()
    for u, px, a in zip(spr_units, spr_px, sassign):
        for (x, y) in px:
            if (x, y) in taken:
                continue
            taken.add((x, y))
            final[y * 256 + x] = spals[a][nearest(sprite_layer[y * 256 + x], spals[a], dist)]
    for s, a in zip(range(64), sassign):
        pass
    # sprite tile count estimate: distinct (tile, attr palette) pairs in OAM after conversion
    for s in range(64):
        sy0, tile, at, sx0 = st.oam[s * 4:s * 4 + 4]
        if sy0 < 0xEF:
            spr_tiles.add((tile, (at >> 2) & 7))

    # ---- error report
    orig = [col.canon(st.palette[t]) for t in full_tc]
    err = [col.de[a][b] for a, b in zip(orig, final)]
    mean_err = sum(err) / len(err)
    bad = sum(1 for e in err if e > 10)

    # ---- write outputs
    os.makedirs(os.path.dirname(out) or '.', exist_ok=True)
    pal = bytearray([backdrop] * 32)
    for k in range(4):
        pal[k * 4 + 1:k * 4 + 4] = bytes(pals[k])
        pal[16 + k * 4 + 1:16 + k * 4 + 4] = bytes(spals[k])
    open(out + '_pal.bin', 'wb').write(pal)
    open(out + '_bg.chr', 'wb').write(b''.join(tiles))
    ntb = bytearray(1024)
    ntb[:960] = bytes(n & 0xFF for n in nt)
    ntb[960:] = attrs
    open(out + '_nt.bin', 'wb').write(ntb)

    rgb = col.rgb
    W = 256 * 3 + 16
    img = Image.new('RGB', (W, 240), (40, 40, 40))
    pxl = img.load()
    shades = [(230, 80, 80), (80, 200, 80), (80, 120, 240), (230, 200, 60)]
    for y in range(240):
        for x in range(256):
            pxl[x, y] = rgb[orig[y * 256 + x]]
            pxl[x + 264, y] = rgb[final[y * 256 + x]]
            k = ((x + sx) >> 4, (y + sy) >> 4)
            base = rgb[nes_bg[y * 256 + x]]
            tint = shades[area_pal[k]]
            pxl[x + 528, y] = tuple((b + 2 * t) // 3 for b, t in zip(base, tint))
    img = img.resize((W * 2, 480), Image.NEAREST)
    img.save(out + '_compare.png')

    lines = [
        f'Scene conversion report ({os.path.basename(out)})',
        f'VT03 picture: {len(set(orig))} distinct colours on screen; '
        f'background uses {len(set(bg))}, sprites {len(set(c for c in sprite_layer if c is not None))}',
        f'NES backdrop ${backdrop:02X}',
        'BG sub-palettes:     ' + '  '.join(' '.join(f'${c:02X}' for c in p) for p in pals),
        'Sprite sub-palettes: ' + '  '.join(' '.join(f'${c:02X}' for c in p) for p in spals),
        f'Unique 2bpp BG tiles on this screen: {len(tiles)} (NES limit per pattern table: 256)',
        f'Distinct sprite tile/bank pairs in OAM: {len(spr_tiles)}',
        f'Mean colour error dE76 {mean_err:.2f}; pixels with dE > 10: {bad} of {len(err)} '
        f'({100.0 * bad / len(err):.1f}%)',
    ]
    open(out + '_report.txt', 'w').write('\n'.join(lines) + '\n')
    print('\n'.join(lines))


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('state')
    ap.add_argument('--rom', default=default_rom_path())
    ap.add_argument('--out', required=True)
    ap.add_argument('--weight', default='',
                    help='colours that matter more, e.g. 27=20,16=10 (NES colour=multiplier)')
    ap.add_argument('--power', type=float, default=2.0,
                    help='exponent applied to colour distance in the search (default 2)')
    a = ap.parse_args()
    _, prg = load_rom(a.rom)
    w = {}
    for item in filter(None, a.weight.split(',')):
        c, m = item.split('=')
        w[int(c, 16)] = float(m)
    convert(State(a.state), prg, Colours(a.power), a.out, w)


if __name__ == '__main__':
    main()
