#!/usr/bin/env python3
"""Dump every asset of Lonely Island from your ROM into viewable files.

    python3 tools/dump_assets.py [--rom rom/Lonely_Island.nes] [--out build/assets] [--scale N]

Writes (all from your own dump; build/ is not committed), at native resolution
(1 image pixel = 1 NES pixel):
  graphics/bg_<scene>.png        the scene's 256 background tiles in its own colours
  graphics/sprites_page<N>.png   the 8 sprite pages (slot 4) + the fixed-bank characters,
                                 as 8x16 pairs in the sprite palette (magenta = transparent)
  graphics/raw_bankNN.png        every graphics bank as greyscale 4bpp tiles
  palettes/<scene>.png, palettes/sprites.png, palettes/palettes.txt
  screens/ntN_<scene>.png        every stored nametable (screens and parts sheets)
  level/runner_level.png         the runner's whole 12-screen level, and
  level/runner_metatiles.png     its 224 metatiles
  metasprites/metasprites.png    all 99 metasprites (id above each), and one PNG each
  sound/sound.txt                the song and sound-effect listing (tools/sounddump.py)
  raw/*.bin                      the main data blocks, byte for byte
  README.md                      what is where
  x<N>/...                       with --scale N: the same images upscaled N times

Formats: docs/game/graphics_data.md, docs/game/sound.md, docs/VT03.md.
"""
import argparse, os, subprocess, sys
from PIL import Image, ImageDraw
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from vt03 import load_rom, default_rom_path, decode_tile_4bpp, BANK_SIZE
from convert_gfx import load_nes_rgb

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SCREEN_TABLE = 0x1C300
NAMETABLES = 0x0A000
SCENE_NAMES = {0x00: 'map', 0x04: 'janken', 0x08: 'shapes', 0x0C: 'maze', 0x10: 'bells'}
RUNNER_BG = 0x20
RUNNER_SCREEN_PTRS = 0x12017
RUNNER_METATILES = 0x12C2F
RUNNER_PALETTE = 0x1308F
METASPRITE_TABLE = 0x0E001
SPRITE_PALETTE = 0x0F06B
GFX_BANKS = (0, 1, 2, 3, 4, 8, 12, 13)
TRANSPARENT = (255, 0, 255)


def cpu_to_rom(bank, addr, base):
    return bank * BANK_SIZE + addr - base


