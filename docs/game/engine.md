# The engine in the fixed banks (14 and 15)

This is a guide to the run-time "engine" of Lonely Island: the code in the fixed banks
14 (`$C000-$DFFF`, ROM `$1C000-$1DFFF`) and 15 (`$E000-$FFFF`, ROM `$1E000-$1FFFF`).
It covers start-up, the frame loop and its handshake with the NMI, interrupts, the PPU upload
paths (VRAM queue, row/column buffers, palette DMA, OAM DMA), controllers, sprites
and metasprites, the two background loaders (static screens and the scrolling map engine),
banking and call conventions, and the small helper library.

Game-flow logic (most of bank 14, banks 6 and 11), the sound driver (bank 10) and the
graphics and map data formats are documented by other files. They are mentioned here only where
the engine calls into them.

Names are the ones in `data/symbols/engine.sym`. RAM variables are listed in
[`../RAM.md`](../RAM.md). Addresses are CPU addresses, and ROM offsets are given where they help.
**Confidence:** "verified" means it was checked in the emulator (`furb_cli` RAM dumps or a
trace). "Static" means it was read from the code. "Guess" is marked as a guess.

---

## 1. Start-up

```
Reset ($FFD4)  ->  Init ($FB41)  ->  MainLoop ($FBEC)  ->  GameLoop ($C5D0, never returns)
```

**`Reset`** (`$FFD4`, ROM `$1FFD4`)
1. `SEI`, `$2000 = $2001 = 0`.
2. Clears **pages `$7F` down to `$60` and `$07` down to `$00`**, which is all of work RAM
   `$6000-$7FFF` and internal RAM `$0000-$07FF`, page 1 included. It uses `($00),y`
   with the pointer kept in `$00/$01`.
3. `$410B = $0A`: PRG window size 128 KiB, FWEN set (see VT03.md §3). This is the only
   banking-mode write in the game.
4. `JMP Init`.

**`Init`** (`$FB41`)
1. `CLD`, `SEI`, `S = $FF`, PPU off, scroll 0, `$4103` (scanline IRQ off).
2. Waits for 2 vblanks by polling `$2002`.
3. `$4017 = $C0`: APU frame IRQ off.
4. Fills all 256 palette entries with `$3F`, starting at `$3F00`.
5. Clears VRAM `$2000-$2FFF`, which is all four nametables (16 x 256 bytes).
6. Clears RAM `$00-$FF` and `$0200-$07FF`. **Page 1 is not cleared here.**
7. Reads three boot parameters from the top of the stack page:
   `$01FD -> vt_chrhigh_shadow`, `$01FE -> chr_base ($48)`, `$01FF -> boot_param ($49)`.
   Reset has just zeroed page 1, so all three are 0 in this ROM. The likely reason for this
   code is in "Unused / curiosities" (multicart launcher).
8. `$4015 = 0`: sound channels off.
9. Installs the vectors: `nmi_vector ($3C) = $FC36` (`VblankDefault`),
   `irq_vector ($3A) = $FCC3` (`IrqRasterSplit`).
10. `irq_enable ($47) = 0`, `irq_scanline ($1F) = $FF`.
11. `$2000 = $80` (NMI on), `$2001 = $1E`, `CLI`. Execution then falls into `MainLoop`.

**`MainLoop`** (`$FBEC`) runs only once, although the name suggests a loop.
1. `nmi_flags = $80`, `ppuctrl_shadow = $88`, `ppumask_shadow = 0`.
2. `sound_request ($05CD) = $FE` (stop all sound).
3. `JSR HideAllSprites`.
4. `JSR GameLoop`. GameLoop ends in `JMP GameLoop` and never returns.
5. Unreachable: clear the frame gate, `WaitForVblank`, `JMP MainLoop`.

**`GameLoop`** (`$C5D0`, bank 14, ROM `$1C5D0`; the seed `.sym` had it at `$185D0`, now fixed)
1. `LDA $5000`, value discarded (see curiosities).
2. `vt_videoctrl_shadow = $08` (SPEXTEN), `mirroring_shadow = 1` (horizontal), `SetSprites8x16`.
3. `prg_bank_a000 = 11`.
4. `JSR LC5F2` (initialise the game variables in `$06xx`), `JSR LD205` (copy the
   island event table to `$6500`), `JSR LC676` (island-map mode), then loop.

Everything after this point belongs to game flow.

## 2. The frame: main thread and NMI handshake

The game runs in the main thread. The NMI only presents a finished frame. A game-mode loop
in bank 14 or bank 11 looks like this (example: the island map at `IslandMapFrame`):

```
loop:  JSR ClearOam      ; $E521 -> HideAllSprites: OAM Y=$F8, oam_index=0
       JSR ReadPads      ; $E524 -> controllers into $34-$37
       ...game logic, DrawMetasprite calls, VRAM queue writes...
       JSR EndFrame      ; $E527
       JMP loop
```

`ClearOam` and `ReadPads` are 3-byte `JMP` stubs at `$E521` and `$E524`. They look like
the remains of an API jump table.

**`EndFrame`** (`$E527`, called 20 times from bank 14 and 11 times from bank 11):
1. `JSR RandomStep`. It is called a second time if `pad1_new` is non-zero.
2. `nmi_flags &= $7F`: opens the gate ("frame ready").
3. `JSR WaitForVblank`: spins until `frame_counter` changes.
4. `nmi_flags |= $80`: closes the gate.

**`NMI`** (`$FC0F`): push P/A/X/Y, `JSR CallNmiVector` (`JMP (nmi_vector)`), then save
`prg_bank_8000`, map **bank 10**, `JSR SoundUpdate` (`$8CB6`, sound driver: it handles
`sound_request` and updates the music), restore the bank, pull the registers, `RTI`.
The sound driver therefore runs on every NMI, including lag frames.

**`VblankDefault`** (`$FC36`), the only vblank handler ever installed:
1. Reads `$2002`. Clears `$29-$2B`; nothing reads them.
2. `SetupScanlineIrq`: with `irq_enable = 0` it only writes `$4103` (IRQ off and acknowledged).
3. `$2000 = ppuctrl_shadow & $7F` (NMI off while it works), `$2001 = ppumask & $E7`
   (BG and sprites off during the uploads).
