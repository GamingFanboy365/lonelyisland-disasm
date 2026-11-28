; Bank 14 (ROM $1C000-$1DFFF), mapped at $C000
; Hand-maintained source (first produced by tools/disasm.py; see docs/TOOLCHAIN.md).
; Comments "(not seen executing ...)" and "; unaccessed:" record what the emulator
; traces observed when the source was frozen.

.segment "BANK14"

; ---- gfx: $C000-$C2FF (768 bytes) -- 22 4bpp sprite chars (incl. "VICTORY") + 2 blank, read by the PPU only  [data/regions.txt]
SpriteChrFixedBank:
	.incbin "../build/gfx/prg.bin", $1C000, $300
; ---- words: $C300-$C309 (10 bytes) -- pointers to the 5 screen headers  [data/regions.txt]
; .word pointers to the 12-byte screen headers (5 screens)
ScreenTable:
	.word ScreenHdrIsland
	.word ScreenHdrHands
	.word ScreenHdrHouse
	.word ScreenHdrMaze
	.word ScreenHdrSpace
; header 0: island map, nametables 0+1, CHR bank 0
ScreenHdrIsland:
	.byte $01,$02,$20,$0F,$00,$02,$00,$00,$00,$00,$16,$C3
; 128-byte BG palette (64 x [colour, $00])
BgPalIsland:
	.byte $0E,$00,$2C,$00,$20,$00,$27,$00,$21,$00,$21,$00,$21,$00,$21,$00
	.byte $21,$00,$21,$00,$21,$00,$21,$00,$21,$00,$21,$00,$21,$00,$21,$00
	.byte $12,$00,$31,$00,$30,$00,$06,$00,$21,$00,$21,$00,$21,$00,$21,$00
	.byte $21,$00,$21,$00,$21,$00,$21,$00,$21,$00,$21,$00,$21,$00,$21,$00
	.byte $1A,$00,$2A,$00,$16,$00,$35,$00,$21,$00,$21,$00,$21,$00,$21,$00
	.byte $21,$00,$21,$00,$21,$00,$21,$00,$21,$00,$21,$00,$21,$00,$21,$00
	.byte $23,$00,$17,$00,$37,$00,$21,$00,$21,$00,$21,$00,$21,$00,$21,$00
	.byte $21,$00,$21,$00,$21,$00,$21,$00,$21,$00,$21,$00,$21,$00,$21,$00
; header 1: rock-paper-scissors scene, nametables 2+3, CHR bank 1
ScreenHdrHands:
	.byte $01,$02,$13,$0F,$04,$06,$00,$00,$02,$00,$A2,$C3
BgPalHands:
	.byte $0E,$00,$31,$00,$20,$00,$1C,$00,$21,$00,$21,$00,$21,$00,$21,$00
	.byte $07,$00,$16,$00,$37,$00,$27,$00,$21,$00,$21,$00,$21,$00,$21,$00
	.byte $0A,$00,$1A,$00,$2A,$00,$1B,$00,$0A,$00,$1A,$00,$2A,$00,$1B,$00
	.byte $20,$00,$0A,$00,$2A,$00,$10,$00,$21,$00,$21,$00,$21,$00,$21,$00
	.byte $37,$00,$27,$00,$28,$00,$17,$00,$21,$00,$21,$00,$21,$00,$21,$00
	.byte $03,$00,$24,$00,$14,$00,$17,$00,$21,$00,$21,$00,$21,$00
; table for screen ids >= 128 (dead path; these bytes are BgPalHands data)
ScreenTablePage2:
	.byte $21
; high bytes of ScreenTablePage2 (dead path)
ScreenTablePage2Hi:
	.byte $00,$06,$00,$16,$00,$36,$00,$3A,$00,$21,$00,$21,$00,$21,$00,$21
	.byte $00,$21,$00,$21,$00,$21,$00,$21,$00,$21,$00,$21,$00,$21,$00,$21
	.byte $00
; header 2: house/shapes scene, nametables 4+5, CHR bank 2
ScreenHdrHouse:
	.byte $01,$02,$1B,$0F,$08,$0A,$00,$00,$04,$00,$2E,$C4
BgPalHouse:
	.byte $0E,$00,$31,$00,$3B,$00,$21,$00,$21,$00,$21,$00,$21,$00,$21,$00
	.byte $21,$00,$21,$00,$21,$00,$21,$00,$21,$00,$21,$00,$21,$00,$21,$00
	.byte $07,$00,$16,$00,$38,$00,$27,$00,$21,$00,$21,$00,$21,$00,$21,$00
	.byte $21,$00,$21,$00,$21,$00,$21,$00,$21,$00,$21,$00,$21,$00,$21,$00
	.byte $20,$00,$19,$00,$2A,$00,$10,$00,$21,$00,$21,$00,$21,$00,$21,$00
	.byte $21,$00,$21,$00,$21,$00,$21,$00,$21,$00,$21,$00,$21,$00,$21,$00
	.byte $03,$00,$24,$00,$14,$00,$17,$00,$21,$00,$21,$00,$21,$00,$21,$00
	.byte $21,$00,$21,$00,$21,$00,$21,$00,$21,$00,$21,$00,$21,$00,$21,$00
; header 3: heart maze, nametable 6, CHR bank 3
ScreenHdrMaze:
	.byte $00,$02,$10,$0F,$0C,$0E,$00,$00,$06,$00,$BA,$C4
BgPalMaze:
	.byte $0E,$00,$14,$00,$24,$00,$16,$00,$0E,$00,$0E,$00,$0E,$00,$0E,$00
	.byte $0E,$00,$0E,$00,$0E,$00,$0E,$00,$0E,$00,$0E,$00,$0E,$00,$0E,$00
	.byte $06,$00,$03,$00,$27,$00,$25,$00,$0E,$00,$0E,$00,$0E,$00,$0E,$00
	.byte $0E,$00,$0E,$00,$0E,$00,$0E,$00,$0E,$00,$0E,$00,$0E,$00,$0E,$00
	.byte $3A,$00,$20,$00,$3C,$00,$38,$00,$0E,$00,$0E,$00,$0E,$00,$0E,$00
	.byte $0E,$00,$0E,$00,$0E,$00,$0E,$00,$0E,$00,$0E,$00,$0E,$00,$0E,$00
	.byte $2A,$00,$36,$00,$37,$00,$0E,$00,$0E,$00,$0E,$00,$0E,$00,$0E,$00
	.byte $0E,$00,$0E,$00,$0E,$00,$0E,$00,$0E,$00,$0E,$00,$0E,$00,$0E,$00
; header 4: star field with bells, nametables 7+8, CHR bank 4
ScreenHdrSpace:
	.byte $01,$02,$1B,$0F,$10,$12,$00,$00,$07,$00,$46,$C5
BgPalSpace:
	.byte $0E,$00,$09,$00,$1A,$00,$3A,$00,$0E,$00,$0E,$00,$0E,$00,$0E,$00
	.byte $0E,$00,$0E,$00,$0E,$00,$0E,$00,$20,$00,$20,$00,$20,$00,$20,$00
	.byte $36,$00,$16,$00,$06,$00,$07,$00,$0E,$00,$0E,$00,$0E,$00,$0E,$00
	.byte $0E,$00,$0E,$00,$0E,$00,$0E,$00,$20,$00,$20,$00,$20,$00,$20,$00
	.byte $04,$00,$24,$00,$27,$00,$38,$00,$0E,$00,$20,$00,$16,$00,$38,$00
	.byte $0E,$00,$0E,$00,$0E,$00,$0E,$00,$20,$00,$20,$00,$20,$00,$20,$00
	.byte $20,$00,$11,$00,$22,$00,$03,$00,$07,$00,$0E,$00,$0E,$00,$0E,$00
	.byte $20,$00,$20,$00,$20,$00,$20,$00,$20,$00,$20,$00,$20,$00,$20,$00
; .word pointers to 4-byte scroll map descriptors (bank, videoctrl, header ptr)
ScrollMapTable:
	.byte $C8
; high bytes of ScrollMapTable (read as ScrollMapTable+1)
ScrollMapTableHi:
	.byte $C5
; 4 bytes: data bank (9), $2010 bits, header pointer ($8001)
ScrollMapRecord0:
	.byte $09,$02,$01,$80
; unaccessed: $C5CC-$C5CF (4 bytes)
	.byte $A3,$9D,$A4,$9D
; top-level game sequence (never returns)
GameLoop:
	lda $5000
	lda #$08
	sta vt_videoctrl_shadow
	lda #$01
	sta mirroring_shadow
	jsr SetSprites8x16
	lda #$0B
	sta prg_bank_a000
	jsr ApplyPrgA000
	jsr InitMapVars
	jsr LoadMapGrid
	jsr RunIslandMap
	jmp GameLoop
; unaccessed: $C5F1-$C5F1 (1 bytes)
	.byte $60
; clear $0600-$06FF (via ClearGameVars) and set map defaults (start cell $72, speeds)
InitMapVars:
	jsr ClearGameVars
	lda #$20
	sta water_anim_timer
	lda #$E0
	sta map_grid_size
	lda #$28
	sta walker_x
	sta walker1_x
	lda #$80
	sta walker_y
	lda #$90
	sta walker1_y
	lda #$72
	sta player_cell
	lda #$82
	sta walker1_cell
	lda #$04
	sta player_anim_len
	lda #$01
	sta follower_facing
	lda #$00
	sta walker_dir
	lda #$05
	sta jump_velocity
	lda #$02
	sta rect_w
	lda #$02
	sta rect_h
	lda #$04
	sta follower_anim_len
	lda #$05
	sta walk_extra_interval
	lda #$C4
	sta nt_cursor
	lda #$01
	sta nt_cursor+1
	lda #$10
	sta step_pixels
	lda #$01
	sta unused_06D7
	lda #$02
	sta unused_0678
	lda #$02
	sta scene_wait_seconds
	lda #$01
	sta walk_speed
	lda #$05
	sta jump_speed_init
	lda #$00
	sta walk_speed_off
	lda #$FE
	sta sound_request
	rts
