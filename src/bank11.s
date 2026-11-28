; Bank 11 (ROM $16000-$17FFF), mapped at $A000
; Hand-maintained source (first produced by tools/disasm.py; see docs/TOOLCHAIN.md).
; Comments "(not seen executing ...)" and "; unaccessed:" record what the emulator
; traces observed when the source was frozen.

.segment "BANK11"

; bank number byte $0B (never read)
Bank11Id:
; unaccessed: $A000-$A000 (1 bytes)
	.byte $0B
; shape game per-frame logic
ShapesFrameUpdate:
	lda stage_won
	cmp #$01
	beq @LA050
	lda stage_lost
	cmp #$01
	beq @LA050
	jsr TickCounters
	jsr AnimateHourglass
	jsr UpdateCountdown
	lda input_frozen
	cmp #$01
	beq @LA049
	jsr ShapesTakeNext
	lda shape_y
	sta walker_y_tmp
	jsr UpdateJump
	lda walker_y_tmp
	sta shape_y
	jsr ShapesSetStep
	lda walker_x
	sta walker_x_tmp
	jsr ShapesReadDpad
	jsr ShapesStepX
	lda walker_x_tmp
	sta walker_x
	sta shape_x
@LA049:
	lda hit_result
	cmp #$01
	beq @LA056
@LA050:
	jsr DrawPlayerSprite
	jmp @LA059
@LA056:
	jsr ShapesStunAnim
@LA059:
	jsr DrawHeldShape
	rts
; draw the shapes into the 5 windows
DrawWindowShapes:
	lda #$00
	sta window_index
	lda #$04
	sta rect_src+1
	lda #$01
	sta nt_cursor+1
	lda #$03
	sta rect_w
	lda #$02
	sta rect_h
@LA076:
	ldy window_index
	lda window_shapes,y
	tay
	lda ShapeTileSrc,y
	ldy window_index
	sta rect_src
	lda WindowTileDst,y
	sta nt_cursor
	lda #$04
	sta rect_src+1
	lda #$01
	sta nt_cursor+1
	lda #$01
	sta rect_cols
	lda #$02
	sta rect_rows
	jsr DrawTileRect
	clc
	inc window_index
	lda window_index
	cmp #$05
	bcc @LA076
	lda #$00
	sta window_index
	rts
; walker_x -> window_index 0-4 (unchanged between windows)
GetWindowIndex:
	lda walker_x
	cmp #$2C
	bne @LA0C3
	lda #$00
	sta window_index
	jmp @LA0FC
@LA0C3:
	lda walker_x
	cmp #$54
	bne @LA0D2
	lda #$01
	sta window_index
	jmp @LA0FC
@LA0D2:
	lda walker_x
	cmp #$7C
	bne @LA0E1
	lda #$02
	sta window_index
	jmp @LA0FC
@LA0E1:
	lda walker_x
	cmp #$A4
	bne @LA0F0
	lda #$03
	sta window_index
	jmp @LA0FC
@LA0F0:
	lda walker_x
	cmp #$CC
	bne @LA0FC
	lda #$04
	sta window_index
@LA0FC:
	rts
; while jumping under a window: right shape scores, wrong one stuns
CheckShapeDelivery:
	lda delivery_check
	cmp #$01
	beq @LA107
	jmp @LA19E
@LA107:
	lda walker_x_tmp
	cmp #$2C
	bcs @LA111
	jmp @LA19E
@LA111:
	lda walker_y_tmp
	cmp #$68
	bcs @LA11B
	jmp @LA19E
@LA11B:
	jsr GetWindowIndex
	lda shape_perm
	asl a
	tay
	lda ShapePermTable,y
	sta ptr1
	lda ShapePermTableHi,y
	sta ptr1_hi
	ldy window_index
	lda window_shapes,y
	sta mg_scratch_lo
	ldy shape_order_pos
	lda (ptr1),y
	cmp mg_scratch_lo
	beq @LA15C
	lda walker_y_tmp
	cmp #$B6
	bne @LA159
	lda #$00
	sta player_anim_timer
	sta player_anim_frame
	lda #$01
	sta hit_result
	lda #$10
	sta sound_request
@LA159:
	jmp @LA19E
@LA15C:
	lda #$17
	sta sound_request
	clc
	inc strawberries
	lda #$01
	sta strawberries_redraw
	lda #$00
	sta shape_x
	sta shape_y
	sta walker1_dir
	lda #$01
	sta a_lock
	sta dpad_lock
	lda #$00
	sta shape_carried
	sta jump_active
	lda #$03
	sta walker_dir
	lda #$0C
	sta walker_target_px
	lda #$02
	sta player_facing
	lda #$01
	sta shape_fetch
	lda #$00
	sta jump_timer
@LA19E:
	rts
; at the left door: next shape from the permutation
ShapesTakeNext:
	lda walker_x
	cmp #$0C
	bne @LA205
	lda shape_fetch
	cmp #$01
	bne @LA1F1
	clc
	inc shape_order_pos
	lda shape_order_pos
	cmp #$05
	bcc @LA1BD
	lda #$00
	sta shape_order_pos
@LA1BD:
	lda #$03
	sta player_facing
	lda #$0C
	sta shape_x
	lda #$54
	sta shape_y
	lda #$01
	sta shape_carried
	lda #$02
	sta walker1_dir
	lda #$01
	sta jump_active
	sta a_lock
	sta dpad_lock
	lda #$05
	sta jump_velocity
	lda #$00
	sta walker_moving
	sta walker1_moving
	sta shape_fetch
@LA1F1:
	lda shape_y
	sta walker_y_tmp
	jsr UpdateJump
	lda walker_y_tmp
	sta shape_y
	lda #$01
	sta a_lock
@LA205:
	rts
; WindowShapesInit -> $6000-$6004
InitWindowShapes:
	ldy #$00
@LA208:
	lda WindowShapesInit,y
	sta window_shapes,y
	clc
	iny
	tya
	cmp #$05
	bcc @LA208
	rts
; Left/Right: step to the neighbouring window
ShapesReadDpad:
	lda dpad_lock
	cmp #$01
	beq @LA267
	lda pad1_held
	cmp #$02
	bne @LA246
	lda #$02
	sta player_facing
	lda walker_moving
	cmp #$01
	beq @LA246
	lda #$01
	sta a_lock
	lda #$03
	sta walker_dir
	lda walker_x_tmp
	sec
	sbc step_pixels
	sta walker_target_px
	jmp @LA267
@LA246:
	lda pad1_held
	cmp #$01
	bne @LA267
	lda #$03
	sta player_facing
	lda walker1_moving
	cmp #$01
	beq @LA267
	lda #$04
	sta walker_dir
	lda walker_x_tmp
	clc
	adc step_pixels
	sta walker_target_px
@LA267:
	rts
; draw the shape carried above the player
DrawHeldShape:
	lda shape_carried
	cmp #$01
	bcc @LA28C
	lda shape_perm
	asl a
	tay
	lda ShapeSpriteTable,y
	sta ptr2
	lda ShapeSpriteTable+1,y
	sta ptr2_hi
	ldy shape_order_pos
	lda (ptr2),y
	ldx shape_x
	ldy shape_y
	jsr DrawMetasprite
@LA28C:
	rts
; move toward the target window x
ShapesStepX:
	lda walker_dir
	cmp #$03
	bne @LA2BE
	lda #$01
	sta dpad_lock
	sta a_lock
	lda walker_x_tmp
	sec
	sbc #$01
	sta walker_x_tmp
	lda walker_x_tmp
	cmp walker_target_px
	beq @LA2B0
	jmp @LA2BB
@LA2B0:
	lda #$00
	sta walker_dir
	sta dpad_lock
	sta a_lock
@LA2BB:
	jmp @LA2E9
@LA2BE:
	lda walker_dir
	cmp #$04
	bne @LA2E9
	lda #$01
	sta dpad_lock
	sta a_lock
	lda walker_x_tmp
	clc
	adc #$01
	sta walker_x_tmp
	lda walker_x_tmp
	cmp walker_target_px
	bne @LA2E9
	lda #$00
	sta walker_dir
	sta dpad_lock
	sta a_lock
@LA2E9:
	rts
; 5 strawberries -> win
CheckShapesWin:
	lda stage_won
	bne @LA300
	lda strawberries
	cmp #$05
	bcc @LA300
	lda #$01
	sta stage_won
	lda #$16
	sta sound_request
@LA300:
	rts
; wrong-shape stun animation
ShapesStunAnim:
	lda #$01
	sta input_frozen
	sta a_lock
	sta walker_moving
	sta walker1_moving
	lda player_anim_timer
	clc
	adc #$01
	sta player_anim_timer
	lda player_anim_timer
	cmp #$0A
	bcc @LA348
	lda #$00
	sta player_anim_timer
	lda player_anim_frame
	clc
	adc #$01
	sta player_anim_frame
	lda player_anim_frame
	cmp #$05
	bcc @LA348
	lda #$00
	sta player_anim_frame
	sta hit_result
	sta input_frozen
	sta a_lock
	sta walker_moving
	sta walker1_moving
@LA348:
	ldy player_anim_frame
	lda ShapesStunFrames,y
	ldx walker_x
	ldy walker_y
	jsr DrawMetasprite
	rts
; choose step size (32 px from the door, 40 px between windows)
ShapesSetStep:
	lda shape_fetch
	cmp #$01
	beq @LA3A3
	lda walker_x
	cmp #$2C
	bcs @LA376
	lda #$20
	sta step_pixels
	lda #$01
	sta walker_moving
	sta a_lock
	jmp @LA3A3
@LA376:
	lda walker_x
	cmp #$2C
	beq @LA385
	lda #$00
	sta walker_moving
	jmp @LA38A
@LA385:
	lda #$01
	sta walker_moving
@LA38A:
	lda walker_x
	cmp #$CC
	bcs @LA39E
	lda #$28
	sta step_pixels
	lda #$00
	sta walker1_moving
	jmp @LA3A3
@LA39E:
	lda #$01
	sta walker1_moving
@LA3A3:
	rts
; janken per-frame logic
JankenFrameUpdate:
	jsr CheckSceneEnd
	lda stage_won
	cmp #$01
	beq @LA3D0
	lda stage_lost
	cmp #$01
	beq @LA3D0
	jsr JankenReadPad
	jsr JankenRoundTimer
	jsr JankenDrawHands
	jsr JankenJudge
	jsr JankenRevealTimer
	jsr JankenEndRound
	jsr JankenAnimResult
	jsr JankenDrawScore
	jsr CheckJankenWin
@LA3D0:
	jsr JankenDrawPlayers
	rts
