# Sound driver (bank 10)

Lonely Island's sound driver lives in **bank 10** (ROM `$14000-$15FFF`), which the
NMI maps at `$8000` once per frame just to call it.  It is a general-purpose,
table-driven driver that is much bigger than what this game needs: the game ships
**one music track** and **nine pulse/noise sound effects**, and uses only the
standard 2A03 pulse and triangle channels.  The noise channel, the DMC and the
VT03's extra sound hardware are never written while the game runs.

Everything here comes from reading the bank-10 code and from measurements with
`furb_cli` (traces of five random-play sessions, 140,000 frames in all, plus a
WAV recording).  Anything marked *(guess)* is an interpretation that was not
checked by measurement.

Symbols are in `data/symbols/sound.sym` (`sound_request`, `StopSound` and
`PlaySound` were already in `engine.sym`); §11 lists the names added in round 2
(every routine entry, table, stream and RAM byte of the driver now has a name).  `tools/sounddump.py` prints the
request table, the sound headers and a decoded listing of every stream.

---

## 1. Overview

| Item | Value |
|---|---|
| Driver bank | 10 (`$8000`), ROM `$14000` |
| Entry, once per frame | `SoundUpdate` `$8CB6` (ROM `$14CB6`), called from `NMI` (`$FC0F`) after the vblank work |
| Game interface | one RAM byte, `sound_request` (`$05CD`) |
| Driver RAM | `$0500-$05CC` (+ `$05CD-$05D0`, see §10), zero page `$F0-$FD` (used by nothing else in the game) |
| Channels | 6 logical channels: 3 music, 1 drum track, 2 SFX |
| APU registers written at run time | `$4000-$4003`, `$4004-$4007`, `$4008-$400B`, `$4015` |
| Never written at run time | noise `$400C-$400F` (only cleared at power-on), DMC `$4010-$4013`, VT03 `$4020-$4035` |
| Pitch table | NTSC (C2 = `$06AE`) |
| Data | music, SFX, envelopes, tables: `$8D18-$945B`; `$945C-$9FFF` is empty (zeros) |

The first byte of the bank (`$8000`) is `$0A`, the bank number; banks 5, 7, 9, 11
and 15 also start with their own number.

## 2. The game's interface

The game never calls into bank 10.  It writes a **request number** to
`sound_request` (`$05CD`) and the next NMI acts on it:

| `sound_request` | Effect |
|---|---|
| `$FF` | nothing (idle; the driver writes `$FF` back after every request) |
| `$FE` | stop everything: free all channels, silence the APU |
| `$00-$2F` | look up `SndRequestTable[n]` (`$8FF9`) to get a **sound id**, then `SndStart` |

Only the last value written before the NMI counts; two requests in the same frame
lose the first.  The engine has two helpers, `StopSound` (`$E517`) and `PlaySound`
(`$E51D`, `sound_request = A`), but **nothing calls them**: every request in the
game is an inline `lda #n / sta $05CD`.

The RAM clear at reset leaves `sound_request = 0` and `MainLoop` (`$FBFA`) then sets
`$FE`, so the first NMI only silences the APU.

### Request → sound id (`SndRequestTable`, `$8FF9`, 48 bytes)

| Requests | Sound ids | Notes |
|---|---|---|
| `$00` | `$28` | the music |
| `$01-$0E` | `$29-$36` | no valid headers (see §8) |
| `$0F` | `$37` | DMC entry 2 (see §8) |
| `$10-$18` | `$06-$0E` | the sound effects |
| `$19-$2F` | `$0F-$25` | header pointers are `$0000` (see §8) |

### Requests the game makes

Found by searching the ROM for `STA $05CD`; the "seen" column is from the traces.
`$06DC` is the number of the island location the player last entered (0-4); the
location numbers are taken from the code that sets it.