; load island screen, then per-frame map loop; returns only after the ending
RunIslandMap:
	lda #$00
	sta sound_request
	lda #$00
	sta screen_scroll_y
	sta screen_scroll_x
	lda #$00
	jsr LoadScreen
	jsr DrawClearedLocations
	jsr EndFrame
	lda #$07
	sta prg_bank_8000
	jsr ApplyPrg8000
	lda #$00
	sta ptr0
	lda #$00
	sta ptr0_hi
	lda #$0C
	sta msprite_chr
	jsr SetSpriteChrBanks
	lda #$6B
	sta ptr2
	lda #$90
	sta ptr2_hi
	jsr LoadSpritePalettes
	jsr ScreenOn
; island map per-frame loop body
IslandMapFrame:
	jsr ClearOam
	jsr ReadPads
	jsr TickCounters
	lda #$07
	sta prg_bank_8000
	jsr ApplyPrg8000
	jsr CheckSceneEnd
	lda scene_done
; map loop: leave when scene_done = 1 (also where the dead ScrollMapTable page-2 path, ScrollMapTable+$100, happens to point)
MapLoopCheckDone:
	cmp #$01
	beq IslandMapExit
	jsr OpenVolcanoPath
	jsr UpdateWalkers
	jsr DrawWalkers
	jsr CheckAllCleared
	jsr CheckEnterLocation
	jsr CheckAllCleared
	jsr CheckVolcanoPath
	jsr WalkToVolcano
	jsr DrawVictorySprite
	jsr AnimateMapPalette
	jsr EndFrame
	jmp IslandMapFrame
; ending reached ($0662=1): screen off, stop sound, back to GameLoop (full restart)
IslandMapExit:
	jsr ScreenOff
	lda #$FE
	sta sound_request
	rts
	rts
	rts
	rts
	rts
	rts
; location 1 (top-left house): auto-scrolling runner, frame code in bank 6
RunRunnerGame:
	lda #$FE
	sta sound_request
	jsr ClearOam
	jsr EndFrame
	jsr ScreenOff
	lda #$06
	sta prg_bank_a000
	jsr ApplyPrgA000
	lda #$00
	sta cam_y
	lda #$00
	sta cam_y_hi
	lda #$00
	sta cam_x
	lda #$00
	sta cam_x_hi
	lda #$00
	jsr LoadScrollMap
	lda #$09
	sta scrollmap_attr_bank
	ldy #$00
@LC72C:
	lda #$00
	sta game_rng,y
	iny
	tya
	cmp #$FF
	bcc @LC72C
	lda #$49
	sta walker_x
	lda #$A9
	sta walker_y
	lda #$03
	sta player_facing
	lda #$03
	sta player_anim_len
	lda #$05
	sta jump_speed_init
	lda #$F8
	sta walker1_x
	lda #$88
	sta walker1_y
	lda #$01
	sta monkey_move_left
	lda #$00
	sta sound_request
	lda #$07
	sta prg_bank_8000
	jsr ApplyPrg8000
	lda #$00
	sta ptr0
	lda #$00
	sta ptr0_hi
	lda #$0C
	sta msprite_chr
	jsr SetSpriteChrBanks
	lda #$6B
	sta ptr2
	lda #$90
	sta ptr2_hi
	jsr LoadSpritePalettes
	jsr ScreenOn
; runner per-frame loop
RunnerFrame:
	jsr ClearOam
	jsr ReadPads
	lda #$07
	sta prg_bank_8000
	jsr ApplyPrg8000
	lda #$03
	sta player_facing
	lda #$01
	sta monkey_move_left
	lda scene_done
	cmp #$01
	beq RunnerExit
	jsr RunnerFrameUpdate
	jsr EndFrame
	jmp RunnerFrame
; runner finished: restore map, mark location cleared unless lost
RunnerExit:
	lda #$0B
	sta prg_bank_a000
	jsr ApplyPrgA000
	jsr ClearOam
	jsr EndFrame
	jsr ScreenOff
	ldy #$00
@LC7C1:
	lda stage_won,y
	sta saved_result,y
	clc
	iny
	tya
	cmp #$02
	bcc @LC7C1
	jsr ClearGameVars
	jsr InitMapVars
	ldy #$00
@LC7D6:
	lda saved_result,y
	sta stage_won,y
	clc
	iny
	tya
	cmp #$02
	bcc @LC7D6
	jsr RestoreMapGrid
	jsr RestoreMapState
	lda stage_lost
	cmp #$01
	beq @LC7F8
	ldy player_cell
	lda #$01
	sta map_grid,y
@LC7F8:
	lda #$00
	sta stage_lost
	jmp RunIslandMap
	lda #$FE
	sta sound_request
	rts
; location 0 (top-centre house): shape-window game
RunShapesGame:
	jsr ClearOam
	jsr EndFrame
	jsr ScreenOff
	jsr SaveMapState
	jsr SaveMapGrid
	lda game_rng
	pha
	jsr ClearGameVars
	pla
	and #$0F
	sta shape_perm
	lda #$CD
	sta walker_y
	lda #$04
	sta rect_w
	lda #$02
	sta rect_h
	jsr InitWindowShapes
	lda #$00
	sta screen_scroll_y
	sta screen_scroll_x
	lda #$02
	jsr LoadScreen
	jsr DrawWindowShapes
	jsr EndFrame
	jsr DrawHudBar
	lda #$05
	sta snap_x_frac
	lda #$00
	sta snap_y_frac
	lda #$03
	sta player_facing
	lda #$0C
	sta walker_x
	sta shape_x
	lda #$C2
	sta nt_cursor
	lda #$02
	sta nt_cursor+1
	lda #$02
	sta rect_w
	sta rect_h
	lda #$03
	sta player_anim_len
	lda #$01
	sta shape_fetch
	lda #$01
	sta rect_cols
	lda #$02
	sta rect_rows
	lda #$01
	sta unused_0678
	lda #$3C
	sta time_left
	lda #$01
	sta strawberries_redraw
	lda #$01
	sta hourglass_redraw
	sta time_redraw
	lda #$02
	sta scene_wait_seconds
	lda #$01
	sta walk_speed
	lda #$05
	sta jump_speed_init
	lda #$B6
	sta jump_floor_y
	lda #$01
	sta delivery_check
	sta jump_falling
	lda #$00
	sta sound_request
	lda #$07
	sta prg_bank_8000
	jsr ApplyPrg8000
	lda #$00
	sta ptr0
	lda #$00
	sta ptr0_hi
	lda #$0C
	sta msprite_chr
	jsr SetSpriteChrBanks
	lda #$6B
	sta ptr2
	lda #$90
	sta ptr2_hi
	jsr LoadSpritePalettes
	jsr ScreenOn
; shape game per-frame loop
ShapesFrame:
	jsr ClearOam
	jsr ReadPads
	lda #$07
	sta prg_bank_8000
	jsr ApplyPrg8000
	jsr CheckSceneEnd
	lda scene_done
	cmp #$01
	beq ShapesExit
	jsr CheckShapesWin
	jsr ShapesFrameUpdate
	jsr DrawStrawberryCount
	inc hourglass_ticks
	jsr EndFrame
	jmp ShapesFrame
; shape game finished: restore map, mark cleared unless lost
ShapesExit:
	ldy #$00
@LC90C:
	lda stage_won,y
	sta saved_result,y
	clc
	iny
	tya
	cmp #$02
	bcc @LC90C
	jsr ClearOam
	jsr EndFrame
	jsr InitMapVars
	ldy #$00
@LC924:
	lda saved_result,y
	sta stage_won,y
	clc
	iny
	tya
	cmp #$02
	bcc @LC924
	jsr RestoreMapGrid
	jsr RestoreMapState
	lda stage_lost
	cmp #$01
	beq @LC946
	ldy player_cell
	lda #$01
	sta map_grid,y
@LC946:
	lda #$00
	sta stage_lost
	jmp RunIslandMap
	lda #$FE
	sta sound_request
	rts
; location 2 (centre house): rock-paper-scissors
RunJankenGame:
	jsr ClearOam
	jsr EndFrame
	jsr SaveMapState
	jsr SaveMapGrid
	lda #$00
	sta screen_scroll_y
	sta screen_scroll_x
	lda #$01
	jsr LoadScreen
	lda game_rng
	pha
	jsr ClearGameVars
	pla
	sta game_rng
	lda #$03
	sta scene_wait_seconds
	lda #$70
	sta walker_x
	lda #$90
	sta walker1_x
	lda #$A8
	sta walker_y
	sta walker1_y
	lda #$03
	sta player_anim_len
	sta follower_anim_len
	lda #$03
	sta player_facing
	lda #$02
	sta follower_facing
	lda #$00
	sta sound_request
	lda #$07
	sta prg_bank_8000
	jsr ApplyPrg8000
	lda #$00
	sta ptr0
	lda #$00
	sta ptr0_hi
	lda #$0C
	sta msprite_chr
	jsr SetSpriteChrBanks
	lda #$6B
	sta ptr2
	lda #$90
	sta ptr2_hi
	jsr LoadSpritePalettes
	jsr ScreenOn
; janken per-frame loop
JankenFrame:
	jsr ClearOam
	jsr ReadPads
	lda #$07
	sta prg_bank_8000
	jsr ApplyPrg8000
	jsr TickCounters
	lda scene_done
	cmp #$01
	beq JankenExit
	jsr JankenFrameUpdate
	jsr EndFrame
	jmp JankenFrame
; janken finished: restore map, mark cleared unless lost
JankenExit:
	jsr ClearOam
	jsr EndFrame
	jsr ScreenOff
	ldy #$00
@LC9F3:
	lda stage_won,y
	sta saved_result,y
	clc
	iny
	tya
	cmp #$02
	bcc @LC9F3
	jsr InitMapVars
	ldy #$00
