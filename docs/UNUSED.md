# Unused content and curiosities

Everything found so far that the game contains but never uses, plus oddities that hint
at how it was made.  Each item says how sure we are:

* **Proven** — nothing in the ROM can reach it (no jump, call, branch, pointer or table
  leads there), or the only path to it depends on a value that is never set.
* **Not reached** — something does reference it, but it never ran in our recorded
  play-throughs (which now include every minigame, winning and losing, and the ending).
* **Guess** — an interpretation; marked as such.

Detailed analyses: [`game/engine.md`](game/engine.md), [`game/gameflow.md`](game/gameflow.md),
[`game/graphics_data.md`](game/graphics_data.md), [`game/sound.md`](game/sound.md)
("Unused / curiosities" sections), and the machine-generated list
[`generated/unused_cpu.md`](generated/unused_cpu.md).

> **Not unused:** the "VICTORY" sprite text in bank 14 is the ending, shown after all
> five minigames are cleared.  It only *looked* unused because the CPU never reads those
> bytes (the PPU does) and early play-throughs never reached the ending.

---

## 1. A multicart launcher left in the fixed bank (proven unreferenced)

At `$FCF2-$FD8B` (ROM `$1FCF2`) sits a complete routine that nothing calls: it
initialises the PPU and APU, fills the palette, copies a 44-byte routine into the stack
page and jumps there.  That routine programs the VT03 outer-bank and banking registers
(`$4100`, `$410B`, `$410A`, `$4107-$4109`, `$201A`, `$2018`) from a 6-byte table at
`$FCEC`, leaves three parameters at `$01FD-$01FF`, and jumps through the reset vector.

The game's own `Init` reads exactly those three bytes (`$01FD-$01FF`) as boot parameters
— and one of them is added to every CHR bank number the game sets.  But `Reset` clears
the stack page first, so they are always 0.  *Guess:* the game was built on a multicart
template, where a menu program would hand over "which game, where its graphics are" this
way; in the single-game cartridge the hand-off is vestigial.

## 2. Unused code

| What | Where | Evidence | Notes |
|---|---|---|---|
| Six tiny state helpers | `$E165-$E190` (bank 15) | proven | set/advance a two-byte state pair at `$2E/$2F` (set, round up to the next `$10`, increment); nothing uses `$2E/$2F` this way |
| `SetSprites8x8` | `$E510` | proven | clears the 8×16-sprite bit; the game always uses 8×16 |
| `StopSound`, `PlaySound` | `$E517`, `$E51D` | proven | wrappers for the sound request; the game writes `sound_request` directly |
| Bell "miss" effect | `BellsDrawMissFxUnused`, bank 11 `$B29F` | proven | an unreferenced older copy of the bell game's "miss" effect (it uses the follower's animation counters) |
| Unreachable stubs | `$C800`, `$C94E`, `$CA2F`, `$CB29`, `$CCF1` | proven | `lda #$FE / sta sound_request / rts` after each minigame's final `jmp RunIslandMap` |
| Word helper | `$E475-$E48A` | proven | adds `$0E/$0F` to a word at `$009D,y` |
| Software stack | `$E001-$E027` | proven | push/pop routines for a stack in the `$0600` page — which the game uses for ordinary variables |
| Object system | `DrawObjects` `$F781`, helpers `$F85A`, `$F8C4` | proven | per-object CHR loading, per-object sprite palettes and hitbox data in the metasprite headers (bytes `$00-$12`); every definition holds the same placeholder values |
| Raster-split IRQ | handler `$FCC3`, `SetupScanlineIrq` | proven | the enable flag is only ever set to 0, so the VT03 scanline IRQ is never used |
| Bank-relative map helpers | `$E541`, `$E587` | proven | compute bank numbers `$20+`, which do not exist in this 128 KiB ROM.  *Guess:* a perspective projection reading tables from those banks |
| Random-number generator | `RandomStep` | proven (output) | stepped every frame, but its result is never read; the minigames take their random choices from a separate frame counter (`game_rng`, `$0600`) |
| Sound: DMC sample playback | `SndPlayDmc` `$8567`, table `$8F6C` | proven | a complete sample player with a 28-entry sample table; the entries point at code in bank 14, so a sample would play code bytes.  *Guess:* the table came from another game. |
| Sound: drum track | `SndParseDrum` `$84D9`, `SndDrumMap` `$8D18` | proven | no music uses the drum channel, so noise sounds 1-5 are unreachable |
| Sound: speed divider and pause | `$8142-$8162` | proven | an update entry point before the one the NMI uses |
| Sound commands | `$E6-$E8`, `$EB-$EF`, `$F0-$FA`, `$FC`, `$FD`, linear-decay envelope | proven (data) | implemented but used by no sound data |

The rest of the "never executed" code listed in
[`generated/unused_cpu.md`](generated/unused_cpu.md) is mostly error and edge-case
branches inside routines that do run.

## 3. Unused data