class Dumper:
    def __init__(self, prg, out):
        self.prg, self.out = prg, out
        self.rgb = load_nes_rgb()
        self.index = []

    def path(self, *parts):
        p = os.path.join(self.out, *parts)
        os.makedirs(os.path.dirname(p), exist_ok=True)
        return p

    def note(self, path, text):
        self.index.append((os.path.relpath(path, self.out), text))

    def save(self, img, scale, *parts, text=''):
        """Save at native resolution (1 image pixel = 1 NES pixel), plus an upscaled copy
        under x<N>/ when --scale N is given.  (The scale argument is not used.)"""
        p = self.path(*parts)
        img.save(p)
        self.note(p, text)
        self.upscaled(img, parts)

    def upscaled(self, img, parts):
        if self.scale > 1:
            q = self.path(f'x{self.scale}', *parts)
            img.resize((img.width * self.scale, img.height * self.scale), Image.NEAREST).save(q)

    # ---- palettes
    def bg_palette(self, rec, pal_index=0):
        """16 NES colours of BG palette `pal_index` from a 128-byte [colour, 0] record."""
        return [self.prg[rec + 2 * ((v >> 2) * 16 + pal_index * 4 + (v & 3))] & 0x3F for v in range(16)]

    def sprite_palette(self, q=0):
        return [self.prg[SPRITE_PALETTE + q * 16 + v] & 0x3F for v in range(16)]

    # ---- drawing
    def draw_tile(self, px, x0, y0, tile, pal, transparent=False, hflip=False, vflip=False):
        for y in range(8):
            for x in range(8):
                v = tile[7 - y if vflip else y][7 - x if hflip else x]
                if transparent and v == 0:
                    continue
                px[x0 + x, y0 + y] = self.rgb[pal[v]]

    def tile_sheet(self, base, count, pal, cols=16, transparent=False):
        rows = (count + cols - 1) // cols
        img = Image.new('RGB', (cols * 8, rows * 8), TRANSPARENT if transparent else (0, 0, 0))
        px = img.load()
        for t in range(count):
            self.draw_tile(px, (t % cols) * 8, (t // cols) * 8, decode_tile_4bpp(self.prg, base + t * 32), pal,
                           transparent)
        return img

    def swatch(self, palettes, labels):
        img = Image.new('RGB', (16 * 16 + 60, 16 * len(palettes)), (40, 40, 40))
        d = ImageDraw.Draw(img)
        for r, (pal, lab) in enumerate(zip(palettes, labels)):
            d.text((2, r * 16 + 3), lab, fill=(255, 255, 255))
            for i, c in enumerate(pal):
                d.rectangle([60 + i * 16, r * 16, 60 + i * 16 + 15, r * 16 + 15], fill=self.rgb[c])
        return img

    # ---- assets
    def screens(self):
        headers = []
        for i in range(5):
            h = cpu_to_rom(14, self.prg[SCREEN_TABLE + 2 * i] | self.prg[SCREEN_TABLE + 2 * i + 1] << 8, 0xC000)
            layout, bg = self.prg[h], self.prg[h + 4]
            first = self.prg[h + 8] | self.prg[h + 9] << 8
            rec = cpu_to_rom(14, self.prg[h + 10] | self.prg[h + 11] << 8, 0xC000)
            nts = [first, first + 1] if layout in (1, 2) else [first]
            headers.append((SCENE_NAMES[bg], bg, nts, rec))
        lines = []
        for name, bg, nts, rec in headers:
            pal = self.bg_palette(rec)
            self.save(self.tile_sheet(bg * 0x800, 256, pal), 2, 'graphics', f'bg_{name}.png',
                      text=f'{name}: 256 background tiles (ROM ${bg * 0x800:05X}) in palette 0')
            pals = [self.bg_palette(rec, q) for q in range(4)]
            self.save(self.swatch(pals, [f'BG {q}' for q in range(4)]), 2, 'palettes', f'{name}.png',
                      text=f'{name}: BG palettes 0-3 (only 0 is used; 1-3 hold filler or leftovers)')
            lines.append(f'{name} (record ROM ${rec:05X}):')
            for q, p in enumerate(pals):
                lines.append(f'  BG {q}: ' + ' '.join(f'{c:02X}' for c in p))
            tiles = [decode_tile_4bpp(self.prg, bg * 0x800 + t * 32) for t in range(256)]
            for k, n in enumerate(nts):
                nt = self.prg[NAMETABLES + n * 0x400:NAMETABLES + (n + 1) * 0x400]
                img = Image.new('RGB', (256, 240))
                px = img.load()
                for ty in range(30):
                    for tx in range(32):
                        self.draw_tile(px, tx * 8, ty * 8, tiles[nt[ty * 32 + tx]], pal)
                kind = 'screen' if k == 0 else 'parts sheet (copied into the screen at run time)'
                self.save(img, 2, 'screens', f'nt{n}_{name}.png', text=f'nametable {n}: {name} {kind}')
                open(self.path('raw', f'nametable{n}.bin'), 'wb').write(nt)
        return lines

    def runner(self):
        pal = self.bg_palette(RUNNER_PALETTE)
        tiles = [decode_tile_4bpp(self.prg, RUNNER_BG * 0x800 + t * 32) for t in range(256)]
        self.save(self.tile_sheet(RUNNER_BG * 0x800, 256, pal), 2, 'graphics', 'bg_runner.png',
                  text='runner: 256 background tiles (ROM bank 8)')

        def metatile(px, x0, y0, m):
            o = RUNNER_METATILES + m * 5
            for k, (dx, dy) in enumerate(((0, 0), (8, 0), (0, 8), (8, 8))):
                self.draw_tile(px, x0 + dx, y0 + dy, tiles[self.prg[o + k]], pal)
        img = Image.new('RGB', (16 * 16, 14 * 16))
        px = img.load()
        for m in range(224):
            metatile(px, (m % 16) * 16, (m // 16) * 16, m)
        self.save(img, 2, 'level', 'runner_metatiles.png', text='runner: the 224 metatiles (16x16)')
        img = Image.new('RGB', (12 * 256, 240))
        px = img.load()
        for s in range(12):
            a = self.prg[RUNNER_SCREEN_PTRS + 2 * s] | self.prg[RUNNER_SCREEN_PTRS + 2 * s + 1] << 8
            o = cpu_to_rom(9, a, 0x8000)
            for i in range(240):
                metatile(px, s * 256 + (i % 16) * 16, (i // 16) * 16, self.prg[o + i])
        self.save(img, 1, 'level', 'runner_level.png', text='runner: the whole level, 12 screens')
        open(self.path('raw', 'runner_level_data.bin'), 'wb').write(self.prg[0x12000:0x13DA5])
        return ['runner (record ROM $%05X):' % RUNNER_PALETTE,
                '  BG 0: ' + ' '.join(f'{c:02X}' for c in pal)]

    def pair(self, page, pr):
        base = 0x1C000 if page == 8 else 0x18000 + page * 0x800
        return decode_tile_4bpp(self.prg, base + 2 * pr * 32), decode_tile_4bpp(self.prg, base + (2 * pr + 1) * 32)

    def sprites(self):
        pal = self.sprite_palette(0)
        for page in range(9):
            npairs = 11 if page == 8 else 32
            img = Image.new('RGB', (16 * 8, 2 * 16), TRANSPARENT)
            px = img.load()
            for pr in range(npairs):
                top, bot = self.pair(page, pr)
                x, y = (pr % 16) * 8, (pr // 16) * 16
                self.draw_tile(px, x, y, top, pal, True)
                self.draw_tile(px, x, y + 8, bot, pal, True)
            what = 'fixed-bank characters (ROM $1C000, incl. "VICTORY")' if page == 8 else \
                f'sprite page {page} (ROM ${0x18000 + page * 0x800:05X})'
            self.save(img, 3, 'graphics', f'sprites_page{page}.png', text=f'{what}: 8x16 characters')
        pals = [self.sprite_palette(q) for q in range(4)]
        self.save(self.swatch(pals, [f'SPR {q}' for q in range(4)]), 2, 'palettes', 'sprites.png',
                  text='sprite palettes 0-3 (only 0 is used)')
        return ['sprites (ROM $%05X):' % SPRITE_PALETTE] + \
            ['  SPR %d: ' % q + ' '.join(f'{c:02X}' for c in p) for q, p in enumerate(pals)]

    def metasprites(self):
        pal = self.sprite_palette(0)
        imgs = []
        for i in range(99):
            a = self.prg[METASPRITE_TABLE + 2 * i] | self.prg[METASPRITE_TABLE + 2 * i + 1] << 8
            o = cpu_to_rom(7, a, 0x8000)
            parts = []
            for k in range(self.prg[o + 0x13]):
                dy, dx, t, at = self.prg[o + 0x14 + 4 * k:o + 0x18 + 4 * k]
                dy = dy - 256 if dy >= 128 else dy
                dx = dx - 256 if dx >= 128 else dx
                page = 8 if t & 0x40 else (at >> 2) & 7
                parts.append((dx, dy, page, (t & 0x3E) >> 1, bool(at & 0x40), bool(at & 0x80)))
            if not parts:
                imgs.append(None)
                continue
            x0, y0 = min(p[0] for p in parts), min(p[1] for p in parts)
            w, h = max(p[0] for p in parts) - x0 + 8, max(p[1] for p in parts) - y0 + 16
            img = Image.new('RGB', (w, h), TRANSPARENT)
            px = img.load()
            for (dx, dy, page, pr, hf, vf) in parts:
                top, bot = self.pair(page, pr)
                if vf:
                    top, bot = bot, top
                self.draw_tile(px, dx - x0, dy - y0, top, pal, True, hf, vf)
                self.draw_tile(px, dx - x0, dy - y0 + 8, bot, pal, True, hf, vf)
            img.save(self.path('metasprites', f'metasprite_{i:02X}.png'))
            self.upscaled(img, ('metasprites', f'metasprite_{i:02X}.png'))
            imgs.append(img)
        cell = max(max(im.width, im.height) for im in imgs if im) + 4
        sheet = Image.new('RGB', (10 * cell, 10 * (cell + 10)), (40, 40, 40))
        d = ImageDraw.Draw(sheet)
        for i, im in enumerate(imgs):
            x, y = (i % 10) * cell, (i // 10) * (cell + 10)
            d.text((x + 2, y), f'{i:02X}', fill=(255, 255, 255))
            if im:
                sheet.paste(im, (x + 2, y + 10))
        self.save(sheet, 2, 'metasprites', 'metasprites.png', text='all 99 metasprites, id above each')
        self.note(self.path('metasprites', 'metasprite_00.png'), 'one PNG per metasprite (metasprite_XX.png)')
        open(self.path('raw', 'metasprites_bank7.bin'), 'wb').write(self.prg[0x0E000:0x0F0AB])

    def raw_banks(self):
        for b in GFX_BANKS:
            sprite = b in (12, 13)          # sprite banks hold 8x16 characters (top, bottom)
            img = Image.new('L', (128, 128))
            px = img.load()
            for t in range(256):
                tile = decode_tile_4bpp(self.prg, b * BANK_SIZE + t * 32)
                if sprite:
                    pr, half = t // 2, t & 1
                    x0, y0 = (pr % 16) * 8, (pr // 16) * 16 + half * 8
                else:
                    x0, y0 = (t % 16) * 8, (t // 16) * 8
                for y in range(8):
                    for x in range(8):
                        px[x0 + x, y0 + y] = tile[y][x] * 17
            layout = '8x16 characters (top above bottom)' if sprite else '8x8 tiles'
            self.save(img, 1, 'graphics', f'raw_bank{b:02d}.png',
                      text=f'graphics bank {b} as greyscale 4bpp {layout}')
        open(self.path('raw', 'sprite_palette.bin'), 'wb').write(self.prg[SPRITE_PALETTE:SPRITE_PALETTE + 64])

    def sound(self):
        p = self.path('sound', 'sound.txt')
        rom = self.rom_path
        r = subprocess.run([sys.executable, os.path.join(ROOT, 'tools', 'sounddump.py'), '--rom', rom],
                           capture_output=True, text=True)
        open(p, 'w').write(r.stdout if r.returncode == 0 else r.stdout + r.stderr)
        self.note(p, 'music and sound-effect listing (tools/sounddump.py; format in docs/game/sound.md)')

    def readme(self):
        lines = ['# Lonely Island assets', '',
                 'Dumped from your ROM by `tools/dump_assets.py`.  Images are at native resolution'
                 + (f'; `x{self.scale}/` has the same images upscaled {self.scale} times' if self.scale > 1 else '')
                 + '.  Formats are described in',
                 '`docs/game/graphics_data.md` and `docs/game/sound.md`.  Magenta = transparent.', '',
                 '| File | Contents |', '|---|---|']
        seen = set()
        for path, text in self.index:
            if path not in seen:
                seen.add(path)
                lines.append(f'| `{path}` | {text} |')
        open(os.path.join(self.out, 'README.md'), 'w').write('\n'.join(lines) + '\n')


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--rom', default=default_rom_path())
    ap.add_argument('--out', default=os.path.join(ROOT, 'build', 'assets'))
    ap.add_argument('--scale', type=int, default=1,
                    help='also write copies upscaled N times (nearest neighbour) under x<N>/')
    a = ap.parse_args()
    _, prg = load_rom(a.rom)
    d = Dumper(prg, a.out)
    d.scale = a.scale
    d.rom_path = a.rom
    pal_lines = d.screens() + d.runner() + d.sprites()
    p = d.path('palettes', 'palettes.txt')
    open(p, 'w').write('NES colour numbers, pixel values 0-15\n\n' + '\n'.join(pal_lines) + '\n')
    d.note(p, 'every palette as NES colour numbers')
    d.metasprites()
    d.raw_banks()
    d.sound()
    d.readme()
    n = sum(len(f) for _, _, f in os.walk(a.out))
    print(f'{n} files in {os.path.relpath(a.out, ROOT)}/ (see README.md there)')


if __name__ == '__main__':
    main()