@LCA05:
	lda saved_result,y
	sta stage_won,y
	clc
	iny
	tya
	cmp #$02
	bcc @LCA05
	jsr RestoreMapGrid
	jsr RestoreMapState
	lda stage_lost
	cmp #$01
	beq @LCA27
	ldy player_cell
	lda #$01
	sta map_grid,y
@LCA27:
	lda #$00
	sta stage_lost
	jmp RunIslandMap
	lda #$FE
	sta sound_request
	rts
; location 4 (bottom house): bell shell game
RunBellsGame:
	jsr ClearOam
	jsr EndFrame
	jsr ScreenOff
	jsr SaveMapState
	jsr SaveMapGrid
	lda #$00
	sta screen_scroll_y
	sta screen_scroll_x
	lda #$04
	jsr LoadScreen
	jsr DrawHudBar
	lda game_rng
	pha
	jsr ClearGameVars
	pla
	sta game_rng
	lda #$01
	sta walker_moving
	sta walker1_moving
	lda #$08
	sta walk_extra_interval
	jsr TickCounters
	lda #$03
	sta walk_speed
	lda #$01
	sta bells_new_pair
	sta penguin_enter
	lda #$3C
	sta time_left
	lda #$3D
	sta second_ticks
	lda #$01
	sta strawberries_redraw
	jsr DrawStrawberryCount
	jsr UpdateCountdown
	jsr ClearOam
	jsr EndFrame
	lda #$00
	sta sound_request
	lda #$07
	sta prg_bank_8000
	jsr ApplyPrg8000
	lda #$00
	sta ptr0
	lda #$00
	sta ptr0_hi
	lda #$0C
	sta msprite_chr
	jsr SetSpriteChrBanks
	lda #$6B
	sta ptr2
	lda #$90
	sta ptr2_hi
	jsr LoadSpritePalettes
	lda #$07
	sta prg_bank_8000
	jsr ApplyPrg8000
	jsr ScreenOn
; bell game per-frame loop
BellsFrame:
	jsr ClearOam
	jsr ReadPads
	jsr TickCounters
	lda scene_done
	cmp #$01
	beq BellsExit
	jsr BellsFrameUpdate
	jsr EndFrame
	clc
	inc hourglass_ticks
	jmp BellsFrame
; bell game finished: restore map, mark cleared unless lost
BellsExit:
	jsr ClearOam
	jsr EndFrame
	jsr ScreenOff
	ldy #$00
@LCAED:
	lda stage_won,y
	sta saved_result,y
	clc
	iny
	tya
	cmp #$02
	bcc @LCAED
	jsr InitMapVars
	ldy #$00
@LCAFF:
	lda saved_result,y
	sta stage_won,y
	clc
	iny
	tya
	cmp #$02
	bcc @LCAFF
	jsr RestoreMapGrid
	jsr RestoreMapState
	lda stage_lost
	cmp #$01
	beq @LCB21
	ldy player_cell
	lda #$01
	sta map_grid,y
@LCB21:
	lda #$00
	sta stage_lost
	jmp RunIslandMap
	lda #$FE
	sta sound_request
	rts
; 1 s after stepping on a house cell, dispatch on location_id
CheckEnterLocation:
	lda entering_location
	cmp #$01
	bcc @LCB84
	jsr TickSeconds
	lda scene_seconds
	cmp #$01
	bcc @LCB84
	lda location_id
	cmp #$00
	bne @LCB4D
	jsr RunShapesGame
	jmp @LCB84
@LCB4D:
	lda location_id
	cmp #$01
	bne @LCB60
	jsr SaveMapState
	jsr SaveMapGrid
	jsr RunRunnerGame
	jmp @LCB84
@LCB60:
	lda location_id
	cmp #$02
	bne @LCB6D
	jsr RunJankenGame
	jmp @LCB84
@LCB6D:
	lda location_id
	cmp #$03
	bne @LCB7A
	jsr RunMazeGame
	jmp @LCB84
@LCB7A:
	lda location_id
	cmp #$04
	bne @LCB84
	jsr RunBellsGame
@LCB84:
	rts
; location 3 (right house): strawberry maze
RunMazeGame:
	jsr ClearOam
	jsr EndFrame
	jsr ScreenOff
	jsr SaveMapState
	jsr SaveMapGrid
	lda #$00
	sta screen_scroll_y
	sta screen_scroll_x
	lda #$03
	jsr LoadScreen
	jsr ClearMapGrid
	jsr LoadMazeGrid
	jsr DrawMazeStrawberries
	jsr DrawHudBar
	lda #$00
	sta sound_request
	lda #$07
	sta prg_bank_8000
	jsr ApplyPrg8000
	lda #$00
	sta ptr0
	lda #$00
	sta ptr0_hi
	lda #$0C
	sta msprite_chr
	jsr SetSpriteChrBanks
	lda #$6B
	sta ptr2
	lda #$90
	sta ptr2_hi
	jsr LoadSpritePalettes
	jsr ClearGameVars
	lda #$B1
	sta player_cell
	lda #$01
	sta follower_facing
	lda #$01
	sta player_facing
	lda #$C0
	sta walker_y
	lda #$18
	sta walker_x
	lda #$88
	sta walker1_x
	lda #$60
	sta walker1_y
	lda #$04
	sta player_anim_len
	lda #$C2
	sta nt_cursor
	lda #$02
	sta nt_cursor+1
	lda #$02
	sta rect_w
	sta rect_h
	lda #$3C
	sta time_left
	lda #$01
	sta strawberries_redraw
	lda #$01
	sta hourglass_redraw
	sta time_redraw
	lda #$04
	sta follower_anim_len
	lda #$05
	sta walk_extra_interval
	lda #$C8
	sta monkey_x
	lda #$18
	sta monkey_x+1
	lda #$78
	sta monkey_x+2
	lda #$60
	sta monkey_y
	lda #$80
	sta monkey_y+1
	lda #$C0
	sta monkey_y+2
	lda #$00
	sta monkey_dir
	sta monkey_dir+1
	sta monkey_dir+2
	lda #$10
	sta step_pixels
	lda #$02
	sta scene_wait_seconds
	lda #$01
	sta walk_speed
	jsr EndFrame
	jsr ScreenOn
; maze per-frame loop
MazeFrame:
	jsr ClearOam
	jsr ReadPads
	lda #$07
	sta prg_bank_8000
	jsr ApplyPrg8000
	jsr CheckMazeExit
	jsr CheckSceneEnd
	lda input_frozen
	cmp #$01
	beq @LCC97
	jsr MazeMovePlayer
	jsr MazeMoveMonkeys
	jsr MazeCheckMonkeyHit
	jsr AnimateHourglass
	jsr DrawStrawberryCount
	jsr UpdateCountdown
	jsr TickCounters
@LCC97:
	jsr DrawPlayerSprite
	jsr DrawMonkeys
	lda scene_done
	cmp #$01
	bcs MazeExit
	inc hourglass_ticks
	jsr EndFrame
	jmp MazeFrame
; maze finished: restore map, mark cleared unless lost
MazeExit:
	ldy #$00
@LCCAF:
	lda stage_won,y
	sta saved_result,y
	clc
	iny
	tya
	cmp #$02
	bcc @LCCAF
	jsr ClearOam
	jsr EndFrame
	jsr InitMapVars
	ldy #$00
@LCCC7:
	lda saved_result,y
	sta stage_won,y
	clc
	iny
	tya
	cmp #$02
	bcc @LCCC7
	jsr RestoreMapGrid
	jsr RestoreMapState
	lda stage_lost
	cmp #$01
	beq @LCCE9
	ldy player_cell
	lda #$01
	sta map_grid,y
@LCCE9:
	lda #$00
	sta stage_lost
	jmp RunIslandMap
	lda #$FE
	sta sound_request
	rts
; for each cleared location (grid cell == 1) erase its house from the nametable
DrawClearedLocations:
	lda #$00
	sta location_id
@LCCFC:
	ldy location_id
	lda LocationCells,y
	tay
	lda map_grid,y
	cmp #$01
	bne @LCD30
	lda location_id
	asl a
	sta rect_src
	lda #$04
	sta rect_src+1
	ldy location_id
	lda ClearedOverlayLo,y
	sta nt_cursor
	lda ClearedOverlayHi,y
	sta nt_cursor+1
	lda #$02
	sta rect_w
	sta rect_h
	jsr QueueTileRectAttr
@LCD30:
	clc
	inc location_id
	lda location_id
	cmp #$05
	bcc @LCCFC
	lda #$00
	sta location_id
	lda #$00
	sta stage_won
	rts
; draw player and follower, lower one last
DrawWalkers:
	lda walker_y
	cmp walker1_y
	bcs @LCD57
	jsr DrawFollowerSprite
	jsr DrawPlayerSprite
	jmp @LCD5D
@LCD57:
	jsr DrawPlayerSprite
	jsr DrawFollowerSprite
@LCD5D:
	rts
; animate + draw walker 0 (penguin)
DrawPlayerSprite:
	lda stage_lost
	cmp #$01
	beq @LCD90
	lda player_anim_timer
	clc
	adc #$01
	sta player_anim_timer
	lda player_anim_timer
	cmp #$0A
	bcc @LCD90
	lda #$00
	sta player_anim_timer
	lda player_anim_frame
	clc
	adc #$01
	sta player_anim_frame
	lda player_anim_frame
	cmp player_anim_len
	bcc @LCD90
	lda #$00
	sta player_anim_frame
@LCD90:
	lda player_facing
	asl a
	tay
	lda PlayerAnimTable,y
	sta count
	lda PlayerAnimTable+1,y
	sta count_hi
	ldy player_anim_frame
	lda (count),y
	ldx walker_x
	ldy walker_y
	jsr DrawMetasprite
	rts
; animate + draw walker 1 (pink companion)
DrawFollowerSprite:
	lda stage_lost
	cmp #$01
	beq @LCDD4
	inc follower_anim_timer
	lda follower_anim_timer
	cmp #$0A
	bcc @LCDD4
	lda #$00
	sta follower_anim_timer
	inc follower_anim_frame
	lda follower_anim_frame
	cmp follower_anim_len
	bcc @LCDD4
	lda #$00
	sta follower_anim_frame
