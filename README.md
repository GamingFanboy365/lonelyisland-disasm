# Lonely Island — disassembly and NES conversion project

A complete, rebuildable disassembly of **Lonely Island**, a game for the V.R. Technology
**VT03** "OneBus" famiclone chip, together with the tools used to produce it, in-depth
documentation of the game and the hardware, and an in-progress **port to a standard
NES** (distributed as an IPS patch for your own dump).

<p align="center">
  <img src="docs/images/map.png" width="256" alt="The island map">
  <img src="docs/images/ending.png" width="256" alt="The ending">
</p>

* `python3 tools/build.py` rebuilds a ROM that is **byte-identical** to the original.
* The cartridge scrambles its CPU opcodes; the source here is plain, readable 6502 and
  the build re-scrambles it. A **descrambled ROM** is produced too, verified to play
  frame-for-frame identically to the original.
* Everything in this repository is **CC0** (public domain). No ROM data for the
  graphics is stored here; you supply your own dump.

## Contents

1. [The game](#the-game)
2. [Project status](#project-status)
3. [Quick start](#quick-start)
4. [Documentation](#documentation)
5. [Repository layout](#repository-layout)
6. [How the disassembly works](#how-the-disassembly-works)
7. [The NES conversion](#the-nes-conversion)
8. [Unused content](#unused-content)
9. [Contributing](#contributing)
10. [Licensing and credits](#licensing-and-credits)

## The game

Lonely Island is a small collection of minigames tied together by an island hub. There
is no title screen: the game starts on the island map, where you walk a penguin (with a
pink companion one step behind) along the paths. Walking onto one of the five houses
starts its minigame. Winning turns the house into a smiling-face marker; losing sends you
back to try again — there are no lives, no game over and no saving. When all five are
cleared, a crossing appears over the pond; walk up to the volcano and **VICTORY** is
shown, then the game starts over. Controls: d-pad and A.

| | Minigame | Win | Lose |
|---|---|---|---|
| <img src="docs/images/shapes.png" width="160"> | **Shape house** — carry shapes to the matching windows | deliver 5 shapes | 60-second timer runs out |
| <img src="docs/images/runner.png" width="160"> | **Runner** — an auto-scrolling platform course along the coast | reach the end | fall in the water, touch a monkey, or get pushed off the left edge |
| <img src="docs/images/janken.png" width="160"> | **Janken** — rock-paper-scissors | first to 5 points | the opponent reaches 5 |
| <img src="docs/images/maze.png" width="160"> | **Strawberry maze** — collect strawberries, avoid monkeys | 10 strawberries, then reach the cage | timer, or touch a monkey |
| <img src="docs/images/bells.png" width="160"> | **Bell shell game** — find the penguin hidden under the bells | 3 rounds | 3 failed rounds, or the timer |

Full rules, the map grid and movement, the ending, key RAM and emulator input scripts
that reach every stage: [`docs/game/gameflow.md`](docs/game/gameflow.md).

Technical facts at a glance:

| | |
|---|---|
| Hardware | VT03 OneBus famiclone (6502 core without decimal mode, NES-compatible APU/PPU with 4bpp graphics) |
| ROM | 128 KiB, NES 2.0 mapper 256 submapper 15, CRC32 `4F9A5507` |
| Graphics | 4 bits per pixel (16 colours per tile), background *and* sprites |
| Opcode scrambling | bits 5 and 6 of every opcode byte swapped ("Jungletac" wiring) |
| Sound | standard NES APU only: one music track (pulse 1, pulse 2, triangle) and a few effects |
| Code | 8 code/data banks (two fixed), 8 graphics banks |

## Project status

<!-- status:begin -->
| Area | Done |
|---|---:|
| Disassembly | 95.5% |
| Documentation | 100.0% |
| NES conversion | 90.5% |
| **Overall** | **95.3%** |
<!-- status:end -->

These figures are measured, not estimated: `tools/status.py` computes them from the
code/data log, the generated source and the symbol files, plus a weighted milestone
checklist ([`data/milestones.txt`](data/milestones.txt)), and writes the details to
[`docs/STATUS.md`](docs/STATUS.md) and the table above.

## Quick start

Requirements: Python 3.8+ with Pillow, cc65 (`ca65`, `ld65`), a C compiler, and your
own dump of the game.

```bash
cp /path/to/your/dump.nes rom/Lonely_Island.nes
```

```bash
python3 tools/build.py
```

Expected output ends with `OK: matches rom/Lonely_Island.nes`. The build writes:

| File | What it is |
|---|---|
| `build/lonely_island.nes` | the rebuilt original (byte-identical) |
| `build/lonely_island_plain.nes` | the same program with opcodes descrambled (submapper 0) |
| `build/lonely_island_descrambled.ips` | patch: original → descrambled (stage 1 of the NES conversion) |

`python3 tools/port.py` additionally builds the standard-NES port (MMC3):
`build/lonely_island_nes.nes` and `build/lonely_island_nes.ips`.

Apply a patch to a clean dump with:

```bash
python3 tools/ips.py apply rom/Lonely_Island.nes build/lonely_island_descrambled.ips out.nes
```

To dump every asset from your ROM into viewable files (tile sets in their real colours,
sprite pages, palettes, every screen, the runner's whole level, all 99 metasprites, the
sound listing, raw data blocks — 155 files with an index):

```bash
python3 tools/dump_assets.py          # -> build/assets/ (not committed)
```

The source in `src/` is hand-maintained: edit it directly, then check and refresh the
reports:

```bash
python3 tools/build.py && python3 tools/status.py && python3 tools/ramdoc.py
```

## Documentation

| Document | Contents |
|---|---|
| [`docs/VT03.md`](docs/VT03.md) | The VT03 / OneBus hardware as this game uses it: memory map, banking, video registers, the 4bpp tile and palette formats, sprite CHR extension, DMA, sound extensions, opcode scrambling, and a VT03 → MMC3 mapping table |
| [`docs/game/engine.md`](docs/game/engine.md) | The engine in the fixed banks: start-up, frame loop and NMI handshake, VRAM queue, palette and OAM upload, controllers, metasprites, background loaders, banking conventions |
| [`docs/RAM.md`](docs/RAM.md) | RAM map: zero page, `$0100-$07FF`, work RAM |
| [`docs/game/gameflow.md`](docs/game/gameflow.md) | Game flow, the island map grid and movement, every minigame's rules and code, the ending, input scripts |
| [`docs/game/runner.md`](docs/game/runner.md) | The runner minigame in detail: physics constants, collision classes, slopes, monkeys, bananas |
| [`docs/game/graphics_data.md`](docs/game/graphics_data.md) | Palettes, screens, the scrolling map, metasprites, CHR banks, a ROM graphics map |
| [`docs/game/sound.md`](docs/game/sound.md) | The sound driver: request API, music and effect data formats, song and effect tables |
| [`docs/NES_CONVERSION.md`](docs/NES_CONVERSION.md) | The plan for the standard-NES port: target mapper, stages and IPS patches, work items |
| [`docs/TOOLCHAIN.md`](docs/TOOLCHAIN.md) | How the disassembly is produced and verified; how to add knowledge; licensing hygiene |
| [`docs/UNUSED.md`](docs/UNUSED.md) | Unused code, data, graphics and palettes, development leftovers — with how sure we are |
| [`docs/STATUS.md`](docs/STATUS.md) | Detailed progress measurements |
| [`docs/generated/unused_cpu.md`](docs/generated/unused_cpu.md) | Machine-generated list of orphan code, unreached code, padding and unread data |

MediaWiki articles based on these documents are in [`wiki/`](wiki/) (game, technical information, unused content, NES conversion, VT03), with a list of the images to upload.

## Repository layout

```
src/            ca65 source (hand-maintained): bankNN.s, main.s, hardware.inc, ram.inc, linker config
data/symbols/   how names were assigned during the analysis (engine, graphics, sound, ...)
data/           regions, code-pointer tables and entry points declared by analysis,
                milestones, the measured NES palette
cdl/            code/data log recorded from emulator traces (coverage.cdl + coverage.idx)
tools/          disassembler, build, trace reducer, graphics renderer/converter, reports
docs/           documentation (see above); docs/images holds screenshots and diagrams
rom/            put your dump here (ignored by git)
build/          build output (ignored by git)
```

## How the disassembly works

```
emulator trace  ──►  code/data log  ──►  tools/disasm.py  ──►  ca65 + ld65  ──►  re-scramble  ──►  compare
(furb_cli)           (trace_cdl.c)       (+ symbols)           (src/*.s)         opcodes           with ROM
```

1. The game is played in a headless emulator (scripted and random input, including
   from savestates inside each minigame) while a CPU trace streams into
   `tools/trace_cdl.c`, which records which bytes ran as code, which were read as data,
   and which ROM bank every access hit.
2. `tools/disasm.py` turned that into source: traced code, plus code found by static
   analysis and a careful linear sweep, plus declared regions, tables and entry points,
   with names from `data/symbols/`.  Once every label and RAM address had a name, the
   source was frozen and is now edited directly.
3. `tools/build.py` assembles the plain 6502, re-scrambles every opcode it finds in the
   assembler listing, and checks the result against your dump.

Full details: [`docs/TOOLCHAIN.md`](docs/TOOLCHAIN.md).

## The NES conversion

Target: **MMC3** (mapper 4). The VT03's banking is an MMC3 clone, so the program
structure survives; the work is in the graphics and a set of code patches.

| Stage | Result | Status |
|---|---|---|
| 1 | Descrambled VT03 ROM (IPS) | done |
| 2 | MMC3 ROM with converted graphics: boots to the island map, every minigame plays, game logic identical to the original (IPS) | done |
| 3 | Colour polish case by case; tested on other accurate emulators and hardware | in progress |

The hardest part is colour: a VT03 tile can use 15 colours, an NES tile 3. The converter
`tools/convert_gfx.py` picks the four NES sub-palettes that reproduce a scene with the
least perceptual error and re-encodes the tiles:

![VT03 original, NES conversion, sub-palette map](docs/images/convert_map_auto.png)

```bash
python3 tools/port.py
```

builds `build/lonely_island_nes.nes` and `build/lonely_island_nes.ips` (original → NES port).

![VT03 original and NES port, every scene](docs/images/nes_port_stage2.png)

Plan, measurements, how the port works and known issues:
[`docs/NES_CONVERSION.md`](docs/NES_CONVERSION.md).

## Unused content

Highlights: a complete **multicart launcher** left in the fixed bank (with the game
still reading the boot parameters it would have passed), **sine/cosine/arctangent
tables** nothing reads, a full **DMC sample player** whose sample table points into code,
an unused **object system** with per-object palettes and hitboxes, spare recoloured
**sprite palettes**, duplicate map grids selected by a variable that is never set, and
reads of unmapped addresses that look like development-hardware hooks.  Leftover tiles in
the graphics banks turned out to be copies, not lost artwork.

Full list with evidence levels: [`docs/UNUSED.md`](docs/UNUSED.md).

## Contributing

* Edit `src/` directly (labels and comments in `bankNN.s`, RAM names in `ram.inc`) and
  make sure `tools/build.py` still prints `OK`.
* Write findings into `docs/`; mark guesses as guesses.
* Do not copy code or text from GPL emulator sources (see licensing below).

## Licensing and credits

This repository is released under **CC0 1.0** ([`LICENSE`](LICENSE)). It contains no
ROM and no graphics data; the graphics are extracted from your own dump at build time.

The hardware behaviour was studied with **Furbtendulator** (a fork of NintendulatorNRS,
the reference OneBus emulator) through its headless front end `furb_cli`. The emulator
is GPL software and is used only as an external tool: none of its code is included or
translated here, and all hardware descriptions and models were written independently
and checked against it by measurement. Thanks to its authors and to everyone who has
documented the VT0x family.