; Up=rock Down=paper Left/Right=scissors
JankenReadPad:
	lda input_frozen
	cmp #$01
	beq @LA40E
	lda pad1_new
	and #$08
	beq @LA3ED
	lda #$00
	sta janken_hand
	clc
	inc game_rng+1
	jmp @LA40E
@LA3ED:
	lda pad1_new
	and #$04
	beq @LA3FF
	lda #$01
	sta janken_hand
	clc
	inc game_rng+1
	jmp @LA40E
@LA3FF:
	lda pad1_held
	and #$03
	beq @LA40E
	lda #$02
	sta janken_hand
	clc
	inc game_rng
@LA40E:
	jsr TickCounters
	rts
; show both hands on the boards
JankenDrawHands:
	lda janken_hands_redraw
	cmp #$01
	beq @LA41C
	jmp @LA4DC
@LA41C:
	lda #$00
	sta loop_index
	lda #$06
	sta rect_w
	lda #$02
	sta rect_h
	lda #$01
	sta rect_cols
	lda #$03
	sta rect_rows
@LA435:
	lda loop_index
	cmp #$00
	bne @LA449
	lda #$42
	sta nt_cursor
	lda #$01
	sta nt_cursor+1
	jmp @LA453
@LA449:
	lda #$98
	sta nt_cursor
	lda #$01
	sta nt_cursor+1
@LA453:
	ldy loop_index
	lda janken_hand,y
	cmp #$00
	bne @LA470
	lda #$00
	sta rect_src
	lda #$04
	sta rect_src+1
	jsr DrawTileRect
	jsr EndFrame
	jmp @LA4C4
@LA470:
	ldy loop_index
	lda janken_hand,y
	cmp #$01
	bne @LA48D
	lda #$C0
	sta rect_src
	lda #$04
	sta rect_src+1
	jsr DrawTileRect
	jsr EndFrame
	jmp @LA4C4
@LA48D:
	ldy loop_index
	lda janken_hand,y
	cmp #$02
	bne @LA4AA
	lda #$80
	sta rect_src
	lda #$05
	sta rect_src+1
	jsr DrawTileRect
	jsr EndFrame
	jmp @LA4C4
@LA4AA:
	ldy loop_index
	lda janken_hand,y
	cmp #$03
	bne @LA4C4
	lda #$80
	sta rect_src
	lda #$05
	sta rect_src+1
	jsr DrawTileRect
	jsr EndFrame
@LA4C4:
	clc
	inc loop_index
	lda loop_index
	cmp #$02
	bcs @LA4DC
	lda #$01
	sta rect_cols
	lda #$03
	sta rect_rows
	jmp @LA435
@LA4DC:
	lda #$00
	sta loop_index
	sta janken_hands_redraw
	rts
; opponent hand from the frame counters (0-3; 2 and 3 = scissors)
JankenCpuChoice:
	lda #$00
	sta mg_scratch_lo
	sta mg_scratch_hi
	sta snap_x
	sta snap_y
	lda game_rng
	and #$01
	cmp #$00
	beq @LA503
	clc
	inc game_rng
	inc game_rng+1
@LA503:
	lda game_rng
	asl a
	asl a
	sta snap_x
	lda game_rng+1
	lsr a
	clc
	adc snap_x
	and #$03
	sta janken_hand+1
	lda #$00
	sta mg_scratch_lo
	sta mg_scratch_hi
	sta snap_x
	sta snap_y
	rts
; resolve a round every 3 seconds
JankenRoundTimer:
	lda janken_round_busy
	cmp #$00
	bne @LA566
	lda #$03
	sta scene_wait_seconds
	jsr TickSeconds
	lda scene_seconds
	cmp scene_wait_seconds
	bcc @LA566
	jsr JankenCpuChoice
	lda #$00
	sta scene_seconds
	sta scene_frames
	sta player_anim_timer
	sta follower_anim_timer
	sta player_anim_frame
	sta follower_anim_frame
	lda #$01
	sta input_frozen
	sta janken_round_busy
	sta janken_hands_redraw
	sta janken_phase
	sta result_pending
@LA566:
	rts
; add the round point, clear the boards
JankenEndRound:
	lda janken_round_done
	cmp #$01
	beq @LA571
	jmp @LA60E
@LA571:
	lda #$01
	sta scene_wait_seconds
	jsr TickSeconds
	lda scene_seconds
	cmp scene_wait_seconds
	bcs @LA584
	jmp @LA60E
@LA584:
	lda round_point
	cmp #$01
	bne @LA592
	clc
	inc janken_player_score
	jmp @LA59D
@LA592:
	lda round_point+1
	cmp #$01
	bne @LA59D
	clc
	inc janken_cpu_score
@LA59D:
	lda #$00
	sta scene_seconds
	sta scene_frames
	sta input_frozen
	sta round_point
	sta round_point+1
	sta janken_phase
	sta janken_round_done
	sta janken_round_busy
	sta player_anim_timer
	sta player_anim_frame
	lda #$01
	sta rect_cols
	lda #$03
	sta rect_rows
	lda #$42
	sta rect_src
	sta nt_cursor
	lda #$01
	sta nt_cursor+1
	sta rect_src+1
	lda #$06
	sta rect_w
	lda #$02
	sta rect_h
	jsr DrawTileRect
	jsr EndFrame
	lda #$01
	sta rect_cols
	lda #$03
	sta rect_rows
	lda #$98
	sta rect_src
	sta nt_cursor
	lda #$01
	sta nt_cursor+1
	sta rect_src+1
	lda #$06
	sta rect_w
	lda #$02
	sta rect_h
	jsr DrawTileRect
@LA60E:
	lda #$00
	sta result_pending
	rts
; on result_pending: compare janken_hand[0/1] -> round_point (player / opponent), set the animations
JankenJudge:
	lda result_pending
	cmp #$01
	beq @LA61E
	jmp @LA722
@LA61E:
	lda janken_hand
	cmp #$00
	bne @LA664
	lda janken_hand+1
	cmp #$02
	beq @LA64D
	lda janken_hand+1
	cmp #$03
	beq @LA64D
	lda janken_hand
	cmp janken_hand+1
	beq @LA661
	lda #$01
	sta round_point+1
	lda #$05
	sta player_anim_len
	lda #$03
	sta follower_anim_len
	jmp @LA661
@LA64D:
	lda #$01
	sta round_point
	lda #$17
	sta sound_request
	lda #$03
	sta player_anim_len
	lda #$05
	sta follower_anim_len
@LA661:
	jmp @LA722
@LA664:
	lda janken_hand
	cmp #$01
	bne @LA6A3
	lda janken_hand+1
	cmp #$00
	beq @LA691
	lda janken_hand
	cmp janken_hand+1
	beq @LA6A0
	lda #$01
	sta round_point+1
	lda #$10
	sta sound_request
	lda #$05
	sta player_anim_len
	lda #$03
	sta follower_anim_len
	jmp @LA6A0
@LA691:
	lda #$01
	sta round_point
	lda #$03
	sta player_anim_len
	lda #$05
	sta follower_anim_len
@LA6A0:
	jmp @LA722
@LA6A3:
	lda janken_hand
	cmp #$02
	bne @LA6E4
	lda janken_hand+1
	cmp #$01
	beq @LA6D2
	lda janken_hand
	cmp janken_hand+1
	beq @LA6E1
	lda janken_hand+1
	cmp #$03
	beq @LA6E1
	lda #$01
	sta round_point+1
	lda #$05
	sta player_anim_len
	lda #$03
	sta follower_anim_len
	jmp @LA722
@LA6D2:
	lda #$01
	sta round_point
	lda #$03
	sta player_anim_len
	lda #$05
	sta follower_anim_len
@LA6E1:
	jmp @LA722
@LA6E4:  ; (not seen executing; reached by static analysis)
	lda janken_hand
	cmp #$03
	bne @LA722
	lda janken_hand+1
	cmp #$01
	beq @LA713
	lda janken_hand
	cmp janken_hand+1
	beq @LA722
	lda janken_hand+1
	cmp #$02
	beq @LA722
	lda #$01
	sta round_point+1
	lda #$05
	sta player_anim_len
	lda #$03
	sta follower_anim_len
	jmp @LA722
@LA713:  ; (not seen executing; reached by static analysis)
	lda #$01
	sta round_point
	lda #$03
	sta player_anim_len
	lda #$05
	sta follower_anim_len
@LA722:
	rts
; draw penguin and opponent (with cheer/sad animation)
JankenDrawPlayers:
	lda janken_phase
	cmp #$01
	bcs @LA738
	lda #$03
	sta player_anim_len
	sta follower_anim_len
	jsr DrawWalkers
	jmp @LA73E
@LA738:
	jsr JankenDrawThrowPose
	jsr JankenAnimResult
@LA73E:
	rts
; phase 1: draw both players in the throwing pose (metasprites $18/$31)
JankenDrawThrowPose:
	lda #$00
	sta loop_index
	lda janken_phase
	cmp #$01
	beq @LA74E
	jmp @LA774
@LA74E:
	clc
	inc player_anim_timer
	lda player_anim_timer
	cmp #$03
	bcc @LA75E
	lda #$00
	sta player_anim_timer
@LA75E:
	lda #$18
	ldx walker_x
	ldy walker_y
	jsr DrawMetasprite
	lda #$31
	ldx walker1_x
	ldy walker1_y
	jsr DrawMetasprite
@LA774:
	rts
; phase 2: play the win/lose animations of both players, then request the score
JankenAnimResult:
	lda janken_phase
	cmp #$02
	beq @LA77F
	jmp @LA840
@LA77F:
	lda #$01
	sta janken_round_done
	lda #$00
	sta loop_index
@LA789:
	ldy loop_index
	lda player_anim_timer,y
	clc
	adc #$01
	sta player_anim_timer,y
	lda player_anim_timer,y
	cmp #$0A
	bcc @LA7CE
	lda #$00
	sta player_anim_timer,y
	lda player_anim_frame,y
	clc
	adc #$01
	sta player_anim_frame,y
	lda player_anim_frame,y
	cmp player_anim_len,y
	bne @LA7CE
	lda #$01
	sta janken_score_redraw
	ldy loop_index
	lda round_point,y
	cmp #$01
	bne @LA7C9
	lda #$00
	sta player_anim_frame,y
	jmp @LA7CE
@LA7C9:
	lda #$01
	sta player_anim_frame,y
@LA7CE:
	clc
	inc loop_index
	lda loop_index
	cmp #$02
	bcc @LA789
	lda #$00
	sta loop_index
	lda round_point
	cmp round_point+1
	bne @LA7EE
	lda #$00
	sta janken_phase
	jmp @LA840