@LCDD4:
	lda follower_facing
	asl a
	tay
	lda FollowerAnimTable,y
	sta ptr2
	lda FollowerAnimTable+1,y
	sta ptr2_hi
	ldy follower_anim_frame
	lda (ptr2),y
	ldx walker1_x
	ldy walker1_y
	jsr DrawMetasprite
	rts
; d-pad held -> choose target cell (+-$10 / +-1) and target pixel
ReadMapDpad:
	lda input_frozen
	cmp #$01
	bcc @LCDFC
	jmp @LCF2F
@LCDFC:
	ldy loop_index
	lda walker_moving,y
	cmp #$00
	beq @LCE09
	jmp @LCF2F
@LCE09:
	lda walker_x
	sta step_from_x
	lda walker_y
	sta step_from_y
	lda pad1_held
	and #$08
	beq @LCE5D
	lda walker1_x
	cmp step_from_x
	bne @LCE2C
	lda walker_y_tmp
	sta walker1_target_px
	jmp @LCE32
@LCE2C:
	lda step_from_x
	sta walker1_target_px
@LCE32:
	lda #$01
	sta walker_dir
	lda #$00
	sta player_facing
	lda #$04
	sta player_anim_len
	ldy loop_index
	lda player_cell
	sec
	sbc #$10
	sta target_cell
	sta pending_cell,y
	lda walker_y_tmp
	sec
	sbc step_pixels
	sta walker_target_px
	jmp @LCF2F
@LCE5D:
	lda pad1_held
	and #$04
	beq @LCEA2
	lda walker1_x
	cmp step_from_x
	bne @LCE74
	lda walker_y_tmp
	sta walker1_target_px
	jmp @LCE7A
@LCE74:
	lda step_from_x
	sta walker1_target_px
@LCE7A:
	lda #$02
	sta walker_dir
	lda #$01
	sta player_facing
	lda #$04
	sta player_anim_len
	lda player_cell
	clc
	adc #$10
	sta target_cell
	sta pending_cell
	lda walker_y_tmp
	clc
	adc step_pixels
	sta walker_target_px
	jmp @LCF2F
@LCEA2:
	lda pad1_held
	and #$02
	beq @LCEEA
	lda walker1_y
	cmp step_from_y
	bne @LCEB9
	lda walker_x_tmp
	sta walker1_target_px
	jmp @LCEBF
@LCEB9:
	lda step_from_y
	sta walker1_target_px
@LCEBF:
	lda #$03
	sta walker_dir
	lda #$02
	sta player_facing
	lda #$03
	sta player_anim_len
	ldy loop_index
	lda player_cell
	sec
	sbc #$01
	sta target_cell
	sta pending_cell,y
	lda walker_x_tmp
	sec
	sbc step_pixels
	sta walker_target_px
	jmp @LCF2F
@LCEEA:
	lda pad1_held
	and #$01
	beq @LCF2F
	lda walker1_y
	cmp step_from_y
	bne @LCF01
	lda walker_x_tmp
	sta walker1_target_px
	jmp @LCF07
@LCF01:
	lda step_from_y
	sta walker1_target_px
@LCF07:
	lda #$04
	sta walker_dir
	lda #$03
	sta player_facing
	lda #$03
	sta player_anim_len
	ldy loop_index
	lda player_cell
	clc
	adc #$01
	sta target_cell
	sta pending_cell,y
	lda walker_x_tmp
	clc
	adc step_pixels
	sta walker_target_px
@LCF2F:
	rts
; walker reached the target cell: clear step state
EndStep:
	lda #$00
	sta step_active
	ldy loop_index
	lda #$00
	sta walker_dir,y
	sta target_cell,y
	sta pending_cell,y
	sta target_cell_code,y
	lda loop_index
	cmp #$01
	bcc @LCF70
	lda #$00
	sta step_from_x
	sta step_from_y
	sta walker_moving
	sta walker1_moving
	sta walker_target_px
	sta walker1_target_px
	clc
	inc swap_leg
	lda swap_leg
	cmp #$04
	bcc @LCF70
	clc
	inc swap_count
@LCF70:
	rts
; per-frame movement of player, then follower
UpdateWalkers:
	lda #$00
	sta loop_index
	lda #$00
	sta walker_x_tmp
	sta walker_y_tmp
	ldy loop_index
	lda walker_x,y
	sta walker_x_tmp
	lda walker_y,y
	sta walker_y_tmp
	lda pending_cell,y
	sta target_cell,y
	jsr ReadMapDpad
	jsr CheckTargetCell
	ldy loop_index
	lda walker_x_tmp,y
	sta walker_x,y
	lda walker_y_tmp,y
	sta walker_y,y
	lda walker_moving
	cmp #$00
	beq @LCFDB
	lda #$01
	sta walker1_moving
	inc loop_index
	ldy loop_index
	lda walker_x,y
	sta walker_x_tmp,y
	lda walker_y,y
	sta walker_y_tmp,y
	jsr FollowerChooseDir
	jsr StepWalker
	ldy loop_index
	lda walker_x_tmp,y
	sta walker_x,y
	lda walker_y_tmp,y
	sta walker_y,y
@LCFDB:
	lda #$00
	sta loop_index
	rts
; look up the target cell's code and run its handler (table at $D00C)
CheckTargetCell:
	lda step_active
	cmp #$01
	beq CellHandlerReturn
	jsr FetchTargetCell
	ldy loop_index
	lda target_cell_code,y
	cmp #$00
	bne @LD009
	ldy loop_index
	lda #$00
	sta walker_moving,y
	sta target_cell,y
	sta target_cell_code,y
	sta walker_dir,y
	jmp CellHandlerReturn
@LD009:
	lda target_cell_code,y
	jsr JumpTableDispatch
	.word CellEmpty
	.word CellPath
	.word CellUnused2
	.word CellUnused3
	.word CellUnused4
	.word CellUnused5
	.word CellUnused6
	.word CellPathAlt
	.word CellBlocked
	.word CellStrawberry
	.word CellShapesHouse
	.word CellRunnerHouse
	.word CellJankenHouse
	.word CellMazeHouse
	.word CellBellsHouse
	.word CellVolcano
; common tail of CheckTargetCell / every cell handler: StepWalker, rts
CellHandlerReturn:
	jsr StepWalker
	rts
; map_grid[target] -> per-walker cell code
FetchTargetCell:
	ldx loop_index
	lda target_cell,x
	tay
	lda map_grid,y
	sta target_cell_code,x
	lda #$00
	sta target_cell,x
	rts
; code 0 handler (unreachable: code 0 is filtered before the dispatch)
CellEmpty:  ; (not seen executing; reached by static analysis)
	jmp CellHandlerReturn
; code 1: walkable, start the step
CellPath:
	ldy loop_index
	lda #$01
	sta walker_moving,y
	jmp CellHandlerReturn
; map cell code 2: jmp back to the dispatcher (behaves as a wall)
CellUnused2:  ; (not seen executing; reached by static analysis)
	jmp CellHandlerReturn
; map cell code 3: as code 2
CellUnused3:  ; (not seen executing; reached by static analysis)
	jmp CellHandlerReturn
; map cell code 4: as code 2
CellUnused4:  ; (not seen executing; reached by static analysis)
	jmp CellHandlerReturn
; map cell code 5: as code 2
CellUnused5:  ; (not seen executing; reached by static analysis)
	jmp CellHandlerReturn
; map cell code 6: as code 2
CellUnused6:  ; (not seen executing; reached by static analysis)
	jmp CellHandlerReturn
; code 7: walkable (maze square in front of the cage)
CellPathAlt:
	lda #$01
	sta walker_moving
	jmp CellHandlerReturn
; code 8: blocked (maze cage)
CellBlocked:  ; (not seen executing; reached by static analysis)
	lda #$00
	sta walker_moving
	jmp CellHandlerReturn
; code 9: collect strawberry in the adjacent cell (maze), no step
CellStrawberry:
	lda #$12
	sta sound_request
	clc
	inc strawberries
	jsr PickStrawberryCell
	jsr QueueTileRect
	lda strawberry_saved_nt
	sta nt_cursor
	lda strawberry_saved_nt+1
	sta nt_cursor+1
	lda #$01
	sta strawberries_redraw
	ldy player_cell
	lda #$01
	sta map_grid,y
	lda snap_x_frac
	sta player_cell
	jmp CellHandlerReturn
; code $0A: enter location 0
CellShapesHouse:
	ldy loop_index
	lda #$01
	sta walker_moving,y
	sta entering_location
	lda #$01
	sta input_frozen
	lda #$00
	sta location_id
	lda #$13
	sta sound_request
	jmp CellHandlerReturn
; code $0B: enter location 1
CellRunnerHouse:
	ldy loop_index
	lda #$01
	sta walker_moving,y
	sta entering_location
	lda #$01
	sta input_frozen
	lda #$01
	sta location_id
	lda #$13
	sta sound_request
	jmp CellHandlerReturn
; code $0C: enter location 2
CellJankenHouse:
	ldy loop_index
	lda #$01
	sta walker_moving,y
	sta entering_location
	lda #$01
	sta input_frozen
	lda #$02
	sta location_id
	lda #$13
	sta sound_request
	jmp CellHandlerReturn
; code $0D: enter location 3
CellMazeHouse:
	ldy loop_index
	lda #$01
	sta walker_moving,y
	sta entering_location
	lda #$01
	sta input_frozen
	lda #$03
	sta location_id
	lda #$13
	sta sound_request
	jmp CellHandlerReturn
; code $0E: enter location 4
CellBellsHouse:
	ldy loop_index
	lda #$01
	sta walker_moving,y
	sta entering_location
	lda #$01
	sta input_frozen
	lda #$04
	sta location_id
	lda #$13
	sta sound_request
	jmp CellHandlerReturn
