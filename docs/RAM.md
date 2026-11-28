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

`$00-$17` are shared temporaries; their calling conventions are described in
[`game/engine.md`](game/engine.md) §14. The names say the usual role; the same byte is reused
by unrelated routines.

| Addr | Name | Size | Meaning | Conf |
|---|---|---|---|---|
| `$00-$01` | ptr0, ptr0_hi | 2 | pointer (map header, palette sources, Reset clear pointer, `SetSpriteChrBanks` CHR address, `UploadNametable` PPU address); `MemFill` fill byte; `Mul8` operands; raw pad 1/2 bytes in `ReadPadsRaw` | S |
| `$02-$03` | ptr1, ptr1_hi | 2 | destination pointer (`MemFill`/`MemCopy`, `QueueNametableRect`/`QueueAttributeRect` PPU address); `Mul8` product; second raw pad read | S |
| `$04-$05` | ptr2, ptr2_hi | 2 | source pointer (headers, palettes, metasprite records, nametable data, metatiles) — the most-used indirect pointer | S |
| `$06-$07` | count, count_hi | 2 | 16-bit byte count (`MemFill`, `MemCopy`, `UploadNametable`); rect width/height; sprite counter; a pointer in banks 11/14; `WordToDecimal` input | S |
| `$08-$0B` | — | 4 | unused | S |
| `$0C` | unset_0c | 1 | read by bank 6 (`L06_B19E`, `cmp $0C`, probably a missing `#`); nothing writes it, so it stays 0 | S |
| `$0D` | soft_sp | 1 | stack pointer for the unused SoftStack routines | S |
| `$0E` | tmp0 | 1 | scratch (`AddToWordArray` addend lo, `QueueAttributeRect`) | S |
| `$0F` | tmp1 | 1 | scratch (RNG, pads, nametable select, loop counts, edge margin for `MapColPastEdge`/`MapRowPastEdge`) | S |
| `$10-$11` | ptr4, ptr4_hi | 2 | `JumpTableDispatch` return address; `BuildMapRow/Column` counter; `WordToDecimal` digits `$10-$14` | S |
| `$12-$15` | arg0-arg3 | 4 | world position arguments: y = `arg0/arg1` (`arg1` = screen row), x = `arg2/arg3` (`arg3` = screen column) for `GetMapAttrAt` (bank 6) and the dead `GetMap*At`/`ProjectWorld*`; `JumpTableDispatch` target (`$12/$13`) | S |
| `$16` | tmp2 | 1 | scratch: metatile index in a map screen; `DrawObjects` index; x for `ScreenPosToVramAddr` | S |
| `$17` | tmp3 | 1 | scratch: offset in the map screen-pointer table; nametable number for `UploadNametable`; y for `ScreenPosToVramAddr` | S |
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
| `$26-$28` | frame_counter, frame_counter_mid, frame_counter_hi | 3 | incremented once per presented frame (not on lag frames) | V |
| `$29-$2B` | vblank_clear0-2 | 3 | cleared every NMI, never read | S |
| `$2C` | vram_queue_read | 1 | consumer index into the `$0300` ring | S |
| `$2D` | vram_queue_write | 1 | producer index into the `$0300` ring | S |
| `$2E` | cursor_col | 1 | used only by the unreferenced `Cursor*` helpers (text cursor? G) | S |
| `$2F` | cursor_row | 1 | likewise | S |
| `$30` | prg_bank_8000 | 1 | shadow of `$4107` | V |
| `$31` | prg_bank_a000 | 1 | shadow of `$4108` (11 on the map) | V |
| `$32-$33` | — | 2 | unused | S |
| `$34` | pad1_new | 1 | pad 1 buttons newly pressed (A B Sel St U D L R = bits 7-0) | V |
| `$35` | pad2_new | 1 | pad 2 newly pressed (never read) | S |
| `$36` | pad1_held | 1 | pad 1 buttons held | V |
| `$37` | pad2_held | 1 | pad 2 held (never read) | S |
| `$38` | oam_index | 1 | next free byte in the OAM buffer | V |
| `$39` | saved_sp | 1 | S saved during the stack-pull row/column uploads | S |
| `$3A-$3B` | irq_vector, irq_vector_hi | 2 | IRQ handler (`$FCC3`) | V |
| `$3C-$3D` | nmi_vector, nmi_vector_hi | 2 | vblank handler (`$FC36`) | V |
| `$3E` | nmi_flags | 1 | bit 7 = frame not ready (NMI skips the uploads); bit 5 = set by the dead DrawObjects | V |
| `$3F` | — | 1 | unused | S |
| `$40` | rng_seed | 1 | LCG `x*21+1`, stepped by EndFrame; never read | V |
| `$41-$46` | chr_bank_bg0, bg1, sp0-sp3 | 6 | CHR bank shadows -> `$2016,$2017,$2012-$2015` (map: `00 02 06 07 08 09`) | V |
| `$47` | irq_enable | 1 | scanline IRQ on/off (always 0) | S |
| `$48` | chr_base | 1 | CHR bank offset from boot parameter `$01FE` (0) | S |
| `$49` | boot_param | 1 | from `$01FF`, never used | S |
| `$4A` | screen_layout | 1 | screen header +0: nametable layout (`LoadScreenLayout0-3`) | V |
| `$4B` | screen_videoctrl | 1 | header +1: bits ORed into `$2010` | V |
| `$4C-$4D` | screen_chr_bg0/1 | 2 | header +4/+5: BG CHR banks | V |
| `$4E` | screen_nt_index | 1 | header +8: nametable data index (1 KiB units from bank 5) | V |
| `$4F` | screen_nt_offset | 1 | header +9: low byte of the nametable data address | S |
| `$50-$51` | screen_palette_ptr, screen_palette_ptr_hi | 2 | header +10/+11: BG palette pointer | S |
| `$52` | screen_id | 1 | screen number for LoadScreen | V |
| `$53` | screen_chrhigh | 1 | header +6: ORed into `$2018` | S |
| `$54` | screen_hdr7 | 1 | header +7: stored, never read | S |
| `$55` | screen_nt_select | 1 | low 2 bits -> `$2000` nametable select | S |
| `$56` | screen_hdr3 | 1 | header +3: stored, never read | S |
| `$57` | screen_hdr2 | 1 | header +2: stored, never read | S |
| `$58-$59` | screen_scroll_y/x | 2 | initial scroll for LoadScreen (also added by the dead `ProjectWorld*`) | S |
| `$5A-$5B` | — | 2 | unused | S |
| `$5C` | scrollmap_id | 1 | scroll map number | S |
| `$5D` | — | 1 | unused | S |
| `$5E-$5F` | cam_screen_row/col | 2 | scroll map: camera screen | S |
| `$60-$61` | build_screen_row/col | 2 | row/column builders: screen being built (work copies of `$5E/$5F`) | S |
| `$62-$63` | cam_meta_row/col | 2 | metatile within the screen (0-15) | S |
| `$64-$65` | build_meta_row/col | 2 | builders: metatile being built | S |
| `$66-$67` | cam_tile_row/col | 2 | nametable tile row (0-29) and column (0-31) at the camera edge | S |
| `$68-$69` | build_tile_row/col | 2 | builders: nametable tile row/column being built | S |
| `$6A-$6D` | — | 4 | unused | S |
| `$6E-$6F` | map_height, map_width | 2 | scroll map header +0/+1: size in screens | S |
| `$70-$71` | map_height_meta, _hi | 2 | header +2/+3: height in metatiles (`MapRowPastEdge`) | S |
| `$72-$7D` | scrollmap_screens, _metatiles, _pal_ptr, _coll_screens, _screen_flags, _coll_blocks (each with `_hi`) | 12 | header pointers: `$72` screen table, `$74` metatiles, `$76` palette, `$78` collision screens, `$7A` screen flags, `$7C` collision blocks (header order: `$72,$74,$76,$7A,$78,$7C`) | S |
| `$7E` | scroll_dy | 1 | signed scroll speed y | S |
| `$7F` | scroll_dx | 1 | signed scroll speed x (also read by bank 6) | S |
| `$80` | scroll_allow | 1 | bits 0-3 may scroll R/L/D/U (from screen flags); bit 7 = freeze the flags | S |
| `$81` | scrollmap_bank | 1 | bank of the map data (9) | S |
| `$82` | scrollmap_videoctrl | 1 | map descriptor +1: bits ORed into `$2010` | S |
| `$83-$84` | scrollmap_chr_bg0/1 | 2 | header +6/+7: BG CHR banks | S |
| `$85` | scrollmap_chrhigh | 1 | header +8: ORed into `$2018` | S |
| `$86` | scrollmap_hdr9 | 1 | header +9: stored, never read | S |
| `$87` | scroll_flags | 1 | `$80` = scroller active; bits 0-3 move pending; bit 4 row / bit 5 column buffer ready for the NMI | S |
| `$88-$89` | row_buf_vram, _hi | 2 | PPU address of the row buffer | S |
| `$8A-$8B` | col_buf_vram, _hi | 2 | PPU address of the column buffer | S |
| `$8C-$8D` | cam_y, cam_y_hi | 2 | camera world y (pixels; hi = screen row) | S |
| `$8E-$8F` | cam_x, cam_x_hi | 2 | camera world x (pixels; hi = screen column; bank 6 reads it often) | S |
| `$90-$91` | map_width_meta, _hi | 2 | header +4/+5: width in metatiles (`MapColPastEdge`) | S |
| `$92-$93` | scrollmap_unused92/93 | 2 | cleared by LoadScrollMapData, never read | S |
| `$94` | scrollmap_attr_bank | 1 | bank for map attribute/collision data (9) | S |
| `$95` | map_wrap | 1 | wrap-around bits 6 (x) and 7 (y); never written | S |
| `$96` | — | 1 | unused | S |
| `$97` | word_array_index | 1 | index for the dead `AddToWordArray` (never written) | S |
| `$98-$9C` | — | 5 | unused | S |
| `$9D-$9E` | word_array, word_array_hi | 2+ | word array of the dead `AddToWordArray` (`$9D + 2*index`) | S |
| `$9F-$A8` | — | 10 | unused | S |
| `$A9` | msprite_y | 1 | DrawMetasprite base y | V |
| `$AA` | — | 1 | unused | S |
| `$AB` | msprite_x | 1 | DrawMetasprite base x | S |
| `$AC-$AD` | — | 2 | unused | S |
| `$AE` | msprite_attr | 1 | attribute XOR (bits 0 and 5) | S |
| `$AF-$B2` | — | 4 | unused | S |
| `$B3` | msprite_chr | 1 | tile offset (high nibble); sprite-CHR slot count and start for SetSpriteChrBanks | S |
| `$B4-$EF` | — | 60 | unused (no reference in any bank) | S |
| `$F0-$F1` | snd_data_ptr, _hi | 2 | sound driver: stream pointer of the channel being parsed | S |
| `$F2-$F3` | snd_tmp, _hi | 2 | sound driver scratch / pointer / `JMP ($00F2)` vector | S |
| `$F4-$F5` | snd_tmp2, _hi | 2 | sound driver scratch (saved X/Y in SndLoadHeader, product in SndCalcRelease) | S |
| `$F6-$F7` | snd_load_ptr, _hi | 2 | SndLoadHeader: stream being claimed | S |
| `$F8-$F9` | snd_hdr_ptr, _hi | 2 | SndLoadHeader: sound header | S |
| `$FA` | snd_hdr_count | 1 | SndLoadHeader: channel entries left | S |
| `$FB` | — | 1 | unused | S |
| `$FC-$FD` | snd_period, snd_period_hi | 2 | sound driver: period being computed/written | S |
| `$FE-$FF` | — | 2 | unused | S |