4. **If `nmi_flags` bit 7 is clear** (the main thread finished a frame):
   * `frame_counter` (24-bit, `$26-$28`) += 1
   * `ApplyChrBanks` (`$41-$46` -> `$2016,$2017,$2012-$2015`)
   * `FlushRowBuffer`, `FlushColumnBuffer` (scrolling map only, §5)
   * `FlushVramQueue` (§3)
   * `UploadPalette` (VT DMA of `$0400`)
   * `$4034 = 0`, `$2003 = 0`, `$4014 = $02` (normal 256-byte OAM DMA from `$0200`)
5. Always: `$2005 = scroll_x, scroll_y`; `$4106 = mirroring_shadow`;
   `$2010 = vt_videoctrl_shadow`; `$2018 = vt_chrhigh_shadow`;
   `$2000 = ppuctrl_shadow | $80`; `$2001 = ppumask_shadow`.

So a lag frame (main thread still busy) still re-asserts scroll and the video registers,
but it does not touch VRAM, the palette or OAM, and it does not advance `frame_counter`.
`WaitForVblank` therefore waits for the next presented frame.

*Verified (trace, island map):* NMI entry at scanline 241, `VblankDefault` finished at
scanline 251, the sound driver finished around scanline 258, and the main thread reached
`WaitForVblank` at scanline ~26-29. The game uses very little CPU time on the map.

`nmi_flags` bit 5 is set and cleared only by the unreferenced `DrawObjects` (§6). Nothing
tests it.

`WaitVblankPoll` (`$E09B`) is the other way to wait. It polls `$2002` for the start of a new
vblank and is used by the loaders while NMI is off. `WaitVblankEndPoll` (`$E0A6`) is unused.

## 3. VRAM write queue (`$0300`)

`vram_queue` is a **256-byte ring buffer** at `$0300`. `vram_queue_write` (`$2D`) is the
producer index and `vram_queue_read` (`$2C`) the consumer index. Both wrap naturally at 8 bits
and are never reset. There is **no overflow check**. `FlushVramQueue` (`$E104`) runs in
`VblankDefault` and consumes records until `read == write`.

Record layout:

| Offset | Meaning |
|---|---|
| +0 | PPU address high byte |
| +1 | PPU address low byte |
| +2 | control: bit 7 = set `$2000` increment to +32; bit 6 = set increment +1; neither = keep the current increment; bits 5-0 = byte count − 1 |
| +3 … | `count` data bytes |

Producers (all in bank 15; banks 6 and 11 never write `$0300` directly):

| Routine | Writes |
|---|---|
| `QueueNametableRect` `$E8FA` | one record per row, control `$40 | (w−1)` |
| `QueueAttributeRect` `$E98D` | single attribute bytes, control `$40` (called by bank 11 `L11_BC41`; seen executing in the minigame coverage) |
| `BuildMapRow` / `BuildMapColumn` | 8 single-byte attribute records, control `$00` |
| `QueueTilePair` `$E3AF` | 2 bytes, control `$01` (unreferenced) |
| `QueueBlankTileAt` `$F71E` | 1 byte (tile 0), control `$40` (unreferenced) |

**`QueueNametableRect`** (`$E8FA`, called from bank 11 `QueueTileRect`) copies a rectangle of
tiles from the current screen's nametable source data (see §4) to VRAM through the queue.
* Inputs: `$02/$03` = destination PPU address (`$03 &= $0F`, then `+$20`);
  `$04/$05` = offset into the screen's nametable data (`$05 >> 2` selects the 1 KiB
  nametable relative to `screen_nt_index`); `$06` = width; `$07` = height.
* It maps the right data bank at `$8000`, restores the old bank afterwards, and preserves X/Y.
* The island map uses it to stamp 2x2 tiles from the second (hidden) nametable onto the map
  (`DrawClearedLocations`: `$06DD = 2*i`, `$06DE = 4`, so the source is offset `$0400 + 2i`).

**`QueueAttributeRect`** (`$E98D`, called once from bank 11 `L11_BC41`, right after a
`QueueNametableRect` with the same arguments) copies the matching **palette bits**. It takes the same
inputs (`ptr1` = destination PPU address, `ptr2` = source offset, `count`/`count_hi` = width/height
in tiles) and walks the rectangle in steps of 2 tiles. For each 2x2 cell it reads the source attribute
byte (offset `$3C0 + (row/4)*8 + col/4` in the 1 KiB source nametable), extracts the 2-bit palette of
the cell's quadrant with `AttrQuadrantMask` (`$EB1F`), merges it into `attr_shadow` at the destination
with `AttrQuadrantClear`/`AttrQuadrantBits` (`$EB33`/`$EB23`, index = quadrant*4 + palette) and queues
the new attribute byte (1 byte, control `$40`, address `$23C0`/`$27C0`/... from the destination).
*Static reading; the routine was executed in the minigame coverage runs (round 1 listed it as unseen).*

## 4. Static screens: `LoadScreen`

`LoadScreen` (`$E4AF`, A = screen id) sets `screen_id ($52)` and `screen_nt_select ($55) = 0`.
It saves `prg_bank_8000`, runs `LoadScreenData` (`$E666`) and restores the bank.
Callers in bank 14 set `screen_scroll_y/x ($58/$59)` first. Five screens are used:
ids 0 to 4.

`LoadScreenData`:
1. `scroll_flags ($87) = 0`, NMI off, BG and sprites off, `BlankPalette`
   (`$0400-$043F = $0E`), wait for vblank, upload the palette, `$4106 = mirroring_shadow`.
2. Header pointer = `ScreenTable[$52]` (`$C300`, ROM `$1C300`). Ids ≥ 128 would read
   a second table at `$C400`, which is palette data, so that path is dead.
3. Reads the 12-byte header:

| Byte | RAM | Meaning |
|---|---|---|
| 0 | `$4A` screen_layout | `JumpTableDispatch` index (`& 3`): 0 and 3 = one nametable at `$2000`; 1 and 2 = `$2000` from index N and `$2C00` from index N+1 |
| 1 | `$4B` screen_videoctrl | `$2010 = (old & $6D) | $04 | this` (so BK16EN comes from here; SP16EN is always set) |
| 2, 3 | `$57`, `$56` | stored, never read (unknown) |
| 4, 5 | `$4C`, `$4D` | BG CHR banks for `$2016/$2017`; `chr_base * 16` is added (`* 2` with BKEXTEN) |
| 6 | `$53` | ORed into `$2018` (bit 3 BKPAGE) |
| 7 | `$54` | stored, never read |
| 8 | `$4E` screen_nt_index | nametable data index: **bank = 5 + idx / 8, address = `$8000 + (idx & 7) * $400`** |
| 9 | `$4F` screen_nt_offset | low byte added to that address (always 0) |
| 10, 11 | `$50/$51` | pointer to the BG palette: 64 entries of 2 bytes |

   Headers in ROM:

| id | header | layout | `$2010` bits | CHR BG | nt index | palette |
|---|---|---|---|---|---|---|
| 0 | `$C30A` | 1 (2 NTs) | `$02` | 0, 2 | 0 | `$C316` |
| 1 | `$C396` | 1 | `$02` | 4, 6 | 2 | `$C3A2` |
| 2 | `$C422` | 1 | `$02` | 8, 10 | 4 | `$C42E` |
| 3 | `$C4AE` | 0 (1 NT) | `$02` | 12, 14 | 6 | `$C4BA` |
| 4 | `$C53A` | 1 | `$02` | 16, 18 | 7 | `$C546` |

   So the nametable data lives in banks 5 and 6, read through `$8000`.
4. `UploadNametable` (`$E848`) copies 1 KiB to the PPU. It then copies that nametable's
   last 64 bytes (the attribute table) into `attr_shadow`: `$0140` for `$2000`, `$0180` for the others.
5. **BG palette:** the source holds 64 colours of 2 bytes each. The first byte goes to the
   128-byte palette, the second to `$0480+` (`palette_buf_hi`: the second colour byte used only
   in VT COLCOMP mode; it is always `$00` and never uploaded). The source is ordered by
   colour group, following the VT palette addressing (VT03.md §4): 16 entries -> `$0400-$040F`
   (colours 0-3 of BG palettes 0-3), then `$0420-$042F`, `$0440-$044F`, `$0460-$046F`.
   Afterwards `$0400` is copied to `$0408`, `$0410` and `$0418`.
6. `ppuctrl` nametable bits = `$55 & 3`, `scroll_y/x = $58/$59`, wait for vblank, upload
   the palette, write scroll, `$2010`, `$2000` (NMI back on) and `$2001`.

Sprite palettes are loaded separately (§6). Callers then turn the screen on with
`ScreenOn` (`$E4F6`, `ppumask |= $1E`). `ScreenOff` (`$E4FD`) does `BlankPalette` and
clears the BG and sprite enable bits in the shadow.

## 5. The scrolling map engine (`LoadScrollMap`, `ScrollEngineStep`)

A tile-streaming scroller for maps several screens in size. It is used by the side-scrolling
mode in bank 6 (`RunRunnerGame` maps bank 6 at `$A000` and calls `RunnerFrameUpdate` every frame). The data format
belongs to the map/graphics documentation; only the engine side is described here.

* **`LoadScrollMap`** (`$E4C2`): A = `scrollmap_id ($5C)`. The camera starts from
  `cam_y ($8C/$8D)` and `cam_x ($8E/$8F)` (pixels): `$5E = cam_y_hi`, `$62 = cam_y_lo >> 4`, `$5F` and `$63` likewise for x.
  It then calls `LoadScrollMapData` (`$EB43`) with the bank saved and restored.
* `ScrollMapTable` (`$C5C6`) -> 4-byte descriptor: `bank ($81)`, `$2010 bits ($82)`,
  pointer to the map header. The only map is map 0: bank 9, `$02`, header `$8001`.
* Map header (22 bytes, in bank `$81`): `$6E` height in screens, `$6F` width in screens,
  `$70/$71` height in metatiles, `$90/$91` width in metatiles, `$83/$84` BG CHR banks
  (`(chr_base + 2) * 16` is added, i.e. graphics bank 8), `$85` -> `$2018`, `$86` (unused),
  `$72` screen pointer table, `$74` metatile table, `$76` palette (same 2-byte format as §4),
  `$7A` per-screen flags, `$78` screen table for attributes/collision, `$7C` metatile
  attribute table. Map 0: 1 x 12 screens, 15 x 192 metatiles.
* `ScrollMapFillScreen` (`$ED6B`) draws the first screen as 32 columns with NMI off. It uses
  `BuildMapColumn`, then `FlushColumnBuffer` and `FlushVramQueue` called directly.
* **Per frame:** bank 6 calls `UpdateScroll` (`$E4E9`) -> `ScrollEngineStep` (`$F08A`),
  which runs only if `scroll_flags ($87) == $80`. `StartScrollRight` (`$D49E`, called
  from bank 6) sets `scroll_dy = 0`, `scroll_dx = 1`, `scroll_flags = $80`.
  1. `ScrollReloadAllow` (`$F49C`): at 16-pixel boundaries, reload `scroll_allow ($80)` from the screen flags
     (`GetMapScreenFlags`): bits 0/1/2/3 = may scroll right/left/down/up.
  2. `ScrollClampMapEdges` (`$F316`, using `MapColPastEdge`/`MapRowPastEdge`), `ScrollClampScreenFlags`
     (`$F3B1`): clamp `scroll_dx/dy ($7F/$7E)` against the map edges and the flags.
  3. `ScrollApplySpeed` (`$F0F4`): add dx/dy to `scroll_x/scroll_y` (y wraps at 240). When a new 8-pixel
     column or row comes into view, set `scroll_flags` bits 0-3 (R/L/D/U).
  4. `ScrollAdvanceCamera` (`$F180`): advance `cam_tile_row/col ($66/$67)`, `cam_meta_*` and `cam_screen_*`.
     Wrap-around maps are supported through `map_wrap ($95)` bits 6 and 7, but `$95` is
     never written.
  5. `ScrollBuildRightColumn`, `ScrollBuildLeftColumn`, `ScrollBuildBottomRow`, `ScrollBuildTopRow`
     (`$F24F`, `$F28E`, `$F2B0`, `$F2F4`): copy the camera position into the `build_*` work
     variables (`$60-$69`) and build the new column (`BuildMapColumn`, `$EE6E`)
     or row (`BuildMapRow`, `$EDB3`, only reached by static analysis) into `col_buffer $0120` or
     `row_buffer $0100`. They update `attr_shadow` (`SetMetatileAttrRow` `$F571` / `SetMetatileAttribute` `$F5A0`, byte-identical copies), queue the 8 affected
     attribute bytes, and set `scroll_flags` bit 5 (column) or bit 4 (row).
  6. Add dx/dy to `cam_y/cam_x`.
