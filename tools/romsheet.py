#!/usr/bin/env python3
"""Render the whole ROM (or a range) as VT03 4bpp tiles, one 8 KiB bank per column block."""
import argparse, os, sys
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from vt03 import load_rom, decode_tile_4bpp, decode_tile_2bpp, default_rom_path

GRAY16 = [(i * 17, i * 17, i * 17) for i in range(16)]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--rom', default=default_rom_path())
    ap.add_argument('--start', type=lambda s: int(s, 0), default=0)
    ap.add_argument('--end', type=lambda s: int(s, 0), default=None)
    ap.add_argument('--bpp', type=int, default=4, choices=(2, 4))
    ap.add_argument('--scale', type=int, default=2)
    ap.add_argument('out')
    a = ap.parse_args()
    _, prg = load_rom(a.rom)
    end = a.end or len(prg)
    tsz = 32 if a.bpp == 4 else 16
    ntiles = (end - a.start) // tsz
    cols = 16
    rows = (ntiles + cols - 1) // cols
    img = Image.new('RGB', (cols * 8, rows * 8))
    px = img.load()
    for t in range(ntiles):
        off = a.start + t * tsz
        tile = decode_tile_4bpp(prg, off) if a.bpp == 4 else decode_tile_2bpp(prg, off)
        tx, ty = (t % cols) * 8, (t // cols) * 8
        for y in range(8):
            for x in range(8):
                v = tile[y][x] * (1 if a.bpp == 4 else 5)
                px[tx + x, ty + y] = GRAY16[v]
    img = img.resize((img.width * a.scale, img.height * a.scale), Image.NEAREST)
    img.save(a.out)


if __name__ == '__main__':
    main()
