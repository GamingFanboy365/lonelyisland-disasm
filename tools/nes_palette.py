#!/usr/bin/env python3
"""Measure the emulator's RGB for all 64 NES colours -> data/nes_palette.txt.

    tools/nes_palette.py FURB_CLI

Assembles tools/probe/palprobe.s (cycles the backdrop through $00-$3F), runs it in
furb_cli and samples one pixel per colour.  The table is used by the graphics
converter for colour distances and PNG output.
"""
import os, subprocess, sys, tempfile
from PIL import Image
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def main():
    fb = sys.argv[1]
    d = tempfile.mkdtemp()
    pr = os.path.join(ROOT, 'tools', 'probe')
    subprocess.check_call(['ca65', '-o', os.path.join(d, 'p.o'), os.path.join(pr, 'palprobe.s')])
    subprocess.check_call(['ld65', '-C', os.path.join(pr, 'nrom.cfg'), '-o', os.path.join(d, 'p.nes'), os.path.join(d, 'p.o')])
    # colour N is shown from NMI 4N on; dump frame 4N+2 (well inside)
    frames = [4 * n + 6 for n in range(64)]
    subprocess.check_call([fb, os.path.join(d, 'p.nes'), '--frames', str(frames[-1] + 1), '--no-save', '--quiet',
                           '--dump', ','.join(map(str, frames)), '--out', os.path.join(d, 's')])
    rows = []
    for n, f in enumerate(frames):
        im = Image.open(os.path.join(d, 's_f%04d.ppm' % f)).convert('RGB')
        idx = open(os.path.join(d, 's_f%04d.idx' % f), 'rb').read()
        v = idx[(120 * 256 + 128) * 2] & 0x3F
        rows.append((v, im.getpixel((128, 120))))
    got = dict(rows)
    missing = [n for n in range(64) if n not in got]
    if missing:
        raise SystemExit('missing colours %s' % missing)
    os.makedirs(os.path.join(ROOT, 'data'), exist_ok=True)
    with open(os.path.join(ROOT, 'data', 'nes_palette.txt'), 'w') as f:
        f.write('# NES colour -> sRGB as rendered by Furbtendulator (NTSC, default settings)\n')
        for n in range(64):
            f.write('%02X %02X%02X%02X\n' % ((n,) + got[n]))
    print('wrote data/nes_palette.txt')


if __name__ == '__main__':
    main()
