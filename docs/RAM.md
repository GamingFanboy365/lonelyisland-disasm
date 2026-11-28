# RAM map

CPU RAM `$0000-$07FF` and work RAM `$6000-$7FFF` (8 KiB, volatile: no battery bit in the
header, and `Reset` clears it). Names match `data/symbols/*.sym`, and `src/ram.inc` is
generated from them. The engine side is described in [`game/engine.md`](game/engine.md).

Confidence: **V** = verified in the emulator (RAM dumps or a trace); **S** = read from the
code (static); **G** = guess. Agents documenting other areas should append rows to the matching
section, or replace a "region" row with detailed rows.

Usage summary: page 0 is engine and sound; `$0100` holds tile buffers and the stack; `$0200` OAM;
`$0300` VRAM queue; `$0400` palette; `$0500` sound; `$0600` game state; `$0700` is unused;
`$6000-$7FFF` holds game tables and save copies.

## Zero page `$00-$FF`

| Addr | Name | Size | Meaning | Conf |
|---|---|---|---|---|
| `$00-$07` | — | 8 | scratch: pointers `($00)`, `($02)`, `($04)` and 16-bit counts `$06/$07` for MemFill, the loaders, DrawMetasprite and others. `$00-$03` are also the raw pad reads | S |
| `$0C` | — | 1 | read by bank 6 (`L06_B19E`); nothing writes it, so it stays 0 | S |
| `$0D` | soft_sp | 1 | stack pointer for the unused SoftStack routines | S |
| `$0E-$0F` | — | 2 | scratch | S |
| `$10-$11` | — | 2 | JumpTableDispatch: return address; WordToDecimal digits `$10-$14` | S |
| `$12-$15` | — | 4 | JumpTableDispatch target (`$12/$13`); GetMapAttrAt arguments (world y `$12/$13`, x `$14/$15`) | S |
| `$16-$17` | — | 2 | scratch (map row/column builders, nametable copy) | S |
| `$18` | ppuctrl_shadow | 1 | -> `$2000` every NMI (`$A8` on the map: NMI, 8x16 sprites, sprite table `$1000`) | V |
| `$19` | ppumask_shadow | 1 | -> `$2001` every NMI | V |
| `$1A` | scroll_x | 1 | -> `$2005` | S |
| `$1B` | scroll_y | 1 | -> `$2005` | S |
| `$1C-$1D` | irq_ppuaddr_hi/lo | 2 | IRQ split: `$2006` values (never set) | S |
| `$1E` | mirroring_shadow | 1 | -> `$4106` every NMI (1 = horizontal) | V |
| `$1F` | irq_scanline | 1 | scanline IRQ latch (`$FF`; IRQ never enabled) | S |
| `$20-$23` | irq_ppuctrl, irq_ppumask, irq_scroll_x, irq_scroll_y | 4 | IRQ split register values (never set) | S |
| `$24` | vt_videoctrl_shadow | 1 | -> `$2010` every NMI (`$0E` on the map) | V |
| `$25` | vt_chrhigh_shadow | 1 | -> `$2018` every NMI | S |
| `$26-$28` | frame_counter | 3 | incremented once per presented frame (not on lag frames) | V |
| `$29-$2B` | — | 3 | cleared every NMI, never read | S |
| `$2C` | vram_queue_read | 1 | consumer index into the `$0300` ring | S |
| `$2D` | vram_queue_write | 1 | producer index into the `$0300` ring | S |
| `$2E-$2F` | — | 2 | used only by six unreferenced helpers (cursor? G) | S |
| `$30` | prg_bank_8000 | 1 | shadow of `$4107` | V |
| `$31` | prg_bank_a000 | 1 | shadow of `$4108` (11 on the map) | V |
| `$32-$33` | — | 2 | unused | S |
| `$34` | pad1_new | 1 | pad 1 buttons newly pressed (A B Sel St U D L R = bits 7-0) | V |
| `$35` | pad2_new | 1 | pad 2 newly pressed (never read) | S |
| `$36` | pad1_held | 1 | pad 1 buttons held | V |
| `$37` | pad2_held | 1 | pad 2 held (never read) | S |
| `$38` | oam_index | 1 | next free byte in the OAM buffer | V |
| `$39` | saved_sp | 1 | S saved during the stack-pull row/column uploads | S |
| `$3A-$3B` | irq_vector | 2 | IRQ handler (`$FCC3`) | V |
| `$3C-$3D` | nmi_vector | 2 | vblank handler (`$FC36`) | V |
| `$3E` | nmi_flags | 1 | bit 7 = frame not ready (NMI skips the uploads); bit 5 = set by the dead DrawObjects | V |
| `$40` | rng_seed | 1 | LCG `x*21+1`, stepped by EndFrame; never read | V |
| `$41-$46` | chr_bank_bg0, bg1, sp0-sp3 | 6 | CHR bank shadows -> `$2016,$2017,$2012-$2015` (map: `00 02 06 07 08 09`) | V |
| `$47` | irq_enable | 1 | scanline IRQ on/off (always 0) | S |
| `$48` | chr_base | 1 | CHR bank offset from boot parameter `$01FE` (0) | S |
| `$49` | boot_param | 1 | from `$01FF`, never used | S |
| `$4A-$57` | screen_* | 14 | current static-screen header (see engine.md §4): `$4A` layout, `$4B` videoctrl, `$4C/$4D` CHR, `$4E/$4F` nametable data, `$50/$51` palette pointer, `$52` screen id, `$53` chrhigh, `$55` nametable select, `$54/$56/$57` unused header bytes | V |
| `$58-$59` | screen_scroll_y/x | 2 | initial scroll for LoadScreen | S |
| `$5C` | scrollmap_id | 1 | scroll map number | S |
| `$5E-$5F` | cam_screen_row/col | 2 | scroll map: camera screen | S |
| `$60-$61` | — | 2 | work copies of `$5E/$5F` for the row/column builders | S |
| `$62-$63` | cam_meta_row/col | 2 | metatile within the screen (0-15) | S |
| `$64-$65` | — | 2 | work copies of `$62/$63` | S |
| `$66-$67` | cam_tile_row/col | 2 | nametable tile row (0-29) and column (0-31) at the camera edge | S |
| `$68-$69` | — | 2 | work copies of `$66/$67` | S |
| `$6E-$7D` | map_height, map_width, … | 16 | scroll map header: `$6E/$6F` size in screens, `$70/$71` height in metatiles, `$72` screen table, `$74` metatiles, `$76` palette, `$78` attribute screens, `$7A` screen flags, `$7C` metatile attributes (pointers) | S |
| `$7E` | scroll_dy | 1 | signed scroll speed y | S |
| `$7F` | scroll_dx | 1 | signed scroll speed x (also read by bank 6) | S |
| `$80` | scroll_allow | 1 | bits 0-3 may scroll R/L/D/U (from screen flags) | S |
| `$81` | scrollmap_bank | 1 | bank of the map data (9) | S |
| `$82-$86` | — | 5 | map videoctrl bits, BG CHR banks `$83/$84`, chrhigh `$85`, `$86` unused | S |
| `$87` | scroll_flags | 1 | `$80` = scroller active; bits 0-3 move pending; bit 4 row / bit 5 column buffer ready for the NMI | S |
| `$88-$89` | row_buf_vram | 2 | PPU address of the row buffer | S |
| `$8A-$8B` | col_buf_vram | 2 | PPU address of the column buffer | S |
| `$8C-$8D` | cam_y | 2 | camera world y (pixels) | S |
| `$8E-$8F` | cam_x | 2 | camera world x (pixels; bank 6 reads it often) | S |
| `$90-$91` | — | 2 | map width in metatiles (map header) | S |
| `$92-$93` | — | 2 | cleared by LoadScrollMapData, never read | S |
| `$94` | scrollmap_attr_bank | 1 | bank for map attribute/collision data (9) | S |
| `$95` | map_wrap | 1 | wrap-around bits 6 (x) and 7 (y); never written | S |
| `$A9` | msprite_y | 1 | DrawMetasprite base y | V |
| `$AB` | msprite_x | 1 | DrawMetasprite base x | S |
| `$AE` | msprite_attr | 1 | attribute XOR (bits 0 and 5) | S |
| `$B3` | msprite_chr | 1 | tile offset (high nibble); sprite-CHR slot count and start for SetSpriteChrBanks | S |
| `$F0-$FD` | — | 14 | sound driver (bank 10) pointers and temporaries | S |

