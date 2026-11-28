#!/usr/bin/env python3
"""Extract the graphics banks from your ROM into build/gfx/ (needed by the build).

The repository holds no ROM data for graphics: the 4bpp tile banks are copied out
of rom/Lonely_Island.nes at build time.  Also writes a greyscale PNG per bank
for browsing (see tools/gfx.py for palette-correct sheets).
"""
import argparse, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from vt03 import load_rom, default_rom_path, BANK_SIZE

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def gfx_banks():
    out = []
    for line in open(os.path.join(ROOT, 'src', 'banks.txt')):
        n, kind = line.split(None, 1)
        if kind.startswith('graphics'):
            out.append(int(n))
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--rom', default=default_rom_path())
    a = ap.parse_args()
    _, prg = load_rom(a.rom)
    d = os.path.join(ROOT, 'build', 'gfx')
    os.makedirs(d, exist_ok=True)
    for b in gfx_banks():
        open(os.path.join(d, f'bank{b:02d}.bin'), 'wb').write(prg[b * BANK_SIZE:(b + 1) * BANK_SIZE])
    # whole PRG, for graphics regions inside code/data banks (.incbin slices)
    open(os.path.join(d, 'prg.bin'), 'wb').write(prg)
    print('extracted graphics banks', gfx_banks())


if __name__ == '__main__':
    main()