| Request → sound | Where (CPU address, bank, ROM offset) | Seen | Context |
|---|---|---|---|
| `$FE` stop | `$FBFA` b15 `$1FBFA` | yes | `MainLoop`, before the game starts |
| `$FE` stop + `$00` music | `$C672` + `$C678` b14 `$1C672/$1C678` (`LC676`) | yes | going (back) to the island map; every location's main loop ends with `jmp LC676` |
| `$FE` stop | `$C6F3` b14 `$1C6F3` | no | exit path of the map loop (`LC6EE`) |
| `$FE` stop | `$C6FE` b14 `$1C6FE` | yes | start of location 1 (`LC6FC`) |
| `$00` music | `$C761` (loc 1), `$C8BA` (loc 0), `$C9A1` (loc 2), `$CBAD` (loc 3), `$CA97` (loc 4), all b14 | `$C761`, `$CA97`, `$CBAD` | start of the location's mini-game: the same music is restarted from the top |
| `$FE` stop | `$C800`, `$C94E`, `$CA2F`, `$CB29`, `$CCF1` b14 (the `sta` is 2 bytes later) | never reachable | each is `lda #$FE / sta $05CD / rts` right after a `jmp LC676`, with no label: dead code |
| `$13` → SFX `$09` | `$D0BB`, `$D0D8`, `$D0F5`, `$D112`, `$D12F` b14 (`$1D0BB`...) | 4 of 5 | the player reaches location 0/1/2/3/4 on the map (`$06DC` = 0-4) |
| `$12` → SFX `$08` | `$D075` b14 `$1D075` | yes | a map event (`LD073`; it also marks a flag in `$6500,y`) *(meaning: guess, e.g. collecting something)* |
| `$13` → SFX `$09` | `$B5FC`, `$BD69` b6; `$A8D0`, `$B4C5`, `$BF8C` b11 | no | inside mini-game code |
| `$10` → SFX `$06` | `$A156`, `$A681`, `$B378` b11 | `$B378` (location 4, very often) | inside mini-game code |
| `$12` → SFX `$08` | `$BCF6` b6 | no | inside mini-game code |
| `$16` → SFX `$0C` | `$B589`, `$B5E5`, `$BC89` b6; `$A2FD`, `$A8EC`, `$B50E`, `$B92E`, `$BA7F`, `$BD56` b11 | `$B589` (loc 1), `$B92E` (loc 3), `$BA7F` (loc 3, 4) | inside mini-game code; `$BA7F` fired when the timer reached 00 |
| `$17` → SFX `$0D` | `$A15E`, `$A654`, `$B36B` b11 | `$B36B` (loc 4) | inside mini-game code |

Bank 6 is the `$A000` bank of location 1 (`LC6FC` maps it).  Matching each bank-6
and bank-11 site to a particular game event is left to the game-logic documents.
Never requested: `$01-$0F`, `$11`, `$14`, `$15`, `$18-$2F`.

## 3. Channels

| Driver channel X | Plays on | Register offset (`SndChannelRegOffset`, `$8D24`) | Used by |
|---|---|---|---|
| 0 | pulse 1 | `$00` | music |
| 1 | pulse 2 | `$04` | music |
| 2 | triangle | `$08` | music |
| 3 | — (drum track: starts sounds on channel 5 or the DMC) | `$0C` | nothing in this game |
| 4 | pulse 1 | `$00` | SFX |
| 5 | noise | `$0C` | SFX `$0A/$0B/$0E` and sounds 1-5 (none of them requested) |

Arrays in `$0501-$05C0` are indexed by X (6 entries, some only 2 or 3).
`snd_ch_sound` (`$0507+X`) holds the id of the sound that owns the channel, or 0.

* **Priority.**  A sound only takes a channel if its id is **≥** the id already
  there.  Music (`$28`) uses channels 0-2 and SFX use 4-5, so in practice this only
  matters between SFX: a higher-numbered SFX cuts off a lower one, never the reverse.
* **Starting music** (id ≥ `$28`) first runs `SndResetChannels`: all six channels are
  freed, so a music (re)start also kills any SFX in progress.