## `$0100-$01FF` (stack page)

| Addr | Name | Size | Meaning | Conf |
|---|---|---|---|---|
| `$0100-$011F` | row_buffer | 32 | one nametable row for FlushRowBuffer (read with `PLA`) | S |
| `$0120-$013F` | col_buffer | 32 | one nametable column for FlushColumnBuffer | S |
| `$0140-$017F` | attr_shadow | 64 | copy of the attribute table of nametable `$2000` | S |
| `$0180-$01BF` | (attr_shadow+$40) | 64 | copy of the second nametable's attribute table | S |
| `$01C0-$01FF` | — | 64 | hardware stack (S is about `$F7` when idle) | V |
| `$01FD-$01FF` | — | 3 | at boot: hand-off parameters read by Init (chrhigh, chr_base, boot_param); always 0 | S |

## `$0200-$02FF` OAM

| Addr | Name | Size | Meaning | Conf |
|---|---|---|---|---|
| `$0200-$02FF` | oam_buffer | 256 | OAM shadow; DMA'd on every presented frame; cleared to Y=`$F8` at the start of each frame | V |

## `$0300-$03FF` VRAM queue

| Addr | Name | Size | Meaning | Conf |
|---|---|---|---|---|
| `$0300-$03FF` | vram_queue | 256 | ring buffer of `[hi][lo][ctl][data…]` records (ctl: bit 7 = +32, bit 6 = +1, bits 5-0 = count−1) | S |

