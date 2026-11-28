# Lonely Island: graphics data formats

How the game stores and loads palettes, screens, sprites and CHR banks, and where
every piece of graphics is in the ROM.  It is written for people converting the
game to a standard NES, and for anyone reading the disassembly.

Sources: the disassembly (`src/`), ROM parsing scripts, and `furb_cli` runs.  For the
runs, the five minigame entry routines were started directly by patching
`jsr LC676` in `LC5D0` ($1C5EF) in a *scratch copy* of the ROM.  Each scene was then
played for 3000 frames with scripted input.  VRAM, OAM, palette and CHR registers were
read from 57 savestates per scene.  Anything not confirmed this way is marked *(guess)*.

Symbol names are from `data/symbols/engine.sym` (routines) and
`data/symbols/graphics.sym` (data tables).  "ROM $xxxxx" is a ROM offset without the
16-byte header (bank × $2000 + offset).

Images: [`images/metasprites.png`](../images/metasprites.png) (all 99 metasprites,
rendered from the ROM), [`images/scroll_level.png`](../images/scroll_level.png) (the
whole side-scrolling level, rendered from the map data),
[`images/unused_bg_leftover_tiles.png`](../images/unused_bg_leftover_tiles.png),
[`images/unused_palettes.png`](../images/unused_palettes.png).

---

## 1. Scenes at a glance

The game has 7 graphics configurations ("scenes").  Each has one BG CHR bank, one BG
palette and one fixed sprite setup.  **Nothing changes CHR banks in the middle of a frame.**
The IRQ vector `irq_vector` stays at the default handler, and `$47` (IRQ enable) is always 0.