* **Upload trick:** `FlushRowBuffer` (`$E221`) and `FlushColumnBuffer` (`$E2CB`) save
  S in `saved_sp ($39)`, set `S = $FF` (or `$1F`), and use 32 unrolled `PLA / STA $2007`
  pairs to read `$0100-$011F` (or `$0120-$013F`). The column version uses +32 increment and
  writes 32 bytes, so it also overwrites rows 30 and 31, which is the attribute table area. The attribute
  records queued in the same frame are flushed afterwards (`FlushVramQueue` runs after
  both buffers) and repair it.
* **Collision lookup:** `GetMapAttrAt` (`$F5EF`, called from bank 6): world y in `arg0/arg1` (`$12/$13`),
  x in `arg2/arg3` (`$14/$15`); the high bytes are the map screen row/column. It maps `scrollmap_attr_bank ($94)` (set to 9) and returns the byte for that
  8x8 cell from the `$78`/`$7C` tables.

The builders locate a metatile with `MapCalcRowBase` (`$EF09`), `MapCalcScreenOffset` (`$EF1A`),
`MapCalcMetatileIndex` (`$EF4B`) and `GetMetatilePtr` (`$EF57`). Two unreferenced variants of
`GetMetatilePtr` (`StoreCollisionPairH` `$EFA1`, `StoreCollisionPairV` `$F015`) write two
collision-block bytes (a horizontal or vertical pair) into a 32x32 grid at **`$7C00`** in work RAM.
Two more after `GetMapAttrAt` (`GetMapMetatileAt` `$F65F`, `GetMapTileAt` `$F69F`) return the metatile
index or the nametable tile at a world position from the `$72`/`$74` tables, and `QueueBlankTileAt`
(`$F71E`) queues tile 0 at the screen cell of a world position. `ScrollMapFillRows` (`$ED22`) is an unreferenced
"fill screen by rows" loop.

## 6. Sprites: OAM buffer and metasprites

* OAM shadow at `$0200`. It is DMA'd every presented frame (`$4014 = 2`, with `$4034 = 0`).
* `HideAllSprites` (`$F9CB`): Y = `$F8` for all 64 entries, `oam_index ($38) = 0`.
  It is called at the start of each frame through `ClearOam`.
* There is no sprite cycling or flicker. Sprites are added in call order from `oam_index`.

**`DrawMetasprite`** (`$E49D`): **A = metasprite id, X = x, Y = y**.
It sets `msprite_x ($AB) = X`, `msprite_y ($A9) = Y`, `msprite_attr ($AE) = 0` and
`msprite_chr ($B3) = $0C`, then calls `DrawMetaspriteById` (`$FA92`). **Bank 7 must be
mapped at `$8000`**: the id indexes the word table at `$8001` (`$8101` for ids ≥ 128).
The record format, as used by `DrawMetaspriteData` (`$F97C`):

| Offset | Meaning |
|---|---|
| `+$00-$01` | CHR address (for `SetSpriteChrBanks`; used by the dead object code) |
| `+$02-$09` | 4 pointers to 16-colour sprite palettes (dead object code) |
| `+$0A-$11` | 8 bytes copied to `$6130-$61E8` by the dead object code (a hitbox? guess) |
| `+$12` | unknown |
| `+$13` | sprite count N |
| `+$14…` | N x 4 bytes: **dy, dx, tile, attr** |

Each sprite is written as OAM Y = `dy + msprite_y`, X = `dx + msprite_x`,
tile = `tile + (msprite_chr & $F0)`, attr = `attr XOR (msprite_attr & $21)`.
If the sprite's X is 128 or more pixels away from the base X (it wrapped around the screen
edge), its Y is set to `$F4` (hidden). The game uses 8x16 sprites (`SetSprites8x16`; `ppuctrl_shadow = $A8`
on the map). The first record in bank 7 (`$80C7`) is six sprites in a 3x2 grid of 8x16
sprites with dx -12/-4/+4 and dy -31/-15.

**`SetSpriteChrBanks`** (`$F865`): `$00/$01` = a CHR address, which is shifted right by 6.
The base `chr_base*2 + 6` is added (8 times that without SPEXTEN). The routine then writes
consecutive bank numbers into `chr_bank_sp0-3`: count = `msprite_chr & 7`, first slot =
`msprite_chr >> 6`. Every caller passes `$0000` and `$0C`, so `$2012-$2015 = 6,7,8,9`
(ROM `$18000` with SPEXTEN; *verified* in the frame dump: `$2012-$2015 = 06 07 08 09`).

**`LoadSpritePalettes`** (`$FAAE`): `($04)` points to 4 x 16 colours (one byte each, in natural
order). `LoadSpritePalette` (`$FADB`) spreads one palette over `$0410+X`, `$0430+X`,
`$0450+X` and `$0470+X` (X = 0/4/8/12), then copies `$0400+X` into `$0410+X`. All callers use
bank 7 `$906B`.

**Dead object system:** `DrawObjects` (`$F781`) and `DrawObject` (`$F7F1`) walk 8
objects stored as parallel arrays of 8 in work RAM: `$6020/$6028` y, `$6038/$6040` x,
`$6048/$6050` screen position, `$6058` metasprite id (`$FF` = none), `$6060` attr,
`$60B8` flags (bits 6-7 = active), `$60C8` bit 7 = screen-relative, `$60E8` bit 7 =
reload graphics, `$6130-$6148` and `$61D0-$61E8` data from the record, `$6158` bank,
`$6160` chr. They subtract the camera (`cam_y`/`cam_x`) and skip objects that are off
screen. This code has no callers. Its RAM overlaps the game's `$6060/$6061` temporary
(game flow), which confirms it is unused.

## 7. Palette

* `palette_buf` (`$0400-$047F`) is the 128-byte VT03 palette in hardware order
  (`index = (pix & 3) | pal << 2 | sprite << 4 | (pix >> 2) << 5`). It is uploaded on every
  presented frame by `UploadPalette` (`$E0B1`).
* **`UploadPalette`:** the game tests `$4119 & $18`, a VT register it only reads here.
  It presumably reports the TV system/region; this is a guess based on the two code paths.
  - Non-zero: `$2006 = $3F00`, `$4034 = $0F` (VRAM DMA, 2^7 = 128 bytes, middle address 0),
    `$4014 = $04` (source `$0400`).
  - Zero (the path taken in our NTSC runs): the same DMA, but the address is set to
    **`$3F01`**. Afterwards `$04FF` is written to `$3FFF`. The game evidently expects
    the NTSC palette DMA to store each byte one entry below the current address and
    compensates for that. *Measured:* after this path the PPU palette RAM in the frame dump
    is byte-for-byte equal to `$0400-$047F` (for example `0E 20 2C 27 21 21 21 21 0E 21 …`).