; code $0F (volcano square): does nothing, square is never entered
CellVolcano:  ; (not seen executing; reached by static analysis)
	jmp CellHandlerReturn
; swap palette_buf $0401/$0402 (island-map colour cycling)
SwapMapColours:
	lda pal_bg0_c1
	sta colour_swap_tmp
	lda pal_bg0_c2
	sta pal_bg0_c1
	lda colour_swap_tmp
	sta pal_bg0_c2
	rts
; box around ($065F,$0660) -> $0659-$065C
SetEnemyHitbox:
	lda enemy_hit_x
	sec
	sbc #$06
	sta hitbox_b_left
	lda enemy_hit_x
	clc
	adc #$06
	sta hitbox_b_right
	lda enemy_hit_y
	sta hitbox_b_bottom
	lda enemy_hit_y
	sec
	sbc #$08
	sta hitbox_b_top
	rts
; box around ($065D,$065E) -> $0655-$0658
SetPlayerHitbox:
	lda player_hit_x
	sec
	sbc #$08
	sta hitbox_a_left
	lda player_hit_x
	clc
	adc #$08
	sta hitbox_a_right
	lda player_hit_y
	sta hitbox_a_bottom
	lda player_hit_y
	sec
	sbc #$10
	sta hitbox_a_top
	rts
; follower walks toward the cell the player left
FollowerChooseDir:
	lda walker1_x
	cmp step_from_x
	bne @LD1CB
	lda walker1_y
	cmp walker1_target_px
	bcc @LD1B9
	lda walker1_y
	cmp walker1_target_px
	beq @LD1CB
	lda #$01
	sta walker1_dir
	lda #$00
	sta follower_facing
	lda #$04
	sta follower_anim_len
	jmp @LD204
@LD1B9:
	lda #$02
	sta walker1_dir
	lda #$01
	sta follower_facing
	lda #$04
	sta follower_anim_len
	jmp @LD204
@LD1CB:
	lda walker1_y
	cmp step_from_y
	bne @LD204
	lda walker1_x
	cmp walker1_target_px
	bcc @LD1F5
	lda walker1_x
	cmp walker1_target_px
	beq @LD204
	lda #$03
	sta walker1_dir
	lda #$02
	sta follower_facing
	lda #$03
	sta follower_anim_len
	jmp @LD204
@LD1F5:
	lda #$04
	sta walker1_dir
	lda #$03
	sta follower_facing
	lda #$03
	sta follower_anim_len
@LD204:
	rts
; copy MapGridTable[map_index] ($06FD bytes) to map_grid
LoadMapGrid:
	lda map_index
	asl a
	tay
	lda MapGridTable,y
	sta ptr2
	lda MapGridTable+1,y
	sta ptr2_hi
	lda #$00
	tax
	tay
@LD218:
	lda (ptr2),y
	sta map_grid,y
	iny
	tya
	cmp map_grid_size
	bcc @LD218
	rts
; every 32 frames ($06FF countdown) SwapMapColours
AnimateMapPalette:
	dec water_anim_timer
	lda water_anim_timer
	cmp #$00
	bne @LD237
	jsr SwapMapColours
	lda #$20
	sta water_anim_timer
@LD237:
	rts
; move a walker one pixel step in its direction (table at $D24C)
StepWalker:
	ldy loop_index
	lda walker_moving,y
	cmp #$01
	bne StepWalkerDone
	lda #$01
	sta step_active
	ldy loop_index
	lda walker_dir,y
	jsr JumpTableDispatch
	.word StepNone
	.word StepUp
	.word StepDown
	.word StepLeft
	.word StepRight
; shared rts of StepWalker and StepUp..StepRight
StepWalkerDone:
	rts
; StepWalker direction 0: nothing
StepNone:
	jmp StepWalkerDone
; direction 1
StepUp:
	ldy loop_index
	lda walk_extra_timer,y
	clc
	adc #$01
	sta walk_extra_timer,y
	lda walk_extra_timer,y
	cmp walk_extra_interval
	bcc @LD29C
	ldy loop_index
	lda walker_y_tmp,y
	sec
	sbc #$01
	sta walker_y_tmp,y
	ldy loop_index
	lda #$00
	sta walk_extra_timer,y
	ldy loop_index
	lda walker_y_tmp,y
	cmp walker_target_px,y
	beq @LD299
	lda walker_y_tmp,y
	cmp walker_target_px,y
	bcs @LD29C
@LD299:
	jmp @LD2C3
@LD29C:
	lda walk_speed_off
	cmp #$01
	bcs @LD2F3
	ldy loop_index
	lda walker_y_tmp,y
	sec
	sbc walk_speed
	sta walker_y_tmp,y
	ldy loop_index
	lda walker_y_tmp,y
	cmp walker_target_px,y
	beq @LD2C3
	lda walker_y_tmp,y
	cmp walker_target_px,y
	bcs @LD2F3
@LD2C3:
	ldy loop_index
	lda walker_target_px,y
	sta walker_y_tmp,y
	ldy loop_index
	lda player_cell,y
	sec
	sbc #$10
	sta player_cell,y
	lda loop_index
	cmp #$01
	bcs @LD2F0
	lda nt_cursor
	sec
	sbc #$40
	sta nt_cursor
	lda nt_cursor+1
	sbc #$00
	sta nt_cursor+1
@LD2F0:
	jsr EndStep
@LD2F3:
	jmp StepWalkerDone
; direction 2
StepDown:
	ldy loop_index
	lda walk_extra_timer,y
	clc
	adc #$01
	sta walk_extra_timer,y
	lda walk_extra_timer,y
	cmp walk_extra_interval
	bcc @LD32C
	ldy loop_index
	lda #$00
	sta walk_extra_timer,y
	ldy loop_index
	lda walker_y_tmp,y
	clc
	adc #$01
	sta walker_y_tmp,y
	ldy loop_index
	lda walker_y_tmp,y
	cmp walker_target_px,y
	bcc @LD32C
	jmp @LD340
@LD32C:
	lda walk_speed_off
	cmp #$01
	bcs @LD37B
	ldy loop_index
	lda walker_y_tmp,y
	clc
	adc walk_speed
	sta walker_y_tmp,y
@LD340:
	ldy loop_index
	lda walker_y_tmp,y
	cmp walker_target_px,y
	bcc @LD37B
	ldy loop_index
	lda walker_target_px,y
	sta walker_y_tmp,y
	ldy loop_index
	lda player_cell,y
	clc
	adc #$10
	sta player_cell,y
	jsr EndStep
	lda loop_index
	cmp #$01
	bcs @LD37B
	lda nt_cursor
	clc
	adc #$40
	sta nt_cursor
	lda nt_cursor+1
	adc #$00
	sta nt_cursor+1
@LD37B:
	jmp StepWalkerDone
; direction 3
StepLeft:
	ldy loop_index
	lda walk_extra_timer,y
	clc
	adc #$01
	sta walk_extra_timer,y
	lda walk_extra_timer,y
	cmp walk_extra_interval
	bcc @LD3BC
	ldy loop_index
	lda #$00
	sta walk_extra_timer,y
	ldy loop_index
	lda walker_x_tmp,y
	sec
	sbc #$01
	sta walker_x_tmp,y
	ldy loop_index
	lda walker_x_tmp,y
	cmp walker_target_px,y
	beq @LD3B9
	lda walker_x_tmp,y
	cmp walker_target_px,y
	bcs @LD3BC
@LD3B9:
	jmp @LD3E3
@LD3BC:
	lda walk_speed_off
	cmp #$01
	bcs @LD413
	ldy loop_index
	lda walker_x_tmp,y
	sec
	sbc walk_speed
	sta walker_x_tmp,y
	ldy loop_index
	lda walker_x_tmp,y
	cmp walker_target_px,y
	beq @LD3E3
	lda walker_x_tmp,y
	cmp walker_target_px,y
	bcs @LD413
@LD3E3:
	ldy loop_index
	lda walker_target_px,y
	sta walker_x_tmp,y
	ldy loop_index
	lda player_cell,y
	sec
	sbc #$01
	sta player_cell,y
	jsr EndStep
	lda loop_index
	cmp #$01
	bcs @LD413
	lda nt_cursor
	sec
	sbc #$02
	sta nt_cursor
	lda nt_cursor+1
	sbc #$00
	sta nt_cursor+1
@LD413:
	jmp StepWalkerDone
; direction 4
StepRight:
	ldy loop_index
	lda walk_extra_timer,y
	clc
	adc #$01
	sta walk_extra_timer,y
	lda walk_extra_timer,y
	cmp walk_extra_interval
	bcc @LD44C
	ldy loop_index
	lda #$00
	sta walk_extra_timer,y
	ldy loop_index
	lda walker_x_tmp,y
	clc
	adc #$01
	sta walker_x_tmp,y
	ldy loop_index
	lda walker_x_tmp,y
	cmp walker_target_px,y
	bcc @LD44C
	jmp @LD460
@LD44C:
	lda walk_speed_off
	cmp #$01
	bcs @LD49B
	ldy loop_index
	lda walker_x_tmp,y
	clc
	adc walk_speed
	sta walker_x_tmp,y
@LD460:
	ldy loop_index
	lda walker_x_tmp,y
	cmp walker_target_px,y
	bcc @LD49B
	ldy loop_index
	lda walker_target_px,y
	sta walker_x_tmp,y
	ldy loop_index
	lda player_cell,y
	clc
	adc #$01
	sta player_cell,y
	lda loop_index
	cmp #$01
	bcs @LD498
	lda nt_cursor
	clc
	adc #$02
	sta nt_cursor
	lda nt_cursor+1
	adc #$00
	sta nt_cursor+1
@LD498:
	jsr EndStep
@LD49B:
	jmp StepWalkerDone
; scroll_dy = 0, scroll_dx = 1, scroll_flags = $80 (called from bank 6)
StartScrollRight:
	lda #$00
	sta scroll_dy
	lda #$01
	sta scroll_dx
	lda #$80
	sta scroll_flags
	rts
