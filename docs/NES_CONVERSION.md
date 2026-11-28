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
| 2 | `lonely_island_nes.ips` | MMC3 ROM: converted graphics + code patches; boots to the island map | planned |
| 3 | same patch, complete | every minigame playable; tested on hardware-accurate emulators (Mesen, puNES, FCEUX) and a flash cart | planned |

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
* Free space for the longer routines: `docs/generated/unused_cpu.md` lists ~7.6 KiB of
  `$00` padding, almost all in switchable banks 6 (`$A400-$AFFF`, 3 KiB) and 7
  (`$90AB-$9FFF`, ~3.9 KiB).  The fixed banks 14/15 have **no** padding; the only spare
  bytes there are the orphan routines at `$E165-$E190` (44 bytes) and `$E510-$E520`
  (17 bytes), enough for short trampolines into a switchable bank.  The NES build can
  also simply grow PRG-ROM to 256 KiB and add a fresh bank for port code.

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

## 4. How to build the patches

```
python3 tools/build.py        # stage 1: build/lonely_island_descrambled.ips
python3 tools/ips.py apply rom/Lonely_Island.nes build/lonely_island_descrambled.ips out.nes
```

Stage 2 will add `port/` (ca65 patch sources assembled over the plain ROM) and
`tools/port.py` (convert graphics → assemble → append CHR → make IPS).

## 5. Open questions
* The island map's converted tile count (249 + parts-sheet tiles) against the 256 limit:
  simplify, or switch the BG bank mid-screen with the (otherwise unused) MMC3 IRQ.
* The full scroller level (not just one screen) must be checked for tile count.
* Sprite-page usage per scene is measured from scripted play (lower bounds); confirm
  from each scene's metasprite id list.