* **Pulse 1 sharing.**  Every register write goes through `SndApuGate` (`$8920`),
  which maps X to the register offset and, for channel 0, returns carry set (write
  skipped) while channel 4 is busy.  The music keeps running silently on pulse 1;
  when the SFX ends, `SndEndSfxPulse` (`$8C58`) calls `SndRestorePulse1` to rewrite
  the music's volume and period.  No such gate exists for the noise channel
  (the music's channel 3 never writes the noise registers itself).

## 4. Per-frame update

```
SoundUpdate ($8CB6)
  sound_request == $FF -> nothing
  sound_request == $FE -> free channels 0-5, SndSilenceApu
  else                 -> SndStartRequest: SndStart(SndRequestTable[request])
  sound_request = $FF
  SndUpdateChannels ($8163): for X = 0..5 with snd_ch_sound[X] != 0:
      SndUpdateChannel ($8182):
        snd_ch_timer[X] -= 1
        == 0 -> SndParseEvent: read events until one that takes time
        else -> per-frame effects: envelope step / release, vibrato, triangle cut
```

`SndStart` (`$8045`, A = sound id):

* id ≥ `$37`: `SndPlayDmc` (§8).
* id ≥ `$28`: `SndResetChannels`, then load the header.
* `SndLoadHeader` (`$8059`): pointer from `SndHeaderTable` (`$9029`, 2 bytes per id).
  Header: `count-1`, then `count` × (`channel`, `pointer lo`, `pointer hi`).
  For every listed channel whose owner id ≤ the new id: set the stream pointer,
  timer = 1 (first event next frame), reset loop counter, last-period-high = `$F8`,
  effects off, and pick the **stream format**: *raw* if the channel is 4 or the
  stream's first byte is `< $10`, *music* otherwise (bit 0 of `snd_ch_flags`).

After every APU write the driver calls `SndApuDelay` (`$8CAB`), ten `NOP`s
(*(guess)*: a timing precaution for the VT chip, or a leftover).  The period high
byte (`$4003/$4007/$400B`) is only rewritten when it changes, so a held pulse note
does not restart its phase; the length-counter bits written with it are always
`%00001` (index 1, 254 frames) and the channels run with the halt bit set.

## 5. Music format (channels 0-2)

A stream is a byte sequence; *unit* is the channel's frames-per-length-unit.

| Byte(s) | Meaning |
|---|---|
| `$00-$BF` | **note**: high nibble = pitch class 0-11 (C … B), low nibble *n* = length (*n*+1) × unit frames |
| `$C0-$CF` | **rest** of (*n*+1) units (pulse: volume 0; triangle: linear counter cleared) |
| `$Dn aa bb cc` | **instrument** (pulse / noise): unit = *n*; `aa` high nibble → control bits for `$4000` (duty, halt, constant-volume), `aa` low nibble → volume (with an envelope: attenuation); `bb` = envelope number (bit 7: no table, linear decay; bit 6: an extra flag in `snd_ch_fx`); `cc` low nibble = release point in 16ths of the note, high nibble = frames per release step |
| `$Dn aa` | **triangle**: unit = *n*; `aa` = linear-counter setting (`$80+v`: fixed value *v*; 1-`$7F`: scaled by the note length; 0: `$90`) |
| `$E0-$E5` | **octave** 0-5 (see §7) |
| `$E6 xx` | unit = `xx` |
| `$E7 xx` | envelope number = `xx` |
| `$E8 xx` | release byte (as `cc` above) |
| `$E9 xx` | `xx` = 0: release mode off; low nibble 0: control bits = `xx`; else release mode = `xx` (high nibble used as a fixed volume / bits 2-3 a release level *(partly guess)*) |
| `$EA xx` | transpose by `xx` semitones (bit 7 set: downwards by `xx & $7F`) |
| `$EB tt dd` | vibrato: shape = envelope-table entry `tt-$50`, `dd` high nibble = delay in units, low nibble = depth multiplier; `$EB 00` = off (2 bytes) |
| `$EC xx` | echo: replay the period from `xx` notes ago during the release (pulse only, 4-note ring `$05C1/$05C9`); 0 = off *(mechanism understood only roughly)* |
| `$ED xx`, `$EF xx` | detune: bit 7 set → add `xx & $7F` to the period, else subtract `xx` |
| `$EE xx` | speed divider (`$056A`); **no effect**: only the dead entry `SndUpdateDivided` reads it |
| `$F0-$FA` | attenuation = low nibble |
| `$FB` | loop start |
| `$FC` | clear the "inside a call" flag |
| `$FD lo hi` | call `hi:lo`; a `$FD` reached inside a call **returns** (one level) |
| `$FE nn` | jump back to the last `$FB`; after *nn* passes in all, fall through (one loop level per channel) |
| `$FE $FF lo hi` | jump to `hi:lo` (used for the endless song loop) |
| `$FF` | end of channel: free it and run its end handler (`SndEndHandlers`, `$8D32`): silence the channel; channel 4 gives pulse 1 back to the music |

### Volume envelopes

`SndEnvTable` (`$8DA2`) holds 49 pointers into `SndEnvData` (`$8E04`).
Entries `$00-$28` are volume envelopes, `$29-$30` are vibrato shapes (reached with
`$EB $79-$80`).  An envelope is a byte list:

* `$10-$FA`: high nibble (if ≠ 0) = frames to hold this step, low nibble = level.
* `$FB`: loop start; `$FE nn`: loop back *nn* times (`$FE $FF` ≈ forever); `$FF`: hold the
  last level.

Written volume = level − attenuation (minimum 1) − release decay, OR'd with the
control bits.  When the frames left in a note drop below
(note length × release / 16), the channel enters its release phase and the decay
grows by one every *decay-rate* frames (to at most 15).  *(The release only shows
while the envelope is still running; once it has reached `$FF` the level is no
longer rewritten.  Read from the code, not measured.)*

Vibrato shapes use the low nibble as a signed offset (0-7 up, 8-F = −8…−1),
multiplied by the depth and applied to the note's base period.

## 6. Raw format (SFX: channel 4, and channel 5 / any channel whose stream starts with `< $10`)

Sound effects are frame lists, written almost straight to the registers.

| Byte(s) | Meaning |
|---|---|
| `$0n cc ss` (pulse) | *n* frames per step; `cc` = control byte for `$4000`; `ss` = sweep byte for `$4001` (`$88` = sweep off) |
| `$0n` (noise) | *n* frames per step; a following `$00` is skipped |
| `VH LL` (pulse) | one step: volume V, period `$HLL` |
| `$00` (pulse) | one step: volume 0, period 0 (one byte) |
| `VP` (noise) | one step: volume V, noise period P (a `$10` byte before it is skipped) |
| `$FB/$FE/$FF` | loop start / repeat / end, as in §5 (`$FC`, `$FD` too) |

When `cc` has the constant-volume bit (`$10`), the written volume is `V | cc`, so
the low nibble of `cc` acts as a floor (SFX `$06` uses `cc = $33`).  Without that bit
`cc` is written unchanged and V is ignored (SFX `$0C`, `cc = $A0`, uses the hardware
envelope).

## 7. Pitch

`SndPeriodTable` (`$8D5E`) has 24 NTSC timer periods, C2 (`$06AE`, 65.4 Hz on a
pulse) up to B3 (`$01C5`); `SndPeriodTableLow` (`$8D46`) has C1-B1 (`$0D5C`…`$0714`) and
is only reached when a downward transpose goes below the first entry.  The note
index is pitch class + transpose; the period is then shifted right by
`5 − octave`, so `E5` keeps octave 2, `E4` gives octave 3 … `E0` octave 7 (pulse
naming; the triangle sounds an octave lower).  Detune and vibrato are added after
the shift.

Measured: the first notes of the music come out at 261.1 Hz (pulse 1, `E4` + G +
transpose 5 = C4) and 174.7 Hz (pulse 2, F3), as the table predicts for an NTSC
2A03 clock.

## 8. Sound list

`python3 tools/sounddump.py` prints all of this with full listings
(`--sound 0x28` for one sound, `--envelopes` for the envelope table).

### Music

| Id | Request | Header | Channels | Length |
|---|---|---|---|---|
| `$28` | `$00` | `$907B` (ROM `$1507B`) | pulse 1 `$9085`, pulse 2 `$9147`, triangle `$91FF` | 1600 frames (26.6 s) per pass, then `$FE $FF` back to the start; endless |

All three parts: unit 5 frames (mostly 2-unit, 10-frame notes), transpose +5
semitones (`$EA $05`), pulse parts with control `$B0`
(50 % duty, constant volume), envelope `$17`, release 2/16, decay rate 7.  Uses
only notes, rests, `$Dn`, `$E2-$E5`, `$E9`, `$EA` and `$FE $FF`.  This is the **only
music**: it plays on the island map and in every mini-game, restarted from the
beginning each time the mode changes.

### Sound effects

| Id | Request | Header → stream | Channel | Description (from the data) | Requested |
|---|---|---|---|---|---|
| `$01`, `$02` | — (drum 0, 1) | `$8D8E`, `$8D92` → `$8FDC` | noise | 4-frame noise hit | never |
| `$03` | — (drum 2) | `$8D96` → `$8FE2` | noise | 11-frame noise hit | never |
| `$04`, `$05` | — (drum 3, 4) | `$8D9A`, `$8D9E` → `$8FEF` | noise | 8-frame noise hit | never |
| `$06` | `$10` | `$92A9` → `$92AD` | pulse 1 | 7 × 3 frames, falling sweep `$83`, high blip | yes |
| `$07` | `$11` | `$92BE` → `$92C2` | pulse 1 | one 15-frame tone (period `$0EF`), rising sweep `$AA` | never |
| `$08` | `$12` | `$92C8` → `$92CC` | pulse 1 | 2 silent steps then 2 tones, 8 frames each, sweep `$8B` | yes |
| `$09` | `$13` | `$92D6` → `$92DA` | pulse 1 | 8 × 8 frames, falling volume, sweep `$8B` | yes |
| `$0A` | `$14` | `$92EE` → `$92F5` + `$9346` | pulse 1 + noise | long downward glide (~80 frames) with noise | never |
| `$0B` | `$15` | `$935C` → `$9363` + `$9393` | pulse 1 + noise | looping pulse figure (132 frames) with a noise rhythm | never |
| `$0C` | `$16` | `$93D2` → `$93D6` | pulse 1 | one 15-frame tone, hardware envelope (`cc = $A0`), sweep `$C0` | yes |
| `$0D` | `$17` | `$93DC` → `$93E0` | pulse 1 | byte-identical to `$07` | yes |
| `$0E` | `$18` | `$93E6` → `$93ED` + `$941D` | pulse 1 + noise | byte-identical to `$0B` | never |

(All data addresses are CPU addresses in bank 10; ROM offset = address + `$C000`.)

The only noise ever heard would come from SFX `$0A`, `$0B` and `$0E`, which the game
never requests — so in practice the **noise channel is silent for the whole game**.

## 9. Porting to a standard NES

* **Registers.**  The driver uses only `$4000-$400F`, `$4015` (and `$4010-$4013` in
  unreachable code).  It never touches `$4020-$4035`; the traces confirm no write to
  any `$401x-$40FF` sound register except `$4015`.  The music and effects play the
  same on a 2A03.  The VT03 timing is NTSC and so is the period table, so a PAL port
  would need a new table (or accept a ~6 % lower pitch and slower tempo).
* **Bank.**  Bank 10 holds nothing but the driver and its data
  (`$8000-$945B`, rest zeros).  An MMC3 port can keep it as an 8 KiB bank at `$8000`
  mapped by the NMI exactly as now.  RAM: `$0501-$05CD` and zero page `$F0-$FD`.
* **`SndApuDelay`** (ten `NOP`s after each APU write) is not needed on a NES; it costs
  about 20 cycles per write, a few hundred cycles per frame.
* **DMC.**  `SndDmcTable` points into `$C000-$DFFF` (fixed bank 14, game code), so a
  sample would play code bytes.  Nothing reaches it; a port can drop it.
* **Former plain-build hazard (resolved).**  Round 1 found that the handlers of `$E6`, `$E7` and
  `$E8` (`SndCmdSetUnit` `$8A07` … `$8A33`, ROM `$14A07-$14A33`), reached only through the
  `SndExtCmdTable` pointer table, were emitted as scrambled `.byte`s.  The disassembler now declares
  that table as code pointers, the handlers are disassembled, and `build/lonely_island_plain.nes`
  has them descrambled (checked: ROM `$14A07` is `$C8` = `INY` in the plain build, `$A8` in the
  original).  New music may use these commands.

## 10. Unused / curiosities

* **One song.**  Requests `$01-$0E` map to ids `$29-$36`, whose `SndHeaderTable` entries
  run past the end of the table into the music's own header and stream bytes
  (`$907B`…): playing them would start garbage.  The music is the only valid id ≥ `$28`.
* **Null headers.**  Ids `$00` and `$0F-$27` (requests `$19-$2F` among them) have header
  pointer `$0000`; the driver would read its "header" from zero page.
* **DMC path.**  `SndPlayDmc` (`$8567`), `SndDmcTable` (`$8F6C`, 28 entries of rate, DAC,
  address `$C000+64·n`, length) and the drum track's kit command (`$E3`/`$E4`/other
  `$En` → offset 3/`$0F`/`$1B`) are complete but never executed.  Request `$0F` (id `$37`)
  would play entry 2.  The entries look like another game's sample set (many identical
  `$0D,$00,$0E,$2C` rows).