## `$0100-$01FF` (stack page)

| Addr | Name | Size | Meaning | Conf |
|---|---|---|---|---|
| `$0100-$011F` | row_buffer | 32 | one nametable row for FlushRowBuffer (read with `PLA`); the dead launcher also copies `MulticartBankSwitch` here | S |
| `$0120-$013F` | col_buffer | 32 | one nametable column for FlushColumnBuffer | S |
| `$0140-$017F` | attr_shadow | 64 | copy of the attribute table of nametable `$2000` | S |
| `$0180-$01BF` | (attr_shadow+$40) | 64 | copy of the second nametable's attribute table | S |
| `$01C0-$01FF` | — | 64 | hardware stack (S is about `$F7` when idle) | V |
| `$01FD` | boot_in_chrhigh | 1 | at boot: `$2018` value left by the multicart launcher -> vt_chrhigh_shadow (0 here) | S |
| `$01FE` | boot_in_chr_base | 1 | at boot: CHR bank offset -> chr_base (0) | S |
| `$01FF` | boot_in_param | 1 | at boot: game index pushed by the launcher -> boot_param (0) | S |

## `$0200-$02FF` OAM

| Addr | Name | Size | Meaning | Conf |
|---|---|---|---|---|
| `$0200-$02FF` | oam_buffer | 256 | OAM shadow; DMA'd on every presented frame; cleared to Y=`$F8` at the start of each frame (`HideAllSprites` writes the 64 Y bytes `$0200,$0204,…,$02FC` one by one) | V |
| `$0201` / `$0202` / `$0203` | oam_tile, oam_attr, oam_x | 1 each | fields of entry 0; `DrawMetaspriteData` indexes them with X = `oam_index` | S |

