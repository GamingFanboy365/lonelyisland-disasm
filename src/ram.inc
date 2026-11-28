; RAM variables (authoritative list of RAM names).  See docs/RAM.md.

ptr0                     = $0000  ; pointer lo; Mul8 multiplicand; MemFill fill byte; UploadNametable PPU address lo; ReadPadsRaw pad 1 raw
ptr0_hi                  = $0001  ; pointer hi; Mul8 multiplier; UploadNametable PPU address hi; ReadPadsRaw pad 2 raw
ptr1                     = $0002  ; destination pointer (MemFill/MemCopy, QueueNametableRect VRAM address); Mul8 product lo
ptr1_hi                  = $0003  ; destination pointer hi; Mul8 product hi
ptr2                     = $0004  ; source pointer: headers, metasprites, palettes, nametable data (most-used indirect pointer)
ptr2_hi                  = $0005  ; source pointer hi
count                    = $0006  ; 16-bit byte count (MemFill/MemCopy/UploadNametable); rect width; sprite counter; also a pointer in bank 11/14
count_hi                 = $0007  ; count hi; rect height
unset_0c                 = $000C  ; never written (0): bank 6 L06_B19E does cmp $0C, probably a missing '#' (cmp #$0C nearby)
soft_sp                  = $000D  ; software stack pointer for the unused SoftStack* routines
tmp0                     = $000E  ; scratch byte (AddToWordArray: tmp0/tmp1 = word to add)
tmp1                     = $000F  ; scratch byte: RandomStep, UpdatePadState, nametable select, edge margin for MapCol/RowPastEdge, loop counts
ptr4                     = $0010  ; JumpTableDispatch return address; BuildMapRow/Column metatile counter; WordToDecimal digits $10-$14
ptr4_hi                  = $0011  ; JumpTableDispatch return address hi
arg0                     = $0012  ; world y lo (GetMapAttrAt & co., ProjectWorld*, GetMap*At); JumpTableDispatch target lo (JMP ($0012))
arg1                     = $0013  ; world y hi = map screen row; JumpTableDispatch target hi
arg2                     = $0014  ; world x lo
arg3                     = $0015  ; world x hi = map screen column (signed in ProjectWorldX)
tmp2                     = $0016  ; scratch: metatile index in a screen (map builders); x for ScreenPosToVramAddr; DrawObjects index
tmp3                     = $0017  ; scratch: screen-table offset (map builders); nametable number (UploadNametable); y for ScreenPosToVramAddr
ppuctrl_shadow           = $0018  ; written to $2000 every NMI
ppumask_shadow           = $0019  ; written to $2001 every NMI
scroll_x                 = $001A  ; written to $2005 every NMI
scroll_y                 = $001B  ; written to $2005 every NMI
irq_ppuaddr_hi           = $001C  ; IrqRasterSplit: first $2006 write (unused)
irq_ppuaddr_lo           = $001D  ; IrqRasterSplit: second $2006 write (unused)
mirroring_shadow         = $001E  ; written to $4106 every NMI
irq_scanline             = $001F  ; scanline IRQ latch value ($FF at init)
irq_ppuctrl              = $0020  ; IrqRasterSplit: $2000 value (unused)
irq_ppumask              = $0021  ; IrqRasterSplit: $2001 value (unused)
irq_scroll_x             = $0022  ; IrqRasterSplit: $2005 first write (unused)
irq_scroll_y             = $0023  ; IrqRasterSplit: $2005 second write (unused)
vt_videoctrl_shadow      = $0024  ; written to $2010 every NMI
vt_chrhigh_shadow        = $0025  ; written to $2018 every NMI
frame_counter            = $0026  ; 24-bit, incremented every completed frame ($26-$28)
frame_counter_mid        = $0027  ; frame_counter byte 1
frame_counter_hi         = $0028  ; frame_counter byte 2
vblank_clear0            = $0029  ; cleared every vblank by VblankDefault, never read
vblank_clear1            = $002A  ; cleared every vblank, never read
vblank_clear2            = $002B  ; cleared every vblank, never read
vram_queue_read          = $002C  ; read index into the $0300 VRAM queue ring
vram_queue_write         = $002D  ; write index into the $0300 VRAM queue ring
cursor_col               = $002E  ; only used by the unreferenced Cursor* helpers (guess: text cursor column)
cursor_row               = $002F  ; only used by the unreferenced Cursor* helpers (guess: text cursor row)
prg_bank_8000            = $0030  ; current $8000 bank
prg_bank_a000            = $0031  ; current $A000 bank
pad1_new                 = $0034  ; buttons newly pressed this frame, pad 1 (A B Sel Start U D L R = bit 7..0)
pad2_new                 = $0035  ; buttons newly pressed this frame, pad 2
pad1_held                = $0036  ; buttons held, pad 1
pad2_held                = $0037  ; buttons held, pad 2
oam_index                = $0038  ; next free byte in the $0200 OAM buffer
saved_sp                 = $0039  ; S saved by the stack-pull row/column uploads
irq_vector               = $003A  ; IRQ calls JMP ($003A); $FCC3 at init, never changed
irq_vector_hi            = $003B  ; high byte of irq_vector ($FC)
nmi_vector               = $003C  ; NMI calls JMP ($003C); $FC36 at init, never changed
nmi_vector_hi            = $003D  ; high byte of nmi_vector ($FC)
nmi_flags                = $003E  ; bit 7 set: frame not ready, skip the per-frame video updates; bit 5: objects being drawn (dead code)
rng_seed                 = $0040  ; LCG x*21+1, stepped by EndFrame; never read by the game
chr_bank_bg0             = $0041  ; -> $2016
chr_bank_bg1             = $0042  ; -> $2017
chr_bank_sp0             = $0043  ; -> $2012
chr_bank_sp1             = $0044  ; -> $2013
chr_bank_sp2             = $0045  ; -> $2014
chr_bank_sp3             = $0046  ; -> $2015
irq_enable               = $0047  ; 0 = scanline IRQ off (always), 1 = on
chr_base                 = $0048  ; CHR bank offset from $01FE at boot (multicart relocation; 0 here)
boot_param               = $0049  ; copied from $01FF at boot, never used
screen_layout            = $004A  ; screen header +0: nametable layout (JumpTableDispatch index)
screen_videoctrl         = $004B  ; screen header +1: bits ORed into $2010
screen_chr_bg0           = $004C  ; screen header +4: BG CHR bank 0
screen_chr_bg1           = $004D  ; screen header +5: BG CHR bank 1
screen_nt_index          = $004E  ; screen header +8: nametable data index (1 KiB units from bank 5)
screen_nt_offset         = $004F  ; screen header +9: low byte of the nametable data address
screen_palette_ptr       = $0050  ; screen header +10/+11: pointer to 64 two-byte BG colours
screen_palette_ptr_hi    = $0051  ; screen header +11
screen_id                = $0052  ; screen number for LoadScreen
screen_chrhigh           = $0053  ; screen header +6: ORed into $2018 (bit 3 BKPAGE)
screen_hdr7              = $0054  ; screen header +7: stored, never read
screen_nt_select         = $0055  ; low 2 bits -> $2000 nametable select
screen_hdr3              = $0056  ; screen header +3: stored, never read
screen_hdr2              = $0057  ; screen header +2: stored, never read
screen_scroll_y          = $0058  ; initial scroll_y for LoadScreen
screen_scroll_x          = $0059  ; initial scroll_x for LoadScreen
scrollmap_id             = $005C  ; scroll map number for LoadScrollMap
cam_screen_row           = $005E  ; scroll map: screen row of the camera
cam_screen_col           = $005F  ; scroll map: screen column of the camera
build_screen_row         = $0060  ; map row/column builders: screen row being built (work copy of cam_screen_row)
build_screen_col         = $0061  ; screen column being built
cam_meta_row             = $0062  ; scroll map: metatile row (0-15) inside the screen
cam_meta_col             = $0063  ; scroll map: metatile column (0-15) inside the screen
build_meta_row           = $0064  ; metatile row (0-15) being built
build_meta_col           = $0065  ; metatile column (0-15) being built
cam_tile_row             = $0066  ; scroll map: nametable tile row (0-29) at the top edge
cam_tile_col             = $0067  ; scroll map: nametable tile column (0-31) at the left edge
build_tile_row           = $0068  ; nametable tile row (0-29) being built
build_tile_col           = $0069  ; nametable tile column (0-31) being built
map_height               = $006E  ; scroll map header +0: height in screens
map_width                = $006F  ; scroll map header +1: width in screens
map_height_meta          = $0070  ; scroll map header +2: map height in metatiles (16-bit)
map_height_meta_hi       = $0071  ; header +3
scrollmap_screens        = $0072  ; pointer: screen pointer table
scrollmap_screens_hi     = $0073  ; high byte of scrollmap_screens
scrollmap_metatiles      = $0074  ; pointer: 5-byte metatiles
scrollmap_metatiles_hi   = $0075  ; high byte of scrollmap_metatiles
scrollmap_pal_ptr        = $0076  ; pointer: BG palette
scrollmap_pal_ptr_hi     = $0077  ; high byte of scrollmap_pal_ptr
scrollmap_coll_screens   = $0078  ; pointer: collision screen pointer table
scrollmap_coll_screens_hi = $0079  ; high byte of scrollmap_coll_screens
scrollmap_screen_flags   = $007A  ; pointer: one byte per screen
scrollmap_screen_flags_hi = $007B  ; high byte of scrollmap_screen_flags
scrollmap_coll_blocks    = $007C  ; pointer: 4-byte collision blocks
scrollmap_coll_blocks_hi = $007D  ; high byte of scrollmap_coll_blocks
scroll_dy                = $007E  ; signed scroll speed y (pixels/frame)
scroll_dx                = $007F  ; signed scroll speed x (pixels/frame)
scroll_allow             = $0080  ; bits 0-3 = right/left/down/up allowed (from screen flags); bit 7 = ?
scrollmap_bank           = $0081  ; bank holding the scroll map data
scrollmap_videoctrl      = $0082  ; map descriptor +1: bits ORed into $2010
scrollmap_chr_bg0        = $0083  ; (+ ($48+2)*16) -> chr_bank_bg0
scrollmap_chr_bg1        = $0084
scrollmap_chrhigh        = $0085  ; map header +8: ORed into $2018
scrollmap_hdr9           = $0086  ; map header +9: stored, never read
scroll_flags             = $0087  ; $80 = engine active; bits 0-3 move R/L/D/U pending; bit 4 row / bit 5 column buffer ready
row_buf_vram             = $0088  ; 16-bit PPU address for FlushRowBuffer
row_buf_vram_hi          = $0089  ; high byte of row_buf_vram
col_buf_vram             = $008A  ; 16-bit PPU address for FlushColumnBuffer
col_buf_vram_hi          = $008B  ; high byte of col_buf_vram ($20)
cam_y                    = $008C  ; 16-bit camera world y
cam_y_hi                 = $008D  ; camera world y hi (= screen row)
cam_x                    = $008E  ; 16-bit camera world x
cam_x_hi                 = $008F  ; camera world x hi (= screen column; read often by bank 6)
map_width_meta           = $0090  ; scroll map header +4: map width in metatiles (16-bit)
map_width_meta_hi        = $0091  ; header +5
scrollmap_unused92       = $0092  ; cleared by LoadScrollMapData, never read
scrollmap_unused93       = $0093  ; cleared by LoadScrollMapData, never read
scrollmap_attr_bank      = $0094  ; bank holding the map attribute/collision data (9)
map_wrap                 = $0095  ; bit 6 wrap horizontally, bit 7 vertically (never set)
word_array_index         = $0097  ; index for the dead AddToWordArray (never written)
word_array               = $009D  ; word array used only by the dead AddToWordArray
word_array_hi            = $009E  ; (high byte of the first word)
msprite_y                = $00A9  ; DrawMetasprite base y
msprite_x                = $00AB  ; DrawMetasprite base x
msprite_attr             = $00AE  ; DrawMetasprite attribute XOR (bits 0 and 5 used)
msprite_chr              = $00B3  ; high nibble: tile offset; low bits: sprite CHR slot count for SetSpriteChrBanks
snd_data_ptr             = $00F0  ; (2) driver pointer to the current stream byte (driver-only zero page $F0-$FD)
snd_data_ptr_hi          = $00F1  ; high byte of snd_data_ptr
snd_tmp                  = $00F2  ; driver scratch / pointer lo: envelope and table pointers, JMP ($00F2) dispatch, saved X/Y
snd_tmp_hi               = $00F3  ; high byte of snd_tmp
snd_tmp2                 = $00F4  ; scratch: saved X in SndLoadHeader, product lo in SndCalcRelease, loop counts
snd_tmp2_hi              = $00F5  ; scratch: saved Y in SndLoadHeader, product hi in SndCalcRelease
snd_load_ptr             = $00F6  ; SndLoadHeader: start of the channel stream being claimed (first byte picks the format)
snd_load_ptr_hi          = $00F7
snd_hdr_ptr              = $00F8  ; SndLoadHeader: pointer to the sound header
snd_hdr_ptr_hi           = $00F9
snd_hdr_count            = $00FA  ; SndLoadHeader: channel entries left in the header
snd_period               = $00FC  ; (2) period being written
snd_period_hi            = $00FD  ; high byte of snd_period
row_buffer               = $0100  ; 32 tiles for FlushRowBuffer
col_buffer               = $0120  ; 32 tiles for FlushColumnBuffer
attr_shadow              = $0140  ; 2 x 64-byte copies of the attribute tables
boot_in_chrhigh          = $01FD  ; at boot: chrhigh hand-off from the multicart launcher (-> vt_chrhigh_shadow)
boot_in_chr_base         = $01FE  ; at boot: CHR bank offset hand-off (-> chr_base)
boot_in_param            = $01FF  ; at boot: game index pushed by the launcher (-> boot_param)
oam_buffer               = $0200  ; 256-byte OAM shadow, DMA'd every NMI
oam_tile                 = $0201  ; OAM entry 0 tile (DrawMetaspriteData writes $0201,x)
oam_attr                 = $0202  ; OAM entry 0 attributes
oam_x                    = $0203  ; OAM entry 0 x
vram_queue               = $0300  ; 256-byte ring of VRAM write records
palette_buf              = $0400  ; 128-byte palette, VT DMA to $3F00 every NMI
pal_bg0_c1               = $0401  ; BG palette 0 colour 1 (island-map colour cycling)
pal_bg0_c2               = $0402  ; BG palette 0 colour 2 (island-map colour cycling)
pal_bg2_c0               = $0408  ; BG palette 2 colour 0 (copy of the backdrop)
pal_spr_c0_3             = $0410  ; sprite palettes 0-3, colours 0-3 (VT order); $0410 = copy of the backdrop
pal_spr2_c0              = $0418  ; sprite palette 2 colour 0 (copy of the backdrop)
pal_bg_c4_7              = $0420  ; BG palettes 0-3, colours 4-7
pal_spr_c4_7             = $0430  ; sprite palettes, colours 4-7
pal_bg_c8_11             = $0440  ; BG palettes, colours 8-11
pal_spr_c8_11            = $0450  ; sprite palettes, colours 8-11
pal_bg_c12_15            = $0460  ; BG palettes, colours 12-15
pal_spr_c12_15           = $0470  ; sprite palettes, colours 12-15
palette_buf_hi           = $0480  ; second bytes of the 2-byte colours (COLCOMP only; never uploaded)
pal_hi_bg_c4_7           = $04A0  ; second colour bytes for $0420 (COLCOMP only)
pal_hi_bg_c8_11          = $04C0  ; second colour bytes for $0440
pal_hi_bg_c12_15         = $04E0  ; second colour bytes for $0460
pal_hi_last              = $04FF  ; last byte of palette_buf_hi; written to $3FFF after the NTSC palette DMA
snd_pause_req            = $0500  ; compared with snd_pause by the dead SndUpdateDivided; never written (0)
snd_ch_timer             = $0501  ; [6] frames left before the next event is read
snd_ch_sound             = $0507  ; [6] sound id owning the channel (0 = idle); also the priority
snd_pulse2_sound         = $0508  ; snd_ch_sound[1] (music pulse 2)
snd_tri_sound            = $0509  ; snd_ch_sound[2] (music triangle)
snd_drumtrk_sound        = $050A  ; snd_ch_sound[3] (drum track, never used)
snd_sfx_pulse_sound      = $050B  ; snd_ch_sound[4]: non-zero = pulse 1 is taken by an SFX (SndApuGate mutes the music)
snd_sfx_noise_sound      = $050C  ; snd_ch_sound[5] (noise SFX)
snd_ch_unit              = $050D  ; [6] frames per length unit ($Dn / $E6 / raw $0n)
snd_ch_flags             = $0513  ; [6] b0 raw(SFX) format, b1-2 envelope phase, b3 loop open, b5 inside $FD call, b6 resting, b7 sweep/hold
snd_drumtrk_flags        = $0516  ; snd_ch_flags[3]: bit 7 = DMC kit selected by $En
snd_sfx_pulse_flags      = $0517  ; snd_ch_flags[4]
snd_ch_loop_count        = $0519  ; [6] $FB/$FE repeat counter
snd_ch_ptr_lo            = $0525  ; [6] stream pointer
snd_ch_ptr_hi            = $052B  ; [6]
snd_ch_loop_lo           = $0531  ; [6] address after the last $FB
snd_ch_loop_hi           = $0537  ; [6]
snd_ch_ret_lo            = $0549  ; [6] return address of a $FD call
snd_ch_ret_hi            = $054F  ; [6]
snd_ch_last_hi           = $0555  ; [6] last period-high value written ($4003 is only rewritten when it changes); $F8 after start
snd_cur_channel          = $0558  ; channel being updated (X)
snd_ch_env_level         = $055B  ; [6] current envelope level
snd_cur_regofs           = $055D  ; APU register offset of the channel being updated (0/4/8/C)
snd_cur_sound            = $055E  ; sound id being started by SndStart
snd_ch_volume            = $0561  ; [6] volume / attenuation nibble ($0563 = triangle linear parameter)
snd_tri_param            = $0563  ; snd_ch_volume[2]: triangle linear-counter parameter from $Dn aa
snd_tri_timer            = $0564  ; triangle frame counter for the linear-counter cut (reset on each note)
snd_ch_ctrl              = $0567  ; [6] high bits for $4000/$4004/$400C (duty, halt, constant volume)
snd_pause                = $0569  ; pause flag (only sound $27 keeps running) - never set by the game
snd_speed_div            = $056A  ; $EE speed divider, only read by the dead entry SndUpdateDivided
snd_ch_atten             = $056D  ; [6] attenuation subtracted from envelope levels ($Fn, $Dn)
snd_speed_count          = $0570  ; counter for snd_speed_div
snd_ch_fx                = $0572  ; [6] b4 vibrato on, b5 alternate volume mode ($E9), b7 misc
snd_sfx_sweep            = $057A  ; last sweep byte of a channel-4 raw header (written, never read)
snd_dmc_kit              = $0584  ; DMC kit offset chosen by drum-track $En (3/$0F/$1B)
snd_ch_detune            = $0586  ; [6] $ED/$EF: period offset (bit7 set = add, else subtract)
snd_tri_linear           = $0589  ; last value written to $4008
snd_unused_58a           = $058A  ; SndEndSfxPulse stores X here; never read
snd_ch_octave            = $058B  ; [6] octave 0-5 (period >> 5-octave)
snd_ch_transpose         = $058E  ; [6] transpose in table bytes (2 per semitone); bit7 = downwards
snd_ch_period_lo         = $0591  ; [3] base period of the current note (vibrato/echo reference)
snd_ch_period_hi         = $0594  ; [3]
snd_ch_envelope          = $0597  ; [6] envelope number (index into SndEnvTable); bit7 = linear decay
snd_ch_env_timer         = $0599  ; [6] frames until the next envelope step
snd_ch_env_pos           = $059B  ; [6] position in the envelope sequence
snd_ch_env_loop_count    = $059D  ; [2] envelope $FE nn repeat counter
snd_ch_env_loop_pos      = $059F  ; [2] envelope position after the last $FB
snd_ch_release_at        = $05A1  ; [6] frames-left threshold where the release phase starts
snd_ch_release_frac      = $05A3  ; [6] release point in 16ths of the note length
snd_ch_decay_rate        = $05A5  ; [6] frames per release decay step
snd_ch_decay_timer       = $05A7  ; [2] frames until the next release decay step (reloaded from snd_ch_decay_rate)
snd_ch_last_lo           = $05A9  ; [2] last period-low written for pulse 1/2 (restored after an SFX)
snd_ch_vib_delay         = $05AB  ; [2] vibrato delay in frames ($EB dd high nibble x unit)
snd_ch_vib_hold          = $05AD  ; [2] vibrato hold/delay counter; $FF = shape ended (period frozen)
snd_ch_vib_depth         = $05AF  ; [2] vibrato depth multiplier ($EB dd low nibble)
snd_ch_vib_table         = $05B1  ; [2] vibrato sequence number
snd_ch_vib_pos           = $05B3  ; [2] position in the vibrato shape
snd_ch_vib_loop_pos      = $05B5  ; [2] shape position after the last $FB
snd_ch_vib_loop_count    = $05B7  ; [2] shape $FE nn repeat counter
snd_ch_release_mode      = $05B9  ; [2] $E9 parameter
snd_ch_echo              = $05BB  ; [2] $EC echo setting ($80 = off)
snd_ch_echo_pos          = $05BD  ; [2] write index (0-3) into the echo ring snd_echo_lo/hi
snd_ch_decay             = $05BF  ; [2] release decay amount subtracted from envelope levels
snd_echo_lo              = $05C1  ; [8] ring of the last 4 note periods for pulse 1 / pulse 2
snd_echo_hi              = $05C9  ; [8]
snd_drum_pending         = $05CB  ; sound id saved by SndDrumSfx around the SndStub call
sound_request            = $05CD  ; $FF idle, $FE stop all, else sound/song number for bank 10
game_rng                 = $0600  ; 16-bit ($0600/$0601) frame counter used as random source by the minigames
pending_cell             = $0602  ; [2] map: target cell picked by ReadMapDpad, copied to target_cell every frame; runner: scratch (slope x offset)
jump_timer               = $0604  ; [2] frames since the last vertical-speed change (runner: 4 rising, 3 falling)
monkey_jump_timer        = $0605  ; jump_timer of the runner monkey (walker 1)
loop_index               = $0606  ; scratch loop index / walker index (0 player, 1 follower)
monkey_draw_index        = $0607  ; DrawMonkeys loop index 0-2
nt_step                  = $0608  ; 16-bit nametable offset step (DrawMazeStrawberries, DrawHudBar)
step_from_x              = $060A  ; player x when its current map step started (the follower heads there)
step_from_y              = $060B  ; player y when its current map step started
div8_rem                 = $060C  ; SplitBy8: remainder (also scratch in bank 11)
saved_cursor_hi          = $060D  ; bank-11 rectangle drawing: nt_cursor high byte saved (low byte in div8_rem)
div8_floor               = $060E  ; SplitBy8: A rounded down to a multiple of 8 (also scratch in bank 11)
saved_rect_h             = $060F  ; bank-11 rectangle drawing: rect_h saved (rect_w in div8_floor)
snap_x_frac              = $0610  ; RunnerSnapToCell: x & 7
snap_y_frac              = $0611  ; RunnerSnapToCell: y & 7
div_remainder            = $0614  ; RandomMod8: remainder of the 16-bit division (the result)
div_remainder_hi         = $0615  ; RandomMod8: high byte of the 16-bit remainder
jump_active              = $061A  ; [2] 1 = airborne (jumping or falling)
monkey_jump_active       = $061B  ; jump_active of the monkey
colour_swap_tmp          = $061E  ; SwapMapColours: temporary for the palette swap
walker_x_tmp             = $0620  ; working copy of walker x ([2])
walker_y_tmp             = $0622  ; working copy of walker y ([2])
player_anim_timer        = $0624  ; frames (0-9) until the next walk-cycle frame of walker 0
follower_anim_timer      = $0625  ; same for walker 1
player_anim_frame        = $0626  ; index into the player's frame list (0..player_anim_len-1)
follower_anim_frame      = $0627  ; index into the follower's frame list
strawberry_saved_nt      = $0628  ; [2] PickStrawberryCell: nt_cursor saved before erasing the strawberry
hourglass_saved_nt       = $062A  ; [2] AnimateHourglass: nt_cursor saved around the redraw
hourglass_frame          = $062C  ; HUD hourglass frame 0-6 (HourglassTiles)
hourglass_redraw         = $062D  ; 1 = redraw the hourglass
hud_digits               = $062F  ; [2] ones, tens of the number DrawStrawberryCount / UpdateCountdown is drawing
time_left                = $0631  ; HUD countdown in seconds (60 at start)
strawberries             = $0632  ; per-minigame score shown in the HUD
strawberries_redraw      = $0633  ; 1 = redraw the counter
step_active              = $0634  ; 1 while a map step is running (set by StepWalker, cleared by EndStep); CheckTargetCell skips the lookup
hourglass_ticks          = $0635  ; frames since the last hourglass frame (incremented by the frame loops; 9 per frame)
time_redraw              = $0636  ; 1 = redraw the timer digits
counter_saved_nt         = $0638  ; [2] DrawStrawberryCount saves nt_cursor here (and rect_w/rect_h in snap_x/snap_y ($063A/$063B))
snap_x                   = $063A  ; RunnerSnapToCell: x & ~7
snap_y                   = $063B  ; RunnerSnapToCell: y & ~7 (floor snapping)
walk_extra_timer         = $063D  ; [2] frame counter for the extra 1-pixel step
walk_extra_interval      = $063F  ; 5: one extra pixel every N frames while walking
walk_speed_off           = $0640  ; never set (0); 1 would skip the walk_speed part of each map step
monkey_dir               = $0641  ; [3] maze monkey direction: 0 right, 1 left
monkey_x                 = $0644  ; [3] maze monkey x (start $C8,$18,$78)
monkey_y                 = $0647  ; [3] maze monkey y (fixed rows $60,$80,$C0)
mg_scratch_lo            = $064A  ; scratch: window shape (CheckShapeDelivery), RandomMod8 dividend lo, monkey x (DrawMonkeys)
mg_scratch_hi            = $064B  ; scratch: RandomMod8 dividend hi, monkey y (DrawMonkeys)
monkey_anim_timer        = $064C  ; frames until the next monkey animation frame
monkey_anim_frame        = $064D  ; monkey animation frame 0-3
monkey_dir_tmp           = $064E  ; MazeMoveMonkeys: direction of the monkey being moved
monkey_limit_index       = $064F  ; [3] 0 = heading for the right limit, 1 = for the left limit (MonkeyPatrolLimits)
monkey_tick              = $0652  ; [3] frames since the monkey last moved
hitbox_a_left            = $0655  ; player hitbox (SetPlayerHitbox / RunnerPlayerHitbox)
hitbox_a_right           = $0656
hitbox_a_top             = $0657
hitbox_a_bottom          = $0658
hitbox_b_left            = $0659  ; enemy / item hitbox (SetEnemyHitbox / RunnerMonkeyHitbox / RunnerBananaHitbox)
hitbox_b_right           = $065A
hitbox_b_top             = $065B
hitbox_b_bottom          = $065C
player_hit_x             = $065D  ; SetPlayerHitbox input x
player_hit_y             = $065E  ; SetPlayerHitbox input y
enemy_hit_x              = $065F  ; SetEnemyHitbox input x
enemy_hit_y              = $0660  ; SetEnemyHitbox input y
scene_seconds            = $0661  ; seconds counted by TickSeconds
scene_done               = $0662  ; 1 = leave the current scene loop
scene_frames             = $0663  ; frames within the current second
input_frozen             = $0664  ; 1 = ignore the d-pad (entering a house, end of game)
entering_location        = $0665  ; 1 = player stepped on a house cell
step_pixels              = $0666  ; pixel size of one move step (16 on the map)
shape_x                  = $0668  ; x of the shape carried above the penguin
shape_y                  = $0669  ; y of the carried shape (jumps with the penguin)
dpad_lock                = $066B  ; 1 = Left/Right walking ignored (airborne); cleared on landing
window_index             = $066F  ; shape game window 0-4 under the penguin (GetWindowIndex)
shape_carried            = $0670  ; 1 = draw the carried shape
shape_fetch              = $0671  ; 1 = take the next shape when back at the door
rect_cols                = $0672  ; DrawTileRect: blocks across
rect_rows                = $0673  ; DrawTileRect: blocks down (rows of blocks are $40 bytes = 2 tile rows apart)
shape_order_pos          = $0674  ; 0-4: position in the permutation of the carried shape
shape_perm               = $0675  ; 0-15: permutation chosen at entry (game_rng & $0F)
hit_result               = $0676  ; shapes: 1 = stunned (wrong window); bells: 1 = right bell picked, 2 = wrong bell
unused_0678              = $0678  ; set to 1 by RunRunnerGame and RunShapesGame, never read
scene_wait_seconds       = $067A  ; seconds TickSeconds counts to
janken_hand              = $067B  ; [2] hand of player / opponent: 0 rock, 1 paper, 2 scissors (opponent 3 = scissors)
janken_phase             = $067D  ; 0 waiting, 1 hands shown, 2 result animation
round_point              = $067E  ; [2] janken: 1 = player / opponent won the round; bells ($067E only): 1 found, 2 failed
janken_round_busy        = $0680  ; 1 = a round is being resolved (the 3-second timer is stopped)
janken_hands_redraw      = $0681  ; 1 = draw both hands on the boards
result_pending           = $0682  ; janken: judge the hands; bells: resolve the pick
janken_round_done        = $0683  ; result animation over: add the point after 1 s
janken_player_score      = $0684  ; points of the player (5 wins)
janken_cpu_score         = $0685  ; points of the opponent (5 loses)
janken_score_redraw      = $0686  ; 1 = add a strawberry to the winner's row
swap_bell_x              = $0687  ; [2] x of the two bells being swapped (moved as walkers); start of the block cleared by BellsResetRound
swap_bell_y              = $0689  ; [2] y of the two bells being swapped
swap_bells               = $068B  ; [2] indices 0-7 of the swapped pair (from RandomMod8)
walk_speed               = $068D  ; pixels per frame while walking
swap_type                = $068F  ; 1-8: relative position of the pair (selects the BellsSwapTypeN path)
swap_leg                 = $0690  ; leg 1-3 of the swap path (EndStep advances it); 4 = swap done
bells_new_pair           = $0691  ; 1 = BellsHideFriend picks a new pair this frame
unused_0692              = $0692  ; written 0 by every swap handler, never read
penguin_launched         = $0693  ; 1 = the penguin has been sent in this round
swap_count               = $0694  ; swaps done this round (EndStep; 5 per round)
penguin_hop              = $0695  ; 1 = penguin stopped flying (drawn as metasprite 4, hopping in / out)
jump_speed_init          = $0696  ; upward speed at the start of a jump (5)
jump_floor_y             = $0697  ; y at which a jump lands ($B6 in the shape game)
delivery_check           = $0698  ; 1 = UpdateJump calls CheckShapeDelivery while falling (shape game only)
swap_request             = $0699  ; 1 = BellsStartSwap starts the next swap
swap_done                = $069A  ; 1 = the current swap has finished
swapping                 = $069B  ; 1 = bells are being swapped
penguin_enter            = $069C  ; 1 = the penguin may fly in (start of a round)
hiding_bell              = $069D  ; 0-7: bell the penguin is under
cursor_bell              = $069E  ; 0-7: bell under the cursor
cursor_x                 = $069F  ; cursor x (BellCursorX)
cursor_y                 = $06A0  ; cursor y (BellCursorY)
bells_choosing           = $06A1  ; 1 = choosing phase: cursor active, A picks
pick_anim                = $06A2  ; 1 = the picked bell is animating
bell_misses              = $06A3  ; wrong picks this round (3 = reveal; set to 4 after it)
bell_rounds_won          = $06A4  ; rounds won (copied to strawberries; 3 wins)
penguin_hidden           = $06A5  ; 1 = do not draw the penguin (it is under a bell)
bell_rounds_failed       = $06A6  ; rounds failed (3 loses)
miss_fx                  = $06A7  ; 1 = show the effect above an empty bell (BellsMissFxFrames)
bell_reveal              = $06A8  ; 1 = showing the right bell after the 3rd miss
swap_x0                  = $06A9  ; start x of swap bell 0
swap_y0                  = $06AA  ; start y of swap bell 0
coll_class               = $06AB  ; [2] collision class at the walker's foot: 0 air, 1 floor, 2 wall, 3 slope /, 4 slope \
move_left                = $06AE  ; [2] walker moves left (probe at x-2; CollFloor -3 px)
monkey_move_left         = $06AF  ; move_left of the monkey (forced to 1 by RunnerFrame, 0 for the hopper)
move_right               = $06B0  ; [2] walker moves right (CollFloor +1 px)
probe_try                = $06B2  ; RunnerProbeGround attempt 0-2
monkey_type              = $06B4  ; 0 none, 1 walker, 2 hopper
penguin_out              = $06B6  ; 1 = penguin out of its bell (picks ignored until the next round)
end_walk                 = $06B7  ; 1 = course finished, auto-walk; bananas stop moving
blocked_left             = $06B8  ; player held at x = $0C: Left ignored
blocked_right            = $06B9  ; player held at x = $F0: Right ignored
jump_from_pad            = $06BA  ; 1 = airborne after an A jump: floors only catch at fall speed >= 4
volcano_walk             = $06BB  ; 1 = auto-walk up to the volcano
volcano_open             = $06BC  ; 1 = pond crossing drawn, path to volcano open
all_cleared              = $06BD  ; 1 = all five locations cleared (this frame)
victory                  = $06BF  ; 1 = VICTORY sprite shown, game restarts after 3 s
player_hidden            = $06C0  ; 1 = fell into the water, player not drawn
jump_face_left           = $06C1  ; 1 = Left held in the air this frame: pose $61 instead of $60
banana_slot              = $06C3  ; next banana slot 0-3 (wraps); also the loop index of RunnerDrawBananas
banana_active            = $06C4  ; [4] 1 = banana slot in use
banana_x                 = $06C9  ; [4] screen x
banana_y                 = $06CE  ; [4] screen y
second_ticks             = $06D3  ; 16-bit frame counter (TickCounters); UpdateCountdown takes a second off at 60 and clears the low byte
jump_falling             = $06D5  ; [2] 0 rising, 1 falling
monkey_falling           = $06D6  ; jump_falling of the monkey
unused_06D7              = $06D7  ; set to 1 at game start, never read
a_lock                   = $06D8  ; 1 = A ignored (airborne); cleared on floor
stage_won                = $06DA  ; 1 = current minigame won
stage_lost               = $06DB  ; 1 = current minigame lost (location is not marked cleared)
location_id              = $06DC  ; 0-4: location being entered (also loop index on the map)
rect_src                 = $06DD  ; [2] DrawTileRect/QueueTileRect source: offset into the screen's nametable data ($04xx = hidden nametable)
rect_w                   = $06DF  ; DrawTileRect/QueueTileRect block width in tiles
rect_h                   = $06E0  ; block height in tiles
nt_cursor                = $06E1  ; [2] destination nametable offset (map/maze: the player's square, kept up to date by EndStep)
monkey_active            = $06E3  ; 1 = a monkey is on screen
jump_velocity            = $06E5  ; [2] vertical speed in px/frame (rising 5..1, falling 1..6)
monkey_jump_velocity     = $06E6  ; jump_velocity of the monkey
player_anim_len          = $06E7  ; frames in the player's walk cycle (4 up/down, 3 left/right)
follower_anim_len        = $06E8  ; same for the follower; the runner reuses it as the monkey's frame delay (10 / 4)
walker_moving            = $06E9  ; [2] 1 = walker is stepping
walker1_moving           = $06EA  ; walker_moving of walker 1
walker_target_px         = $06EB  ; [2] pixel coordinate the current step ends at
walker1_target_px        = $06EC  ; walker_target_px of walker 1 (follower)
walker_dir               = $06ED  ; [2] 0 none, 1 up, 2 down, 3 left, 4 right
walker1_dir              = $06EE  ; walker_dir of walker 1
player_facing            = $06F0  ; 0 up, 1 down, 2 left, 3 right: selects the PlayerAnimTable list
follower_facing          = $06F1  ; same for the follower (FollowerAnimTable)
target_cell_code         = $06F2  ; [2] map_grid code of the target cell (CheckTargetCell dispatch index)
player_cell              = $06F4  ; [2] grid cell (row*16+col) of player / follower
walker1_cell             = $06F5  ; player_cell of walker 1 (follower)
target_cell              = $06F7  ; [2] grid cell the walker is stepping to
walker_x                 = $06F9  ; [2] x of player ($06F9) and follower ($06FA)
walker1_x                = $06FA  ; x of walker 1: follower on the map, monkey in the runner
walker_y                 = $06FB  ; [2] y of player ($06FB) and follower ($06FC)
walker1_y                = $06FC  ; y of walker 1
map_grid_size            = $06FD  ; bytes copied by LoadMapGrid ($E0)
map_index                = $06FE  ; selects grid copy in MapGridTable/MazeGridTable; always 0
water_anim_timer         = $06FF  ; frames until the next map colour swap (32)
unused_page7             = $0700  ; $0700-$07FF: cleared by Init, never used
window_shapes            = $6000  ; [5] shape id per window (shape game)
obj_y                    = $6020  ; [8] world y, low byte (dead object system)
obj_y_hi                 = $6028  ; [8] world y, high byte
obj_x                    = $6038  ; [8] world x, low byte
obj_x_hi                 = $6040  ; [8] world x, high byte
obj_screen_y             = $6048  ; [8] screen y (world y - camera)
obj_screen_x             = $6050  ; [8] screen x
obj_msprite              = $6058  ; [8] metasprite id ($FF = none)
saved_result             = $6060  ; [2] stage_won/stage_lost kept across InitMapVars
obj_flags                = $60B8  ; [8] bits 7-6: object active
obj_flags2               = $60C8  ; [8] bit 7: screen-fixed (no camera subtraction)
obj_reload               = $60E8  ; [8] bit 7: load CHR/palettes/header data from the metasprite header
obj_hdr0A                = $6130  ; [8] metasprite header byte $0A (with $0B-$11: hitbox-like data, graphics_data.md §5)
obj_hdr0B                = $6138  ; [8] metasprite header byte $0B
obj_hdr0C                = $6140  ; [8] metasprite header byte $0C
obj_hdr0D                = $6148  ; [8] metasprite header byte $0D
obj_bank                 = $6158  ; [8] PRG bank holding the object's metasprite data
obj_chr                  = $6160  ; [8] CHR page / msprite_chr for the object
obj_hdr0E                = $61D0  ; [8] metasprite header byte $0E
obj_hdr0F                = $61D8  ; [8] metasprite header byte $0F
obj_hdr10                = $61E0  ; [8] metasprite header byte $10
obj_hdr11                = $61E8  ; [8] metasprite header byte $11
map_grid                 = $6500  ; 16x14 cell codes of the island (or maze), row-major
map_grid_backup          = $6B00  ; copy of map_grid while a minigame runs
map_state_backup         = $6C00  ; copy of $06DC-$06FE while a minigame runs