* **Drum track (channel 3).**  `SndParseDrum` (`$84D9`) and `SndDrumMap` (`$8D18`: drums 0-4
  → noise sounds 1-5, drums 5-B → DMC ids `$37-$3B`) are unused; no header uses channel 3.
  Sounds 1-5 are therefore unreachable.
* **Dead update entry.**  `$8142-$8162` (`SndUpdateDivided`): a speed divider driven by
  `$EE` (`snd_speed_div`) and a pause check (`$0500` vs `snd_pause` `$0569`, then
  `SndSetPause` `$80F6`).  The NMI enters at `SndUpdateChannels` (`$8163`), after it.
  In `SndUpdateChannel`, if `snd_pause` were set only a sound with id `$27` would keep
  playing; `$0569` is never written.
* **`SndStub`** (`$8D09`) compares A with `$32`/`$36`, loads Y = `$31`/`$3D` and A = 7; it
  is called on every channel update and from `SndDrumSfx`, and its results are
  thrown away.
* **Unused commands** (never in the game's data): `$E6`, `$E7`, `$E8`, `$EB` vibrato and
  the vibrato shapes `$29-$30`, `$EC` echo, `$ED/$EF` detune, `$EE`, `$F0-$FA`, `$FC`, `$FD`
  call/return, and envelope "linear decay" (`SndEnvLinear` `$82F5`).  Envelopes other
  than `$17` are never used.
* **Stray `$FD` bytes** follow each of the music's final `$FE $FF lo hi` jumps (`$9146`,
  `$91FE`, `$92A8`); they can never be read.