## `$0300-$03FF` VRAM queue

| Addr | Name | Size | Meaning | Conf |
|---|---|---|---|---|
| `$0300-$03FF` | vram_queue | 256 | ring buffer of `[hi][lo][ctl][data…]` records (ctl: bit 7 = +32, bit 6 = +1, bits 5-0 = count−1) | S |

## `$0400-$04FF` palette

The 128-byte VT palette is in hardware order: `index = (pix & 3) | pal << 2 | sprite << 4 | (pix >> 2) << 5`,
so it is eight 16-byte blocks alternating BG / sprite for colours 0-3, 4-7, 8-11 and 12-15.

| Addr | Name | Size | Meaning | Conf |
|---|---|---|---|---|
| `$0400-$040F` | palette_buf | 16 | start of the 128-byte palette; BG palettes 0-3, colours 0-3 (`$0400` = backdrop). VT-DMA'd every presented frame | V |
| `$0401`, `$0402` | pal_bg0_c1, pal_bg0_c2 | 1 each | BG palette 0 colours 1/2: swapped every 32 frames on the island map | V |
| `$0408` | pal_bg2_c0 | 1 | BG palette 2 colour 0: the loaders copy the backdrop here | S |
| `$0410-$041F` | pal_spr_c0_3 | 16 | sprite palettes 0-3, colours 0-3 (`$0410` = backdrop copy) | S |
| `$0418` | pal_spr2_c0 | 1 | sprite palette 2 colour 0: backdrop copy | S |
| `$0420`, `$0440`, `$0460` | pal_bg_c4_7, pal_bg_c8_11, pal_bg_c12_15 | 16 each | BG palettes, colours 4-7 / 8-11 / 12-15 | S |
| `$0430`, `$0450`, `$0470` | pal_spr_c4_7, pal_spr_c8_11, pal_spr_c12_15 | 16 each | sprite palettes, colours 4-7 / 8-11 / 12-15 (`LoadSpritePalette` writes `+X..+X+3` of each block) | S |
| `$0480-$04FF` | palette_buf_hi | 128 | second bytes of the 2-byte source colours (always 0, never uploaded) | S |
| `$04A0`, `$04C0`, `$04E0` | pal_hi_bg_c4_7, pal_hi_bg_c8_11, pal_hi_bg_c12_15 | 16 each | the BG parts of palette_buf_hi | S |
| `$04FF` | pal_hi_last | 1 | written to `$3FFF` after the NTSC palette DMA | S |

