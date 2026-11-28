#!/usr/bin/env python3
"""Read emulator savestates (.sav, the "NSS" format written by Nintendulator-family
emulators such as Furbtendulator) of a OneBus
game, and render the picture the VT03 PPU would show -- in Python, so the 4bpp
graphics can be studied and converted.

Only what the renderer needs is decoded: CPU RAM, PPU VRAM/OAM/palette/registers,
and the OneBus mapper's $2000-$20FF / $4100-$41FF register files.

Rendering here is "whole frame at one moment": it uses the scroll and CHR banks in
the state, so mid-frame raster effects (split status bars) are not reproduced.
`render()` returns raw palette-RAM indices so results can be compared exactly with
furb_cli's .idx dumps.
"""
import struct, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from vt03 import load_rom, default_rom_path

class State:
    def __init__(self, path):
        d = open(path, 'rb').read()
        if d[:4] != b'NSS\x1a':
            raise ValueError('not a Nintendulator savestate')
        self.chunks = {}
        i = 16
        while i + 8 <= len(d):
            tag = d[i:i + 4].decode('latin1')
            n = struct.unpack('<I', d[i + 4:i + 8])[0]
            self.chunks[tag] = d[i + 8:i + 8 + n]
            i += 8 + n
        p = self.chunks['PPUS']
        self.vram = p[0:0x1000]
        self.oam = p[0x1000:0x1100]
        pal = bytearray(p[0x1100:0x1120])
        self.ppuctrl, self.ppumask = p[0x1120], p[0x1121]
        self.fine_x = p[0x1124]
        self.t = p[0x1128] | p[0x1129] << 8          # loopy "t" (scroll latch)
        pal += p[-0xE1:-1]                           # OneBus: palette $20-$FF, then $2010
        self.palette = bytes(pal)
        m = self.chunks['MAPR']
        self.r20 = m[0:256]
        self.r41 = m[256:512]
        self.cpu_ram = self.chunks['CPUS'][:0x800]