@LA7EE:
	lda round_point
	cmp #$01
	bne @LA802
	ldy loop_index
	lda player_anim_frame,y
	tay
	lda JankenPlayerWinFrames,y
	jmp @LA80C
@LA802:
	ldy loop_index
	lda player_anim_frame,y
	tay
	lda JankenPlayerLoseFrames,y
@LA80C:
	ldx walker_x
	ldy walker_y
	jsr DrawMetasprite
	clc
	inc loop_index
	lda round_point+1
	cmp #$01
	bne @LA82D
	ldy loop_index
	lda player_anim_frame,y
	tay
	lda JankenCpuWinFrames,y
	jmp @LA837
@LA82D:
	ldy loop_index
	lda player_anim_frame,y
	tay
	lda JankenCpuLoseFrames,y
@LA837:
	ldx walker1_x
	ldy walker1_y
	jsr DrawMetasprite
@LA840:
	lda #$00
	sta loop_index
	rts
; phase 1 -> 2 after 32 frames
JankenRevealTimer:
	lda janken_phase
	cmp #$01
	bne @LA869
	lda #$02
	sta scene_wait_seconds
	jsr TickSeconds
	lda scene_frames
	cmp #$20
	bcc @LA869
	lda #$02
	sta janken_phase
	lda #$00
	sta scene_seconds
	sta scene_frames
@LA869:
	rts
; add a strawberry to the winner's row
JankenDrawScore:
	lda janken_score_redraw
	cmp #$01
	beq @LA874
	jmp @LA8BC
@LA874:
	lda #$40
	sta rect_src
	lda #$06
	sta rect_src+1
	lda #$02
	sta rect_w
	sta rect_h
	lda #$03
	sta nt_cursor+1
	lda #$01
	sta rect_cols
	sta rect_rows
	lda round_point
	cmp #$01
	bne @LA8A9
	ldy janken_player_score
	lda JankenPlayerScoreX,y
	sta nt_cursor
	jsr DrawTileRect
	jmp @LA8BC
@LA8A9:
	lda round_point+1
	cmp #$01
	bne @LA8BC
	ldy janken_cpu_score
	lda JankenCpuScoreX,y
	sta nt_cursor
	jsr DrawTileRect
@LA8BC:
	lda #$00
	sta janken_score_redraw
	rts
; 5 points: player wins / loses
CheckJankenWin:
	lda janken_player_score
	cmp #$05
	bcc @LA8DE
	lda #$01
	sta stage_won
	lda #$13
	sta sound_request
	lda #$03
	sta player_anim_len
	sta follower_anim_len
	jmp @LA8F7
@LA8DE:
	lda janken_cpu_score
	cmp #$05
	bcc @LA8F7
	lda #$01
	sta stage_lost
	lda #$16
	sta sound_request
	lda #$03
	sta player_anim_len
	sta follower_anim_len
@LA8F7:
	rts
; step the two swapping bells as walkers 0/1 (swap_bell_x/y) and draw them (metasprite $52)
BellsMoveSwapSprites:
	lda swapping
	cmp #$01
	beq @LA902
	jmp @LA96E
@LA902:
	lda #$01
	sta walker_moving
	sta walker1_moving
	lda #$00
	sta loop_index
	lda #$05
	sta walk_speed
@LA914:
	lda #$00
	sta walker_x_tmp
	sta walker_y_tmp
	sta walker_x_tmp+1
	sta walker_y_tmp+1
	ldy loop_index
	lda swap_bell_x,y
	sta walker_x_tmp,y
	lda swap_bell_y,y
	sta walker_y_tmp,y
	jsr StepWalker
	ldy loop_index
	lda walker_x_tmp,y
	sta swap_bell_x,y
	lda walker_y_tmp,y
	sta swap_bell_y,y
	lda loop_index
	bne @LA953
	lda #$52
	ldx swap_bell_x
	ldy swap_bell_y
	jmp @LA95B
@LA953:
	lda #$52
	ldx swap_bell_x+1
	ldy swap_bell_y+1
@LA95B:
	jsr DrawMetasprite
	clc
	inc loop_index
	lda loop_index
	cmp #$02
	bcc @LA914
	lda #$00
	sta loop_index
@LA96E:
	rts
; new round: pick hiding bell + swap pair from RandomMod8
BellsHideFriend:
	lda bells_new_pair
	cmp #$01
	beq @LA979
	jmp @LAA2E
@LA979:
	lda #$00
	sta loop_index
	sta swap_done
	sta penguin_out
@LA984:
	jsr RandomMod8
	ldy loop_index
	sta swap_bells,y
	tay
	lda BellY,y
	ldy loop_index
	sta swap_bell_y,y
	ldy loop_index
	lda swap_bells,y
	tay
	lda BellX,y
	ldy loop_index
	sta swap_bell_x,y
	lda loop_index
	cmp #$01
	bne @LA9CF
	lda swap_bells
	cmp swap_bells+1
	bne @LA9CF
	clc
	inc game_rng
	lda game_rng
	clc
	adc game_rng+1
	sta game_rng
	lda game_rng+1
	adc #$00
	sta game_rng+1
	jmp @LA984
@LA9CF:
	clc
	inc loop_index
	lda loop_index
	cmp #$02
	bcs @LA9EF
	lda game_rng
	clc
	adc game_rng+1
	sta game_rng
	lda game_rng+1
	adc #$00
	sta game_rng+1
	jmp @LA984
@LA9EF:
	lda penguin_launched
	cmp #$01
	beq @LAA22
	lda swap_bells
	sta hiding_bell
	ldy swap_bells
	lda BellsPenguinStopX,y
	sta walker_target_px
	lda BellY,y
	sta walker_y
	lda #$04
	sta walker_dir
	lda #$08
	sta walker_x
	lda #$03
	sta player_facing
	sta player_anim_len
	lda #$01
	sta penguin_launched
@LAA22:
	lda swapping
	cmp #$01
	bne @LAA2E
	lda #$01
	sta swap_request
@LAA2E:
	lda #$00
	sta loop_index
	sta bells_new_pair
	rts
; frame-counter based number 0-7
RandomMod8:
	lda #$00
	sta mg_scratch_lo
	sta mg_scratch_hi
	sta snap_x
	sta snap_y
	sta div_remainder
	sta div_remainder_hi
	lda #$08
	sta snap_x
	lda game_rng
	and #$01
	bne @LAA5B
	clc
	inc game_rng+1
@LAA5B:
	lda game_rng
	asl a
	asl a
	asl a
	sta mg_scratch_hi
	lda game_rng+1
	lsr a
	lsr a
	clc
	adc game_rng
	sta mg_scratch_lo
	lda #$00
	sta div_remainder
	ldy #$10
	clc
	rol mg_scratch_lo
	rol mg_scratch_hi
@LAA7E:
	rol div_remainder
	bcs @LAA8B
	lda div_remainder
	cmp snap_x
	bcc @LAA95
@LAA8B:
	lda div_remainder
	sbc snap_x
	sta div_remainder
	sec
@LAA95:
	rol mg_scratch_lo
	rol mg_scratch_hi
	dey
	bne @LAA7E
	lda div_remainder
	rts
; step the penguin toward its stop x and draw it (until penguin_hop)
BellsPenguinFlyIn:
	lda penguin_hop
	cmp #$01
	beq @LAAE4
	lda #$01
	sta walk_speed
	sta walker_moving
	sta walker1_moving
	lda #$00
	sta loop_index
	ldy loop_index
	lda walker_x,y
	sta walker_x_tmp,y
	lda walker_y,y
	sta walker_y_tmp,y
	jsr StepWalker
	ldy loop_index
	lda walker_x_tmp,y
	sta walker_x,y
	lda walker_y_tmp,y
	sta walker_y,y
	lda penguin_hidden
	cmp #$01
	beq @LAAE4
	jsr DrawPlayerSprite
@LAAE4:
	rts
; on swap_request: classify the pair (swap_type 1-8), erase both bells from the background
BellsStartSwap:
	lda swap_request
	cmp #$01
	beq @LAAEF
	jmp @LAB91
@LAAEF:
	lda swap_bell_x
	sta swap_x0
	lda swap_bell_y
	sta swap_y0
	lda swap_bell_x+1
	sta snap_x_frac
	lda swap_bell_y+1
	sta snap_y_frac
	lda swap_bell_x
	cmp swap_bell_x+1
	bne @LAB27
	lda swap_bell_y
	cmp swap_bell_y+1
	bcs @LAB1F
	lda #$01
	sta swap_type
	jmp @LAB7C
@LAB1F:
	lda #$02
	sta swap_type
	jmp @LAB7C
@LAB27:
	lda swap_bell_y
	cmp swap_bell_y+1
	bne @LAB47
	lda swap_bell_x
	cmp swap_bell_x+1
	bcc @LAB3F
	lda #$03
	sta swap_type
	jmp @LAB7C
@LAB3F:
	lda #$04
	sta swap_type
	jmp @LAB7C
@LAB47:
	lda swap_bell_y
	cmp swap_bell_y+1
	bcs @LAB67
	lda swap_bell_x
	cmp swap_bell_x+1
	bcs @LAB5F
	lda #$05
	sta swap_type
	jmp @LAB7C
@LAB5F:
	lda #$07
	sta swap_type
	jmp @LAB7C
@LAB67:
	lda swap_bell_x
	cmp swap_bell_x+1
	bcs @LAB77
	lda #$08
	sta swap_type
	jmp @LAB7C
@LAB77:
	lda #$06
	sta swap_type
@LAB7C:
	lda #$01
	sta swap_leg
	lda #$00
	sta swap_request
	lda #$01
	sta swapping
	jsr EndFrame
	jsr EraseSwapBells
@LAB91:
	rts
; dispatch on swap_type: set the walker targets of the current leg
BellsSwapStep:
	lda #$00
	sta loop_index
	lda swap_type
	jsr JumpTableDispatch
	.word BellsSwapNone
	.word BellsSwapType1
	.word BellsSwapType2
	.word BellsSwapType3
	.word BellsSwapType4
	.word BellsSwapType5
	.word BellsSwapType6
	.word BellsSwapType7
	.word BellsSwapType8
; shared rts of the swap-type handlers
BellsSwapStepDone:
	rts
; swap_type 0: nothing
BellsSwapNone:
	jmp BellsSwapStepDone
; same column, bell 0 above: 3-leg path
BellsSwapType1:
	lda swap_leg
	cmp #$01
	bne @LABD9
	lda swap_x0
	clc
	adc #$10
	sta walker_target_px
	lda snap_x_frac
	sec
	sbc #$10
	sta walker1_target_px
	lda #$04
	sta walker_dir
	lda #$03
	sta walker1_dir
	jmp @LAC2B
