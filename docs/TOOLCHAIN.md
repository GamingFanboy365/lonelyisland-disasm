# How this disassembly is made

```
 furb_cli (emulator)            tools/trace_cdl.c          tools/disasm.py          ca65/ld65 + tools/build.py
 runs the game with      ──►    reduces the CPU trace ──►  writes src/*.s     ──►   assembles, re-scrambles
 scripted/random input          to a code/data log         (ca65 syntax)            opcodes, verifies SHA-1
 and streams a trace            cdl/coverage.cdl/.idx      using data/symbols/       build/lonely_island.nes
                                                                                    build/lonely_island_plain.nes
                                                                                    build/lonely_island_descrambled.ips
```

**`src/` is hand-maintained.**  It was produced by this pipeline — the ROM, the
coverage log and the analysis files in `data/` (symbols, regions, code-pointer tables,
entry points) — and then frozen (`src/FROZEN`).  Edit the source directly; the build
still verifies that it assembles to your ROM byte for byte.  `tools/disasm.py` will not
overwrite a frozen `src/`; it remains useful to regenerate into another directory and
compare (`python3 tools/disasm.py --out /tmp/regen && diff -r src /tmp/regen`), e.g.
after recording new coverage.  `data/symbols/` documents how the names were assigned;
`src/ram.inc` and the labels in `src/*.s` are now the authoritative names.

## 1. Requirements

* Python 3.8+ with Pillow (`pip install pillow`)
* cc65 (`ca65`, `ld65`) — e.g. `apt install cc65`
* a C compiler (for `tools/trace_cdl.c`)
* Furbtendulator's headless `furb_cli` (a NintendulatorNRS fork; only needed to
  record new coverage or to use the graphics tools on new savestates)
* your own ROM dump at `rom/Lonely_Island.nes` (128 KiB PRG, CRC32 `4F9A5507`)

## 2. Recording coverage

```
cc -O2 -o build/trace_cdl tools/trace_cdl.c
tools/cover.sh path/to/furb_cli rom/Lonely_Island.nes SEED FRAMES out/run1
tools/cover.sh path/to/furb_cli rom/Lonely_Island.nes SEED FRAMES out/run2 --load-state some.sav
python3 tools/merge_cdl.py cdl/coverage out/run1 out/run2
```

`cover.sh` generates a pseudo-random input script (`tools/monkey.py SEED FRAMES`),
runs the emulator with `--trace` into a FIFO and lets `trace_cdl` reduce the stream
(~200 million trace lines per 20,000 frames) on the fly.  When starting from a
savestate it seeds the reducer with the state's banking registers
(`tools/state_regs.py`) so code is credited to the right ROM bank.

The code/data log (`.cdl`) has one flag byte per ROM byte:

| Bit | Meaning |
|---|---|
| `$01` | executed as an opcode |
| `$02` | executed as an operand |
| `$04` | read as data |
| `$08` | target of an indirect jump |
| `$10` | target of JSR/JMP/branch |
| `$20` | executed with scrambling switched off (never happens in this game) |
| `$40` | read with an index register (table access) |
| `$80` | read by DMA |