class Renderer:
    """VT03 picture generation, written from the hardware description in docs/VT03.md
    and checked against the emulator's output by measurement (0 pixels differ).

    CHR model used here:
      * The PPU pattern space $0000-$1FFF is 8 slots of 1 KiB.  Slots 0/1 come from
        $2016 (value with bit 0 cleared / set), 2/3 from $2017 likewise, 4-7 from
        $2012-$2015.  $4105 bit 7 exchanges the two halves.
      * A fetch's "2bpp address" is  slot_value * 1 KiB + (pattern address mod 1 KiB).
        In an extended mode (SPEXTEN for sprites, BKEXTEN for the background) the slot
        value counts 8 KiB units and a page 0-7 (sprite attribute bits 2-4 / BG
        attribute) selects the 1 KiB inside it.
      * 2bpp fetch: the ROM byte at the 2bpp address.  4bpp fetch: the tile whose
        2bpp address is T lives at ROM 2*T (32 bytes): planes 0/1 at +0/+8,
        planes 2/3 at +16/+24 (plus the row).
      * Addresses wrap at the ROM size.
    The CHR high-address/mask registers ($2018 bits 4-6, $201A, $4100 low nibble) add
    further high bits; Lonely Island leaves them at 0, and this renderer refuses states
    where they are not (rather than guess).
    """

    def __init__(self, prg):
        self.prg = prg
        self.size = len(prg)

    @staticmethod
    def check_supported(st):
        if st.r20[0x18] & 0x70 or st.r20[0x1A] or st.r41[0x00] & 0x0F:
            raise NotImplementedError('CHR high-address/mask registers in use; not modelled')

    @staticmethod
    def slot_values(st):
        r = st.r20
        slots = [r[0x16] & 0xFE, r[0x16] | 1, r[0x17] & 0xFE, r[0x17] | 1,
                 r[0x12], r[0x13], r[0x14], r[0x15]]
        if st.r41[0x05] & 0x80:
            slots = slots[4:] + slots[:4]
        return slots

    def chr_address(self, slots, pattern_addr, extended, page=0):
        """2bpp-space address of a pattern fetch."""
        v = slots[(pattern_addr >> 10) & 7]
        kib = v * 8 + page if extended else v
        return kib * 1024 + (pattern_addr & 0x3FF)

    def fetch_row(self, addr, four_bpp):
        """8 pixel values of the tile row whose plane-0 byte has 2bpp address `addr`."""
        row = addr & 7
        if four_bpp:
            base = 2 * (addr & ~0xF) + row
            offs = (0, 8, 16, 24)
        else:
            base = (addr & ~0xF) + row
            offs = (0, 8)
        planes = [self.prg[(base + o) % self.size] for o in offs] + [0, 0]
        return [sum(((planes[k] >> (7 - x)) & 1) << k for k in range(4)) for x in range(8)]

    @staticmethod
    def tc_index(pix, attr, sprite):
        """4bpp pixel + attribute -> palette RAM address (the PPU's 'TC' value)."""
        tc = (pix & 3) | (attr & 3) << 2 | (pix >> 2) << 5 | (0x10 if sprite else 0)
        return tc if tc & 0x63 else 0

    def render(self, st, scroll=None, show_bg=True, show_sprites=True):
        """Return (w=256, h=240, list of palette RAM addresses per pixel, list of (x,y,info))."""
        vc = st.r20[0x10]
        bk16, sp16, spext, bkext = bool(vc & 2), bool(vc & 4), bool(vc & 8), bool(vc & 0x10)
        ctrl = st.ppuctrl
        self.check_supported(st)
        slots = self.slot_values(st)
        hv = st.r41[0x06] & 1
        if scroll is None:
            t = st.t
            sx = (t & 0x1F) << 3 | st.fine_x | ((t >> 10) & 1) << 8
            sy = ((t >> 5) & 0x1F) << 3 | (t >> 12) & 7 | ((t >> 11) & 1) * 240
        else:
            sx, sy = scroll
        out = [0] * (256 * 240)
        bg_opaque = [False] * (256 * 240)
        info = {}
        if show_bg and st.ppumask & 0x08:
            for y in range(240):
                py = (y + sy) % 480
                for x in range(256):
                    px = (x + sx) % 512
                    nt = (px >> 8) | (py // 240) << 1
                    nt = (nt >> 1) if hv else (nt & 1)
                    if st.r41[0x06] & 2:
                        nt = 0
                    base = nt * 0x400
                    cy, cx = (py % 240) >> 3, (px & 0xFF) >> 3
                    tile = st.vram[base + cy * 32 + cx]
                    a = st.vram[base + 0x3C0 + (cy >> 2) * 8 + (cx >> 2)]
                    attr = (a >> (((cy & 2) << 1) | (cx & 2))) & 3
                    pat = (ctrl & 0x10) << 8 | tile << 4 | (py % 240) & 7
                    page = 0
                    if bkext:                 # attribute selects a CHR page, not a palette
                        page, attr = attr, 0
                    row = self.fetch_row(self.chr_address(slots, pat, bkext, page), bk16)
                    pix = row[px & 7]
                    tc = self.tc_index(pix, attr, False)
                    out[y * 256 + x] = tc
                    bg_opaque[y * 256 + x] = bool(tc & 0x63)
        if show_sprites and st.ppumask & 0x10:
            tall = bool(ctrl & 0x20)
            h = 16 if tall else 8
            drawn = [False] * (256 * 240)
            for s in range(64):
                sy0, tile, at, sx0 = st.oam[s * 4:s * 4 + 4]
                for r in range(h):
                    y = sy0 + 1 + r
                    if y >= 240:
                        continue
                    rr = (h - 1 - r) if at & 0x80 else r
                    if tall:
                        pat = (tile & 0xFE) << 4 | (tile & 1) << 12 | (rr & 7) | (rr & 8) << 1
                    else:
                        pat = tile << 4 | rr | (ctrl & 0x08) << 9
                    page = (at >> 2) & 7 if spext else 0
                    row = self.fetch_row(self.chr_address(slots, pat, spext, page), sp16)
                    if at & 0x40:
                        row = row[::-1]
                    for c in range(8):
                        x = sx0 + c
                        if x >= 256 or drawn[y * 256 + x]:
                            continue
                        tc = self.tc_index(row[c], at & 3, True)
                        if not tc & 0x63:
                            continue
                        drawn[y * 256 + x] = True
                        if at & 0x20 and bg_opaque[y * 256 + x]:
                            continue
                        out[y * 256 + x] = tc
        return out

    @staticmethod
    def colours(st, tcs):
        return [st.palette[tc] & 0x3F for tc in tcs]


if __name__ == '__main__':
    st = State(sys.argv[1])
    _, prg = load_rom(sys.argv[2] if len(sys.argv) > 2 else default_rom_path())
    r = Renderer(prg)
    tcs = r.render(st)
    print('rendered; distinct palette addresses:', len(set(tcs)))
