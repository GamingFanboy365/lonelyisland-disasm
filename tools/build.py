#!/usr/bin/env python3
"""Assemble the disassembly and verify it against your ROM.

    tools/build.py            -> build/lonely_island.nes        (byte-identical to the original)
                                 build/lonely_island_plain.nes  (opcodes descrambled, submapper 0)
                                 build/lonely_island_descrambled.ips (original -> plain)

Steps: extract graphics -> ca65 (with listing) -> ld65 -> re-scramble every opcode
byte found in the listing -> compare SHA-1 with rom/Lonely_Island.nes.
"""
import hashlib, os, subprocess, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from vt03 import swap56, BANK_SIZE, HEADER_SIZE, default_rom_path
from opcodes import MNEMONICS

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
B = os.path.join(ROOT, 'build')
MN = {m.lower() for m in MNEMONICS}


def run(*cmd):
    r = subprocess.run(cmd, cwd=os.path.join(ROOT, 'src'))
    if r.returncode:
        sys.exit(r.returncode)


def opcode_offsets(listing):
    """ROM offsets of every instruction's opcode byte, from a ca65 listing."""
    seg = None
    offs = []
    for line in open(listing, errors='replace'):
        if len(line) < 11 or line[6] not in 'r ':
            continue
        src = line[24:].split(';')[0].strip()
        if not src:
            continue
        low = src.lower()
        if low.startswith('.segment'):
            name = src.split('"')[1]
            seg = int(name[4:]) if name.startswith('BANK') else None
            continue
        while ':' in src.split()[0] if src.split() else False:
            src = src.split(':', 1)[1].strip()
            if not src:
                break
        tok = src.split()[0].lower() if src.split() else ''
        if tok in MN and seg is not None:
            addr = int(line[0:6], 16)
            if line[11:13].strip() == '':
                continue        # listed but not assembled (the other branch of an .if)
            offs.append(seg * BANK_SIZE + addr)
    return offs


def main():
    os.makedirs(B, exist_ok=True)
    run(sys.executable, os.path.join(ROOT, 'tools', 'extract.py'))
    run('ca65', '-l', os.path.join(B, 'main.lst'), '-o', os.path.join(B, 'main.o'), 'main.s')
    plain = os.path.join(B, 'lonely_island_plain.nes')
    run('ld65', '-C', 'lonely_island.cfg', '-o', plain, os.path.join(B, 'main.o'))
    data = bytearray(open(plain, 'rb').read())
    offs = opcode_offsets(os.path.join(B, 'main.lst'))
    scr = bytearray(data)
    for o in offs:
        scr[HEADER_SIZE + o] = swap56(scr[HEADER_SIZE + o])
    # plain build: submapper 0 = no opcode scrambling
    data[8] &= 0x0F
    open(plain, 'wb').write(data)
    out = os.path.join(B, 'lonely_island.nes')
    open(out, 'wb').write(scr)
    with open(os.path.join(B, 'opcodes.txt'), 'w') as f:
        f.write('\n'.join('%05X' % o for o in offs) + '\n')
    h = hashlib.sha1(scr).hexdigest()
    print(f'{len(offs)} opcodes re-scrambled; build/lonely_island.nes sha1 {h}')
    rom = default_rom_path()
    if os.path.exists(rom):
        ref = open(rom, 'rb').read()
        if ref == bytes(scr):
            print('OK: matches', os.path.relpath(rom, ROOT))
            import ips
            patch = ips.make(ref, open(plain, 'rb').read())
            open(os.path.join(B, 'lonely_island_descrambled.ips'), 'wb').write(patch)
            print(f'build/lonely_island_descrambled.ips: {len(patch)} bytes (stage 1 of the NES conversion)')
        else:
            diff = [i for i in range(min(len(ref), len(scr))) if ref[i] != scr[i]]
            print(f'MISMATCH: {len(diff)} bytes differ, first at file offset ${diff[0] if diff else -1:X}')
            sys.exit(1)


if __name__ == '__main__':
    main()