; metasprite $62 "VICTORY" at (128,128) when $06BF set
DrawVictorySprite:
	lda victory
	beq @LD4B9
	lda #$62
	ldx #$80
	ldy #$80
	jsr DrawMetasprite
@LD4B9:
	rts
; ---- data: $D4BA-$D9FA (1345 bytes) -- unused sine, cosine, arctangent tables and ramps (engine.md §13)  [data/regions.txt]
; 256 x signed word, -sin(i*2pi/256)*256 (unused)
SineTable:
	.byte $00,$00,$FA,$FF,$F4,$FF,$EE,$FF,$E7,$FF,$E1,$FF,$DB,$FF,$D5,$FF
	.byte $CF,$FF,$C8,$FF,$C2,$FF,$BC,$FF,$B6,$FF,$B0,$FF,$AA,$FF,$A4,$FF
	.byte $9F,$FF,$99,$FF,$93,$FF,$8D,$FF,$88,$FF,$82,$FF,$7D,$FF,$78,$FF
	.byte $72,$FF,$6D,$FF,$68,$FF,$63,$FF,$5E,$FF,$59,$FF,$55,$FF,$50,$FF
	.byte $4B,$FF,$47,$FF,$43,$FF,$3F,$FF,$3B,$FF,$37,$FF,$33,$FF,$2F,$FF
	.byte $2C,$FF,$28,$FF,$25,$FF,$22,$FF,$1F,$FF,$1C,$FF,$19,$FF,$16,$FF
	.byte $14,$FF,$12,$FF,$0F,$FF,$0D,$FF,$0C,$FF,$0A,$FF,$08,$FF,$07,$FF
	.byte $05,$FF,$04,$FF,$03,$FF,$02,$FF,$02,$FF,$01,$FF,$01,$FF,$01,$FF
	.byte $00,$FF,$01,$FF,$01,$FF,$01,$FF,$02,$FF,$02,$FF,$03,$FF,$04,$FF
	.byte $05,$FF,$07,$FF,$08,$FF,$0A,$FF,$0C,$FF,$0D,$FF,$0F,$FF,$12,$FF
	.byte $14,$FF,$16,$FF,$19,$FF,$1C,$FF,$1F,$FF,$22,$FF,$25,$FF,$28,$FF
	.byte $2C,$FF,$2F,$FF,$33,$FF,$37,$FF,$3B,$FF,$3F,$FF,$43,$FF,$47,$FF
	.byte $4B,$FF,$50,$FF,$55,$FF,$59,$FF,$5E,$FF,$63,$FF,$68,$FF,$6D,$FF
	.byte $72,$FF,$78,$FF,$7D,$FF,$82,$FF,$88,$FF,$8D,$FF,$93,$FF,$99,$FF
	.byte $9F,$FF,$A4,$FF,$AA,$FF,$B0,$FF,$B6,$FF,$BC,$FF,$C2,$FF,$C8,$FF
	.byte $CF,$FF,$D5,$FF,$DB,$FF,$E1,$FF,$E7,$FF,$EE,$FF,$F4,$FF,$FA,$FF
	.byte $00,$00,$06,$00,$0C,$00,$12,$00,$19,$00,$1F,$00,$25,$00,$2B,$00
	.byte $31,$00,$38,$00,$3E,$00,$44,$00,$4A,$00,$50,$00,$56,$00,$5C,$00
	.byte $61,$00,$67,$00,$6D,$00,$73,$00,$78,$00,$7E,$00,$83,$00,$88,$00
	.byte $8E,$00,$93,$00,$98,$00,$9D,$00,$A2,$00,$A7,$00,$AB,$00,$B0,$00
	.byte $B5,$00,$B9,$00,$BD,$00,$C1,$00,$C5,$00,$C9,$00,$CD,$00,$D1,$00
	.byte $D4,$00,$D8,$00,$DB,$00,$DE,$00,$E1,$00,$E4,$00,$E7,$00,$EA,$00
	.byte $EC,$00,$EE,$00,$F1,$00,$F3,$00,$F4,$00,$F6,$00,$F8,$00,$F9,$00
	.byte $FB,$00,$FC,$00,$FD,$00,$FE,$00,$FE,$00,$FF,$00,$FF,$00,$FF,$00
	.byte $00,$01,$FF,$00,$FF,$00,$FF,$00,$FE,$00,$FE,$00,$FD,$00,$FC,$00
	.byte $FB,$00,$F9,$00,$F8,$00,$F6,$00,$F4,$00,$F3,$00,$F1,$00,$EE,$00
	.byte $EC,$00,$EA,$00,$E7,$00,$E4,$00,$E1,$00,$DE,$00,$DB,$00,$D8,$00
	.byte $D4,$00,$D1,$00,$CD,$00,$C9,$00,$C5,$00,$C1,$00,$BD,$00,$B9,$00
	.byte $B5,$00,$B0,$00,$AB,$00,$A7,$00,$A2,$00,$9D,$00,$98,$00,$93,$00
	.byte $8E,$00,$88,$00,$83,$00,$7E,$00,$78,$00,$73,$00,$6D,$00,$67,$00
	.byte $61,$00,$5C,$00,$56,$00,$50,$00,$4A,$00,$44,$00,$3E,$00,$38,$00
	.byte $31,$00,$2B,$00,$25,$00,$1F,$00,$19,$00,$12,$00,$0C,$00,$06,$00
; 256 x signed word, cos(i*2pi/256)*256 (unused)
CosineTable:
	.byte $00,$01,$FF,$00,$FF,$00,$FF,$00,$FE,$00,$FE,$00,$FD,$00,$FC,$00
	.byte $FB,$00,$F9,$00,$F8,$00,$F6,$00,$F4,$00,$F3,$00,$F1,$00,$EE,$00
	.byte $EC,$00,$EA,$00,$E7,$00,$E4,$00,$E1,$00,$DE,$00,$DB,$00,$D8,$00
	.byte $D4,$00,$D1,$00,$CD,$00,$C9,$00,$C5,$00,$C1,$00,$BD,$00,$B9,$00
	.byte $B5,$00,$B0,$00,$AB,$00,$A7,$00,$A2,$00,$9D,$00,$98,$00,$93,$00
	.byte $8E,$00,$88,$00,$83,$00,$7E,$00,$78,$00,$73,$00,$6D,$00,$67,$00
	.byte $61,$00,$5C,$00,$56,$00,$50,$00,$4A,$00,$44,$00,$3E,$00,$38,$00
	.byte $31,$00,$2B,$00,$25,$00,$1F,$00,$19,$00,$12,$00,$0C,$00,$06,$00
	.byte $00,$00,$FA,$FF,$F4,$FF,$EE,$FF,$E7,$FF,$E1,$FF,$DB,$FF,$D5,$FF
	.byte $CF,$FF,$C8,$FF,$C2,$FF,$BC,$FF,$B6,$FF,$B0,$FF,$AA,$FF,$A4,$FF
	.byte $9F,$FF,$99,$FF,$93,$FF,$8D,$FF,$88,$FF,$82,$FF,$7D,$FF,$78,$FF
	.byte $72,$FF,$6D,$FF,$68,$FF,$63,$FF,$5E,$FF,$59,$FF,$55,$FF,$50,$FF
	.byte $4B,$FF,$47,$FF,$43,$FF,$3F,$FF,$3B,$FF,$37,$FF,$33,$FF,$2F,$FF
	.byte $2C,$FF,$28,$FF,$25,$FF,$22,$FF,$1F,$FF,$1C,$FF,$19,$FF,$16,$FF
	.byte $14,$FF,$12,$FF,$0F,$FF,$0D,$FF,$0C,$FF,$0A,$FF,$08,$FF,$07,$FF
	.byte $05,$FF,$04,$FF,$03,$FF,$02,$FF,$02,$FF,$01,$FF,$01,$FF,$01,$FF
	.byte $00,$FF,$01,$FF,$01,$FF,$01,$FF,$02,$FF,$02,$FF,$03,$FF,$04,$FF
	.byte $05,$FF,$07,$FF,$08,$FF,$0A,$FF,$0C,$FF,$0D,$FF,$0F,$FF,$12,$FF
	.byte $14,$FF,$16,$FF,$19,$FF,$1C,$FF,$1F,$FF,$22,$FF,$25,$FF,$28,$FF
	.byte $2C,$FF,$2F,$FF,$33,$FF,$37,$FF,$3B,$FF,$3F,$FF,$43,$FF,$47,$FF
	.byte $4B,$FF,$50,$FF,$55,$FF,$59,$FF,$5E,$FF,$63,$FF,$68,$FF,$6D,$FF
	.byte $72,$FF,$78,$FF,$7D,$FF,$82,$FF,$88,$FF,$8D,$FF,$93,$FF,$99,$FF
	.byte $9F,$FF,$A4,$FF,$AA,$FF,$B0,$FF,$B6,$FF,$BC,$FF,$C2,$FF,$C8,$FF
	.byte $CF,$FF,$D5,$FF,$DB,$FF,$E1,$FF,$E7,$FF,$EE,$FF,$F4,$FF,$FA,$FF
	.byte $00,$00,$06,$00,$0C,$00,$12,$00,$19,$00,$1F,$00,$25,$00,$2B,$00
	.byte $31,$00,$38,$00,$3E,$00,$44,$00,$4A,$00,$50,$00,$56,$00,$5C,$00
	.byte $61,$00,$67,$00,$6D,$00,$73,$00,$78,$00,$7E,$00,$83,$00,$88,$00
	.byte $8E,$00,$93,$00,$98,$00,$9D,$00,$A2,$00,$A7,$00,$AB,$00,$B0,$00
	.byte $B5,$00,$B9,$00,$BD,$00,$C1,$00,$C5,$00,$C9,$00,$CD,$00,$D1,$00
	.byte $D4,$00,$D8,$00,$DB,$00,$DE,$00,$E1,$00,$E4,$00,$E7,$00,$EA,$00
	.byte $EC,$00,$EE,$00,$F1,$00,$F3,$00,$F4,$00,$F6,$00,$F8,$00,$F9,$00
	.byte $FB,$00,$FC,$00,$FD,$00,$FE,$00,$FE,$00,$FF,$00,$FF,$00,$FF,$00