@LABD9:
	lda swap_leg
	cmp #$02
	bne @LABF9
	lda snap_y_frac
	sta walker_target_px
	lda swap_y0
	sta walker1_target_px
	lda #$02
	sta walker_dir
	lda #$01
	sta walker1_dir
	jmp @LAC2B
@LABF9:
	lda swap_leg
	cmp #$03
	bne @LAC19
	lda snap_x_frac
	sta walker_target_px
	lda swap_x0
	sta walker1_target_px
	lda #$03
	sta walker_dir
	lda #$04
	sta walker1_dir
	jmp @LAC2B
@LAC19:
	lda swap_leg
	cmp #$04
	bcc @LAC2B
	lda #$01
	sta swap_done
	jsr BellsFinishSwap
	jsr BellsTrackHidden
@LAC2B:
	lda #$00
	sta unused_0692
	jmp BellsSwapStepDone
; same column, bell 0 below
BellsSwapType2:
	lda swap_leg
	cmp #$01
	bne @LAC59
	lda swap_x0
	clc
	adc #$10
	sta walker_target_px
	lda snap_x_frac
	sec
	sbc #$10
	sta walker1_target_px
	lda #$04
	sta walker_dir
	lda #$03
	sta walker1_dir
	jmp @LACAB
@LAC59:
	lda swap_leg
	cmp #$02
	bne @LAC79
	lda snap_y_frac
	sta walker_target_px
	lda swap_y0
	sta walker1_target_px
	lda #$01
	sta walker_dir
	lda #$02
	sta walker1_dir
	jmp @LACAB
@LAC79:
	lda swap_leg
	cmp #$03
	bne @LAC99
	lda snap_x_frac
	sta walker_target_px
	lda swap_x0
	sta walker1_target_px
	lda #$03
	sta walker_dir
	lda #$04
	sta walker1_dir
	jmp @LACAB
@LAC99:
	lda swap_leg
	cmp #$04
	bcc @LACAB
	lda #$01
	sta swap_done
	jsr BellsFinishSwap
	jsr BellsTrackHidden
@LACAB:
	lda #$00
	sta unused_0692
	jmp BellsSwapStepDone
; same row, bell 0 right of bell 1
BellsSwapType3:
	lda swap_leg
	cmp #$01
	bne @LACD9
	lda swap_y0
	clc
	adc #$20
	sta walker_target_px
	lda snap_y_frac
	sec
	sbc #$20
	sta walker1_target_px
	lda #$02
	sta walker_dir
	lda #$01
	sta walker1_dir
	jmp @LAD2B
@LACD9:
	lda swap_leg
	cmp #$02
	bne @LACF9
	lda snap_x_frac
	sta walker_target_px
	lda swap_x0
	sta walker1_target_px
	lda #$03
	sta walker_dir
	lda #$04
	sta walker1_dir
	jmp @LAD2B
@LACF9:
	lda swap_leg
	cmp #$03
	bne @LAD19
	lda snap_y_frac
	sta walker_target_px
	lda swap_y0
	sta walker1_target_px
	lda #$01
	sta walker_dir
	lda #$02
	sta walker1_dir
	jmp @LAD2B
@LAD19:
	lda swap_leg
	cmp #$04
	bcc @LAD2B
	lda #$01
	sta swap_done
	jsr BellsFinishSwap
	jsr BellsTrackHidden
@LAD2B:
	lda #$00
	sta unused_0692
	jmp BellsSwapStepDone
; same row, bell 0 left of bell 1
BellsSwapType4:
	lda swap_leg
	cmp #$01
	bne @LAD59
	lda swap_y0
	sec
	sbc #$20
	sta walker_target_px
	lda snap_y_frac
	clc
	adc #$20
	sta walker1_target_px
	lda #$01
	sta walker_dir
	lda #$02
	sta walker1_dir
	jmp @LADAB
@LAD59:
	lda swap_leg
	cmp #$02
	bne @LAD79
	lda snap_x_frac
	sta walker_target_px
	lda swap_x0
	sta walker1_target_px
	lda #$04
	sta walker_dir
	lda #$03
	sta walker1_dir
	jmp @LADAB
@LAD79:
	lda swap_leg
	cmp #$03
	bne @LAD99
	lda snap_y_frac
	sta walker_target_px
	lda swap_y0
	sta walker1_target_px
	lda #$02
	sta walker_dir
	lda #$01
	sta walker1_dir
	jmp @LADAB
@LAD99:
	lda swap_leg
	cmp #$04
	bcc @LADAB
	lda #$01
	sta swap_done
	jsr BellsFinishSwap
	jsr BellsTrackHidden
@LADAB:
	lda #$00
	sta unused_0692
	jmp BellsSwapStepDone
; bell 0 above-left of bell 1
BellsSwapType5:
	lda swap_leg
	cmp #$01
	bne @LADD9
	lda swap_y0
	clc
	adc #$10
	sta walker_target_px
	lda snap_y_frac
	sec
	sbc #$10
	sta walker1_target_px
	lda #$02
	sta walker_dir
	lda #$01
	sta walker1_dir
	jmp @LAE2B
@LADD9:
	lda swap_leg
	cmp #$02
	bne @LADF9
	lda snap_x_frac
	sta walker_target_px
	lda swap_x0
	sta walker1_target_px
	lda #$04
	sta walker_dir
	lda #$03
	sta walker1_dir
	jmp @LAE2B
@LADF9:
	lda swap_leg
	cmp #$03
	bne @LAE19
	lda snap_y_frac
	sta walker_target_px
	lda swap_y0
	sta walker1_target_px
	lda #$02
	sta walker_dir
	lda #$01
	sta walker1_dir
	jmp @LAE2B
@LAE19:
	lda swap_leg
	cmp #$03
	bcc @LAE2B
	lda #$01
	sta swap_done
	jsr BellsFinishSwap
	jsr BellsTrackHidden
@LAE2B:
	lda #$00
	sta unused_0692
	jmp BellsSwapStepDone
; bell 0 below-right of bell 1
BellsSwapType6:
	lda swap_leg
	cmp #$01
	bne @LAE59
	lda swap_y0
	sec
	sbc #$10
	sta walker_target_px
	lda snap_y_frac
	clc
	adc #$10
	sta walker1_target_px
	lda #$01
	sta walker_dir
	lda #$02
	sta walker1_dir
	jmp @LAEAB
@LAE59:
	lda swap_leg
	cmp #$02
	bne @LAE79
	lda snap_x_frac
	sta walker_target_px
	lda swap_x0
	sta walker1_target_px
	lda #$03
	sta walker_dir
	lda #$04
	sta walker1_dir
	jmp @LAEAB
@LAE79:
	lda swap_leg
	cmp #$03
	bne @LAE99
	lda snap_y_frac
	sta walker_target_px
	lda swap_y0
	sta walker1_target_px
	lda #$01
	sta walker_dir
	lda #$02
	sta walker1_dir
	jmp @LAEAB
@LAE99:
	lda swap_leg
	cmp #$04
	bcc @LAEAB
	lda #$01
	sta swap_done
	jsr BellsFinishSwap
	jsr BellsTrackHidden
@LAEAB:
	lda #$00
	sta unused_0692
	jmp BellsSwapStepDone
; bell 0 above-right of bell 1
BellsSwapType7:
	lda swap_leg
	cmp #$01
	bne @LAED9
	lda swap_y0
	clc
	adc #$10
	sta walker_target_px
	lda snap_y_frac
	sec
	sbc #$10
	sta walker1_target_px
	lda #$02
	sta walker_dir
	lda #$01
	sta walker1_dir
	jmp @LAF2B
@LAED9:
	lda swap_leg
	cmp #$02
	bne @LAEF9
	lda snap_x_frac
	sta walker_target_px
	lda swap_x0
	sta walker1_target_px
	lda #$03
	sta walker_dir
	lda #$04
	sta walker1_dir
	jmp @LAF2B
@LAEF9:
	lda swap_leg
	cmp #$03
	bne @LAF19
	lda snap_y_frac
	sta walker_target_px
	lda swap_y0
	sta walker1_target_px
	lda #$02
	sta walker_dir
	lda #$01
	sta walker1_dir
	jmp @LAF2B
@LAF19:
	lda swap_leg
	cmp #$04
	bcc @LAF2B
	lda #$01
	sta swap_done
	jsr BellsFinishSwap
	jsr BellsTrackHidden
@LAF2B:
	lda #$00
	sta unused_0692
	jmp BellsSwapStepDone
; bell 0 below-left of bell 1
BellsSwapType8:
	lda swap_leg
	cmp #$01
	bne @LAF59
	lda swap_y0
	sec
	sbc #$10
	sta walker_target_px
	lda snap_y_frac
	clc
	adc #$10
	sta walker1_target_px
	lda #$01
	sta walker_dir
	lda #$02
	sta walker1_dir
	jmp @LAFAE
@LAF59:
	lda swap_leg
	cmp #$02
	bne @LAF79
	lda snap_x_frac
	sta walker_target_px
	lda swap_x0
	sta walker1_target_px
	lda #$04
	sta walker_dir
	lda #$03
	sta walker1_dir
	jmp @LAFAE
@LAF79:
	lda swap_leg
	cmp #$03
	bne @LAF99
	lda snap_y_frac
	sta walker_target_px
	lda swap_y0
	sta walker1_target_px
	lda #$01
	sta walker_dir
	lda #$02
	sta walker1_dir
	jmp @LAFAE
@LAF99:
	lda swap_leg
	cmp #$04
	bcc @LAFAE
	lda #$01
	sta swap_done
	jsr EndFrame
	jsr BellsFinishSwap
	jsr BellsTrackHidden
@LAFAE:
	lda #$00
	sta unused_0692
	jmp BellsSwapStepDone
; A = bell: stamp the lifted-bell picture (hidden nametable $0400) over it
DrawBellOpen:
	tay
	lda BellTileLo,y
	sta nt_cursor
	lda BellTileHi,y
	sta nt_cursor+1
	lda #$00
	sta rect_src
	lda #$04
	sta rect_src+1
	lda #$01
	sta rect_cols
	lda #$02
	sta rect_rows
	lda #$04
	sta rect_w
	lda #$02
	sta rect_h
	jsr DrawTileRect
	rts
; A = bell: copy the screen's own tiles back over it (bell closed)
RestoreBellTiles:
	tay
	lda BellTileLo,y
	sta nt_cursor
	sta rect_src
	lda BellTileHi,y
	sta nt_cursor+1
	sta rect_src+1
	lda #$01
	sta rect_cols
	lda #$02
	sta rect_rows
	lda #$04
	sta rect_w
	lda #$02
	sta rect_h
	jsr DrawTileRect
	rts