## `$0500-$05FF` sound

All sound RAM belongs to the bank-10 driver; arrays marked [6] are indexed by driver channel
(0 pulse 1, 1 pulse 2, 2 triangle, 3 drum track, 4 pulse-1 SFX, 5 noise SFX), [3] by the music
channels, [2] by the two pulse music channels. See [`game/sound.md`](game/sound.md) §11 for the full table.

| Addr | Name | Size | Meaning | Conf |
|---|---|---|---|---|
| `$0500` | snd_pause_req | 1 | compared with snd_pause by the dead SndUpdateDivided; never written | S |
| `$0501` | snd_ch_timer | [6] | frames until the next event | S |
| `$0507` | snd_ch_sound | [6] | id of the sound owning the channel (0 = free). Elements have their own names: `$0508` snd_pulse2_sound, `$0509` snd_tri_sound, `$050A` snd_drumtrk_sound, `$050B` snd_sfx_pulse_sound (≠ 0 mutes the music's pulse 1), `$050C` snd_sfx_noise_sound | V |
| `$050D` | snd_ch_unit | [6] | frames per length unit | S |
| `$0513` | snd_ch_flags | [6] | format, envelope phase, loop/call, rest, sweep flags; `$0516` snd_drumtrk_flags, `$0517` snd_sfx_pulse_flags | S |
| `$0519` | snd_ch_loop_count | [6] | `$FE nn` counter | S |
| `$0525` / `$052B` | snd_ch_ptr_lo / _hi | [6] each | stream pointers | V |
| `$0531` / `$0537` | snd_ch_loop_lo / _hi | [6] each | `$FB` loop addresses | S |
| `$0549` / `$054F` | snd_ch_ret_lo / _hi | [6] each | `$FD` call return addresses | S |
| `$0555` | snd_ch_last_hi | [6] | last period high written; slot 3 (`$0558`) is never used for it and holds snd_cur_channel | S |
| `$0558`, `$055D`, `$055E` | snd_cur_channel, snd_cur_regofs, snd_cur_sound | 1 each | driver globals | S |
| `$055B` | snd_ch_env_level | [2] | envelope level | S |
| `$0561` | snd_ch_volume | [3] | volume / attenuation nibble; `$0563` = snd_tri_param (triangle linear parameter) | S |
| `$0564`, `$0569`, `$056A`, `$0570` | snd_tri_timer, snd_pause, snd_speed_div, snd_speed_count | 1 each | triangle cut timer; dead pause and speed-divider state | S |
| `$0567`, `$056D`, `$0572`, `$0586` | snd_ch_ctrl, snd_ch_atten, snd_ch_fx, snd_ch_detune | arrays | control bits, attenuation, effect flags, detune | S |
| `$057A` | snd_sfx_sweep | 1 | last sweep byte of a channel-4 raw header (write-only) | S |
| `$0584` | snd_dmc_kit | 1 | DMC kit offset (dead) | S |
| `$0589`, `$058A` | snd_tri_linear, snd_unused_58a | 1 each | last `$4008` value; X stored by SndEndSfxPulse, never read | S |
| `$058B`, `$058E` | snd_ch_octave, snd_ch_transpose | arrays | octave, transpose | S |
| `$0591` / `$0594` | snd_ch_period_lo / _hi | [3] each | base period of the note | S |
| `$0597`, `$0599`, `$059B`, `$059D`, `$059F` | snd_ch_envelope, snd_ch_env_timer, snd_ch_env_pos, snd_ch_env_loop_count, snd_ch_env_loop_pos | [2] each | envelope state | S |
| `$05A1`, `$05A3`, `$05A5`, `$05A7` | snd_ch_release_at, snd_ch_release_frac, snd_ch_decay_rate, snd_ch_decay_timer | [2] each | release/decay state | S |
| `$05A9` | snd_ch_last_lo | [2] | last period low written | S |
| `$05AB`, `$05AD`, `$05AF`, `$05B1`, `$05B3`, `$05B5`, `$05B7` | snd_ch_vib_delay, snd_ch_vib_hold, snd_ch_vib_depth, snd_ch_vib_table, snd_ch_vib_pos, snd_ch_vib_loop_pos, snd_ch_vib_loop_count | [2] each | vibrato state (only reachable through the unused `$EB` command) | S |
| `$05B9`, `$05BB`, `$05BD`, `$05BF` | snd_ch_release_mode, snd_ch_echo, snd_ch_echo_pos, snd_ch_decay | [2] each | release mode, echo setting, echo ring index, decay | S |
| `$05C1` / `$05C9` | snd_echo_lo / _hi | 8 each | ring of the last 4 periods per pulse channel (index = echo_pos, +4 for pulse 2). `snd_echo_hi` runs to `$05D0` and so **overlaps** `$05CB` and `sound_request` `$05CD`; harmless only because the `$EC` echo command is never used | S |
| `$05CB` | snd_drum_pending | 1 | sound id saved by the dead SndDrumSfx | S |
| `$05CD` | sound_request | 1 | `$FF` idle, `$FE` stop all, otherwise the sound number to start (written by banks 6, 11, 14) | S |
| `$05CE-$05FF` | — | 50 | unused (`$05CE-$05D0` are the tail of snd_echo_hi) | S |

## `$0600-$06FF` game state

| Addr | Name | Size | Meaning | Conf |
|---|---|---|---|---|
| `$0600-$06FE` | — | 255 | game-flow variables for the island map and stages (banks 6, 11, 14); cleared with MemFill by `L11_BCA3` and by a loop in `LC6FC`. `$06DC-$06FE` is backed up to `$6C00`. See the game-flow documentation | S |
| `$06FF` | — | 1 | map palette-cycle countdown (32 frames) | V |

## `$0700-$07FF`

| Addr | Name | Size | Meaning | Conf |
|---|---|---|---|---|
| `$0700-$07FF` | unused_page7 | 256 | unused (cleared by Init, stays 0) | V |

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