; 257 bytes, atan(i/256) in 1/256-turn units (0..$20) (unused)
ArctanTable:
	.byte $00,$00,$00,$00,$00,$00,$00,$01,$01,$01,$01,$01,$01,$02,$02,$02
	.byte $02,$02,$02,$03,$03,$03,$03,$03,$03,$03,$04,$04,$04,$04,$04,$04
	.byte $05,$05,$05,$05,$05,$05,$06,$06,$06,$06,$06,$06,$06,$07,$07,$07
	.byte $07,$07,$07,$08,$08,$08,$08,$08,$08,$08,$09,$09,$09,$09,$09,$09
	.byte $09,$0A,$0A,$0A,$0A,$0A,$0A,$0B,$0B,$0B,$0B,$0B,$0B,$0B,$0C,$0C
	.byte $0C,$0C,$0C,$0C,$0C,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0E,$0E,$0E,$0E
	.byte $0E,$0E,$0E,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$10,$10,$10,$10,$10
	.byte $10,$10,$11,$11,$11,$11,$11,$11,$11,$11,$12,$12,$12,$12,$12,$12
	.byte $12,$13,$13,$13,$13,$13,$13,$13,$13,$14,$14,$14,$14,$14,$14,$14
	.byte $14,$14,$15,$15,$15,$15,$15,$15,$15,$15,$16,$16,$16,$16,$16,$16
	.byte $16,$16,$16,$17,$17,$17,$17,$17,$17,$17,$17,$17,$18,$18,$18,$18
	.byte $18,$18,$18,$18,$18,$19,$19,$19,$19,$19,$19,$19,$19,$19,$1A,$1A
	.byte $1A,$1A,$1A,$1A,$1A,$1A,$1A,$1A,$1B,$1B,$1B,$1B,$1B,$1B,$1B,$1B
	.byte $1B,$1B,$1B,$1C,$1C,$1C,$1C,$1C,$1C,$1C,$1C,$1C,$1C,$1D,$1D,$1D
	.byte $1D,$1D,$1D,$1D,$1D,$1D,$1D,$1D,$1D,$1E,$1E,$1E,$1E,$1E,$1E,$1E
	.byte $1E,$1E,$1E,$1E,$1F,$1F,$1F,$1F,$1F,$1F,$1F,$1F,$1F,$1F,$1F,$1F
	.byte $20,$BC,$B4,$AC,$A4,$9C,$94,$8C,$84,$7C,$74,$6C,$64,$5C,$54,$4C
	.byte $44,$3C,$04,$2C,$24,$1C,$14,$0C,$04,$FC,$F4,$EC,$E4,$DC,$D4,$CC
	.byte $C4,$44,$4C,$54,$5C,$64,$6C,$74,$7C,$84,$8C,$94,$9C,$A4,$AC,$B4
	.byte $BC,$C4,$CC,$D4,$DC,$E4,$EC,$F4,$FC,$04,$0C,$14,$1C,$24,$2C,$34
	.byte $3C
; 7 tile ids (source offsets $03xx) of the HUD hourglass frames
HourglassTiles:
	.byte $8A,$8C,$8E,$90,$92,$94,$96
; 10 tile ids for HUD digits 0-9
DigitMetatiles:
	.byte $80,$81,$82,$83,$84,$85,$86,$87,$88,$89
; nametable offsets (lo, row $03xx) of the strawberry counter digits: ones, tens
StrawberryDigitCols:
	.byte $57,$56
; nametable offsets (lo) of the timer digits: ones, tens
TimerDigitCols:
	.byte $47,$46
; ---- words: $DA10-$DA17 (8 bytes) -- 4 pointers (by facing) to the player's walk frame lists  [data/regions.txt]
; 4 pointers (by facing) to metasprite frame lists of the player
PlayerAnimTable:
	.word PlayerFramesUp
	.word PlayerFramesDown
	.word PlayerFramesLeft
	.word PlayerFramesRight
; player walk metasprites, facing 0 (up): $19-$1C
PlayerFramesUp:
	.byte $19,$1A,$1B,$1C
; facing 1 (down): $03-$06
PlayerFramesDown:
	.byte $03,$04,$05,$06
; facing 2 (left): $0E,$0F,$10,$10 (3-frame cycle used)
PlayerFramesLeft:
	.byte $0E,$0F,$10,$10
; facing 3 (right): $00,$01,$02,$02 (3-frame cycle used)
PlayerFramesRight:
	.byte $00,$01,$02,$02
; ---- words: $DA28-$DA2F (8 bytes) -- 4 pointers to the follower's walk frame lists  [data/regions.txt]
; 4 pointers to metasprite frame lists of the follower
FollowerAnimTable:
	.word FollowerFramesUp
	.word FollowerFramesDown
	.word FollowerFramesLeft
	.word FollowerFramesRight
; 5 metasprite ids ($07-$0B) of the dizzy animation (shape game stun)
ShapesStunFrames:
	.byte $07,$08,$09,$0A,$0B
; follower walk metasprites, facing 0: $20-$23
FollowerFramesUp:
	.byte $20,$21,$22,$23
; facing 1: $2B-$2E
FollowerFramesDown:
	.byte $2B,$2C,$2D,$2E
; facing 2: $34,$35,$36,$36
FollowerFramesLeft:
	.byte $34,$35,$36,$36
; facing 3: $1D,$1E,$1F,$1F
FollowerFramesRight:
	.byte $1D,$1E,$1F,$1F
; ---- words: $DA45-$DA48 (4 bytes) -- 2 pointers: maze monkey frames moving left / right  [data/regions.txt]
; 2 pointers: maze monkey frames moving left, moving right
MonkeyAnimTable:
	.word MonkeyFramesLeft
	.word MonkeyFramesRight
; 4 metasprite ids $37-$3A, maze monkey moving left
MonkeyFramesLeft:
	.byte $37,$38,$39,$3A
; 4 metasprite ids $3B-$3E (the left-moving list at $1DA49 precedes it)
MonkeyFramesRight:
	.byte $3B,$3C,$3D,$3E
; ---- words: $DA51-$DA56 (6 bytes) -- 3 pointers to the maze monkeys' x limits  [data/regions.txt]
; 3 pointers to (right,left) x limits of the maze monkeys
MonkeyPatrolTable:
	.word MonkeyPatrolLimits
	.word MonkeyPatrol1
	.word MonkeyPatrol2
; 3 x (right, left) x limits: $E8/$C8, $3B/$18, $B8/$78
MonkeyPatrolLimits:
	.byte $E8,$C8
; (right, left) x limits of maze monkey 1
MonkeyPatrol1:
	.byte $3B,$18
; (right, left) x limits of maze monkey 2
MonkeyPatrol2:
	.byte $B8,$78
; ---- data: $DA5D-$DAED (145 bytes) -- minigame tables: windows/shapes, janken frames and scores, bell positions/tiles/frames (gameflow.md §4)  [data/regions.txt]
; shape id shown in each of the 5 windows (3,4,0,2,1)
WindowShapesInit:
	.byte $03,$04,$00,$02,$01
; per shape id: source offset (lo, page $04 = hidden nametable) of its window picture
ShapeTileSrc:
	.byte $00,$03,$06,$09,$0C
; per window: nametable offset (lo, row $01xx) of the window
WindowTileDst:
	.byte $44,$49,$4E,$53,$58
; 3 metasprite ids: penguin cheering
JankenPlayerWinFrames:
	.byte $0C,$0D,$0C
; 5 metasprite ids: penguin dizzy (same as ShapesStunFrames)
JankenPlayerLoseFrames:
	.byte $07,$08,$09,$0A,$0B
; 3 metasprite ids: companion cheering
JankenCpuWinFrames:
	.byte $5D,$5E,$5F
; 5 metasprite ids: companion dizzy
JankenCpuLoseFrames:
	.byte $58,$59,$5A,$5B,$5C
; nametable column of player strawberry n
JankenPlayerScoreX:
	.byte $4C,$4A,$48,$46,$44
; nametable column of opponent strawberry n
JankenCpuScoreX:
	.byte $52,$54,$56,$58,$5A
; x of bell 0-7
BellX:
	.byte $20,$60,$A0,$E0,$20,$60,$A0,$E0
; y of bell 0-7
BellY:
	.byte $50,$50,$50,$50,$B0,$B0,$B0,$B0
; per bell: x where the flying penguin stops before hopping to the bell
BellsPenguinStopX:
	.byte $40,$40,$80,$C0,$40,$40,$80,$C0
; per bell: nametable offset lo of its 4x4 tiles
BellTileLo:
	.byte $82,$8A,$92,$9A,$02,$0A,$12,$1A
; per bell: nametable offset hi
BellTileHi:
	.byte $00,$00,$00,$00,$02,$02,$02,$02
; per bell: cursor x (= BellX)
BellCursorX:
	.byte $20,$60,$A0,$E0,$20,$60,$A0
	.byte $E0
; per bell: cursor y ($68 top row, $C8 bottom row)
BellCursorY:
	.byte $68,$68,$68,$68,$C8,$C8,$C8
	.byte $C8
; 16 metasprite ids ($12/$13 alternating) shown on a right pick
BellsPickRightFrames:
	.byte $12,$13,$12,$13,$12,$13,$12,$13,$12,$13,$12,$13,$12,$13,$12,$13
; 16 metasprite ids shown on a wrong pick
BellsPickWrongFrames:
	.byte $07,$08,$09,$0A,$0B,$09,$0A,$0B,$0A,$0B,$0A,$0B,$0A,$0B,$0A,$0B
; 16 metasprite ids of the effect above an empty bell
BellsMissFxFrames:
	.byte $4D,$4E,$4F,$50,$51,$51,$51,$51,$51,$51,$51,$51,$51,$51,$51,$51
