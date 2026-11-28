#!/usr/bin/env python3
"""List Lonely Island's sound data (bank 10): request table, sound headers and a
decoded listing of every channel stream.  Format reference: docs/game/sound.md.

    tools/sounddump.py [--rom rom/Lonely_Island.nes] [--sound ID ...] [--envelopes]
"""
import argparse, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from vt03 import load_rom, default_rom_path

BANK = 10
REQUEST_TABLE, HEADER_TABLE, ENV_TABLE = 0x8FF9, 0x9029, 0x8DA2
NOTES = ['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B']
EXT = {0xE6: 'set unit', 0xE7: 'set envelope', 0xE8: 'set release byte', 0xE9: 'duty / release mode',
       0xEA: 'transpose', 0xEB: 'vibrato', 0xEC: 'echo', 0xED: 'detune', 0xEE: 'speed divider (no effect)',
       0xEF: 'detune'}


class Bank:
    def __init__(self, prg):
        self.p = prg[BANK * 0x2000:(BANK + 1) * 0x2000]

    def b(self, a):
        return self.p[a - 0x8000]

    def w(self, a):
        return self.b(a) | self.b(a + 1) << 8


def flow(k, a, b, out):
    """$FB-$FF, shared by both formats.  Returns (new address, stop)."""
    s = f'${a:04X}: '
    if b == 0xFB:
        out.append(s + 'FB           loop start'); return a + 1, False
    if b == 0xFC:
        out.append(s + 'FC           clear call flag'); return a + 1, False
    if b == 0xFD:
        out.append(s + f'FD {k.b(a+1):02X} {k.b(a+2):02X}     call ${k.w(a+1):04X} (a $FD inside a call returns)')
        return a + 3, False
    if b == 0xFE:
        n = k.b(a + 1)
        if n == 0xFF:
            out.append(s + f'FE FF {k.b(a+2):02X} {k.b(a+3):02X}  jump ${k.w(a+2):04X}'); return a + 4, True
        out.append(s + f'FE {n:02X}        play loop {n} times in all'); return a + 2, False
    out.append(s + 'FF           end'); return a + 1, True


def music(k, a, ch):
    out, stop = [], False
    while not stop:
        b, s = k.b(a), f'${a:04X}: '
        if b < 0xC0:
            out.append(s + f'{b:02X}           {NOTES[b >> 4]:2} x{(b & 15) + 1}'); a += 1
        elif b < 0xD0:
            out.append(s + f'{b:02X}           rest x{(b & 15) + 1}'); a += 1
        elif b < 0xE0 and ch == 2:
            out.append(s + f'{b:02X} {k.b(a+1):02X}        unit {b & 15}, triangle length ${k.b(a+1):02X}'); a += 2
        elif b < 0xE0:
            x, y, z = k.b(a + 1), k.b(a + 2), k.b(a + 3)
            env = 'linear decay' if y & 0x80 else f'envelope ${y & 0x3F:02X}'
            out.append(s + f'{b:02X} {x:02X} {y:02X} {z:02X}  unit {b & 15}, ctrl ${x & 0xF0:02X}, vol/atten {x & 15}, '
                       f'{env}, release at {z & 15}/16, decay every {z >> 4}'); a += 4
        elif b < 0xE6:
            out.append(s + f'{b:02X}           octave {b & 15}'); a += 1
        elif b < 0xF0:
            if b == 0xEB and k.b(a + 1):
                out.append(s + f'EB {k.b(a+1):02X} {k.b(a+2):02X}     vibrato shape ${k.b(a+1) - 0x50:02X}, '
                           f'delay {k.b(a+2) >> 4}, depth {k.b(a+2) & 15}'); a += 3
            else:
                out.append(s + f'{b:02X} {k.b(a+1):02X}        {EXT[b]} ${k.b(a+1):02X}'); a += 2
        elif b < 0xFB:
            out.append(s + f'{b:02X}           attenuation {b & 15}'); a += 1
        else:
            a, stop = flow(k, a, b, out)
    return out, a


def raw(k, a, ch):
    out, stop = [], False
    while not stop:
        b, s = k.b(a), f'${a:04X}: '
        if b >= 0xFB:
            a, stop = flow(k, a, b, out); continue
        if b & 0xF0 == 0 and b & 15:
            if ch == 5:
                if k.b(a + 1) == 0:
                    out.append(s + f'{b:02X} 00        {b & 15} frames per step'); a += 2
                else:
                    out.append(s + f'{b:02X}           {b & 15} frames per step'); a += 1
            else:
                x, y = k.b(a + 1), k.b(a + 2)
                sw = 'off' if y == 0x88 else f'${y:02X}'
                out.append(s + f'{b:02X} {x:02X} {y:02X}     {b & 15} frames per step, ctrl ${x:02X}, sweep {sw}'); a += 3
            continue
        if ch == 5:
            if b == 0x10:
                a += 1; b = k.b(a)
            out.append(s + f'{b:02X}           vol {b >> 4:2}, noise period {b & 15}'); a += 1
        elif b == 0:
            out.append(s + '00           vol 0, period 0'); a += 1
        else:
            out.append(s + f'{b:02X} {k.b(a+1):02X}        vol {b >> 4:2}, period ${(b & 15) << 8 | k.b(a+1):03X}'); a += 2
    return out, a


def header(k, sid):
    ptr = k.w(HEADER_TABLE + 2 * sid)
    if not 0x8000 <= ptr < 0xA000:
        return ptr, None
    n = k.b(ptr) + 1
    chans = [(k.b(ptr + 1 + 3 * i), k.w(ptr + 2 + 3 * i)) for i in range(n)]
    return ptr, chans if all(c < 6 for c, _ in chans) else None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--rom', default=default_rom_path())
    ap.add_argument('--sound', type=lambda s: int(s, 0), nargs='*')
    ap.add_argument('--envelopes', action='store_true')
    a = ap.parse_args()
    k = Bank(load_rom(a.rom)[1])
    if a.envelopes:
        for i in range(49):
            p = k.w(ENV_TABLE + 2 * i); q, seq = p, []
            while len(seq) < 24:
                seq.append(k.b(q)); q += 1
                if seq[-1] == 0xFF: break
                if seq[-1] == 0xFE: seq.append(k.b(q)); q += 1
            print(f'{i:02X} ${p:04X}: ' + ' '.join(f'{x:02X}' for x in seq))
        return
    if a.sound is None:
        print('Requests (sound_request -> sound id), table $8FF9:')
        for r in range(48):
            print(f'  ${r:02X}->${k.b(REQUEST_TABLE + r):02X}', end='\n' if r % 8 == 7 else '')
        print('Headers, table $9029:')
        for sid in range(0x37):
            ptr, ch = header(k, sid)
            desc = ', '.join(f'ch{c} ${q:04X}' for c, q in ch) if ch else 'no valid header'
            print(f'  sound ${sid:02X}: ${ptr:04X}  {desc}')
        sounds = [s for s in range(0x37) if header(k, s)[1]]
    else:
        sounds = a.sound
    for sid in sounds:
        ptr, ch = header(k, sid)
        if not ch:
            continue
        print(f'\n=== sound ${sid:02X}, header ${ptr:04X} ===')
        for c, q in ch:
            fmt = raw if c == 4 or k.b(q) < 0x10 else music
            print(f'-- channel {c}, ${q:04X}, {"raw" if fmt is raw else "music"} format')
            out, _ = fmt(k, q, c)
            print('\n'.join(out))


if __name__ == '__main__':
    main()