* **Duplicates.**  SFX `$0D` = `$07`, `$0E` = `$0B`, sounds 2 = 1 and 5 = 4 (same streams or
  byte-identical copies).
* **Unreferenced helpers** `StopSound` `$E517` and `PlaySound` `$E51D` (engine.sym), and
  five unreachable `lda #$FE / sta $05CD / rts` stubs after `jmp LC676`
  (`$C800`, `$C94E`, `$CA2F`, `$CB29`, `$CCF1`).
* **Echo ring overlaps `sound_request`.**  `snd_echo_hi` (`$05C9`) is indexed 0-3 for pulse 1 and
  4-7 for pulse 2, so it covers `$05C9-$05D0`: pulse 1 echo would overwrite `snd_drum_pending`
  (`$05CB`) and pulse 2 echo would overwrite **`sound_request` (`$05CD`)** and `$05CE-$05D0`.
  Nothing uses the `$EC` echo command, so this never happens.
* `SndEndSfxPulse` stores X in `$058A` (`snd_unused_58a`) and the raw-format header stores the
  channel-4 sweep byte in `$057A` (`snd_sfx_sweep`); neither is ever read.  `snd_ch_last_hi`
  (`$0555`, [6]) skips channel 3, and its slot 3 (`$0558`) is reused as `snd_cur_channel`.