* **No fades** were found. The only palette effect is **colour cycling on the island map**:
  `AnimateMapPalette` (`$D225`, every frame) decrements `$06FF`. When it reaches 0 it calls
  `SwapMapColours` (`$D138`), which swaps `$0401` and `$0402` (BG palette 0, colours 1 and 2),
  and reloads the counter with 32. *Verified:* `$0401/$0402` alternate `20 2C` and `2C 20` every 32 frames.
* `BlankPalette` (`$E3D5`) sets only `$0400-$043F` to `$0E`. That is pixel values 0-7 of
  every palette, enough to black out a screen during loading.

## 8. Controllers

`ReadPads` (`$E524`) -> `ReadPadsWrap` (`$E1BC`) -> `ReadPadsSafe` (`$E1C0`):
1. `ReadPadsRaw` (`$E1F6`) runs twice, into `$00/$01` and then `$02/$03`. It strobes `$4016`,
   then shifts in 8 bits from each of `$4016` and `$4017`, taking **D0 or D1** (so
   Famicom expansion-port pads also work).
2. If the two reads differ (DPCM conflict or a button changing state mid-read), all four
   outputs are cleared for this frame. That path was not seen executing.
3. Otherwise `UpdatePadState` (`$E1DC`) for X = 0, 1: `new = raw & ~held_old`, `held = raw`.

| RAM | Meaning (*verified*) |
|---|---|
| `$34` pad1_new | buttons pressed this frame |
| `$35` pad2_new | pad 2 pressed this frame |
| `$36` pad1_held | buttons currently down |
| `$37` pad2_held | pad 2 down |

Bit order: `A=$80 B=$40 Select=$20 Start=$10 Up=$08 Down=$04 Left=$02 Right=$01`.
Verified with `furb_cli` on the map: Up gives `$34 = $36 = $08` on the first frame,
then `$34 = 0`, `$36 = $08`. A+Right gives `$81`. Start gives `$10`.
Readers: bank 14 (`$36` for movement), bank 11 (`$34`, `$36`), bank 6 (`$36`). Nothing reads pad 2.

## 9. Interrupts and raster effects

* `IRQ` (`$FCAF`) pushes registers and runs `JMP (irq_vector)` (`CallIrqVector`, `$FCBF`).
  Default `irq_vector` = **`IrqRasterSplit`** (`$FCC3`): a 10-iteration delay, `$4103`
  (acknowledge), then `$2006 = irq_ppuaddr_hi/lo ($1C/$1D)`, `$2005 = $22, $23`,
  `$2000 = $20`, `$2001 = $21`. That is a classic mid-screen split.
* `SetupScanlineIrq` (`$E48B`, every vblank): if `irq_enable ($47)` is non-zero, it writes
  `irq_scanline ($1F)` to `$4101` and `$4102`, then `STA $4103,X` with X = `$47`, which hits
  `$4104` (enable). Otherwise it hits `$4103` (disable).
* **Nothing ever writes `$47`, `$1C`, `$1D` or `$20-$23`**, and nothing changes the vectors
  at `$3A` and `$3C`. The scanline IRQ is therefore permanently off and the IRQ handler never runs
  (not seen in any trace). VT03.md §3 says "the game programs `$4101-$4104` for raster
  effects". In practice it only writes `$4103` every frame.

## 10. Banking and far calls

There is **no far-call trampoline**. Fixed-bank code switches a window itself and then
`JSR`s straight into it:

```
lda #$07 / sta prg_bank_8000 / jsr ApplyPrg8000 / jsr <routine or data use in bank 7>
```

Routines that borrow the `$8000` window save and restore it:
`lda prg_bank_8000 / pha / … / pla / sta prg_bank_8000 / jsr ApplyPrg8000`.
The routines that do this are `LoadScreen`, `LoadScrollMap`, `UpdateScroll`, `QueueNametableRect`, `GetMapAttrAt` and the NMI around the sound
driver. The NMI saves only `prg_bank_8000`. It is safe because the main code always writes the shadow
before the register. `ApplyPrgA000` is used only from bank 14.

| Window | Banks used | By |
|---|---|---|
| `$A000` | **11** (map/game logic, set by GameLoop and after the scroller); **6** (side-scrolling mode) | bank 14 |
| `$8000` | **7** metasprites and sprite palettes; **5/6** screen nametables; **9** scroll map; **10** sound (NMI only) | bank 14, 15 |

Bank 11 calls into the fixed banks directly (`EndFrame` 11 times, `DrawMetasprite` 13 times,
`MemFill`, `QueueNametableRect`, `QueueAttributeRect`, and the bank-14 game routines
`DrawWalkers`, `DrawPlayerSprite`, `ReadMapDpad`, `CheckTargetCell`, `SetEnemyHitbox`, `SetPlayerHitbox`, `StepWalker`). Bank 6 calls
`DrawMetasprite`, `UpdateScroll`, `StartScrollRight`, `GetMapAttrAt`, `JumpTableDispatch`
and `DrawPlayerSprite`.

**`JumpTableDispatch`** (`$E150`): `ASL A`, pull the return address into `$10/$11`, read
the word at return+1+2A into `$12/$13`, then `JMP ($0012)`. The table directly follows the
`JSR`, and the call never returns there. This clobbers `$10-$13` and Y. Users:

| Caller | Index | Entries |
|---|---|---|
| `LoadScreenNametables` `$E7DB` (bank 15) | `screen_layout & 3` | 4 |
| `LD009` (bank 14) | `$06F2,y`, the event code of the map square entered | 16 |
| `StepWalker` (bank 14) | `$06ED,y`, the walking direction | 5 |
| `L06_B06A` and `L06_B7D9` (bank 6) | `$06AB,y` / `$06B4` | see the bank-6 documentation |
| `L11_AB92` (bank 11) | `$068F` | 9 |

## 11. Helper library