; penguin at its stop x: lift the bell, wait 1 s, hop up toward it
BellsPenguinEnterBell:
	lda bells_choosing
	cmp #$01
	bne @LB01A
	jmp @LB094
@LB01A:
	lda penguin_enter
	cmp #$00
	beq @LB094
	ldy swap_bells
	lda walker_x
	cmp BellsPenguinStopX,y
	bcc @LB094
	lda #$01
	sta penguin_hop
	sta a_lock
	lda swap_bells
	jsr DrawBellOpen
	lda #$01
	sta scene_wait_seconds
	jsr TickSeconds
	lda scene_seconds
	cmp scene_wait_seconds
	bcs @LB04D
	jmp @LB094
@LB04D:
	lda #$01
	sta jump_active
	lda #$00
	sta penguin_enter
	lda walker_y
	sec
	sbc #$18
	sta jump_floor_y
	lda #$03
	sta jump_velocity
	lda #$00
	sta jump_timer
	ldy swap_bells
	lda BellX,y
	cmp walker_x
	bcc @LB086
	lda #$04
	sta walker_dir
	ldy swap_bells
	lda BellX,y
	sta walker_target_px
	jmp @LB094
@LB086:
	lda #$03
	sta walker_dir
	ldy swap_bells
	lda BellX,y
	sta walker_target_px
@LB094:
	rts
; penguin under the bell: hide it and start the swaps
BellsCheckPenguinHidden:
	lda jump_active
	cmp #$01
	bne @LB0B2
	ldy swap_bells
	lda BellX,y
	cmp walker_x
	bne @LB0B2
	lda #$01
	sta swap_request
	sta swapping
	sta penguin_hidden
@LB0B2:
	rts
; replace both bells of the pair with empty sky (hidden nametable $0408)
EraseSwapBells:
	lda #$00
	sta loop_index
	lda #$08
	sta rect_src
	lda #$04
	sta rect_src+1
	lda #$04
	sta rect_w
	lda #$02
	sta rect_h
@LB0CC:
	ldy loop_index
	lda swap_bells,y
	tay
	lda BellTileLo,y
	sta nt_cursor
	lda BellTileHi,y
	sta nt_cursor+1
	lda #$01
	sta rect_cols
	lda #$03
	sta rect_rows
	jsr EndFrame
	jsr DrawTileRect
	clc
	inc loop_index
	lda loop_index
	cmp #$02
	bcc @LB0CC
	lda #$00
	sta loop_index
	rts
; swap done: draw the pair once more, then put both bells back into the background
BellsFinishSwap:
	lda #$00
	sta loop_index
	lda #$04
	sta rect_w
	lda #$02
	sta rect_h
	jsr BellsMoveSwapSprites
	jsr EndFrame
@LB115:
	ldy loop_index
	lda swap_bells,y
	tay
	lda BellTileLo,y
	sta nt_cursor
	sta rect_src
	lda BellTileHi,y
	sta nt_cursor+1
	sta rect_src+1
	lda #$01
	sta rect_cols
	lda #$03
	sta rect_rows
	jsr DrawTileRect
	jsr EndFrame
	clc
	inc loop_index
	lda loop_index
	cmp #$02
	bcc @LB115
	lda #$00
	sta loop_index
	rts
; if the hiding bell was swapped, hiding_bell = the other bell of the pair
BellsTrackHidden:
	lda swap_bells
	cmp hiding_bell
	bne @LB160
	lda swap_bells+1
	sta hiding_bell
	jmp @LB16E
@LB160:
	lda swap_bells+1
	cmp hiding_bell
	bne @LB16E
	lda swap_bells
	sta hiding_bell
@LB16E:
	rts
; penguin hop physics; after a 3-miss reveal wait 2 s, close the bell, fail the round
BellsPenguinJump:
	lda jump_active
	cmp #$01
	bcc @LB1B2
	lda #$01
	sta dpad_lock
	lda #$00
	sta walker_y_tmp
	lda walker_y
	sta walker_y_tmp
	jsr UpdateJump
	lda walker_y_tmp
	sta walker_y
	lda #$00
	sta walker_x_tmp
	sta walker_y_tmp
	lda walker_x
	sta walker_x_tmp
	lda walker_y
	sta walker_y_tmp
	jsr StepWalker
	lda walker_x_tmp
	sta walker_x
	lda walker_y_tmp
	sta walker_y
@LB1B2:
	lda walker_y
	cmp jump_floor_y
	bne @LB1FB
	lda bell_reveal
	cmp #$01
	bne @LB1FB
	lda #$01
	sta dpad_lock
	lda #$02
	sta scene_wait_seconds
	jsr TickSeconds
	lda scene_seconds
	cmp scene_wait_seconds
	bcc @LB1FB
	lda hiding_bell
	jsr RestoreBellTiles
	lda #$00
	sta scene_seconds
	sta scene_frames
	lda #$00
	sta bell_reveal
	lda #$04
	sta bell_misses
	lda #$02
	sta round_point
	lda #$00
	sta dpad_lock
	sta a_lock
@LB1FB:
	rts
; draw the penguin (metasprite 4) while penguin_hop
BellsDrawPenguinHop:
	lda penguin_hop
	cmp #$01
	bne @LB20E
	lda #$04
	ldx walker_x
	ldy walker_y
	jsr DrawMetasprite
@LB20E:
	rts
; run the swap; after 5 swaps enter the choosing phase (bells_choosing)
BellsSwapUpdate:
	jsr BellsStartSwap
	jsr BellsSwapStep
	jsr BellsMoveSwapSprites
	lda swap_done
	cmp #$00
	beq @LB27B
	lda swap_count
	cmp #$05
	bcs @LB23C
	lda #$01
	sta bells_new_pair
	lda #$00
	sta swap_done
	sta swap_leg
	sta walker_target_px
	sta walker_dir
	jmp @LB27B
@LB23C:
	lda #$01
	sta bells_choosing
	lda #$00
	sta penguin_hop
	sta swap_done
	sta swap_leg
	sta swap_count
	sta swapping
	sta bells_new_pair
	sta walker_dir
	sta walker_x
	sta walker_y
	sta jump_active
	sta walker_target_px
	sta jump_floor_y
	sta jump_falling
	sta scene_frames
	sta scene_seconds
	sta swap_count
	sta penguin_launched
	lda #$01
	sta penguin_enter
@LB27B:
	rts
; cursor_bell -> cursor_x/cursor_y
BellsCursorPos:
	ldy cursor_bell
	lda BellCursorX,y
	sta cursor_x
	lda BellCursorY,y
	sta cursor_y
	rts
; draw the cursor (metasprite $11) unless a pick is animating
BellsDrawCursor:
	lda pick_anim
	cmp #$01
	beq @LB29E
	lda #$11
	ldx cursor_x
	ldy cursor_y
	jsr DrawMetasprite
@LB29E:
	rts
; unreferenced: older copy of the miss effect, uses the follower animation counters
BellsDrawMissFxUnused:  ; (not seen executing; found by linear sweep)
	lda miss_fx
	cmp #$01
	bne @LB2DC
	clc
	inc follower_anim_timer
	lda follower_anim_timer
	cmp #$0A
	bne @LB2C9
	lda #$00
	sta follower_anim_timer
	clc
	inc follower_anim_frame
	lda follower_anim_frame
	cmp #$0A
	bne @LB2C9
	lda #$00
	sta follower_anim_frame
	sta miss_fx
@LB2C9:  ; (not seen executing; found by linear sweep)
	lda cursor_y
	sec
	sbc #$34
	tay
	ldx follower_anim_frame
	lda BellsMissFxFrames,x
	ldx cursor_x
	jsr DrawMetasprite
@LB2DC:  ; (not seen executing; found by linear sweep)
	rts
; d-pad presses move the bell cursor (+-1, +-4)
BellsMoveCursor:
	lda dpad_lock
	cmp #$01
	beq @LB33B
	lda cursor_x
	cmp #$20
	beq @LB2F8
	lda pad1_new
	and #$02
	beq @LB2F8
	sec
	dec cursor_bell
	jmp @LB33B
@LB2F8:
	lda cursor_x
	cmp #$E0
	beq @LB30C
	lda pad1_new
	and #$01
	beq @LB30C
	clc
	inc cursor_bell
	jmp @LB33B
@LB30C:
	lda cursor_y
	cmp #$68
	beq @LB325
	lda pad1_new
	and #$08
	beq @LB325
	lda cursor_bell
	sec
	sbc #$04
	sta cursor_bell
	jmp @LB33B
@LB325:
	lda cursor_y
	cmp #$C8
	beq @LB33B
	lda pad1_new
	and #$04
	beq @LB33B
	lda cursor_bell
	clc
	adc #$04
	sta cursor_bell
@LB33B:
	rts
; A: compare cursor bell with the hiding bell
BellsCheckPick:
	lda penguin_out
	bne @LB37B
	lda a_lock
	cmp #$01
	bne @LB34B
	jmp @LB37B
@LB34B:
	lda pad1_new
	and #$80
	beq @LB37B
	lda #$01
	sta pick_anim
	sta dpad_lock
	sta result_pending
	lda cursor_bell
	cmp hiding_bell
	bne @LB371
	lda #$01
	sta hit_result
	lda #$17
	sta sound_request
	jmp @LB37B
@LB371:
	lda #$02
	sta hit_result
	lda #$10
	sta sound_request
@LB37B:
	rts
; resolve a pick: right -> lift bell, penguin pops out; wrong -> lift bell, count a miss
BellsPickResult:
	lda result_pending
	cmp #$01
	beq @LB386
	jmp @LB3E5
@LB386:
	lda #$00
	sta result_pending
	lda hit_result
	cmp #$01
	beq @LB395
	jmp @LB3A1
@LB395:
	lda cursor_bell
	jsr DrawBellOpen
	jsr BellsPenguinPopOut
	jmp @LB3E5
@LB3A1:
	lda hit_result
	cmp #$02
	beq @LB3AB
	jmp @LB3E5
@LB3AB:
	lda cursor_bell
	jsr DrawBellOpen
	lda #$01
	sta miss_fx
	lda #$00
	sta player_anim_frame
	sta follower_anim_frame
	sta player_anim_timer
	sta follower_anim_timer
	clc
	inc bell_misses
	lda bell_misses
	cmp #$03
	bcc @LB3D2
	jmp @LB3E5