## 11. Names added in round 2

ROM offset = CPU address + `$C000`.

### Zero page

| Addr | Name | Use |
|---|---|---|
| `$F0/$F1` | `snd_data_ptr`, `snd_data_ptr_hi` | stream pointer of the channel being parsed (`(snd_data_ptr),y`) |
| `$F2/$F3` | `snd_tmp`, `snd_tmp_hi` | scratch; envelope / vibrato table pointer; target of every `JMP ($00F2)` dispatch; saved X in `SndResetChannels` |
| `$F4/$F5` | `snd_tmp2`, `snd_tmp2_hi` | scratch; saved X/Y in `SndLoadHeader`; 16-bit product in `SndCalcRelease`; loop counts |
| `$F6/$F7` | `snd_load_ptr`, `_hi` | `SndLoadHeader`: first byte of the claimed stream (chooses raw/music format) |
| `$F8/$F9` | `snd_hdr_ptr`, `_hi` | `SndLoadHeader`: sound header |
| `$FA` | `snd_hdr_count` | `SndLoadHeader`: header entries left |
| `$FC/$FD` | `snd_period`, `snd_period_hi` | period being computed and written |

`$FB`, `$FE` and `$FF` are not used.  The driver never touches the engine's temporaries `$00-$17`.

### RAM