Two extra modes of `trace_cdl` serve the NES port: `--watch PC` logs the A register (and
the scene's background bank) whenever PC executes — used on `DrawMetaspriteById` to list
the metasprites each scene draws — and `--vram` logs every nametable write with its
address and tile.

The `.idx` text file holds facts that do not fit in a flag: which banks were seen in
which CPU window (`WIN`), how much code ran / data was read per bank and window
(`EXEC`, `READ`), indirect-jump targets (`IND`) and, for each instruction, the ROM
offset it actually referred to (`XREF`) — this resolves cross-bank labels.

## 3. Disassembling

`python3 tools/disasm.py` classifies the ROM:

1. **Graphics banks**: banks the CPU never ran code in and read fewer than 16 bytes
   from.  They are not disassembled; `main.s` `.incbin`s them from `build/gfx/`
   (extracted from your ROM by `tools/extract.py`, so no graphics are stored in git).
2. **Base address** of each code bank: the CPU window its code executed in (bank 6
   executes at `$A000` but has data read through `$8000`; the tool reports this).
3. **Code**: every traced opcode, then static recursive descent (branches both ways,
   JSR/JMP within the bank or into the fixed banks, indirect-jump targets, inline jump
   tables after `JSR JumpTableDispatch`), then a cautious linear sweep of untouched
   gaps that directly follow an `RTS/RTI/JMP` (each instruction must be legal, not BRK,
   with plausible operands, ending in a flow change).
4. **Labels** for every reference; names come from `data/symbols/*.sym`, otherwise
   `LC123` / `L06_A123` (code) or `DC123` / `D06_A123` (data).  Data words that point at
   code become `.word Label` tables.
5. **Declared regions** (`data/regions.txt`): documented data blocks (`data`, or
   `mixed` when they contain pointer tables), pointer tables (`words`, emitted as
   `.word Label` with `Label+1` references), graphics that sit inside code banks
   (`gfx`, emitted as `.incbin` slices of your ROM) and filler (`pad`).  Code discovery
   never enters them, and pointer detection only runs in `mixed` regions — byte data
   can look like addresses by accident.
6. **Local labels**: an auto-named label that is only the target of branches/`JMP`s
   from inside its own routine (between the surrounding global labels) becomes a ca65
   cheap local label (`@L8A1A`), so only routine entries and data carry global names.
7. Output: `src/bankNN.s`, `src/main.s`, `src/hardware.inc`, `src/ram.inc`,
   `src/lonely_island.cfg`, `src/banks.txt`.  Code that was not seen executing is
   tagged in a comment; bytes never touched are preceded by `; unaccessed:`.

## 4. Building and verifying

`python3 tools/build.py`:

1. extracts the graphics banks from your ROM,
2. `ca65 -l` assembles `src/main.s` (plain, descrambled 6502) with a listing,
3. `ld65` links the 16 banks + header → `build/lonely_island_plain.nes`
   (header patched to submapper 0),
4. reads the listing to find every instruction's opcode byte and swaps bits 5/6
   again → `build/lonely_island.nes`,
5. compares it with `rom/Lonely_Island.nes` (must print `OK: matches`) and writes the
   stage-1 IPS patch.

The descrambled build is the strongest check of the code/data split: if a byte were
wrongly taken for an opcode (or missed), the plain ROM would behave differently.  To
check, run both ROMs with the same input and compare frame hashes:

```
IN="$(python3 tools/monkey.py 99 12000)"
furb_cli rom/Lonely_Island.nes --frames 12000 --hashes --input "$IN" --no-save > a.txt
furb_cli build/lonely_island_plain.nes --frames 12000 --hashes --input "$IN" --no-save > b.txt
cmp a.txt b.txt
```

## 5. Graphics tools

| Tool | Purpose |
|---|---|
| `tools/romsheet.py` | draw any ROM range as 4bpp (or 2bpp) tiles |
| `tools/vtstate.py` | read a savestate; render the VT03 picture exactly (verified 0-pixel difference vs. the emulator) |
| `tools/convert_gfx.py` | convert a scene to NES palettes + 2bpp tiles + nametable/attributes, with a before/after image |
| `tools/nes_palette.py` | measure the emulator's RGB for the 64 NES colours (assembles a tiny probe ROM, `tools/probe/`) |

## 6. Reports

| Tool | Output |
|---|---|
| `tools/status.py` | `docs/STATUS.md` — completion percentages |
| `tools/unused.py` | `docs/generated/unused_cpu.md` — orphan code, unreached code, padding, unread data |

## 7. Working on the source

1. Read the code in `src/`, run experiments in the emulator.
2. Rename labels and add comments directly in `src/bankNN.s`; RAM names live in
   `src/ram.inc`.  A rename must be applied to every reference (labels are global
   across the banks, which are all assembled as one unit through `src/main.s`).
3. Check: `python3 tools/build.py` (must print `OK: matches`), then
   `python3 tools/status.py && python3 tools/ramdoc.py` to refresh `docs/STATUS.md`,
   the README table and the RAM tables in `docs/RAM.md`.
4. Write what you learned in `docs/`.

How the generated source was shaped, for reference: a RAM symbol could give its size
at the start of its comment (`[8]`, `256-byte`, `16-bit`, or `... ([2])` at the end), and
accesses inside it were written as `name+offset` (`oam_buffer+4`, `game_rng+1`);
code-pointer tables only partly exercised by the trace were declared in
`data/code_pointers.txt`, unreferenced code in `data/code_entries.txt`, and known data
blocks in `data/regions.txt`.

## 8. Licensing hygiene

This repository is CC0.  The emulator used for measurements (Furbtendulator /
NintendulatorNRS, `furb_cli`) is GPL: it is **used** as an external program, never
copied in — no emulator source, binaries or translated code are part of this
repository.  The hardware descriptions (`docs/VT03.md`) and the tools that model the
hardware (`tools/vt03.py`, `tools/vtstate.py`, `tools/trace_cdl.c`) are written
independently and checked against the emulator only by measurement (frame dumps,
traces, savestates).  Emulator *output* — traces reduced to `cdl/`, the measured RGB
values in `data/nes_palette.txt` — is data produced by running it, not part of it.
Please keep it that way when contributing.