@LB3D2:
	lda #$01
	sta pick_anim
	lda #$00
	sta player_anim_frame
	sta follower_anim_frame
	sta player_anim_timer
	sta follower_anim_timer
@LB3E5:
	rts
; animate the picked bell 160 frames; after the 3rd miss lift the right bell
BellsPickAnim:
	lda pick_anim
	cmp #$01
	beq @LB3F0
	jmp @LB48A
@LB3F0:
	lda #$01
	sta a_lock
	sta dpad_lock
	clc
	inc player_anim_timer
	lda player_anim_timer
	cmp #$0A
	bne @LB454
	lda #$00
	sta player_anim_timer
	clc
	inc player_anim_frame
	lda player_anim_frame
	cmp #$10
	bne @LB454
	lda #$00
	sta player_anim_frame
	sta miss_fx
	lda bell_misses
	cmp #$03
	bcc @LB436
	lda #$01
	sta bell_reveal
	sta a_lock
	sta dpad_lock
	lda hiding_bell
	jsr DrawBellOpen
	jsr BellsPenguinPopOut
@LB436:
	lda hit_result
	cmp #$01
	bne @LB445
	lda #$01
	sta round_point
	jmp @LB48A
@LB445:
	lda hit_result
	cmp #$02
	bne @LB451
	lda #$02
	sta round_point
@LB451:
	jmp @LB48A
@LB454:
	ldy player_anim_frame
	lda hit_result
	cmp #$02
	beq @LB464
	lda BellsPickRightFrames,y
	jmp @LB467
@LB464:
	lda BellsPickWrongFrames,y
@LB467:
	ldx cursor_x
	ldy cursor_y
	jsr DrawMetasprite
	lda miss_fx
	cmp #$01
	bne @LB48A
	lda cursor_y
	sec
	sbc #$34
	tay
	ldx player_anim_frame
	lda BellsMissFxFrames,x
	ldx cursor_x
	jsr DrawMetasprite
@LB48A:
	rts
; count wins (3 = clear) and failed rounds (3 = lose)
BellsRoundResult:
	lda round_point
	cmp #$01
	bne @LB4CE
	lda hiding_bell
	jsr RestoreBellTiles
	clc
	inc bell_rounds_won
	lda bell_rounds_won
	sta strawberries
	lda #$01
	sta strawberries_redraw
	lda bell_rounds_won
	cmp #$03
	bcs @LB4BE
	jsr BellsResetRound
	lda #$01
	sta bells_new_pair
	lda #$00
	sta round_point
	jmp @LB534
@LB4BE:
	lda #$01
	sta stage_won
	lda #$13
	sta sound_request
	jsr BellsResetRound
	jmp @LB534
@LB4CE:
	lda round_point
	cmp #$02
	bne @LB534
	lda #$00
	sta pick_anim
	lda bell_misses
	cmp #$03
	bcc @LB514
	lda #$00
	sta bell_misses
	lda bell_reveal
	cmp #$01
	beq @LB514
	lda cursor_bell
	jsr RestoreBellTiles
	lda hiding_bell
	jsr RestoreBellTiles
	jsr BellsResetRound
	clc
	inc bell_rounds_failed
	lda bell_rounds_failed
	cmp #$03
	bcc @LB51A
	lda #$01
	sta stage_lost
	lda #$16
	sta sound_request
	jmp @LB534
@LB514:
	lda cursor_bell
	jsr RestoreBellTiles
@LB51A:
	lda #$00
	sta round_point
	sta a_lock
	sta dpad_lock
	sta hit_result
	sta player_anim_frame
	sta follower_anim_frame
	sta player_anim_timer
	sta follower_anim_timer
@LB534:
	rts
; clear $0687-$06A1 and the pick state, start a new round
BellsResetRound:
	lda #$00
	sta loop_index
@LB53A:
	ldy loop_index
	lda #$00
	sta swap_bell_x,y
	clc
	inc loop_index
	lda loop_index
	cmp #$1B
	bcc @LB53A
	lda #$00
	sta loop_index
	lda #$01
	sta penguin_enter
	lda #$01
	sta bells_new_pair
	lda #$00
	sta penguin_hidden
	sta pick_anim
	sta player_anim_frame
	sta follower_anim_frame
	sta player_anim_timer
	sta follower_anim_timer
	sta a_lock
	sta hit_result
	sta bell_misses
	sta dpad_lock
	rts
; penguin jumps out of hiding_bell toward its stop x
BellsPenguinPopOut:
	lda #$01
	sta jump_active
	sta penguin_hop
	sta dpad_lock
	lda #$01
	sta walk_speed
	sta penguin_out
	ldy hiding_bell
	lda BellY,y
	sec
	sbc #$18
	sta walker_y
	lda BellX,y
	sta walker_x
	ldy hiding_bell
	lda BellsPenguinStopX,y
	sta walker_target_px
	ldy hiding_bell
	lda BellY,y
	sta jump_floor_y
	lda #$02
	sta jump_velocity
	lda #$00
	sta jump_timer
	lda walker_x
	cmp walker_target_px
	bcs @LB5CE
	lda #$04
	sta walker_dir
	jmp @LB5D3
@LB5CE:
	lda #$03
	sta walker_dir
@LB5D3:
	lda #$01
	sta pick_anim
	lda #$00
	sta player_anim_frame
	sta follower_anim_frame
	sta player_anim_timer
	sta follower_anim_timer
	rts
; bell game per-frame logic
BellsFrameUpdate:
	jsr CheckSceneEnd
	lda stage_won
	cmp #$01
	beq @LB641
	lda stage_lost
	cmp #$01
	beq @LB641
	lda #$02
	sta rect_w
	sta rect_h
	jsr AnimateHourglass
	jsr DrawStrawberryCount
	jsr UpdateCountdown
	jsr BellsHideFriend
	lda swapping
	cmp #$01
	beq @LB61F
	jsr BellsCheckPenguinHidden
	jsr BellsPenguinEnterBell
	jsr BellsDrawPenguinHop
	jsr BellsPenguinFlyIn
@LB61F:
	jsr BellsSwapUpdate
	lda bells_choosing
	cmp #$01
	bne @LB63E
	jsr BellsCursorPos
	jsr BellsMoveCursor
	jsr BellsDrawCursor
	jsr BellsCheckPick
	jsr BellsPickResult
	jsr BellsPickAnim
	jsr BellsRoundResult
@LB63E:
	jsr BellsPenguinJump
@LB641:
	rts
; map movement engine reused in the maze
MazeMovePlayer:
	lda walker_x
	sta walker_x_tmp
	lda walker_y
	sta walker_y_tmp
	lda pending_cell
	sta target_cell
	jsr ReadMapDpad
	jsr CheckTargetCell
	lda walker_x_tmp
	sta walker_x
	lda walker_y_tmp
	sta walker_y
	rts
; 3 monkeys patrol between fixed x limits
MazeMoveMonkeys:
	lda #$00
	sta loop_index
	lda #$00
	sta ptr1
	sta ptr1_hi
@LB672:
	ldy loop_index
	lda monkey_x,y
	sta walker_x_tmp+1
	lda monkey_dir,y
	sta monkey_dir_tmp
	lda loop_index
	asl a
	tay
	lda MonkeyPatrolTable,y
	sta ptr1
	lda MonkeyPatrolTable+1,y
	sta ptr1_hi
	ldy loop_index
	lda monkey_limit_index,y
	tay
	lda (ptr1),y
	sta walker1_target_px
	jsr MoveMonkey
	ldy loop_index
	lda walker_x_tmp+1
	sta monkey_x,y
	clc
	inc loop_index
	lda loop_index
	cmp #$03
	bcc @LB672
	lda #$00
	sta loop_index
	rts
; move one maze monkey 1 px every walk_extra_interval frames, turn at its patrol limits
MoveMonkey:
	lda monkey_dir_tmp
	cmp #$00
	bne @LB713
	ldy loop_index
	lda monkey_tick,y
	clc
	adc #$01
	sta monkey_tick,y
	lda monkey_tick,y
	cmp walk_extra_interval
	bcs @LB6D7
	jmp @LB772
@LB6D7:
	lda #$00
	sta monkey_tick,y
	lda walker_x_tmp+1
	clc
	adc #$01
	sta walker_x_tmp+1
	lda walker_x_tmp+1
	cmp walker1_target_px
	bcs @LB6F0
	jmp @LB772
@LB6F0:
	ldy loop_index
	lda #$01
	sta monkey_dir,y
	ldy loop_index
	lda monkey_limit_index,y
	clc
	adc #$01
	sta monkey_limit_index,y
	lda monkey_limit_index,y
	cmp #$02
	bcc @LB772
	lda #$00
	sta monkey_limit_index,y
	jmp @LB772
@LB713:
	lda monkey_dir_tmp
	cmp #$01
	beq @LB71D
	jmp @LB772
@LB71D:
	ldy loop_index
	lda monkey_tick,y
	clc
	adc #$01
	sta monkey_tick,y
	lda monkey_tick,y
	cmp walk_extra_interval
	bcs @LB734
	jmp @LB772
@LB734:
	lda #$00
	sta monkey_tick,y
	lda walker_x_tmp+1
	sec
	sbc #$01
	sta walker_x_tmp+1
	lda walker_x_tmp+1
	cmp walker1_target_px
	beq @LB755
	lda walker_x_tmp+1
	cmp walker1_target_px
	bcc @LB755
	jmp @LB772
@LB755:
	ldy loop_index
	lda #$00
	sta monkey_dir,y
	lda monkey_limit_index,y
	clc
	adc #$01
	sta monkey_limit_index,y
	lda monkey_limit_index,y
	cmp #$02
	bcc @LB772
	lda #$00
	sta monkey_limit_index,y
@LB772:
	rts
; MazeGridTable[map_index] -> map_grid
LoadMazeGrid:
	lda map_index
	asl a
	tay
	lda MazeGridTable,y
	sta count
	lda MazeGridTable+1,y
	sta count_hi
	lda #$00
	tax
	tay
@LB786:
	lda (count),y
	sta map_grid,y
	iny
	tya
	cmp map_grid_size
	bcc @LB786
	rts
; draw a strawberry on every code-9 square
DrawMazeStrawberries:
	lda #$98
	sta rect_src
	lda #$03
	sta rect_src+1
	lda #$00
	sta nt_cursor
	lda #$00
	sta nt_cursor+1
	lda #$02
	sta nt_step
	lda #$00
	sta nt_step+1
	sta loop_index
	lda #$00
	sta loop_index
	sta jump_timer
@LB7BC:
	ldy loop_index
	lda map_grid,y
	cmp #$09
	bne @LB7C9
	jsr QueueTileRect
