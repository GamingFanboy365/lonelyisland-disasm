# Plan: converting Lonely Island to a standard NES game

Goal: an **IPS patch** that turns your dump of Lonely Island (VT03, CRC32 `4F9A5507`)
into a ROM that runs on a standard NES/Famicom and on any NES emulator — no VT03
features, no opcode scrambling, an ordinary licensed-style mapper.

This is a port of the existing game program and graphics to different hardware; the
patch is built from this disassembly and applies to the original ROM.

Progress figures are in [`STATUS.md`](STATUS.md).

---

## 1. Target hardware

**MMC3 (iNES mapper 4), TKROM-style board**: up to 512 KiB PRG, up to 256 KiB CHR-ROM,
8 KiB PRG-RAM at `$6000`.

Why MMC3: the VT03's built-in banking *is* an MMC3 clone (see [`VT03.md` §9](VT03.md#9-mapping-vt03-features-onto-a-standard-nes-mapper-summary)):

| What the game uses on the VT03 | MMC3 equivalent | Effort |
|---|---|---|
| `$4107`/`$4108` 8 KiB PRG banks at `$8000`/`$A000`, `$C000`/`$E000` fixed | R6/R7 in PRG mode 0 — identical layout | small: two helper routines |
| `$2012-$2017` CHR bank registers | R0-R5 — identical slot layout | small code change, big data change (CHR must be converted) |
| `$4103` IRQ disable (raster IRQs are never enabled) | `$E000` | trivial |
| `$4106` mirroring (0 = vertical) | `$A000` (0 = vertical) — same sense | trivial |
| 8 KiB work RAM at `$6000` | PRG-RAM (`$A001` = `$80`) | trivial |

Alternatives considered: MMC1 (no scanline IRQ, coarser CHR banking — would need the
raster effects rewritten), UxROM/CHR-RAM (no IRQ; all graphics streamed — far more
code change).  MMC3 keeps the program structure intact.

## 2. Stages and the IPS patches

| Stage | Patch | Result | Status |
|---|---|---|---|
| 1 | `lonely_island_descrambled.ips` | VT03 ROM with opcodes in clear (submapper 0). Runs identically; works on OneBus emulators that do not implement submapper 15. | **done** — built by `tools/build.py` |
| 2 | `lonely_island_nes.ips` | MMC3 ROM: converted graphics + code patches; boots to the island map, every minigame plays, game logic identical to the original | **done** — built by `tools/port.py`, checked by `tools/port_check.py` |
| 3 | same patch, polished | remaining colour issues fixed case by case; tested on other hardware-accurate emulators (Mesen, puNES, FCEUX) and a flash cart | on hold (map tiles fixed; colour polish and testing remain) |

The patches are generated, not hand-made: the build assembles the port and
`tools/ips.py make` diffs it against the original ROM.  IPS can grow a file (records
past the end of the original are allowed), which is needed because the NES ROM adds a
CHR-ROM section after the PRG-ROM.  The output must be checked by applying the patch to
a clean dump (`tools/ips.py apply`), which the build does.

