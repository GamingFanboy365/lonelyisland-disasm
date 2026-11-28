; RAM variables (from data/symbols/*.sym).  See docs/RAM.md.

soft_sp                  = $000D  ; software stack pointer for the unused SoftStack* routines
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
vram_queue_read          = $002C  ; read index into the $0300 VRAM queue ring
vram_queue_write         = $002D  ; write index into the $0300 VRAM queue ring
prg_bank_8000            = $0030  ; current $8000 bank
prg_bank_a000            = $0031  ; current $A000 bank
pad1_new                 = $0034  ; buttons newly pressed this frame, pad 1 (A B Sel Start U D L R = bit 7..0)
pad2_new                 = $0035  ; buttons newly pressed this frame, pad 2
pad1_held                = $0036  ; buttons held, pad 1
pad2_held                = $0037  ; buttons held, pad 2
oam_index                = $0038  ; next free byte in the $0200 OAM buffer
saved_sp                 = $0039  ; S saved by the stack-pull row/column uploads
irq_vector               = $003A  ; IRQ calls JMP ($003A); $FCC3 at init, never changed
nmi_vector               = $003C  ; NMI calls JMP ($003C); $FC36 at init, never changed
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
screen_id                = $0052  ; screen number for LoadScreen
screen_chrhigh           = $0053  ; screen header +6: ORed into $2018 (bit 3 BKPAGE)
screen_nt_select         = $0055  ; low 2 bits -> $2000 nametable select
screen_scroll_y          = $0058  ; initial scroll_y for LoadScreen
screen_scroll_x          = $0059  ; initial scroll_x for LoadScreen
scrollmap_id             = $005C  ; scroll map number for LoadScrollMap
cam_screen_row           = $005E  ; scroll map: screen row of the camera
cam_screen_col           = $005F  ; scroll map: screen column of the camera
cam_meta_row             = $0062  ; scroll map: metatile row (0-15) inside the screen
cam_meta_col             = $0063  ; scroll map: metatile column (0-15) inside the screen
cam_tile_row             = $0066  ; scroll map: nametable tile row (0-29) at the top edge
cam_tile_col             = $0067  ; scroll map: nametable tile column (0-31) at the left edge
map_height               = $006E  ; scroll map header +0: height in screens
map_width                = $006F  ; scroll map header +1: width in screens
scrollmap_screens        = $0072  ; pointer: screen pointer table
scrollmap_metatiles      = $0074  ; pointer: 5-byte metatiles
scrollmap_pal_ptr        = $0076  ; pointer: BG palette
scrollmap_coll_screens   = $0078  ; pointer: collision screen pointer table
scrollmap_screen_flags   = $007A  ; pointer: one byte per screen
scrollmap_coll_blocks    = $007C  ; pointer: 4-byte collision blocks
scroll_dy                = $007E  ; signed scroll speed y (pixels/frame)
scroll_dx                = $007F  ; signed scroll speed x (pixels/frame)
scroll_allow             = $0080  ; bits 0-3 = right/left/down/up allowed (from screen flags); bit 7 = ?
scrollmap_bank           = $0081  ; bank holding the scroll map data
scrollmap_chr_bg0        = $0083  ; (+ ($48+2)*16) -> chr_bank_bg0
scrollmap_chr_bg1        = $0084
scroll_flags             = $0087  ; $80 = engine active; bits 0-3 move R/L/D/U pending; bit 4 row / bit 5 column buffer ready
row_buf_vram             = $0088  ; 16-bit PPU address for FlushRowBuffer
col_buf_vram             = $008A  ; 16-bit PPU address for FlushColumnBuffer
cam_y                    = $008C  ; 16-bit camera world y
cam_x                    = $008E  ; 16-bit camera world x
scrollmap_attr_bank      = $0094  ; bank holding the map attribute/collision data (9)
map_wrap                 = $0095  ; bit 6 wrap horizontally, bit 7 vertically (never set)
msprite_y                = $00A9  ; DrawMetasprite base y
msprite_x                = $00AB  ; DrawMetasprite base x
msprite_attr             = $00AE  ; DrawMetasprite attribute XOR (bits 0 and 5 used)
msprite_chr              = $00B3  ; high nibble: tile offset; low bits: sprite CHR slot count for SetSpriteChrBanks
snd_data_ptr             = $00F0  ; (2) driver pointer to the current stream byte (driver-only zero page $F0-$FD)
snd_period               = $00FC  ; (2) period being written
row_buffer               = $0100  ; 32 tiles for FlushRowBuffer
col_buffer               = $0120  ; 32 tiles for FlushColumnBuffer
attr_shadow              = $0140  ; 2 x 64-byte copies of the attribute tables
oam_buffer               = $0200  ; 256-byte OAM shadow, DMA'd every NMI
vram_queue               = $0300  ; 256-byte ring of VRAM write records
palette_buf              = $0400  ; 128-byte palette, VT DMA to $3F00 every NMI
palette_buf_hi           = $0480  ; second bytes of the 2-byte colours (COLCOMP only; never uploaded)
snd_ch_timer             = $0501  ; [6] frames left before the next event is read
snd_ch_sound             = $0507  ; [6] sound id owning the channel (0 = idle); also the priority
snd_ch_unit              = $050D  ; [6] frames per length unit ($Dn / $E6 / raw $0n)
snd_ch_flags             = $0513  ; [6] b0 raw(SFX) format, b1-2 envelope phase, b3 loop open, b5 inside $FD call, b6 resting, b7 sweep/hold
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
snd_tri_timer            = $0564  ; triangle frame counter for the linear-counter cut (reset on each note)
snd_ch_ctrl              = $0567  ; [6] high bits for $4000/$4004/$400C (duty, halt, constant volume)
snd_pause                = $0569  ; pause flag (only sound $27 keeps running) - never set by the game
snd_speed_div            = $056A  ; $EE speed divider, only read by the dead entry SndUpdateDivided
snd_ch_atten             = $056D  ; [6] attenuation subtracted from envelope levels ($Fn, $Dn)
snd_speed_count          = $0570  ; counter for snd_speed_div
snd_ch_fx                = $0572  ; [6] b4 vibrato on, b5 alternate volume mode ($E9), b7 misc
snd_dmc_kit              = $0584  ; DMC kit offset chosen by drum-track $En (3/$0F/$1B)
snd_ch_detune            = $0586  ; [6] $ED/$EF: period offset (bit7 set = add, else subtract)
snd_tri_linear           = $0589  ; last value written to $4008
snd_ch_octave            = $058B  ; [6] octave 0-5 (period >> 5-octave)
snd_ch_transpose         = $058E  ; [6] transpose in table bytes (2 per semitone); bit7 = downwards
snd_ch_period_lo         = $0591  ; [3] base period of the current note (vibrato/echo reference)
snd_ch_period_hi         = $0594  ; [3]
snd_ch_envelope          = $0597  ; [6] envelope number (index into SndEnvTable); bit7 = linear decay
snd_ch_env_timer         = $0599  ; [6] frames until the next envelope step
snd_ch_env_pos           = $059B  ; [6] position in the envelope sequence
snd_ch_release_at        = $05A1  ; [6] frames-left threshold where the release phase starts
snd_ch_release_frac      = $05A3  ; [6] release point in 16ths of the note length
snd_ch_decay_rate        = $05A5  ; [6] frames per release decay step
snd_ch_last_lo           = $05A9  ; [2] last period-low written for pulse 1/2 (restored after an SFX)
snd_ch_vib_table         = $05B1  ; [2] vibrato sequence number
snd_ch_release_mode      = $05B9  ; [2] $E9 parameter
snd_ch_echo              = $05BB  ; [2] $EC echo setting ($80 = off)
snd_ch_decay             = $05BF  ; [2] release decay amount subtracted from envelope levels
snd_echo_lo              = $05C1  ; [8] ring of the last 4 note periods for pulse 1 / pulse 2
snd_echo_hi              = $05C9  ; [8]
sound_request            = $05CD  ; $FF idle, $FE stop all, else sound/song number for bank 10
game_rng                 = $0600  ; 16-bit ($0600/$0601) frame counter used as random source by the minigames
loop_index               = $0606  ; scratch loop index / walker index (0 player, 1 follower)
walker_x_tmp             = $0620  ; working copy of walker x ([2])
walker_y_tmp             = $0622  ; working copy of walker y ([2])
time_left                = $0631  ; HUD countdown in seconds (60 at start)
strawberries             = $0632  ; per-minigame score shown in the HUD
strawberries_redraw      = $0633  ; 1 = redraw the counter
scene_seconds            = $0661  ; seconds counted by TickSeconds
scene_done               = $0662  ; 1 = leave the current scene loop
scene_frames             = $0663  ; frames within the current second
input_frozen             = $0664  ; 1 = ignore the d-pad (entering a house, end of game)
entering_location        = $0665  ; 1 = player stepped on a house cell
step_pixels              = $0666  ; pixel size of one move step (16 on the map)
scene_wait_seconds       = $067A  ; seconds TickSeconds counts to
walk_speed               = $068D  ; pixels per frame while walking
volcano_walk             = $06BB  ; 1 = auto-walk up to the volcano
volcano_open             = $06BC  ; 1 = pond crossing drawn, path to volcano open
all_cleared              = $06BD  ; 1 = all five locations cleared (this frame)
victory                  = $06BF  ; 1 = VICTORY sprite shown, game restarts after 3 s
stage_won                = $06DA  ; 1 = current minigame won
stage_lost               = $06DB  ; 1 = current minigame lost (location is not marked cleared)
location_id              = $06DC  ; 0-4: location being entered (also loop index on the map)
walker_moving            = $06E9  ; [2] 1 = walker is stepping
walker_target_px         = $06EB  ; [2] pixel coordinate the current step ends at
walker_dir               = $06ED  ; [2] 0 none, 1 up, 2 down, 3 left, 4 right
player_cell              = $06F4  ; [2] grid cell (row*16+col) of player / follower
walker_x                 = $06F9  ; [2] x of player ($06F9) and follower ($06FA)
walker_y                 = $06FB  ; [2] y of player ($06FB) and follower ($06FC)
map_grid_size            = $06FD  ; bytes copied by LoadMapGrid ($E0)
map_index                = $06FE  ; selects grid copy in MapGridTable/MazeGridTable; always 0
water_anim_timer         = $06FF  ; frames until the next map colour swap (32)
window_shapes            = $6000  ; [5] shape id per window (shape game)
saved_result             = $6060  ; [2] stage_won/stage_lost kept across InitMapVars
map_grid                 = $6500  ; 16x14 cell codes of the island (or maze), row-major
map_grid_backup          = $6B00  ; copy of map_grid while a minigame runs
map_state_backup         = $6C00  ; copy of $06DC-$06FE while a minigame runs