## `$0400-$04FF` palette

| Addr | Name | Size | Meaning | Conf |
|---|---|---|---|---|
| `$0400-$047F` | palette_buf | 128 | VT03 palette in hardware order, VT-DMA'd every presented frame (`$0400` = backdrop; `$0401/$0402` cycle on the map) | V |
| `$0480-$04FF` | palette_buf_hi | 128 | second bytes of the 2-byte source colours (always 0, never uploaded; `$04FF` goes to `$3FFF` on NTSC) | S |

## `$0500-$05FF` sound

| Addr | Name | Size | Meaning | Conf |
|---|---|---|---|---|
| `$0500-$05CC` | — | 205 | sound driver state (bank 10); see the sound documentation | S |
| `$05CD` | sound_request | 1 | `$FF` idle, `$FE` stop all, otherwise the sound number to start (written by banks 6, 11, 14) | S |

## `$0600-$06FF` game state

| Addr | Name | Size | Meaning | Conf |
|---|---|---|---|---|
| `$0600-$06FE` | — | 255 | game-flow variables for the island map and stages (banks 6, 11, 14); cleared with MemFill by `L11_BCA3` and by a loop in `LC6FC`. `$06DC-$06FE` is backed up to `$6C00`. See the game-flow documentation | S |
| `$06FF` | — | 1 | map palette-cycle countdown (32 frames) | V |

## `$0700-$07FF`

| Addr | Name | Size | Meaning | Conf |
|---|---|---|---|---|
| `$0700-$07FF` | — | 256 | unused (cleared at boot, stays 0) | V |

## `$6000-$7FFF` work RAM

| Addr | Name | Size | Meaning | Conf |
|---|---|---|---|---|
| `$6000-$6004` | — | 5 | small table indexed by `$066F` in bank 11, filled from `DDA5D` (code only reached by static analysis) | S |
| `$6020-$61EF` | — | ~464 | object tables for the **unreferenced** DrawObjects (8 objects x many fields) | S |
| `$6060-$6061` | — | 2 | temporary copy of `$06DA/$06DB` while bank 14 re-initialises the game variables (overlaps the dead object tables) | S |
| `$6500-$65FF+` | — | ≤1 KiB | island map event table (copied from ROM by `LD205`, `$06FD` bytes; indexed by map square); MemFill clears 1 KiB from `$6500` | S |
| `$6B00-$6BFF` | — | 256 | backup copy of `$6500` | S |
| `$6C00-$6C22` | — | 35 | backup copy of `$06DC-$06FE` | S |
| `$7C00-$7FFF` | — | 1 KiB | 32x32 attribute grid written only by unreferenced scroll-map helpers | S |