Patch size note: stage 1 is ~24 KiB because ~11,600 opcode bytes change.  The NES
patch will additionally carry the converted CHR (derived from the game's graphics),
so it will be larger (~100-250 KiB).

## 3. Work items

### 3.1 Opcode scrambling — done
`build/lonely_island_plain.nes` has every opcode descrambled.  It was verified to run
frame-identically to the original over 24,000 frames of random input on seeds not used
to build the code map.  Risk that remains: code the play-throughs never executed was
found by static analysis; if any of it was mis-identified (data taken for code or the
reverse), its bytes would be descrambled wrongly.  More coverage (all minigames, win and
lose paths) shrinks that risk; see `docs/generated/unused_cpu.md` for what has not run.

### 3.2 Banking and registers (code patches)
* `ApplyPrg8000` (`$E191`) / `ApplyPrgA000` (`$E197`): replace `STA $4107/$4108` with the
  MMC3 sequence (`LDA #6/#7 : STA $8000 : LDA bank : STA $8001`).  They are called from
  NMI too, so keep a shadow of the last `$8000` value and restore it at the end of NMI
  (the usual MMC3 re-entrancy fix).
* `ApplyChrBanks` (`$E19D`): write R0-R5 instead of `$2016/$2017/$2012-$2015`, with bank
  numbers translated to the converted CHR layout (§3.4).
* `Reset`: replace `STA $410B` with MMC3 init (PRG mode, `$A001 = $80`, IRQ off).
* NMI: drop the writes to `$2010` (`VT_VIDEOCTRL`) and `$2018` (`VT_CHRHIGH`); replace
  the `$4106` write with `$A000`.
* IRQ: the game's scanline-IRQ code is never enabled (`irq_enable` is only set to 0),
  so the per-frame `$4103` write just becomes MMC3 `$E000`; no raster timing to port.
* `$4034` VT DMA: the palette upload becomes a 32-byte `$2007` loop in vblank (fits
  easily: ~200 CPU cycles).
* Free space for the longer routines: the fixed banks have **742 bytes** of zero fill —
  584 at `$FD8C-$FFD3` (bank 15, just before `Reset`) and 158 at `$DF62-$DFFF` (bank 14)
  — plus the orphan routines at `$E165-$E190` (44 bytes) and `$E510-$E520` (17 bytes).
  The switchable banks add about 7 KiB more (bank 6 `$A400-$AFFF`, bank 7 `$90AB-$9FFF`,
  the end of bank 10 `$945C-$9FFF`).  The NES build can also grow PRG-ROM to 256 KiB and
  add a fresh bank for port code.

### 3.3 Palettes: 16 colours → 3 + backdrop
A VT03 4bpp palette has 15 colours + backdrop **per tile**.  An NES background tile has
3 colours + backdrop, chosen per 16×16 area from 4 sub-palettes (so at most 13 colours
on screen); sprites the same with transparency.

`tools/convert_gfx.py` solves this per scene:

1. Split the picture into units — 16×16 areas (background), hardware sprites (8×16).
2. Search for 4 sub-palettes + backdrop minimising the perceptual colour error
   (CIELAB ΔE on the emulator's measured palette, `data/nes_palette.txt`), with a
   k-means-style search, exhaustive 3-colour choice per cluster, restarts, and a
   final hill-climb that swaps single colours.
3. Map each pixel to its unit's sub-palette and re-encode 2bpp tiles.

Measured on the island map (savestate at frame 700):

| | VT03 original | NES conversion (automatic) |
|---|---|---|
| Colours on screen | 19 (BG palette: 15 + backdrop) | 13 BG + 12 sprite (NES limit) |
| Background palette | `0E 20 2C 27 12 31 30 06 1A 2A 16 35 23 17 37 21` | backdrop `0F`; `17 1A 21` · `17 20 21` · `1A 21 31` · `17 1A 37` |
| Unique BG tiles | — (4bpp) | 249 (fits the 256-tile pattern table) |
| Mean colour error | — | ΔE 2.75; 6.9 % of pixels visibly off (ΔE > 10) |

![automatic conversion](images/convert_map_auto.png)

*Left: VT03 original. Middle: NES conversion. Right: which of the 4 sub-palettes each 16×16 area got.*

The losses are the small saturated details: the orange volcano and red roofs share
16×16 areas with five or six other colours.  `--weight` lets a person say which colours
matter (`--weight 27=25,16=25` keeps orange and red, at the cost of some brown cliff
edges turning orange):

![weighted conversion](images/convert_map_weighted.png)

So the plan is: automatic conversion first, then per-scene weights (kept in a config
file in the repository), then hand touch-ups only where needed.

### 3.4 Tiles, attributes and CHR layout
Now that the formats are known ([`game/graphics_data.md`](game/graphics_data.md), §9 has
the detailed numbers), the work is well defined:

**Background.**  Every scene draws with a *single* 15-colour BG palette (attribute
bytes are 0 everywhere, in ROM and VRAM), so each scene is one conversion problem:

| What | Count | Port approach |
|---|---|---|
| BG tile sets (ROM banks 0, 1, 2, 3, 4, 8) | 6 | convert per scene; one 4 KiB 2bpp set each in MMC3 R0/R1 at `$0000` |
| BG palettes | 6 (+ the map's two-colour water cycling) | `convert_gfx.py` per scene → 4 sub-palettes + backdrop |
| Static screens: raw nametables (ROM `$0A000-$0C3FF`) | 9 × 1 KiB (2 are "parts sheets" blitted into the screen) | add converted attribute tables; the blit routines (`QueueNametableRect` / `QueueAttributeRect`) copy attributes too |
| Side-scroller metatiles (bank 9) | 224 × 5 bytes | metatile byte +4 already feeds the attribute shadow (`SetMetatileAttribute`) → store the NES sub-palette there; no engine change |

Unique 2bpp BG tiles per screen after conversion: island map 249 (tight, and the
parts-sheet faces come on top), house 181, hands 150, side-scroller 124, space 84,
maze 59.  The island map is the one scene that may need simplification or a second
CHR bank switched mid-screen.

**Sprites.**  One sprite palette for the whole game (15 colours) → 4 NES sprite
sub-palettes; metasprite attribute bits 0-1 (all 0 today) can carry the choice per
hardware sprite.  The VT03 sprite CHR extension divides the sprite graphics into pages of
64 chars, and one converted page is **exactly one MMC3 1 KiB bank**, so most scenes need
only a per-scene "page → R2-R5 slot" table and a small patch in `DrawMetaspriteData`
(replace attribute bits 2-4 with tile bits 6-7).  The hand minigame shows 5 pages in
one frame (MMC3 has 4 sprite slots), so for it — or for all scenes, for uniformity —
the sprite chars a scene uses are repacked into one 4 KiB set (≤ 106 distinct 8×16
pairs seen per scene; 128 fit) with an (page, tile) → tile lookup.

CHR-ROM estimate: 6 BG sets × 4 KiB + sprite pages 9 × 1 KiB (or per-scene repacked
sets), plus duplicates for sub-palette splits — roughly **64 KiB**, well within MMC3.

### 3.5 Sound
Confirmed: the driver uses only pulse 1, pulse 2 and triangle (noise is only silenced
at power-on), and never touches the VT03 second APU, PCM or DMC at run time — it runs
unchanged on a standard NES.  Details: [`game/sound.md`](game/sound.md).

### 3.6 Testing
* Every stage: the patch is applied to a clean dump and the result booted headless.
* Reference comparison: run the VT03 original and the NES port side by side with the
  same input scripts (`docs/game/gameflow.md` has scripts that reach each minigame) and
  compare RAM — game logic must match even though pixels differ.
* Convert-and-compare images for every scene go to `docs/images/convert_*.png`.

## 4. Stage 2: how the port is built

```
python3 tools/build.py                 # stage 1 + checks the VT03 build is still byte-identical
python3 tools/port.py                  # stage 2: build/lonely_island_nes.nes + lonely_island_nes.ips
python3 tools/port_check.py FURB_CLI   # plays every win script on both ROMs, compares game state
```

![VT03 original (left) and NES port (right) of every scene](images/nes_port_stage2.png)

*Each pair: VT03 original, NES port, same frame of the same input.*

**Code** (`src/port.s`, `src/port.inc`, and 20 `.ifdef NES_PORT` blocks in `src/bank15.s`; every
patch is the same size as the code it replaces, checked by `.assert` in both builds, so the
VT03 build stays byte-identical and nothing in the port moves):

| VT03 code | NES port |
|---|---|
| `$410B` setup in `Reset` | `PortReset`: MMC3 init (IRQ off, work RAM on), entered by `JMP` — `Init` reads boot parameters from the stack page, so `Reset` must not push anything |
| `ApplyPrg8000/A000` (`$4107/$4108`) | `PortApplyPrg8000/A000`: MMC3 R6/R7, keeping a shadow of the bank-select register |
| NMI entry/exit | `PortNmiEnter/Leave`: restore the main program's bank-select value (the NMI switches banks itself) |
| `ApplyChrBanks` (`$2016/$2017/$2012-$2015`) | `PortApplyChrBanks`: R0/R1 = the scene's background set, R2-R5 = its sprite set; skipped when nothing changed, so vblank is no longer than the original's |
| `UploadPalette` (VT DMA, 128 bytes) | `PortUploadPalette`: 32 bytes, unrolled (8 cycles each) |
| `$2010`, `$2018` writes (mirrors of `$2000` on a NES!) | written to a dummy RAM byte |
| `$4106` | MMC3 `$A000` |
| `DrawMetaspriteData` tile/attribute | `PortSpriteTileAttr`: scene lookup (VT03 page + tile → NES tile), sub-palette from the converted definitions |

**Data** (written by `tools/port.py` into the assembled ROM, plus a 64 KiB CHR-ROM):

* Static screens: both nametables of a screen share one tile set, and attribute tables are
  filled in.  **Tile numbers the code writes itself keep their numbers** (0-4 per scene:
  map markers, strawberries, ...); every other tile only reaches the screen through the
  nametable data, which the port rewrites, so it is renumbered freely: each distinct
  (tile, colouring) gets its own number.  Which numbers the code writes, and every tile it
  draws at run time and where, was measured with `trace_cdl --vram`, which also tells
  whether a written value was copied from the stored nametables or produced by code
  (`data/port_runtime_tiles.txt`).  Run-time placements count towards the colour choice
  of the areas they land in, and parts-sheet tiles are encoded for the areas they are
  copied into (the parts sheets themselves are never shown).
* The island map's water animation (the game swaps palette entries 1 and 2) is kept:
  areas that are almost all water use sub-palette 0 = the two wave colours + sea.
* The runner: one sub-palette per metatile, stored in the metatile's palette byte.
* Sprites: one NES sprite palette set for the game; each 8×16 character gets a
  sub-palette (in the metasprite definitions); each scene gets a repacked 4 KiB sprite set
  and a 288-byte lookup table in bank 7's free space.  Which metasprites each scene draws
  was measured (`data/port_scene_sprites.txt`).
* Case-by-case choices: `data/port_palettes.txt` (pinned sub-palettes) and
  `data/port_recolour.txt` (colour changes in a rectangle, e.g. the volcano's shading).

**Verification**: `tools/port_check.py` runs the five win scripts on both ROMs.  After
aligning the start-up (it measures the port's power-on offset, currently 0 frames), the game
state is identical at every sample for all five minigames, including the wins and the
return to the map.

**Known issues (stage 3)**:
* ~~Island map: cells shown in another area's colours~~ — fixed: renumbering the tiles the
  code never writes leaves plenty of tile numbers for colour variants (the map now uses
  244 of 256, 2 of them fixed).
* Small details lose colour where a 16×16 area holds more than 3 colours + backdrop (roof
  reds, the waterfall foam, part of the volcano, the purple map icons now drawn blue).  Options: more `port_palettes.txt` /
  `port_recolour.txt` entries, or overlay sprites for a few spots.
* Only tested in Furbtendulator so far.

## 5. Open questions
* The island map's tile budget (see known issues above).
* Metasprites never drawn in the recorded play (24 ids) are not in any scene's sprite set;
  if one is reachable, it would show a blank character — check them against the code.