| CPU | ROM | Name | Notes |
|---|---|---|---|
| `$E028` | `$1E028` | `RandomStep` | `rng_seed ($40) = seed * 21 + 1 (mod 256)`. **Nothing reads `$40`**, so the game has no randomness. *Verified:* `$DE` -> `$37` -> `$84` over the two steps of a frame with a new button press. |
| `$E039` | `$1E039` | `MemCopy` | `($04)` -> `($02)`, 16-bit count `$06/$07` (unused) |
| `$E06D` | `$1E06D` | `MemFill` | fill `(ptr1)` (`$02`) with the byte in `ptr0` (`$00`), count `$06/$07`. Bank 11 uses it to clear `$0600` (256 bytes) and `$6500` (1 KiB) |
| `$E3ED` | `$1E3ED` | `Mul8` | `$00 * $01` -> A:`$02` (hi also in `$03`). Destroys `$00` |
| `$E403` | `$1E403` | `Div32By16` | `$00-$03 / $04-$05` -> quotient `$00-$03`, remainder `$06/$07` (only reached by `WordToDecimal`) |
| `$E443` | `$1E443` | `WordToDecimal` | `$06/$07` -> 5 digits in `$10-$14`, using `PowersOfTenLo/Hi` (`$E46B`/`$E470`). Unreferenced, so there is no score or number printing |
| `$E001-$E027` | | `SoftStack*` | a software stack in page `$06`: `SoftStackInit` (`soft_sp ($0D) = $FF`), `SoftStackPush` (`$E006`, `--sp`, store A), `SoftStackPop` (`$E00F`), and the same pair using Y (`$E017`, `$E020`). **All unreferenced.** The `$0600` page is used for game variables instead (cleared by bank 11 and 14) |
| `$E165-$E190` | | `Cursor*` | six unreferenced 2-4 instruction helpers on `cursor_col/cursor_row` (`$2E/$2F`): `CursorSetRow` `$E165`, `CursorNextRowBlock` `$E16C`, `CursorNewline` `$E17A`, `CursorSetCol` `$E181`, `CursorNextColBlock` `$E184`, `CursorAdvance` `$E18E`: `$2F = A, $2E = 0`; `$2F = ($2F & $F0) + $10, $2E = 0`; `INC $2F, $2E = 0`; `$2E = A`; `$2E = ($2E & $F0) + $10`; `INC $2E`. They look like a text cursor (row/column) API; there is no text engine. *Guess.* |
| `$E36F` | | `ScreenPosToVramAddr` | `(y + $17, x + $16)` plus scroll -> `$2000 + (y/8)*64 + (x/8)*2`, which looks like 16x16 cell addressing (guess). Used only by `QueueTilePair`; both unreferenced |
| `$E509` / `$E510` | | `SetSprites8x16` / `SetSprites8x8` | `ppuctrl_shadow` bit 5 |
| `$E517` / `$E51D` | | `StopSound` / `PlaySound` | `sound_request = $FE` / `= A` (unreferenced; callers write `$05CD` directly) |

**Sound interface.** Game code writes a request number to **`sound_request` (`$05CD`)**:
`$FE` = stop everything, any other value = an index into bank 10's table `SndRequestTable` (`$8FF9`). The NMI
driver (`SoundUpdate`) starts the sound and sets `$05CD = $FF` (idle). Examples:
`$12` and `$13` are written by the map event handlers (`CellStrawberry`, `CellShapesHouse`).
The driver itself is documented separately.

## 12. Entry points (summary)

| CPU | Bank | ROM | Name | Called from |
|---|---|---|---|---|
| `$FFD4` | 15 | `$1FFD4` | Reset | vector |
| `$FB41` | 15 | `$1FB41` | Init | Reset |
| `$FC0F` | 15 | `$1FC0F` | NMI | vector |
| `$FC36` | 15 | `$1FC36` | VblankDefault | `nmi_vector` |
| `$FCAF` | 15 | `$1FCAF` | IRQ | vector (never taken) |
| `$FCC3` | 15 | `$1FCC3` | IrqRasterSplit | `irq_vector` (never taken) |
| `$C5D0` | 14 | `$1C5D0` | GameLoop | MainLoop |
| `$E527` | 15 | `$1E527` | EndFrame | 14, 11 |
| `$E521` | 15 | `$1E521` | ClearOam | 14 |
| `$E524` | 15 | `$1E524` | ReadPads | 14 |
| `$E49D` | 15 | `$1E49D` | DrawMetasprite | 14, 11, 6 |
| `$E4AF` | 15 | `$1E4AF` | LoadScreen | 14 |
| `$E4C2` | 15 | `$1E4C2` | LoadScrollMap | 14 |
| `$E4E9` | 15 | `$1E4E9` | UpdateScroll | 6 |
| `$F5EF` | 15 | `$1F5EF` | GetMapAttrAt | 6 |
| `$D49E` | 14 | `$1D49E` | StartScrollRight | 6 |
| `$E8FA` | 15 | `$1E8FA` | QueueNametableRect | 11 |
| `$E98D` | 15 | `$1E98D` | QueueAttributeRect | 11 |
| `$E06D` | 15 | `$1E06D` | MemFill | 11 |
| `$E4F6` / `$E4FD` | 15 | `$1E4F6` / `$1E4FD` | ScreenOn / ScreenOff | 14 |
| `$F865` | 15 | `$1F865` | SetSpriteChrBanks | 14 |
| `$FAAE` | 15 | `$1FAAE` | LoadSpritePalettes | 14 |
| `$E150` | 15 | `$1E150` | JumpTableDispatch | 15, 14, 11, 6 |
| `$8CB6` | 10 | `$14CB6` | SoundUpdate (sound driver) | NMI |

## 13. Unused / curiosities

* **Multicart launcher stub** (`MulticartLauncher` `$FCF2-$FD8B`, ROM `$1FCF2`, table `MulticartBootTable` at
  `$FCEC`, copied stub `MulticartBankSwitch` `$FD60`). It is unreferenced; round 1 saw it as scrambled data, and
  it is now declared in `data/code_entries.txt` and disassembled. It is
  clean code: init the PPU and APU, fill the palette with `$3F`, push 6 bytes from `$FCEC` and a 0,
  copy a 44-byte routine to `$0100` and jump there. That routine pops values into `$4100`,
  `$410B`, `$410A`, `$4109/$4108/$4107` (A−2, A−3, A−4 from A = `$00`), `$201A` and `$2018`,
  resets S and runs `JMP ($FFFC)`. It leaves two bytes at `$01FE/$01FF`, below the `$2018` value
  popped from `$01FD`. This is the hand-off `Init` reads from `$01FD-$01FF` (`vt_chrhigh`,
  `chr_base`, `boot_param`), and `chr_base` is added to every CHR bank number. The game was
  apparently built from a multicart template that can relocate its graphics. Here `Reset`
  zeroes page 1 first, so those values are always 0. *(Interpretation.)*
