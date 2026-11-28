#!/usr/bin/env python3
"""Check that the NES port plays exactly like the original.

    tools/port_check.py FURB_CLI

Runs every win script from docs/game/gameflow.md (§6) on the original ROM and on
build/lonely_island_nes.nes and compares the game state every 100 frames.

Start-up timing differs slightly between the two (the power-on wait for the PPU ends a
frame earlier or later depending on how long vblank work takes), so the port's
start-up offset is measured first (from the frame counter) and the port's input
script is shifted by it.  Compared: all CPU RAM except scratch ($00-$0F), the stack
page and engine buffers ($0100-$03FF: attribute shadow, OAM, VRAM queue -- which hold
converted graphics data in the port), the palette ($0400-$04FF) and page $07 (port
variables).
"""
import os, re, subprocess, sys, tempfile
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SKIP = set(range(0x00, 0x10)) | set(range(0x100, 0x500)) | set(range(0x700, 0x800))


def scripts():
    doc = open(os.path.join(ROOT, 'docs', 'game', 'gameflow.md')).read()
    nav = dict(re.findall(r'\| (\w+) \(\d\) \| `([^`]+)`', doc))
    out = {}
    for g in nav:
        i = doc.find(f'* **{g}** (win at')
        if i < 0:
            continue
        m = re.search(r'\):\s*`([^`]+)`', doc[i:], re.S)
        out[g] = nav[g] + ';' + m.group(1).strip()
    return out


def shift(script, k):
    def sh(m):
        a = int(m.group(1)) + k
        return str(a) + (f'-{int(m.group(2)) + k}' if m.group(2) else '')
    return ';'.join(re.sub(r'^(\d+)(?:-(\d+))?', sh, it) for it in script.split(';'))


def run(fb, rom, frames, dumps, script, prefix):
    subprocess.check_call([fb, rom, '--frames', str(frames), '--dump', ','.join(map(str, dumps)),
                           '--out', prefix, '--no-save', '--quiet'] + (['--input', script] if script else []))


def ram(prefix, f):
    return open(f'{prefix}_f{f:04d}.ram', 'rb').read()[:0x800]


def main():
    fb = sys.argv[1]
    orig = os.path.join(ROOT, 'rom', 'Lonely_Island.nes')
    port = os.path.join(ROOT, 'build', 'lonely_island_nes.nes')
    d = tempfile.mkdtemp()
    # start-up offset: frames by which the port's frame counter lags at frame 200
    run(fb, orig, 201, [200], None, os.path.join(d, 'o0'))
    run(fb, port, 201, [200], None, os.path.join(d, 'p0'))
    k = (ram(os.path.join(d, 'o0'), 200)[0x26] - ram(os.path.join(d, 'p0'), 200)[0x26]) & 0xFF
    if k > 8:
        k -= 256
    print(f'port start-up offset: {k:+d} frame(s)')
    ok = True
    for g, s in scripts().items():
        frames = list(range(100, 3400, 100))
        run(fb, orig, 3401, frames, s, os.path.join(d, 'o_' + g))
        run(fb, port, 3401 + max(k, 0), [f + k for f in frames], shift(s, k), os.path.join(d, 'p_' + g))
        bad = [(f, sum(1 for i in range(0x800) if i not in SKIP
                       and ram(os.path.join(d, 'o_' + g), f)[i] != ram(os.path.join(d, 'p_' + g), f + k)[i]))
               for f in frames]
        bad = [(f, n) for f, n in bad if n]
        ok &= not bad
        print(f'{g:7s} ' + ('identical game state at all %d samples' % len(frames) if not bad
                            else f'DIFFERS from frame {bad[0][0]} ({bad[0][1]} bytes)'))
    sys.exit(0 if ok else 1)


if __name__ == '__main__':
    main()
