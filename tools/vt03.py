"""Shared helpers for the Lonely Island (VT03 / OneBus, NES 2.0 mapper 256.15) disassembly.

Hardware notes (see docs/VT03.md for the full description and how it was verified):

* PRG: 128 KiB = 16 banks of 8 KiB.  $410B = $0A selects PS=2 (16-bank window).
  $8000 <- $4107, $A000 <- $4108, $C000 <- bank $0E (PQ2EN=0), $E000 <- bank $0F.
  ($4105 bit 6, COMR6, would swap $8000/$C000 -- the game never sets it.)
* Opcode scrambling (submapper 15, "Jungletac"): every *opcode* byte fetched by
  the CPU has bits 5 and 6 swapped.  Operands and data are plain.  Writing $4169
  with bit 0 set would turn the scrambling off; this game never does.  (Not encryption in any
  cryptographic sense: a fixed bit swap, no key.)
* CHR is fetched from the same 128 KiB ROM.  In 4bpp mode ($2010 BK16EN/SP16EN)
  a tile is 32 bytes: a normal 16-byte NES tile holding bit planes 0/1, followed
  by a second 16-byte NES tile holding planes 2/3.  Pixel value =
  p0 | p1<<1 | p2<<2 | p3<<3, and its palette RAM address is
  (p0|p1<<1) | attr<<2 | sprite<<4 | (p2|p3<<1)<<5.
"""
import os

HEADER_SIZE = 16
BANK_SIZE = 0x2000
NUM_BANKS = 16


def swap56(b):
    """Opcode (de)scrambler: swap bits 5 and 6.  It is its own inverse."""
    return (b & 0x9F) | ((b & 0x40) >> 1) | ((b & 0x20) << 1)


def load_rom(path):
    data = open(path, 'rb').read()
    if data[:4] != b'NES\x1a':
        raise SystemExit(f'{path}: not an iNES file')
    return data[:HEADER_SIZE], data[HEADER_SIZE:]


def default_rom_path():
    here = os.path.dirname(os.path.abspath(__file__))
    return os.path.join(os.path.dirname(here), 'rom', 'Lonely_Island.nes')


class BankState:
    """Tracks the OneBus PRG banking registers to map CPU addresses to ROM offsets."""

    def __init__(self):
        self.reg = {0x4100: 0, 0x4105: 0, 0x4107: 0, 0x4108: 1, 0x4109: 0xFE,
                    0x410A: 0, 0x410B: 0}
        self.scrambled = True

    def write(self, addr, val):
        if addr in self.reg:
            self.reg[addr] = val
        elif addr == 0x4169:
            self.scrambled = not (val & 1)
        elif 0x8000 <= addr <= 0x9FFF and not (self.reg[0x410B] & 0x08):
            # MMC3-compatible registers (only when FWEN is clear)
            if addr & 1 == 0:
                self.reg[0x4105] = val & ~0x20
            else:
                p = self.reg[0x4105] & 7
                if p >= 6:
                    self.reg[0x4101 + p] = val

    def banks(self):
        """8 KiB ROM bank in each CPU window $8000/$A000/$C000/$E000.

        Model (docs/VT03.md section 3): $410B bits 0-2 (PS) give the size of the
        bank window the 8-bit bank registers address -- 64 >> PS banks, all 256 when
        PS = 7.  The bank numbers above that come from the outer-bank bits ($410A and
        $4100 bits 4-7).  $C000 holds $4109 if $410B bit 6 is set, else the window's
        second-to-last bank; $E000 always holds its last bank; $4105 bit 6 swaps
        $8000 and $C000.
        """
        ps = self.reg[0x410B] & 7
        window = 256 if ps == 7 else 64 >> ps
        outer = (self.reg[0x4100] >> 4) << 8 | self.reg[0x410A]
        outer -= outer % window                     # keep only the bits above the window

        def pick(n):
            return (outer + n % window) % NUM_BANKS

        c000 = self.reg[0x4109] if self.reg[0x410B] & 0x40 else window - 2
        b = [pick(self.reg[0x4107]), pick(self.reg[0x4108]), pick(c000), pick(window - 1)]
        if self.reg[0x4105] & 0x40:
            b[0], b[2] = b[2], b[0]
        return b

    def rom_offset(self, cpu_addr):
        if cpu_addr < 0x8000:
            return None
        bank = self.banks()[(cpu_addr - 0x8000) >> 13]
        return bank * BANK_SIZE + (cpu_addr & 0x1FFF)


# ---------------------------------------------------------------- tiles

def decode_tile_2bpp(buf, off):
    """16-byte NES tile -> 8x8 list of 0..3."""
    rows = []
    for y in range(8):
        lo, hi = buf[off + y], buf[off + 8 + y]
        rows.append([((lo >> (7 - x)) & 1) | (((hi >> (7 - x)) & 1) << 1) for x in range(8)])
    return rows


def decode_tile_4bpp(buf, off):
    """32-byte VT03 tile -> 8x8 list of 0..15."""
    a = decode_tile_2bpp(buf, off)
    b = decode_tile_2bpp(buf, off + 16)
    return [[a[y][x] | (b[y][x] << 2) for x in range(8)] for y in range(8)]


def encode_tile_2bpp(pix):
    out = bytearray(16)
    for y in range(8):
        lo = hi = 0
        for x in range(8):
            v = pix[y][x]
            lo |= (v & 1) << (7 - x)
            hi |= ((v >> 1) & 1) << (7 - x)
        out[y], out[8 + y] = lo, hi
    return bytes(out)


def pal_addr(pixel4, attr, sprite=False):
    """Palette RAM address ($3F00+n) used by a 4bpp pixel value with a given attribute."""
    return (pixel4 & 3) | (attr & 3) << 2 | (0x10 if sprite else 0) | (pixel4 >> 2) << 5


def subpalette(palram, attr, sprite=False):
    """The 16 NES colour indices a 4bpp tile sees with attribute `attr`."""
    return [palram[pal_addr(v, attr, sprite)] & 0x3F for v in range(16)]