| Addr | Name | Use |
|---|---|---|
| `$0500` | `snd_pause_req` | read only by the dead `SndUpdateDivided` |
| `$0508-$050C` | `snd_pulse2_sound`, `snd_tri_sound`, `snd_drumtrk_sound`, `snd_sfx_pulse_sound`, `snd_sfx_noise_sound` | elements 1-5 of `snd_ch_sound` (accessed directly by the stop-all code and `SndApuGate`) |
| `$0516`, `$0517` | `snd_drumtrk_flags`, `snd_sfx_pulse_flags` | elements 3 and 4 of `snd_ch_flags` |
| `$0563` | `snd_tri_param` | element 2 of `snd_ch_volume`: triangle linear-counter parameter |
| `$057A` | `snd_sfx_sweep` | write-only |
| `$058A` | `snd_unused_58a` | write-only |
| `$059D`, `$059F` | `snd_ch_env_loop_count`, `snd_ch_env_loop_pos` | envelope `$FE nn` counter and `$FB` position |
| `$05A7` | `snd_ch_decay_timer` | release decay countdown |
| `$05AB`, `$05AD`, `$05AF` | `snd_ch_vib_delay`, `snd_ch_vib_hold`, `snd_ch_vib_depth` | vibrato delay (frames), hold counter (`$FF` = shape ended), depth *(partly guess)* |
| `$05B3`, `$05B5`, `$05B7` | `snd_ch_vib_pos`, `snd_ch_vib_loop_pos`, `snd_ch_vib_loop_count` | position, `$FB` position and `$FE` counter in the vibrato shape |
| `$05BD` | `snd_ch_echo_pos` | echo ring write index (0-3) |
| `$05CB` | `snd_drum_pending` | sound id kept across the `SndStub` call in `SndDrumSfx` |

### Routines and shared code paths