; ---- words: $DAEE-$DB0D (32 bytes) -- 16 pointers to 5-entry shape metasprite lists  [data/regions.txt]
; 16 pointers to 5 metasprite ids (shapes in permutation order)
ShapeSpriteTable:
	.word ShapeList00
	.word ShapeList01
	.word ShapeList02
	.word ShapeList03
	.word ShapeList04
	.word ShapeList05
	.word ShapeList06
	.word ShapeList07
	.word ShapeList08
	.word ShapeList09
	.word ShapeList10
	.word ShapeList11
	.word ShapeList12
	.word ShapeList13
	.word ShapeList14
	.word ShapeList15
; ---- data: $DB0E-$DBE9 (220 bytes) -- minigame tables: shape lists and permutations, location cells, bridge/overlay tiles (gameflow.md §3-4)  [data/regions.txt]
; shape metasprite ids for permutation 0
ShapeList00:
	.byte $48,$49,$4A,$4B,$4C
; shape metasprite ids for permutation 1
ShapeList01:
	.byte $48,$4A,$49,$4B,$4C
; shape metasprite ids for permutation 2
ShapeList02:
	.byte $48,$4B,$4A,$49,$4C
; shape metasprite ids for permutation 3
ShapeList03:
	.byte $48,$4C,$4A,$4B,$49
; shape metasprite ids for permutation 4
ShapeList04:
	.byte $49,$48,$4A,$4B,$4C
; shape metasprite ids for permutation 5
ShapeList05:
	.byte $49,$4A,$48,$4B,$4C
; shape metasprite ids for permutation 6
ShapeList06:
	.byte $49,$4B,$4A,$48,$4C
; shape metasprite ids for permutation 7
ShapeList07:
	.byte $49,$4C,$4A,$4B,$48
; shape metasprite ids for permutation 8
ShapeList08:
	.byte $4A,$49,$48,$4B,$4C
; shape metasprite ids for permutation 9
ShapeList09:
	.byte $4A,$48,$49,$4B,$4C
; shape metasprite ids for permutation 10
ShapeList10:
	.byte $4A,$48,$4B,$49,$4C
; shape metasprite ids for permutation 11
ShapeList11:
	.byte $4A,$49,$4C,$4B,$48
; shape metasprite ids for permutation 12
ShapeList12:
	.byte $4B,$4A,$48,$4C,$49
; shape metasprite ids for permutation 13
ShapeList13:
	.byte $4B,$49,$4C,$48,$4A
; shape metasprite ids for permutation 14
ShapeList14:
	.byte $4C,$4A,$48,$4B,$49
; shape metasprite ids for permutation 15
ShapeList15:
	.byte $4C,$49,$4A,$4B,$48
; 16 pointers to 5-byte shape orders; one is chosen at entry
ShapePermTable:
	.byte $7E
; ShapePermTable+1
ShapePermTableHi:
	.byte $DB,$83,$DB,$88,$DB,$8D,$DB,$92,$DB
	.byte $97,$DB
	.byte $9C,$DB,$A1,$DB,$A6,$DB,$AB,$DB,$B0,$DB,$B5,$DB,$BA,$DB,$BF,$DB
	.byte $C4,$DB,$C9,$DB,$00,$01,$02,$03,$04,$00,$02,$01,$03,$04,$00,$03
	.byte $02,$01,$04,$00,$04,$02,$03,$01,$01,$00,$02,$03,$04
	.byte $01,$02,$00,$03,$04
	.byte $01,$03,$02,$00,$04,$01,$04,$02,$03,$00,$02,$01,$00,$03,$04,$02
	.byte $00,$01,$03,$04,$02,$00,$03,$01,$04,$02,$01,$04,$03,$00,$03,$02
	.byte $00,$04,$01,$03,$01,$04,$00,$02,$04,$02,$00,$03,$01,$04,$01,$02
	.byte $03,$00
; 4 metasprite ids $3F-$42: runner monkey while airborne
MonkeyJumpFrames:
	.byte $3F,$40,$41,$42
; grid cell of locations 0-4: $39,$43,$78,$9D,$B6
LocationCells:
	.byte $39,$43,$78,$9D,$B6
; nametable offset (lo) of each location's house
ClearedOverlayLo:
	.byte $D2,$06,$D0,$5A,$CC
; nametable offset (hi)
ClearedOverlayHi:
	.byte $00,$01,$01,$02,$02
; nametable offsets (lo) of the 3 pond squares replaced at the end
BridgeTilesLo:
	.byte $1A,$DA,$9A
; nametable offsets (hi)
BridgeTilesHi:
	.byte $02,$01,$01
; grid cells opened at the end: $8D,$7D,$6D
BridgeCells:
	.byte $8D,$7D,$6D
; ---- words: $DBEA-$DBED (4 bytes) -- 2 pointers: island grid and its unused copy  [data/regions.txt]
; 2 pointers (map_index): island grid and an identical copy
MapGridTable:
	.word MapGridIsland
	.word MapGridIslandCopy
; 16x14 island grid (cell codes 0/1/$0A-$0F)
MapGridIsland:
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$0F,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$01,$0A,$00,$00,$00,$01,$00,$00
	.byte $00,$00,$00,$0B,$00,$00,$00,$00,$01,$00,$00,$00,$00,$01,$00,$00
	.byte $00,$00,$01,$01,$00,$00,$00,$01,$01,$00,$00,$00,$00,$01,$00,$00
	.byte $00,$00,$01,$00,$00,$00,$00,$01,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$01,$00,$00,$00,$00,$01,$0C,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$01,$00,$00,$00,$00,$01,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$01,$00,$00,$00,$01,$01,$01,$01,$01,$01,$01,$0D,$00,$00
	.byte $00,$00,$01,$01,$01,$01,$01,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$0E,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
; ---- data: $DCCE-$DDAD (224 bytes) -- MapGridIslandCopy: identical copy of the island grid, never selected  [data/regions.txt]
; identical copy, selected by map_index=1 (never)
MapGridIslandCopy:
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$0F,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$01,$0A,$00,$00,$00,$01,$00,$00
	.byte $00,$00,$00,$0B,$00,$00,$00,$00,$01,$00,$00,$00,$00,$01,$00,$00
	.byte $00,$00,$01,$01,$00,$00,$00,$01,$01,$00,$00,$00,$00,$01,$00,$00
	.byte $00,$00,$01,$00,$00,$00,$00,$01,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$01,$00,$00,$00,$00,$01,$0C,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$01,$00,$00,$00,$00,$01,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$01,$00,$00,$00,$01,$01,$01,$01,$01,$01,$01,$0D,$00,$00
	.byte $00,$00,$01,$01,$01,$01,$01,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$0E,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
; ---- words: $DDAE-$DDB1 (4 bytes) -- 2 pointers: maze grid and its unused copy  [data/regions.txt]
; 2 pointers (map_index): maze grid and an identical copy
MazeGridTable:
	.word MazeGrid
	.word MazeGridCopy
; 16x14 maze grid (1 path, 7/8 cage, 9 strawberry)
MazeGrid:
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$01,$01,$01,$01,$09,$01,$01,$01,$01,$01,$01,$01,$01,$09,$00
	.byte $00,$01,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$01,$00
	.byte $00,$01,$00,$01,$01,$01,$01,$01,$01,$01,$01,$01,$09,$00,$01,$00
	.byte $00,$01,$00,$01,$00,$00,$00,$00,$00,$00,$00,$00,$01,$00,$01,$00
	.byte $00,$09,$00,$01,$01,$09,$00,$01,$08,$01,$01,$00,$01,$01,$01,$00
	.byte $00,$01,$00,$00,$00,$01,$00,$07,$01,$01,$01,$00,$01,$00,$01,$00
	.byte $00,$01,$01,$01,$00,$01,$01,$01,$01,$01,$01,$00,$01,$00,$01,$00
	.byte $00,$01,$00,$09,$00,$00,$00,$00,$00,$00,$00,$00,$01,$00,$09,$00
	.byte $00,$01,$00,$01,$01,$01,$01,$01,$01,$01,$01,$09,$01,$00,$01,$00
	.byte $00,$01,$00,$00,$00,$00,$00,$00,$00,$01,$00,$00,$00,$00,$01,$00
	.byte $00,$01,$01,$01,$01,$01,$09,$01,$01,$01,$01,$01,$09,$01,$01,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
; ---- data: $DE82-$DF61 (224 bytes) -- MazeGridCopy: identical copy of the maze grid, never selected  [data/regions.txt]
; identical copy, never selected
MazeGridCopy:
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$01,$01,$01,$01,$09,$01,$01,$01,$01,$01,$01,$01,$01,$09,$00
	.byte $00,$01,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$01,$00
	.byte $00,$01,$00,$01,$01,$01,$01,$01,$01,$01,$01,$01,$09,$00,$01,$00
	.byte $00,$01,$00,$01,$00,$00,$00,$00,$00,$00,$00,$00,$01,$00,$01,$00
	.byte $00,$09,$00,$01,$01,$09,$00,$01,$08,$01,$01,$00,$01,$01,$01,$00
	.byte $00,$01,$00,$00,$00,$01,$00,$07,$01,$01,$01,$00,$01,$00,$01,$00
	.byte $00,$01,$01,$01,$00,$01,$01,$01,$01,$01,$01,$00,$01,$00,$01,$00
	.byte $00,$01,$00,$09,$00,$00,$00,$00,$00,$00,$00,$00,$01,$00,$09,$00
	.byte $00,$01,$00,$01,$01,$01,$01,$01,$01,$01,$01,$09,$01,$00,$01,$00
	.byte $00,$01,$00,$00,$00,$00,$00,$00,$00,$01,$00,$00,$00,$00,$01,$00
	.byte $00,$01,$01,$01,$01,$01,$09,$01,$01,$01,$01,$01,$09,$01,$01,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
; ---- pad: $DF62-$DFFF (158 bytes) -- zero fill to the end of bank 14  [data/regions.txt]
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