| Scene | Loader | Entry routine (`$06DC`) | BG CHR regs `$2016/$2017` | BG tiles (ROM) | Nametables | BG palette | Sprite CHR `$2012-$2015` |
|---|---|---|---|---|---|---|---|
| Island map | `LoadScreen` 0 | `LC676` (start of the game) | `00/02` | $00000-$01FFF (bank 0) | 0 (+1 parts sheet) | ROM $1C316 | `06 07 08 09` |
| Hands (rock-paper-scissors) | `LoadScreen` 1 | `LC954` (#2) | `04/06` | $02000-$03FFF (bank 1) | 2 (+3) | ROM $1C3A2 | same |
| House with shape windows | `LoadScreen` 2 | `LC806` (#0) | `08/0A` | $04000-$05FFF (bank 2) | 4 (+5) | ROM $1C42E | same |
| Heart maze | `LoadScreen` 3 | `LCB85` (#3) | `0C/0E` | $06000-$07FFF (bank 3) | 6 | ROM $1C4BA | same |
| Space / bells | `LoadScreen` 4 | `LCA35` (#4) | `10/12` | $08000-$09FFF (bank 4) | 7 (+8) | ROM $1C546 | same |
| Side-scroller | `LoadScrollMap` 0 | `LC6FC` (#1) | `20/22` | $10000-$11FFF (bank 8) | metatile map, bank 9 | ROM $1308F | same |

The scene names describe what the screens show; they are not names from the ROM.
`$06DC` is the minigame number that `LCB2F` (called from the island-map loop) dispatches
on.

Video mode is the same in every scene: `$2010 = $0E` (4bpp BG, 4bpp sprites, SPEXTEN),
`PPUCTRL = $A8` (8×16 sprites, BG pattern table at `$0000`).  `$2018` stays at 0.

---

## 2. Palettes

### RAM layout
`palette_buf` ($0400-$047F) is copied to palette RAM `$3F00-$3F7F` by `UploadPalette`
($1E0B1) during every vblank, with the VT DMA (`$4034 = $0F`, `$4014 = $04`).
`palette_buf_hi` ($0480-$04FF) receives the second byte of every palette record.  It is
never uploaded, and all those bytes are `$00` in the ROM.  They are probably the high
bytes of a 12-bit-colour (COLCOMP) palette format that the game does not use *(guess)*.

In 4bpp mode a 16-colour palette is spread over palette RAM in four groups of four
(see VT03.md §4).  BG palette *a*, pixel value *v* (0-15) is at
`$0400 + (v & 3) + a*4 + (v >> 2) * $20`.  Sprite palettes are at the same places
+ `$10`.

### BG palette record (128 bytes, in the ROM)
```
64 pairs of  [colour, $00]
pair k (k = 0..63):  colour -> $0400 + (k & 15) + (k >> 4) * $20      ; $00 -> $0480 + same
```
So bytes 0-31 fill `$0400-$040F` (pixel values 0-3 of BG palettes 0-3).  Bytes 32-63 fill
`$0420-$042F` (pixel values 4-7), and so on.  Afterwards the loader copies `$0400` (the
backdrop) to `$0408`, `$0410` and `$0418`.

| ROM | Used by | Palette 0 (pixel values 0-15) |
|---|---|---|
| $1C316 | island map | `0E 2C 20 27 12 31 30 06 1A 2A 16 35 23 17 37 21` |
| $1C3A2 | hands | `0E 31 20 1C 0A 1A 2A 1B 37 27 28 17 06 16 36 3A` |
| $1C42E | house | `0E 31 3B 21 07 16 38 27 20 19 2A 10 03 24 14 17` |
| $1C4BA | maze | `0E 14 24 16 06 03 27 25 3A 20 3C 38 2A 36 37 0E` |
| $1C546 | space | `0E 09 1A 3A 36 16 06 07 04 24 27 38 20 11 22 03` |
| $1308F | side-scroller | `0E 23 33 13 11 21 19 2A 28 18 27 20 37 3B 17 03` |

**Only BG palette 0 is ever used.** Every attribute byte in all 9 ROM nametables is 0.
The attribute tables in VRAM were also 0 in every savestate, and every metatile of the
scrolling map has palette 0.  BG palettes 1-3 hold filler (`$21`, `$0E`, `$3B`) or
leftover colours (see §8).

### Sprite palette
There is a single sprite palette set for the whole game: **`SpritePalette`, ROM $0F06B**
(bank 7 $906B), 64 bytes.  Every scene loads it with
`LoadSpritePalettes` and `$04/$05 = $906B`:
```
4 palettes x 16 bytes; palette q, byte i:
  i 0-3   -> $0410 + q*4 + i        (pixel values 0-3)
  i 4-7   -> $0430 + q*4 + (i-4)    (4-7)
  i 8-11  -> $0450 + ...            (8-11)
  i 12-15 -> $0470 + ...            (12-15)
then $0410+q*4 := $0400+q*4
```
Palette 0 = `-- 03 0E 0E 27 20 25 3B 16 19 17 14 24 15 07 38`.  **Only sprite palette 0
is used.**  Every metasprite attribute has bits 0-1 = 0, and `DrawMetasprite` clears
`msprite_attr`, which can XOR only bits 0 and 5.  OAM in every savestate used palette 0.

### Palette changes at run time
* `BlankPalette` ($1E3D5) fills `$0400-$043F` with `$0E` before a screen is loaded.
* `SwapMapColours` ($1D138) swaps `$0401` and `$0402` (island-map water animation).  This
  gives the 2 palette states seen on the map.
* No fades or other palette writes were found.

### Distinct palettes to convert
6 BG palettes (one per scene, plus the water-cycling variant on the map) and 1 sprite
palette.

---

## 3. Static screens (`LoadScreen`)

### Screen header (12 bytes, `ScreenTable` ROM $1C300 → 5 headers)
`LoadScreenData` ($1E666): A = screen id.  Ids ≥ $80 would read a second pointer table at
$C400, but there is none (palette data is there).

| Byte | RAM | Meaning | Values (screens 0-4) |
|---|---|---|---|
| 0 | `$4A` | nametable layout: 0 = 1 nametable at `$2000`; 1 = 2 nametables, *idx* at `$2000` and *idx+1* at `$2C00`; 2, 3 are also handled (same code as 1/0) | 1 1 1 0 1 |
| 1 | `$4B` | ORed into `$2010` (after `& $6D | $04`): `$02` = 4bpp BG | 02 ×5 |
| 2 | `$57` | never read | 20 13 1B 10 1B |
| 3 | `$56` | never read | 0F ×5 |
| 4 | `$4C` | `$2016` value (+ `chr_base`×16) | 00 04 08 0C 10 |
| 5 | `$4D` | `$2017` value (+ `chr_base`×16) | 02 06 0A 0E 12 |
| 6 | `$53` | ORed into `$2018` (bit 3, BKPAGE) | 0 |
| 7 | `$54` | never read | 0 |
| 8-9 | `$4E/$4F` | first ROM nametable index | 0 2 4 6 7 |
| 10-11 | `$50/$51` | CPU pointer to the 128-byte BG palette record (fixed bank 14) | |

The 128-byte palette follows each header directly.

### Nametable data (raw, uncompressed)
`UploadNametable` ($1E848) copies **1024 raw bytes** (960 tile numbers plus the 64-byte
attribute table) to the PPU.  It also keeps a copy of the attribute table in
`attr_shadow` ($0140 for `$2000`, $0180 for `$2C00`).  Nametable *n* is in PRG bank
`5 + n/8` at CPU `$8000 + (n & 7) * $400`.

| Nametable | ROM | Shown in | Unique tiles |
|---|---|---|---|
| 0 | $0A000 | island map | 240 |
| 1 | $0A400 | parts sheet of the island map (lives faces) | 13 |
| 2 | $0A800 | hands | 164 |
| 3 | $0AC00 | parts sheet: large fist/flat-hand/V-sign pictures | 84 |
| 4 | $0B000 | house | 169 |
| 5 | $0B400 | parts sheet: shape glyphs for the windows | 42 |
| 6 | $0B800 | heart maze (no parts sheet) | 95 |
| 7 | $0BC00 | space | 106 |
| 8 | $0C000 | parts sheet: open/closed bell | 29 |
| (9-11) | $0C400-$0CFFF | **empty (all zero)** | – |

Mirroring is horizontal (`$4106 = 1`), so `$2C00` is the lower nametable.  The second
nametable of a 2-nametable screen is a **parts sheet**: the game is never scrolled to show it.
`QueueNametableRect` ($1E8FA) copies rectangles out of it, read straight from the ROM
nametable data, into the visible screen through `vram_queue`.  Parameters:
`$04/$05` = source offset (bits 15-10 of `$05`<<8|`$04` = nametable relative to `$4E`,
bits 9-0 = offset in that nametable), `$02/$03` = PPU destination, `$06` = width,
`$07` = height.  Examples: the big hands in the hands minigame, the shapes in the house
windows, the bell graphics in the space scene.

`QueueAttributeRect` ($1E98D, never seen executing) does the same for the attribute bits.
All attributes are 0 anyway.

### Tile numbers vs. ROM
BG uses pattern table `$0000`.  `$2017` is always `$2016 + 2`, so in 4bpp mode the 256
tile numbers of a scene map linearly onto 8 KiB of ROM:

```
ROM address of BG tile t = $2016 value * $800 + t * 32       (4bpp, 32 bytes per tile)
```

---

## 4. Scrolling map (`LoadScrollMap`, side-scroller only)

`ScrollMapTable` (ROM $1C5C6) has **one** entry → `ScrollMapRecord0` (ROM $1C5C8):

| Byte | RAM | Value | Meaning |
|---|---|---|---|
| 0 | `$81` | `09` | PRG bank of the level data (mapped at `$8000`) |
| 1 | `$82` | `02` | ORed into `$2010` (4bpp BG) |
| 2-3 | `$00/$01` | `$8001` | pointer to the level header |

### Level header (bank 9 $8001, ROM $12001, 22 bytes)
`01 0C 0F 00 C0 00 00 02 00 00 | 17 80 2F 8C 8F 90 0F 91 1B 91 33 9D`

| Byte | RAM | Value | Meaning |
|---|---|---|---|
| 0 | `$6E` | `01` | map height in screens |
| 1 | `$6F` | `0C` | map width in screens (12) |
| 2-3 | `$70/$71` | `$000F` | compared with the camera (a limit, *guess*) |
| 4-5 | `$90/$91` | `$00C0` | compared with the camera (a limit, *guess*) |
| 6 | `$83` | `00` | `$2016` value, then + (`chr_base`+2)×16 → `$20` |
| 7 | `$84` | `02` | `$2017` value → `$22` |
| 8 | `$85` | `00` | ORed into `$2018` |
| 9 | `$86` | `00` | not used by the graphics code |
| 10-11 | `$72/$73` | `$8017` | screen pointer table (row-major, `$6F` per row) |
| 12-13 | `$74/$75` | `$8C2F` | metatile definitions |
| 14-15 | `$76/$77` | `$908F` | 128-byte BG palette record (same format as §2) |
| 16-17 | `$7A/$7B` | `$910F` | one flag byte per screen (`GetMapScreenFlags`; all `$0F`; it controls scrolling *(guess)*) |
| 18-19 | `$78/$79` | `$911B` | collision screen pointer table *(guess: collision)* |
| 20-21 | `$7C/$7D` | `$9D33` | 4-byte collision blocks *(guess)* |

So the scroller's CHR is fixed at "+64 KiB": bank 8, ROM $10000-$11FFF.

### Map screens
12 screens of 256 bytes (ROM $1202F-$12C2E).  Each byte is a metatile index, in **16
columns × 15 rows** (16×16-pixel metatiles), row-major.  The last 16 bytes are padding (0).

### Metatile (5 bytes, 224 of them, ROM $12C2F-$1308E)
```
+0 tile top-left   +1 tile top-right   +2 tile bottom-left   +3 tile bottom-right
+4 BG palette (0-3) -> attr_shadow via SetMetatileAttribute ($1F5A0); always 0
```
`GetMetatilePtr` ($1EF57) returns `$04/$05` → record and Y = quadrant
(`(tile row & 1) * 2 + (tile column & 1)`).  The 224 metatiles use tiles `$00-$DF` of
bank 8.

### Collision map *(guess)*
The second pointer table (12 × 256-byte screens at ROM $13133, values 0-27) uses the same
16×15 layout.  It points to 4-byte blocks (`$9D33`, 28 blocks, followed by `FF FF`).  The
2 bytes of the block that match the current 8×8 tile are stored at WRAM
`$7C00 + row*32 + col` (code right after `GetMetatilePtr`, from $1EFA1; never seen
executing).  Values 0-4 look like collision classes.

### Streaming
`BuildMapColumn` / `BuildMapRow` fill `col_buffer` ($0120, 30 tiles, written with the
+32 increment) / `row_buffer` ($0100, 32 tiles).  They set `scroll_flags` bit 5 / 4.
The NMI writes them with `FlushColumnBuffer` / `FlushRowBuffer`, which use the
"pull from the stack page" trick.  The affected attribute bytes go through `vram_queue`.

### `vram_queue` ($0300) record format (`FlushVramQueue`)
```
+0 PPU address high   +1 PPU address low
+2 flags|count: bit 7 -> +32 increment, bit 6 -> +1 increment, bits 5-0 = count-1
+3.. count data bytes
```
Read index `$2C`, write index `$2D`.

---

## 5. Sprites

### Metasprite table (bank 7, ROM $0E000-$0F0AA)
* ROM $0E000 holds the byte `$07`, the bank number.  Bank 9 also starts with its own
  number (`$09`).
* `MetaspriteTable` (ROM $0E001, read as `$8001,y` / `$8002,y` with Y = id×2): **99**
  pointers, ids `$00-$62`.  Ids ≥ $80 would read a table at `$8101`, which doesn't exist.
* `MetaspriteDefs` ROM $0E0C7-$0F06A, then `SpritePalette` $0F06B-$0F0AA, then zeros up to
  the end of the bank.

### Metasprite definition
```
+$00-$01  CHR address (always $0000)            -- only read by the dead object system
+$02-$09  4 pointers to sprite palettes ($906B,0,0,0)  -- dead object system only
+$0A-$11  8 bytes, copied to WRAM $6130.. by the dead object system (hitbox? e.g. 1F 0C 01 0C 1F 0C 01 0C)
+$12      $0B in every definition (not read)
+$13      n = number of hardware sprites
+$14      n x 4 bytes:  dy, dx, tile, attribute       (dy/dx signed, relative to X/Y)
```
`DrawMetasprite` (A = id, X = x, Y = y) → `DrawMetaspriteById` → `DrawMetaspriteData`
writes OAM:
```
OAM y    = dy + msprite_y           ; hidden (Y=$F4) if |x - msprite_x| wraps past 128
OAM tile = tile + (msprite_chr & $F0)      ; msprite_chr = $0C in every caller -> + 0
OAM attr = attribute XOR (msprite_attr & $21)   ; msprite_attr = 0 in every caller
OAM x    = dx + msprite_x
```
So the OAM attribute comes from the table unchanged.  Its bits 2-4 are the **SPEXTEN CHR
extension** (VT03.md §4).  All tile numbers are odd: they are 8×16 sprites from the
`$1000` half.  Most metasprites are 3×2 sprites (24×32 pixels).
[`images/metasprites.png`](../images/metasprites.png) shows all 99.

Which metasprite ids a scene uses is decided by game logic.  Ids come from immediate
values and from frame tables in bank 14 ($DA11-$DBEB).  This document does not list them.

### Sprite CHR banks
Every scene calls `SetSpriteChrBanks` with `$00/$01 = 0`, `msprite_chr = $0C`.
`$00/$01 >> 6` + 6 (+ 2×`chr_base`) gives 4 slots starting at slot 0: **`$2012-$2015` =
`06 07 08 09`**, for the whole game.  (Without SPEXTEN the same routine would use
(…)×8, which reaches the same ROM address.  The engine supports both modes.)

With SPEXTEN, slot value *v* selects a 16 KiB ROM window in 4bpp, and attribute bits 2-4
(*e*) select one of eight 2 KiB pieces of it (64 chars).  For an odd 8×16 tile *t*:
```
slot = t >> 6                      ; $2012+slot
ROM(top half)    = v*$4000 + e*$800 + (t & $3E)*32       (v*$4000 taken modulo 128 KiB)
ROM(bottom half) = top + 32
```
| Slot (tiles) | Value | ROM | Used by |
|---|---|---|---|
| 4 (`$01-$3F`) | 6 | $18000 + e×$800: **banks 12-13 = 8 ext banks × 64 chars** | almost everything |
| 5 (`$41-$7F`) | 7 | $1C000 + e×$800 = **fixed code bank 14** | ids `$60-$62`, e = 0: chars $40-$55 = ROM $1C000-$1C2BF |
| 6, 7 | 8, 9 | wraps to $00000 / $04000 (BG banks) | never used |

The 22 chars at ROM $1C000-$1C2BF (`SpriteChrFixedBank`, shown as "unaccessed" in the
listing because only the PPU reads them) are:
* ids `$60`/`$61`: penguin poses in the side-scroller (bank 6 `L06_BE59`, when `$061A` = 1);
* id `$62`: the word **"VICTORY"** (8 sprites), drawn at (128,128) by `DrawVictorySprite`
  ($1D4AB) on the island map once `$06BF` is set (bank 11 `L11_BF63`).

ROM $1C2C0-$1C2FF (2 chars) are blank.

Ext banks used by the metasprite table: every one of the 32 char pairs in all 8 ext
banks is referenced by some metasprite.  So banks 12-13 have no unreferenced sprite
tiles.  Roughly by ext bank: 0-2 = blue penguin (player) poses; 3-5 = pink penguin;
5-6 = monkeys; 6 = coconuts, banana, shape items; 7 = small items, hearts, bell, dark hole
(see the image for the exact ids).

Ext banks seen in OAM per scene (runtime, lower bounds):

| Scene | ext banks seen | max ext banks in one frame | distinct 8×16 pairs seen |
|---|---|---|---|
| island map | 0 2 3 4 5 | 3 | 80 |
| hands | 0 1 2 3 4 5 | **5** | 106 |
| house | 0 1 6 | 2 | 33 |
| maze | 0 5 6 | 3 | 42 |
| space | 0 1 7 | 2 | 44 |
| side-scroller | 0 6 (+ slot 5) | 2 | 19 |

### Dead object system
`DrawObjects` ($1F781, unreferenced) loops over 8 objects in WRAM ($6020-$61EF).  For
each, it maps a per-object PRG bank (`$6158,x`), sets `msprite_chr` per object (`$6160,x`)
and draws a metasprite id.  When its flag bit 7 is set, it first loads the object's CHR
bank (`SetSpriteChrFromHeader`, $1F85A, from header bytes 0-1) and its sprite palettes
(`LoadMetaspritePalettes`, $1F8C4, from header bytes 2-9: up to 4 pointers to 16-byte palette records whose first byte is skipped).
It also copies header bytes $0A-$11.  This explains the unused 19 header bytes of every
metasprite.  The game's own code only reads `+$13` and the sprite list.

---

## 6. CHR bank writes

All CHR bank shadows (`chr_bank_bg0/1`, `chr_bank_sp0-3`) are written only by:
* `LoadScreenData` / `LoadScrollMapData` (BG, values in §1), then `ApplyChrBanks`;
* `SetSpriteChrBanks` (sprites, always `06 07 08 09`).

Every NMI re-applies them (`ApplyChrBanks` in `VblankDefault`).  `chr_base` (`$48`) and
`vt_chrhigh_shadow` are copied from `$01FD/$01FE` at `Init`.  Reset clears that RAM, so
they are 0 here.  The game was probably built to run from a larger multi-game OneBus ROM
whose menu would pass a CHR base in those stack bytes *(guess)*.  `$49` (from `$01FF`)
is never read.

---

## 7. ROM graphics map

| ROM range | Bank | Format | Layer | Contents | Used by |
|---|---|---|---|---|---|
| $00000-$01F5F | 0 | 4bpp, tiles $00-$FA | BG | island map | island map |
| $01F60-$01FFF | 0 | blank ($FB-$FF) | – | – | – |
| $02000-$03E1F | 1 | 4bpp $00-$F0 | BG | trees, hands, signs | hands |
| $03E20-$03F5F | 1 | 4bpp $F1-$FA | BG | **unreferenced** copies of other banks' tiles | – |
| $04000-$05A1F | 2 | 4bpp $00-$D0 | BG | house, digits, shape glyphs | house |
| $05A20-$05F5F | 2 | 4bpp $D1-$FA | BG | **unreferenced** copies | – |
| $06000-$06BDF | 3 | 4bpp $00-$5E | BG | heart maze | maze |
| $06BE0-$07F5F | 3 | 4bpp $5F-$FA | BG | **unreferenced** copies of bank-2 tiles (digits, shapes, house) | – |
| $08000-$08E3F | 4 | 4bpp $00-$71 | BG | stars, bells | space |
| $08E40-$09F5F | 4 | 4bpp $72-$FA | BG | **unreferenced** copies of bank-2/3 tiles | – |
| $xxF60-$xxFFF of banks 1-4 | | blank ($FB-$FF) | | | |
| $0A000-$0C3FF | 5, 6 | raw nametables 0-8 | BG maps | §3 | static screens |
| $0C400-$0CFFF | 6 | zeros (room for nametables 9-11) | – | – | – |
| $0E000-$0F0AA | 7 | metasprite table + defs + sprite palette | sprite data | §5 | all scenes |
| $10000-$11BFF | 8 | 4bpp $00-$DF | BG | side-scroller | side-scroller |
| $11C00-$11FFF | 8 | blank ($E0-$FF) | – | – | – |
| $12000-$13DA4 | 9 | level data (map, metatiles, palette, collision) | BG maps | §4 | side-scroller |
| $13DA5-$13FFF | 9 | zeros | – | – | – |
| $18000-$1BFFF | 12-13 | 4bpp, 8 × 64 sprite chars (8×16 pairs) | sprites | §5 | all scenes |
| $1C000-$1C2BF | 14 | 4bpp, 22 sprite chars | sprites | penguin poses, "VICTORY" | side-scroller, island map |
| $1C300-$1C5C5 | 14 | screen headers + 5 BG palettes | | §3 | static screens |
| $1C5C6-$1C5CF | 14 | scroll map table + record (+4 stray bytes) | | §4 | side-scroller |

Bank 9 holds only data.  It has no graphics: $13DA5-$13FFF is all zero.

Tile usage was measured both ways: statically (nametables/metatiles) and from VRAM in the
savestates.  The two sets match for every bank except the maze.  Its nametable uses $00-$5E,
and 14 of those were not on screen in the runs (game-state dependent tiles).

---

## 8. Unused / curiosities

* **Leftover BG tiles** ([`images/unused_bg_leftover_tiles.png`](../images/unused_bg_leftover_tiles.png)):
  banks 1-4 each end with tiles that no nametable references and that never appeared in VRAM:
  bank 1 $F1-$FA (10), bank 2 $D1-$FA (42), bank 3 $5F-$FA (156), bank 4 $72-$FA (137).
  **None of them is new artwork.** Every one is byte-identical to a tile at the same
  index in another bank.  Banks 2/3/4 share 143-162 identical tiles at identical
  indices.  The banks were apparently made from one template (the house bank's digits,
  shape glyphs and house parts) and then overwritten from tile 0 upwards with each scene's
  own tiles *(guess)*.  All banks leave $FB-$FF blank.
* **Unused palettes** ([`images/unused_palettes.png`](../images/unused_palettes.png)):
  BG palettes 1-3 of every screen are filler.  The exceptions are the hands palette
  (palette 1 = `0A 1A 2A 1B`, palette 2 = 11 colours that look like the house scene's
  palette) and the space palette (palette 1 holds `20 16 38 07`).  Attributes are always 0,
  so nothing shows them.  Sprite palettes 1-3 (`$906B+16..63`) are full 16-colour
  palettes (recoloured penguin colours) that no OAM entry selects.
* **"VICTORY"** sprite text lives in the fixed **code** bank 14 ($1C000-$1C2BF), reached
  through sprite slot 5 = `$2013` = 7.  It is **not unused**: it is shown at the end of
  the game, after all stages are completed (reported by a player; our recorded
  play-throughs never got that far).  The disassembly marks the bytes "unaccessed" only
  because the CPU never reads them — the PPU does.
* **Screen header bytes 2, 3, 7** (`$57`, `$56`, `$54`) are loaded but never read.
  Values `20/13/1B/10/1B` and `0F`; their purpose is unknown.
* **Metasprite header bytes `$00-$12`** are read only by the dead object system
  (`DrawObjects` $1F781 and helpers $1F85A, $1F8C4): per-object CHR loading, per-object
  sprite palettes, and 8 bytes that look like a hitbox.  Every definition has
  `00 00 6B 90 00 00 00 00 00 00 …`.
* **Stray bytes after the scroll map record**: ROM $1C5CC = `A3 9D A4 9D`.  These look
  like two pointers into bank 9 ($9DA3, $9DA4, the `FF FF` bytes right after the collision
  blocks).  This could be the start of a second, unfinished map record *(guess)*.
* **Second lookup tables** for ids ≥ $80 exist in code (`ScreenTable`+$100 = $C400,
  `ScrollMapTable`+$100 = $C6C6, `MetaspriteTable`+$100 = $8101), but nothing is stored
  there.  The ids never reach $80.
* **Nametable slots 9-11** (ROM $0C400-$0CFFF) are reserved but empty.
* **Palette DMA variant**: `UploadPalette` tests `$4119 & $18`.  When the result is 0, it
  starts the DMA at `$3F01` and then writes `$04FF` to `$3FFF`.  This seems to work around
  a one-byte offset of the palette DMA on some chip revision *(guess)*.
* **Multicart CHR base**: `chr_base`/`vt_chrhigh_shadow` come from `$01FD-$01FF` (§6).
* The scroll-map engine is written for maps with several screens vertically and
  horizontally, row and column streaming, and per-screen flags.  This game uses it for one
  1×12-screen level.

---

## 9. Implications for the NES conversion

**What has to be converted**
* 6 BG tile sets × 256 tiles (banks 0, 1, 2, 3, 4, 8).  Only the referenced tiles are
  needed: 251 + 241 + 209 + 95 + 114 + 224.
* 6 BG palettes, each **one** 15-colour palette.  On the NES, each scene needs its own
  4 × 3-colour sub-palette set plus attribute tables.  The ROM attribute tables (all 0)
  must be replaced by converted ones.
* 9 raw nametables (2 of them parts sheets that are blitted into the visible screen) and
  224 metatiles.  For the scroller, the metatile palette byte (+4) can carry the NES
  sub-palette, because `SetMetatileAttribute` already writes it to the attribute shadow.
  The static screens need new attribute tables in nametables 0-8.  The parts-sheet blits
  (`QueueNametableRect`/`QueueAttributeRect`) also need their attributes.
* 1 sprite palette (one 15-colour palette → 4 NES sub-palettes).  Sprite palettes 1-3
  are free, so metasprite attribute bits 0-1 can select NES sub-palettes per hardware
  sprite.  All metasprite attributes are currently 0.
* 267 sprite char pairs (8×32 in banks 12-13 + 11 in bank 14).

**Does each screen fit 256 tiles?**  Yes, as 4bpp tiles (one bank = 256 tiles).  After
2bpp conversion, a 4bpp tile used with different NES sub-palettes in different places can
become several 2bpp tiles.  `tools/convert_gfx.py` on one screen of each scene gives
unique 2bpp BG tiles: island map 249 (very close to 256; the parts-sheet faces are extra),
house 181, hands 150, side-scroller 124, space 84, maze 59.  The island map is the tight
case.  The scroller needs its whole level (224 metatiles × 4 tiles) checked, not one screen.

**BG CHR banking**: one 4 KiB 2bpp set per scene, in MMC3 R0/R1 (2 × 2 KiB) at `$0000`.
That keeps BG at `$0000` and sprites at `$1000`, which MMC3's A12 IRQ counter needs.
The game does not use the raster IRQ anyway.  The game's `$2016/$2017` values (`2k`,
`2k+2`) can be mapped directly to the converted banks: the converted CHR is half the size,
so `R0 = value`, `R1 = value + 2` work if each converted set is placed at
4 KiB × (value / 4).

**Sprites and SPEXTEN → MMC3 1 KiB banks**: one ext bank = 64 4bpp chars = 2 KiB of ROM.
Converted to 2bpp it is exactly **64 chars = 1 KiB = one MMC3 1 KiB CHR bank**.  So
"ext *e* of slot 4" becomes "converted sprite bank *e*", and the bank-14 chars fit in a
ninth 1 KiB bank.  The sprite half `$1000-$1FFF` has 4 × 1 KiB banks (R2-R5).  The OAM tile
number chooses the bank through bits 6-7 (8×16 mode), so a metasprite with ext *e* must be
drawn with tile `t | (k << 6)` where bank *k* holds ext *e*.  Two approaches:
1. **Per-scene ext→slot table.**  Patch `DrawMetaspriteData` to replace attribute bits 2-4
   with tile bits 6-7 using a 4-entry table per scene, and set R2-R5 when the scene loads.
   This works when a scene needs ≤ 4 ext banks.  The house, maze, space and scroller scenes
   showed at most 3.  The hands minigame showed **5 ext banks in one frame**, and the island
   map uses 5 over time (3 per frame).
2. **Per-scene repacked sprite CHR.**  Build one 4 KiB sprite set per scene from the char
   pairs the scene actually uses, and add an (ext, tile) → tile lookup in
   `DrawMetaspriteData`.  At most 106 distinct 8×16 pairs were seen per scene, below the 128
   that fit in 4 KiB.  These are lower bounds from scripted play: check them against the
   scene's metasprite id list before relying on them.

Metasprite ids `$60-$62` use slot 5 (tiles `$41-$55`) with ext 0.  In a converted layout
they must point at wherever the bank-14 chars end up.