| CPU | Name | Notes |
|---|---|---|
| `$812E` | `SndRestorePeriod` | tail of `SndRestorePulse1`: rewrite the saved period |
| `$8181` | `SndUpdateRts` | shared `RTS` |
| `$81D5`, `$81DE`, `$81ED` | `SndUpdateEffects`, `SndUpdateVibrato`, `SndUpdateEnvelope` | per-frame part of `SndUpdateChannel` |
| `$820D` | `SndEchoReplay` | echo: re-push the base period |
| `$8259`, `$82BE` | `SndEnvRead`, `SndEnvControl` | envelope byte reader and its `$FB/$FE/$FF` handling |
| `$8283` | `SndSetEnvLevel` | store the level, fall into `SndWriteVolume` |
| `$8333` | `SndApplyReleaseMode` | release-mode bit 1 -> `snd_ch_fx` bit 5 |
| `$834D`, `$834E` | `SndEnvRts`, `SndReleaseFixedLevel` | |
| `$8424`, `$8439`, `$844F` | `SndVibScale`, `SndVibAddPeriod`, `SndVibSubPeriod` | vibrato offset × depth, added to / subtracted from the base period |
| `$8469` | `SndVibControl` | vibrato shape `$FB/$FE/$FF` |
| `$8560`, `$8570` | `SndPlayDrumDmc`, `SndPlayDmcEntry` | DMC path (dead) |
| `$862F` | `SndRawFrame` | one raw-format step |
| `$86D1` | `SndNoteLinearEnv` | note start with a linear-decay envelope |
| `$86F9` | `SndResetVolumeMode` | |
| `$8710` | `SndNoteTransposeDown` | negative transpose via `SndPeriodTableLow` |
| `$8782`, `$8783`, `$878E` | `SndNoteIndex`, `SndNoteLookup`, `SndNoteOctaveShift` | period lookup and octave shift |
| `$8805`, `$8807`, `$8817` | `SndWritePeriodForce`, `SndWritePeriodHiA`, `SndWritePeriodLo` | parts of `SndWritePeriod` |
| `$889D` | `SndDrumDuration` | drum track (dead) |
| `$88A8` | `SndSetDurationA` | `SndSetDuration` with the length in A (used by rests) |
| `$899C` | `SndParseRelease` | release byte, shared by `$Dn` and `$E8` |
| `$89BD` | `SndInstrumentTriangle` | `$Dn aa` on the triangle |
| `$8B15`, `$8B41`, `$8B4D`, `$8B57`, `$8B65` | `SndLoopBack`, `SndContinueParse`, `SndLoopCount`, `SndJumpToChannelPtr`, `SndLoopDone` | `$FE` loop / jump handling |
| `$8C02` | `SndCmdReturn` | `$FD` inside a call |
| `$8C9E` | `SndReadCallTarget` | `$FD lo hi`: channel pointer = operand |

### Data

| CPU | Name | Notes |
|---|---|---|
| `$8D92-$8D9E` | `SndHdrNoise2`-`SndHdrNoise5` | headers of sounds 2-5 (`SndHdrNoise` is sound 1) |
| `$8E04-$8F5D` | `SndEnv00`-`SndEnv28`, `SndVib29`-`SndVib30` | one label per `SndEnvTable` entry (`SndEnvData` = envelope `$00`); `SndEnv17` is the only one used |
| `$8F6D-$8F6F` | `SndDmcTableDac`, `SndDmcTableAddr`, `SndDmcTableLen` | columns 1-3 of `SndDmcTable` (column 0 = rate) |
| `$8FE2`, `$8FEF` | `SndNoiseHit03`, `SndNoiseHit04` | noise streams of sounds 3 and 4/5 (`SndNoiseData` = sounds 1/2) |
| `$92AD-$941D` | `SndSfx06Ch4` … `SndSfx0ECh5` | SFX streams, named `SndSfx<id>Ch<channel>`: `06`-`09`, `0C`, `0D` on channel 4; `0A`, `0B`, `0E` on channels 4 and 5 |
| `$945C` | `SndUnusedSpace` | `$945C-$9FFF`, zeros |

The music streams keep their round-1 names `SndMusicPulse1/2` and `SndMusicTriangle`.