* **Unreferenced routine `AddToWordArray`** at `$E475-$E48A`, after the powers-of-ten table (now disassembled;
  round 1 saw it as scrambled data):
  `LDA $97 / ASL / TAY / add $0E/$0F to the word at $009D,y`.
* **Bank ID bytes:** the first byte of banks 7, 9, 10, 11 and 15 is the bank's own number
  (`$8000 = $07`, `$E000 = $0F`, …). Tables in these banks start at `$x001`, hence the
  `$8001` metasprite table and the `$8001` scroll map header.
* **Ids ≥ 128** select a "second page" table at base+`$100` in `LoadScreenData` (`$C400`),
  `LoadScrollMapData` (`$C6C6`, which lands in code), `DrawMetaspriteById` (`$8101`) and
  `DrawObject`. This is generic template code. Only ids < 128 are used.
* **Math tables in bank 14** (unaccessed): `SineTable` `$D4BA` (256 signed words,
  −sin·256), `CosineTable` `$D6BA` (256 words, cos·256), `ArctanTable` `$D8BA`
  (257 bytes, `atan(i/256)` in 1/256 turns, 0 to `$20`), and 64 bytes at `$D9BB` (two
  ramps in steps of 8, with one odd `$04` where `$34` would fit). None are read.
* **Dead projection helpers** `ProjectWorldX` (`$E541`) and `ProjectWorldY` (`$E587`; round 1 gave
  `$E589`, which is the second instruction), with `ProjectXLookup`/`ProjectYLookup` (`$E5A9`/`$E609`).
  Inputs: `arg0/arg1` (`$12/$13`) = a 16-bit value *z*, `arg2/arg3` (`$14/$15`) = a signed 16-bit *x*.
  * X: bank = `$20 + (z >> 7)`, word at `$8000 + ((z >> 3) & 15) * 512 + (|x| >> 2) * 2`, negated again
    if *x* was negative, result `A = word + 128 + screen_scroll_x`.
  * Y: bank = `$20 + (z >> 9)`, word at `$8000 + ((z >> 3) & 63) * 128`, result `A = word + screen_scroll_y`.

  So a 2-D table indexed by depth and |x|, and a 1-D table indexed by depth: this looks like a
  perspective projection (screen x = centre + x*f(z), screen y = g(z)) from a pseudo-3D game *(guess)*.
  The two layouts overlap in the same banks, and banks `$20` and above do not exist in this 16-bank
  ROM (with `$410B` PS = 2 the value would be masked to a graphics bank), so this is template code
  that was never used with this ROM. The `+ screen_scroll_x/y` (`$59`/`$58`) offsets are odd for it.
* **Two-byte colours:** every palette source stores 2 bytes per colour (high byte 0).
  The engine keeps the high bytes in `$0480-$04FF` but never uploads them. This would be for
  VT COLCOMP (12-bit colour) mode, which the game does not use.
* `LDA $5000` at the top of `GameLoop` (also once in bank 11), value ignored: open bus on a VT03.
* `$29-$2B` are cleared every NMI and never read. Screen header bytes 2, 3 and 7
  (`$57`, `$56`, `$54`), map header byte `$86`, and `$92/$93` are written but never read.
  `boot_param ($49)` is never read either.
* `RandomStep` is called every frame (twice when a button is newly pressed), but `rng_seed`
  is never consumed.