@LB7C9:
	clc
	inc jump_timer
	clc
	inc loop_index
	lda loop_index
	cmp map_grid_size
	beq @LB823
	lda jump_timer
	cmp #$10
	bne @LB80D
	lda #$22
	sta nt_step
	lda #$00
	sta nt_step+1
	lda nt_cursor
	clc
	adc nt_step
	sta nt_cursor
	lda nt_cursor+1
	adc nt_step+1
	sta nt_cursor+1
	lda #$02
	sta nt_step
	lda #$00
	sta nt_step+1
	sta jump_timer
	jmp @LB820
@LB80D:
	lda nt_cursor
	clc
	adc nt_step
	sta nt_cursor
	lda nt_cursor+1
	adc nt_step+1
	sta nt_cursor+1
@LB820:
	jmp @LB7BC
@LB823:
	rts
; erase the strawberry, mark its square as path
PickStrawberryCell:
	lda nt_cursor
	sta strawberry_saved_nt
	lda nt_cursor+1
	sta strawberry_saved_nt+1
	lda player_cell
	sta snap_x_frac
	lda walker_dir
	cmp #$01
	bne @LB860
	lda nt_cursor
	sec
	sbc #$40
	sta nt_cursor
	sta rect_src
	lda nt_cursor+1
	sbc #$00
	sta nt_cursor+1
	sta rect_src+1
	lda player_cell
	sec
	sbc #$10
	sta player_cell
	jmp @LB8DB
@LB860:
	lda walker_dir
	cmp #$02
	bne @LB88A
	lda nt_cursor
	clc
	adc #$40
	sta nt_cursor
	sta rect_src
	lda nt_cursor+1
	adc #$00
	sta nt_cursor+1
	sta rect_src+1
	lda player_cell
	clc
	adc #$10
	sta player_cell
	jmp @LB8DB
@LB88A:
	lda walker_dir
	cmp #$03
	bne @LB8B4
	lda nt_cursor
	sec
	sbc #$02
	sta nt_cursor
	sta rect_src
	lda nt_cursor+1
	sbc #$00
	sta nt_cursor+1
	sta rect_src+1
	lda player_cell
	sec
	sbc #$01
	sta player_cell
	jmp @LB8DB
@LB8B4:
	lda walker_dir
	cmp #$04
	bne @LB8DB
	lda nt_cursor
	clc
	adc #$02
	sta nt_cursor
	sta rect_src
	lda nt_cursor+1
	adc #$00
	sta nt_cursor+1
	sta rect_src+1
	lda player_cell
	clc
	adc #$01
	sta player_cell
@LB8DB:
	rts
; touching a monkey -> lose
MazeCheckMonkeyHit:
	lda stage_lost
	bne @LB93F
	lda #$00
	sta loop_index
	lda walker_x
	sta player_hit_x
	lda walker_y
	sta player_hit_y
	jsr SetPlayerHitbox
@LB8F5:
	ldy loop_index
	lda monkey_x,y
	sta enemy_hit_x
	lda monkey_y,y
	sta enemy_hit_y
	jsr SetEnemyHitbox
	lda hitbox_a_right
	cmp hitbox_b_left
	bcc @LB934
	lda hitbox_a_left
	cmp hitbox_b_right
	bcs @LB934
	lda hitbox_a_top
	cmp hitbox_b_bottom
	bcs @LB934
	lda hitbox_a_bottom
	cmp hitbox_b_top
	bcc @LB934
	lda #$01
	sta stage_lost
	lda #$16
	sta sound_request
	jmp @LB93F
@LB934:
	clc
	inc loop_index
	lda loop_index
	cmp #$03
	bcc @LB8F5
@LB93F:
	lda #$00
	sta loop_index
	rts
; draw the 3 maze monkeys
DrawMonkeys:
	lda #$00
	sta monkey_draw_index
	lda stage_lost
	cmp #$01
	beq @LB96F
	inc monkey_anim_timer
	lda monkey_anim_timer
	cmp #$0A
	bcc @LB96F
	lda #$00
	sta monkey_anim_timer
	inc monkey_anim_frame
	lda monkey_anim_frame
	cmp #$04
	bcc @LB96F
	lda #$00
	sta monkey_anim_frame
@LB96F:
	ldy monkey_draw_index
	lda monkey_x,y
	sta mg_scratch_lo
	lda monkey_y,y
	sta mg_scratch_hi
	ldy monkey_draw_index
	lda monkey_dir,y
	cmp #$01
	bne @LB98D
	ldy #$00
	jmp @LB98F
@LB98D:
	ldy #$02
@LB98F:
	lda MonkeyAnimTable,y
	sta ptr1
	lda MonkeyAnimTable+1,y
	sta ptr1_hi
	ldy monkey_anim_frame
	lda (ptr1),y
	ldx mg_scratch_lo
	ldy mg_scratch_hi
	jsr DrawMetasprite
	clc
	inc monkey_draw_index
	lda monkey_draw_index
	cmp #$03
	bcc @LB96F
	rts
; HUD: 2-digit strawberry counter
DrawStrawberryCount:
	lda strawberries_redraw
	cmp #$01
	beq @LB9BD
	jmp @LBA53
@LB9BD:
	lda nt_cursor
	sta counter_saved_nt
	lda nt_cursor+1
	sta counter_saved_nt+1
	lda rect_w
	sta snap_x
	lda rect_h
	sta snap_y
	lda #$01
	sta rect_w
	lda #$02
	sta rect_h
	lda #$03
	sta nt_cursor+1
	sta rect_src+1
	lda #$00
	sta loop_index
	sta hud_digits
	sta hud_digits+1
	lda strawberries
	sta hud_digits
@LB9F8:
	lda hud_digits
	cmp #$0A
	bcc @LBA0F
	lda hud_digits
	sec
	sbc #$0A
	sta hud_digits
	clc
	inc hud_digits+1
	jmp @LB9F8
@LBA0F:
	ldy loop_index
	lda hud_digits,y
	tay
	lda DigitMetatiles,y
	sta rect_src
	ldy loop_index
	lda StrawberryDigitCols,y
	sta nt_cursor
	jsr QueueTileRect
	clc
	inc loop_index
	lda loop_index
	cmp #$02
	bcc @LBA0F
	lda counter_saved_nt
	sta nt_cursor
	lda counter_saved_nt+1
	sta nt_cursor+1
	lda snap_x
	sta rect_w
	lda snap_y
	sta rect_h
	lda #$00
	sta loop_index
	sta strawberries_redraw
@LBA53:
	rts
; HUD timer: -1 per second, 0 -> lose
UpdateCountdown:
	lda second_ticks
	cmp #$3C
	bcc @LBA82
	lda #$01
	sta time_redraw
	lda #$00
	sta second_ticks
	sec
	dec time_left
	lda time_left
	cmp #$00
	bne @LBA82
	lda stage_lost
	beq @LBA78
	jmp @LBB22
@LBA78:
	lda #$01
	sta stage_lost
	lda #$16
	sta sound_request
@LBA82:
	lda time_redraw
	cmp #$01
	beq @LBA8C
	jmp @LBB22
@LBA8C:
	lda nt_cursor
	sta div8_rem
	lda nt_cursor+1
	sta saved_cursor_hi
	lda rect_w
	sta div8_floor
	lda rect_h
	sta saved_rect_h
	lda #$00
	sta loop_index
	sta hud_digits
	sta hud_digits+1
	lda time_left
	sta hud_digits
	lda #$03
	sta rect_src+1
	sta nt_cursor+1
	lda #$01
	sta rect_w
	lda #$02
	sta rect_h
@LBAC7:
	lda hud_digits
	cmp #$0A
	bcc @LBADE
	lda hud_digits
	sec
	sbc #$0A
	sta hud_digits
	clc
	inc hud_digits+1
	jmp @LBAC7
@LBADE:
	ldy loop_index
	lda hud_digits,y
	tay
	lda DigitMetatiles,y
	sta rect_src
	ldy loop_index
	lda TimerDigitCols,y
	sta nt_cursor
	jsr QueueTileRect
	clc
	inc loop_index
	lda loop_index
	cmp #$02
	bcc @LBADE
	lda div8_rem
	sta nt_cursor
	lda saved_cursor_hi
	sta nt_cursor+1
	lda div8_floor
	sta rect_w
	lda saved_rect_h
	sta rect_h
	lda #$00
	sta time_redraw
	sta loop_index
@LBB22:
	rts
; draw the 16-tile HUD strip
DrawHudBar:
	lda #$02
	sta rect_w
	lda #$02
	sta rect_h
	jsr EndFrame
	lda #$40
	sta rect_src
	lda #$03
	sta rect_src+1
	lda #$80
	sta nt_cursor
	lda #$03
	sta nt_cursor+1
	jsr QueueTileRect
	lda #$02
	sta nt_step
	lda #$00
	sta nt_step+1
	lda #$00
	sta loop_index
@LBB56:
	jsr QueueTileRect
	clc
	inc loop_index
	lda loop_index
	cmp #$10
	bcs @LBB7A
	lda nt_cursor
	clc
	adc nt_step
	sta nt_cursor
	lda nt_cursor+1
	adc nt_step+1
	sta nt_cursor+1
	jmp @LBB56
@LBB7A:
	lda #$00
	sta loop_index
	rts
; queue a rect_cols x rect_rows grid of rect_w x rect_h tile blocks from rect_src to nt_cursor
DrawTileRect:
	lda #$00
	sta snap_x
	sta snap_y
	sta mg_scratch_lo
	lda rect_cols
	sta mg_scratch_lo
@LBB91:
	jsr QueueTileRect
	sec
	dec rect_cols
	lda rect_cols
	cmp #$00
	beq @LBBBA
	lda rect_src
	clc
	adc rect_w
	sta rect_src
	lda nt_cursor
	clc
	adc rect_w
	sta nt_cursor
	clc
	inc snap_x
	jmp @LBB91
@LBBBA:
	lda rect_rows
	sec
	sbc #$01
	sta rect_rows
	lda rect_rows
	cmp #$00
	beq @LBC13
	lda #$40
	sta snap_y
@LBBCF:
	lda snap_x
	cmp #$00
	beq @LBBE6
	lda #$40
	sec
	sbc rect_w
	sta snap_y
	sec
	sbc snap_x
	jmp @LBBCF
@LBBE6:
	lda nt_cursor
	clc
	adc snap_y
	sta nt_cursor
	lda nt_cursor+1
	adc #$00
	sta nt_cursor+1
	lda rect_src
	clc
	adc snap_y
	sta rect_src
	lda rect_src+1
	adc #$00
	sta rect_src+1
	lda mg_scratch_lo
	sta rect_cols
	jmp @LBB91