| What | Where | Notes |
|---|---|---|
| Sine, cosine and arctangent tables | bank 14 `$D4BA-$D9FA` | 256 signed words of −sin·256, 256 of cos·256, 257 bytes of atan in 1/256 turns, and 64 bytes of ramps.  Nothing reads them. |
| Second island/maze grids | `$DCCE`, `$DE82` | selected by `map_index`, which is never set; byte-identical copies of the real grids.  *Guess:* room for alternative layouts. |
| "Second page" lookup tables | `$C400`, `$C6C6`, `$8101` | the loaders support ids ≥ 128, but none are used |
| Empty nametable slots | ROM `$0C400-$0CFFF` | slots 9-11, reserved but empty |
| Screen header bytes 2, 3, 7 | `ScreenTable` `$C300` | loaded, never read |
| Bytes after the scroll map record | ROM `$1C5CC` | `A3 9D A4 9D`, which look like pointers into bank 9.  *Guess:* the start of a second map record. |
| Sound ids beyond the table | requests `$01-$0E`, `$0F-$2F` | point past the header table (into the music data) or at zero page |
| Duplicate sound effects | SFX `$0D` = `$07`, `$0E` = `$0B` | identical data |
| Stray bytes in the music | `$9146`, `$91FE`, `$92A8` | a `$FD` after each final jump; can never be read |
| Unused janken rule | `JankenFrameUpdate` | the judge handles a player hand 3 that cannot be chosen |
| Write-only variables | `$0678`, `$0692`, `$06D7` | set by the game code, never read |
| Bell swap type 0 | bell game swap table | a swap type the shuffler can never choose |
| Unused map cell codes 2-6 | `$D054-$D060` | jump straight back to the dispatcher |
| Padding | all code banks | `$00` fill: bank 6 `$A400-$AFFF` (3 KiB) and `$BF0C-$BFFF`, bank 7 `$90AB-$9FFF` (~3.9 KiB), bank 10 `$945C-$9FFF` (~2.9 KiB), bank 11 `$BFA5-$BFFF`, bank 14 `$DF62-$DFFF`, and 584 bytes in the fixed bank 15 at `$FD8C-$FFD3` |

## 4. Unused graphics and palettes

* **Leftover background tiles** — banks 1-4 end with tiles no screen uses (10, 42, 156
  and 137 tiles).  Every one is a byte-identical copy of a tile at the same position in
  another bank, so **there is no hidden artwork**: the banks were evidently made from a
  common template and then overwritten from tile 0 up.
  ![leftover tiles](images/unused_bg_leftover_tiles.png)
* **Spare palettes** — every screen uses only background palette 0, but the hands and
  space screens carry extra colours in palettes 1-2, and sprite palettes 1-3 hold three
  complete recoloured versions of the penguin palette that nothing selects.
  ![unused palettes](images/unused_palettes.png)
* **Two-byte colours** — every palette is stored with 2 bytes per colour (the second
  always 0).  The engine copies the second bytes to `$0480-$04FF` but never uploads them.
  They would matter in the VT03's 12-bit colour mode, which the game does not use.

## 5. Development leftovers and curiosities

* **Reads of `$5000` and `$5002`** (`GameLoop`, bank 11 `$BE5B`, bank 6 `$B360`) whose
  values are thrown away; nothing is mapped there on a VT03.  *Guess:* hooks for
  development hardware.
* **Bank ID bytes** — the first byte of banks 7, 9, 10, 11 and 15 is the bank's own
  number, which is why their tables start at `$x001`.
* **Bananas** in the runner make a sound when collected but are not counted.
* **The volcano** has its own map cell code with a handler that does nothing; the
  ending is triggered by walking up the path instead.
* **Palette DMA workaround** — the palette upload checks a VT03 status register and, on
  one value, starts one entry early to compensate for a DMA offset.
* **Overlapping sound buffers** — the sound driver's echo ring (`$05C9-$05D0`) overlaps
  the sound request byte (`$05CD`); harmless only because the echo command is never used.
* **Generic engine** — the scrolling-map engine supports multi-screen maps in both
  directions with per-screen flags, but the game has a single 1×12-screen level.
* A stray `LDA $5000` and several unreachable `RTS` bytes follow `JMP`s at the ends of
  routines (`$C5F1`, `$C6F7-$C6FB`, `$FC35`, `$FCC2`).

## 6. Bugs found in the code

Not unused content, but found while reading it (details in [`game/runner.md`](game/runner.md)):

* **Stack leak** — minigames are entered with `JSR` but end with `JMP RunIslandMap`, so
  every visit leaves 4 bytes on the stack.  After the ending, `IslandMapExit`'s `RTS`
  therefore returns into a minigame launcher (`$CB84`) instead of `GameLoop`; the game
  still restarts, one extra frame later per visit.  *Inference, not tested:* since
  losing can be repeated indefinitely, about 50-60 visits without a reset would grow the
  stack down into the row/column buffers the engine keeps at `$0100-$013F`.
* **Runner ground probe** — the "three tries" probe tests the same point three times.
* **Runner bananas** — `RunnerCollectBananas` loops 5 times over 4 banana slots.
* **Runner slopes** — the slope handlers test the player's airborne flag even when
  processing a monkey.
* **Two sounds in one frame** — falling into the water requests sound `$16` and then
  `$13` in the same frame, so only `$13` plays.

## 7. Method and limits

The code/data log in `cdl/` records what ran and what was read during emulator
play-throughs: long random-input runs, runs started from savestates inside every
minigame, and directed input scripts that win each minigame and reach the ending
(`game/gameflow.md` §6).  "Proven" items were checked by searching the whole ROM for
references (`tools/unused.py`) and reading the code.  Anything listed as "not reached"
could still run in a situation nobody has produced yet; corrections are welcome.