* Bank 6 compares against `$0C` (`unset_0c`, in the runner's walk-left code at `L06_B19E`), which no
  code writes (always 0 after reset). The neighbouring `RunnerCheckLeftEdge` uses `cmp #$0C`, so this is
  probably a missing `#` *(guess)*: the left-limit test in that path compares with 0.
* Unreachable tail of `MainLoop` (`$FC01-$FC0E`) and a stray `RTS` at `$FC35` after
  `JMP (nmi_vector)` and at `$FCC2` after `JMP (irq_vector)`.
* `$C000-$C2BF` (bank 14) is never read by the CPU, but it is not unused: it holds 22
  4bpp **sprite** characters (penguin poses and the ending's "VICTORY" text) that the
  PPU fetches through sprite slot 5 — see
  [`graphics_data.md`](graphics_data.md) §5.

## 14. Zero-page calling conventions

The engine (and the game code that calls it) passes arguments in a small set of zero-page
temporaries. They are global and reused by unrelated routines, so the names say what the
location usually is, and the table says what else it is used for. *Static reading of all
references in banks 6, 11, 14 and 15.*

| Addr | Name | Main role | Other uses |
|---|---|---|---|
| `$00/$01` | `ptr0`, `ptr0_hi` | pointer (`($00),y`: 43 uses in bank 15): map header, metasprite palette sources, `Reset` clear pointer; `SetSpriteChrBanks` CHR address; `UploadNametable` PPU address | `MemFill` fill byte; `Mul8` operands (`ptr0 * ptr0_hi`); `ReadPadsRaw` raw pad bytes (`$00-$03`, pad 1/2, two reads); `Div32By16` dividend/quotient (`$00-$03`) |
| `$02/$03` | `ptr1`, `ptr1_hi` | destination pointer: `MemFill`/`MemCopy`, `QueueNametableRect`/`QueueAttributeRect` PPU address | `Mul8` product (lo, hi); `MapCalcRowBase` row offset; `ProjectX/YLookup` result |
| `$04/$05` | `ptr2`, `ptr2_hi` | **source pointer** (94 indirect uses): screen and map headers, palettes (`LoadSpritePalettes`), metasprite records, nametable data, metatile records | `QueueNametableRect` source offset; `ScreenPosToVramAddr` result; sign mask in `ProjectWorldX`; `Div32By16` divisor |
| `$06/$07` | `count`, `count_hi` | 16-bit byte count (`MemFill`, `MemCopy`, `UploadNametable`) | rect width/height (`QueueNametableRect`); sprite counter (`DrawMetaspriteData`); `WordToDecimal` input and `Div32By16` remainder; a pointer in banks 11 and 14 (`lda ($06),y`) |
| `$0E` | `tmp0` | scratch | `AddToWordArray` addend lo; `QueueAttributeRect` |
| `$0F` | `tmp1` | scratch | `RandomStep`, `UpdatePadState`, nametable select in `LoadScreenData`, attribute-loop counter (8) in `BuildMapRow/Column`, edge margin argument of `MapColPastEdge`/`MapRowPastEdge`, sign flag in `ProjectWorldX`, value queued by `QueueBlankTileAt` |
| `$10/$11` | `ptr4`, `ptr4_hi` | `JumpTableDispatch`: the pulled return address, used as `(ptr4),y` | `BuildMapRow/Column` metatile counter (`$10`); `WordToDecimal` output digits `$10-$14` |
| `$12-$15` | `arg0`-`arg3` | world position arguments: y = `arg0/arg1` (`arg1` = map screen row), x = `arg2/arg3` (`arg3` = screen column) for `GetMapAttrAt` (set by bank 6) and the dead `GetMap*At`, `QueueBlankTileAt`, `ProjectWorld*` | `JumpTableDispatch` jump target (`JMP ($0012)`) |
| `$16` | `tmp2` | map builders: metatile index in the screen (`MapCalcMetatileIndex`) | x for `ScreenPosToVramAddr`; `DrawObjects` loop index |
| `$17` | `tmp3` | map builders: offset of the screen in the screen-pointer table (`MapCalcScreenOffset`) | nametable number for `UploadNametable` (0/1); column offset in `QueueAttributeRect`; y for `ScreenPosToVramAddr` |

Conventions that follow from this:
* **Register use.** A = the main argument (screen id, map id, metasprite id, jump index); X/Y = x/y for
  `DrawMetasprite`; X = channel/port index in the pad and sound code. Most routines clobber A, X and Y;
  `QueueNametableRect` and `QueueAttributeRect` preserve X and Y (and the `$8000` bank).
* Routines that take several arguments use the pairs in the order *destination* `ptr1`, *source*
  `ptr2`, *count* `count`, exactly like `MemCopy` (`($04) -> ($02)`, `$06/$07` bytes).
* `$08-$0B` are never used; `$0C` (`unset_0c`) is only read (see §13); `$0D` is `soft_sp`.
* The sound driver has its own temporaries at `$F0-$FD` (see `sound.md`); nothing else touches them,
  so the NMI cannot corrupt the main thread's temporaries — the vblank handler itself only uses named
  variables. *(Checked: no bank-15 NMI-path routine writes `$00-$17`.)*
* The scrolling map engine keeps its own work copies of the camera position in `build_screen_row/col`
  (`$60/$61`), `build_meta_row/col` (`$64/$65`) and `build_tile_row/col` (`$68/$69`): the builders
  advance these, not the `cam_*` originals.

## 15. Bank 15 routine index (names added in round 2)

All CPU addresses are in bank 15 (ROM = CPU + `$10000`). "dead" = no caller in the ROM.

| CPU | Name | Notes |
|---|---|---|
| `$E165-$E18E` | `CursorSetRow`, `CursorNextRowBlock`, `CursorNewline`, `CursorSetCol`, `CursorNextColBlock`, `CursorAdvance` | dead; `cursor_row/col` (`$2F/$2E`) |
| `$E1EB` | `ClearPadState` | `ReadPadsSafe` mismatch path |
| `$E220`, `$E2CA` | `FlushRowBufferNone`, `FlushColumnBufferNone` | shared `RTS`s |
| `$E475` | `AddToWordArray` | dead: `word_array[word_array_index] += tmp0/tmp1` |
| `$E541`, `$E587` | `ProjectWorldX`, `ProjectWorldY` | dead (§13) |
| `$E5A9`, `$E609` | `ProjectXLookup`, `ProjectYLookup` | dead (§13) |
| `$E7EA-$E838` | `LoadScreenLayout0`-`3` | `JumpTableDispatch` targets of `LoadScreenNametables`; 2 and 3 duplicate 1 and 0 |
| `$EB1F`, `$EB23`, `$EB33` | `AttrQuadrantMask`, `AttrQuadrantBits`, `AttrQuadrantClear` | tables for `QueueAttributeRect` |
| `$ED22` | `ScrollMapFillRows` | dead: 30 rows with NMI off |
| `$EF09` | `MapCalcRowBase` | `ptr1 = build_screen_row * map_width * 2`, `ptr1_hi = build_screen_row` |
| `$EF1A`, `$EF42` | `MapCalcScreenOffset`, `MapAddScreenCol` | `tmp3` = word offset of the current screen in the screen-pointer table |
| `$EF4B` | `MapCalcMetatileIndex` | `tmp2 = build_meta_row*16 + build_meta_col` |
| `$EFA1`, `$F015` | `StoreCollisionPairH`, `StoreCollisionPairV` | dead: collision bytes -> `$7C00` grid |
| `$F0F4` | `ScrollApplySpeed` | §5 step 3 |
| `$F180` | `ScrollAdvanceCamera` | §5 step 4 |
| `$F24F`, `$F28E`, `$F2B0`, `$F2F4` | `ScrollBuildRightColumn`, `ScrollBuildLeftColumn`, `ScrollBuildBottomRow`, `ScrollBuildTopRow` | §5 step 5 |
| `$F316`, `$F3B1` | `ScrollClampMapEdges`, `ScrollClampScreenFlags` | §5 step 2 |
| `$F49C` | `ScrollReloadAllow` | §5 step 1 |
| `$F4F9`, `$F535` | `MapColPastEdge`, `MapRowPastEdge` | carry set if camera metatile + `tmp1` ≥ map width/height in metatiles (`map_width_meta` `$90/$91`, `map_height_meta` `$70/$71`) |
| `$F571` | `SetMetatileAttrRow` | copy of `SetMetatileAttribute` (`$F5A0`) for `BuildMapRow` |
| `$F5CF`, `$F5DF` | `MetatileAttrBits`, `MetatileAttrClear` | copies of the `AttrQuadrant*` tables |
| `$F65F`, `$F69F` | `GetMapMetatileAt`, `GetMapTileAt` | dead variants of `GetMapAttrAt` |
| `$F71E` | `QueueBlankTileAt` | dead |
| `$F828` | `LoadObjectHeaderData` | dead object system |
| `$FABB-$FAD3` | `LoadSpritePalette0`-`3` | `LoadSpritePalettes` helpers |
| `$FCED-$FCF1` | `MulticartBootChrHigh`, `…ChrMask`, `…PrgOuter`, `…PrgMode`, `…OuterBank` | launcher table bytes 1-5 |
| `$FD60` | `MulticartBankSwitch` | stub copied to `$0100` by the launcher |
| `$FFFC` | `ResetVectorWord` | target of the stub's `JMP ($FFFC)` |

Bank-14 data labels used by the bank-15 loaders: `ScreenTableHi` (`$C301`), `ScreenTablePage2`/`Hi`
(`$C400/$C401`, dead path, inside `BgPalHands`) and `ScrollMapTableHi` (`$C5C7`).