@LBC13:
	lda #$00
	sta snap_x
	sta snap_y
	sta mg_scratch_lo
	rts
; QueueNametableRect(src rect_src, dest nt_cursor, rect_w x rect_h)
QueueTileRect:
	lda rect_src
	sta ptr2
	lda rect_src+1
	sta ptr2_hi
	lda nt_cursor
	sta ptr1
	lda nt_cursor+1
	sta ptr1_hi
	lda rect_w
	sta count
	lda rect_h
	sta count_hi
	jsr QueueNametableRect
	rts
; QueueTileRect, then QueueAttributeRect with the same arguments (DrawClearedLocations)
QueueTileRectAttr:
	lda rect_src
	sta ptr2
	lda rect_src+1
	sta ptr2_hi
	lda nt_cursor
	sta ptr1
	lda nt_cursor+1
	sta ptr1_hi
	lda rect_w
	sta count
	lda rect_h
	sta count_hi
	jsr QueueNametableRect
	lda rect_src
	sta ptr2
	lda rect_src+1
	sta ptr2_hi
	lda nt_cursor
	sta ptr1
	lda nt_cursor+1
	sta ptr1_hi
	lda rect_w
	sta count
	lda rect_h
	sta count_hi
	jsr QueueAttributeRect
	rts
; $6B00 -> map_grid
RestoreMapGrid:
	ldy #$00
@LBC86:
	lda map_grid_backup,y
	sta map_grid,y
	clc
	iny
	tya
	cmp #$FF
	bne @LBC86
	rts
; map_state_backup -> $06DC-$06FE (35 bytes)
RestoreMapState:
	ldy #$00
@LBC96:
	lda map_state_backup,y
	sta location_id,y
	iny
	tya
	cmp #$23
	bne @LBC96
	rts
; MemFill $0600-$06FF with 0 (callers keep game_rng on the stack)
ClearGameVars:
	lda #$00
	sta ptr0
	lda #$00
	sta ptr1
	lda #$06
	sta ptr1_hi
	lda #$00
	sta count
	lda #$01
	sta count_hi
	jsr MemFill
	rts
; MemFill 1 KiB from $6500 with 0
ClearMapGrid:
	lda #$00
	sta ptr0
	lda #$00
	sta ptr1
	lda #$65
	sta ptr1_hi
	lda #$00
	sta count
	lda #$04
	sta count_hi
	jsr MemFill
	rts
; +1 on the 16-bit counters game_rng and second_ticks
TickCounters:
	lda game_rng
	clc
	adc #$01
	sta game_rng
	lda #$00
	adc game_rng+1
	sta game_rng+1
	lda second_ticks
	clc
	adc #$01
	sta second_ticks
	lda #$00
	adc second_ticks+1
	sta second_ticks+1
	rts
; $06DC-$06FE (35 bytes) -> map_state_backup
SaveMapState:
	ldy #$00
@LBCF8:
	lda location_id,y
	sta map_state_backup,y
	iny
	tya
	cmp #$23
	bne @LBCF8
	rts
; map_grid -> $6B00
SaveMapGrid:
	ldy #$00
@LBD07:
	lda map_grid,y
	sta map_grid_backup,y
	clc
	iny
	tya
	cmp #$FF
	bne @LBD07
	rts
; count scene_frames to 60 and scene_seconds up to scene_wait_seconds
TickSeconds:
	lda scene_seconds
	cmp scene_wait_seconds
	bcc @LBD20
	jmp @LBD34
@LBD20:
	clc
	inc scene_frames
	lda scene_frames
	cmp #$3C
	bcc @LBD34
	clc
	inc scene_seconds
	lda #$00
	sta scene_frames
@LBD34:
	rts
; 10 strawberries and standing in front of the cage -> win
CheckMazeExit:
	lda walker_x
	cmp #$78
	bne @LBD5E
	lda walker_y
	cmp #$70
	bne @LBD5E
	lda strawberries
	cmp #$0A
	bcc @LBD5E
	lda stage_won
	bne @LBD5E
	lda #$01
	sta stage_won
	lda #$16
	sta sound_request
	lda #$01
	sta player_facing
@LBD5E:
	rts
; after stage_lost (2 s), stage_won (scene_wait_seconds) or victory (3 s) freeze input, then set scene_done
CheckSceneEnd:
	lda stage_lost
	cmp #$01
	bcc @LBD83
	lda #$02
	sta scene_wait_seconds
	lda #$01
	sta input_frozen
	jsr TickSeconds
	lda scene_seconds
	cmp scene_wait_seconds
	bcc @LBD80
	lda #$01
	sta scene_done
@LBD80:
	jmp @LBDC4
@LBD83:
	lda stage_won
	cmp #$01
	bcc @LBDA2
	lda #$01
	sta input_frozen
	jsr TickSeconds
	lda scene_seconds
	cmp scene_wait_seconds
	bcc @LBD9F
	lda #$01
	sta scene_done
@LBD9F:
	jmp @LBDC4
@LBDA2:
	lda victory
	beq @LBDC4
	lda #$01
	sta input_frozen
	lda #$03
	sta scene_wait_seconds
	jsr TickSeconds
	lda scene_seconds
	cmp scene_wait_seconds
	bcc @LBDC1
	lda #$01
	sta scene_done
@LBDC1:
	jmp @LBDC4
@LBDC4:
	rts
; A held starts a jump (unless dpad_lock/a_lock); moves walker_y_tmp by jump_velocity, lands at jump_floor_y; shapes + bells (bank 6 has its own copy)
UpdateJump:
	lda dpad_lock
	bne @LBDEE
	lda a_lock
	cmp #$01
	beq @LBDEE
	lda pad1_held
	and #$80
	beq @LBDEE
	lda #$01
	sta jump_active
	sta a_lock
	sta walker_moving
	sta walker1_moving
	sta dpad_lock
	lda jump_speed_init
	sta jump_velocity
@LBDEE:
	lda jump_active
	cmp #$01
	bcs @LBDF8
	jmp @LBE7B
@LBDF8:
	lda jump_falling
	cmp #$00
	bne @LBE30
	lda walker_y_tmp
	sec
	sbc jump_velocity
	sta walker_y_tmp
	lda jump_velocity
	cmp #$00
	bne @LBE13
	jmp @LBE28
@LBE13:
	inc jump_timer
	lda jump_timer
	cmp #$06
	bcc @LBE25
	dec jump_velocity
	lda #$00
	sta jump_timer
@LBE25:
	jmp @LBE7B
@LBE28:
	lda #$01
	sta jump_falling
	jmp @LBE7B
@LBE30:
	lda walker_y_tmp
	clc
	adc jump_velocity
	sta walker_y_tmp
	jsr CheckShapeDelivery
	lda walker_y_tmp
	cmp jump_floor_y
	bcs @LBE5B
	inc jump_timer
	lda jump_timer
	cmp #$06
	bcc @LBE58
	lda #$00
	sta jump_timer
	clc
	inc jump_velocity
@LBE58:
	jmp @LBE7B
@LBE5B:
	lda $5000
	lda jump_floor_y
	sta walker_y_tmp
	lda #$00
	sta jump_timer
	sta jump_falling
	sta jump_active
	sta a_lock
	sta dpad_lock
	sta walker_moving
	sta walker1_moving
@LBE7B:
	rts
; HUD hourglass animation (every 9 frames)
AnimateHourglass:
	lda hourglass_ticks
	cmp #$09
	bcc @LBE91
	lda #$00
	sta hourglass_ticks
	lda #$01
	sta hourglass_redraw
	clc
	inc hourglass_frame
@LBE91:
	lda hourglass_redraw
	cmp #$01
	bne @LBED5
	lda nt_cursor
	sta hourglass_saved_nt
	lda nt_cursor+1
	sta hourglass_saved_nt+1
	lda #$44
	sta nt_cursor
	lda #$03
	sta nt_cursor+1
	sta rect_src+1
	lda hourglass_frame
	cmp #$07
	bcc @LBEBD
	lda #$00
	sta hourglass_frame
@LBEBD:
	ldy hourglass_frame
	lda HourglassTiles,y
	sta rect_src
	jsr QueueTileRect
	lda hourglass_saved_nt
	sta nt_cursor
	lda hourglass_saved_nt+1
	sta nt_cursor+1
@LBED5:
	rts
; all 5 LocationCells == 1 in map_grid -> all_cleared
CheckAllCleared:
	lda #$00
	sta loop_index
@LBEDB:
	ldy loop_index
	lda LocationCells,y
	tay
	lda map_grid,y
	cmp #$01
	bne @LBEF9
	clc
	inc loop_index
	lda loop_index
	cmp #$05
	bcc @LBEDB
	lda #$01
	sta all_cleared
@LBEF9:
	lda #$00
	sta loop_index
	rts
; draw the pond crossing, open cells $8D,$7D,$6D
OpenVolcanoPath:
	lda all_cleared
	beq @LBF49
	lda #$00
	sta loop_index
	lda #$1A
	sta rect_src
	lda #$01
	sta rect_src+1
	lda #$02
	sta rect_w
	sta rect_h
@LBF1B:
	ldy loop_index
	lda BridgeTilesLo,y
	sta nt_cursor
	lda BridgeTilesHi,y
	sta nt_cursor+1
	jsr QueueTileRect
	ldy loop_index
	lda BridgeCells,y
	tay
	lda #$01
	sta map_grid,y
	clc
	inc loop_index
	lda loop_index
	cmp #$03
	bcc @LBF1B
	lda #$01
	sta volcano_open
@LBF49:
	lda #$00
	sta all_cleared
	rts
; player on cell $8D after opening -> auto walk
CheckVolcanoPath:
	lda volcano_open
	cmp #$01
	bne @LBF62
	lda player_cell
	cmp #$8D
	bne @LBF62
	lda #$01
	sta volcano_walk
@LBF62:
	rts
; walk up to the volcano, then start the VICTORY ending
WalkToVolcano:
	lda volcano_walk
	cmp #$01
	bne @LBFA4
	lda #$00
	sta player_facing
	lda #$01
	sta walker_dir
	lda #$38
	sta walker_target_px
	lda #$48
	sta walker1_target_px
	lda walker_y
	cmp #$39
	bcs @LBFA4
	lda #$01
	sta victory
	lda #$13
	sta sound_request
	lda #$00
	sta volcano_walk
	lda #$00
	sta walker_dir
	sta walker1_dir
	lda #$01
	sta player_facing
	sta follower_facing
@LBFA4:
	rts
; unaccessed: $BFA5-$BFFF (91 bytes)
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
