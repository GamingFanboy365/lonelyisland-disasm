; Bank 10 (ROM $14000-$15FFF), mapped at $8000
; Hand-maintained source (first produced by tools/disasm.py; see docs/TOOLCHAIN.md).
; Comments "(not seen executing ...)" and "; unaccessed:" record what the emulator
; traces observed when the source was frozen.

.segment "BANK10"

; unaccessed: $8000-$8000 (1 bytes)
	.byte $0A
; free all 6 channels, then SndSilenceApu (used when music starts)
SndResetChannels:
	lda #$00
	stx snd_tmp
	tax
@L8006:
	sta snd_ch_sound,x
	inx
	cpx #$06
	bcc @L8006
	sta snd_speed_div
	ldx snd_tmp
; triangle off, pulse/noise volume 0, sweeps off
SndSilenceApu:
	lda #$0B
	sta SND_CHN
	lda #$00
	sta TRI_LINEAR
	lda #$0F
	sta SND_CHN
	lda #$30
	sta SQ1_VOL
	jsr SndApuDelay
	sta SQ2_VOL
	jsr SndApuDelay
	sta NOISE_VOL
	jsr SndApuDelay
	lda #$7F
	jsr SndApuDelay
	sta SQ1_SWEEP
	jsr SndApuDelay
	sta SQ2_SWEEP
	rts
; A = sound id: >=$37 DMC sample, >=$28 music (resets channels), else SFX
SndStart:
	sta snd_cur_sound
	cmp #$37
	bcc @L804F
	jmp SndPlayDmc
@L804F:
	cmp #$28
	bcc @L8056
	jsr SndResetChannels
@L8056:
	jmp SndLoadHeader
; read the sound header, claim channels whose current id <= new id
SndLoadHeader:
	stx snd_tmp2
	sty snd_tmp2_hi
	lda snd_cur_sound
	asl a
	tay
	lda SndHeaderTable,y
	sta snd_hdr_ptr
	iny
	lda SndHeaderTable,y
	sta snd_hdr_ptr_hi
	ldy #$00
	lda (snd_hdr_ptr),y
	sta snd_hdr_count
@L8073:
	iny
	lda (snd_hdr_ptr),y
	tax
	lda snd_cur_sound
	cmp snd_ch_sound,x
	bcs @L8084
	iny
	iny
	jmp @L80EA
@L8084:
	iny
	lda (snd_hdr_ptr),y
	sta snd_ch_ptr_lo,x
	sta snd_load_ptr
	iny
	lda (snd_hdr_ptr),y
	sta snd_ch_ptr_hi,x
	sta snd_load_ptr_hi
	lda #$00
	sta snd_ch_loop_count,x
	lda #$01
	sta snd_ch_timer,x
	cpx #$03
	beq @L80CE
	lda #$F8
	sta snd_ch_last_hi,x
	cpx #$05
	beq @L80CE
	lda #$00
	sta snd_ch_fx,x
	sta snd_ch_atten,x
	sta snd_ch_detune,x
	cpx #$04
	beq @L80CE
	sta snd_ch_transpose,x
	cpx #$02
	beq @L80CE
	sta snd_ch_release_mode,x
	lda #$01
	sta snd_ch_vib_hold,x
	lda #$80
	sta snd_ch_echo,x
@L80CE:
	sty snd_tmp
	ldy #$00
	lda (snd_load_ptr),y
	iny
	cmp #$10
	bcc @L80DE
	cpx #$04
	beq @L80DE
	dey
@L80DE:
	tya
	sta snd_ch_flags,x
	ldy snd_tmp
	lda snd_cur_sound
	sta snd_ch_sound,x
@L80EA:
	dec snd_hdr_count
	bmi @L80F1
	jmp @L8073
@L80F1:
	ldx snd_tmp2
	ldy snd_tmp2_hi
	rts
; dead code: pause/unpause
SndSetPause:  ; (not seen executing; found by linear sweep)
	sta snd_cur_regofs
	cmp #$00
	beq @L8100
	jmp SndSilenceApu
@L8100:  ; (not seen executing; found by linear sweep)
	lda snd_sfx_pulse_sound
	bne @L8111
	lda snd_ch_sound
	beq @L8111
	ldx #$00
	ldy #$00
	jsr SndRestorePulse1
@L8111:  ; (not seen executing; found by linear sweep)
	rts
SndMutePulse:
	lda #$30
	sta SQ1_VOL,x
	jsr SndApuDelay
	bne SndRestorePeriod
; restore pulse-1 music volume/period after the pulse SFX ends
SndRestorePulse1:
	lda snd_ch_flags,x
	and #$41
	ora snd_pause
	bne SndMutePulse
	lda snd_ch_env_level,x
	jsr SndWriteVolume
	ldx #$00
; tail of SndRestorePulse1/SndMutePulse: rewrite the saved period lo/hi
SndRestorePeriod:
	lda snd_ch_last_lo,x
	sta SQ1_LO,y
	jsr SndApuDelay
	lda snd_ch_last_hi,x
	ora #$08
	sta SQ1_HI,y
	jmp SndApuDelay
; dead entry: speed divider + pause check, then SndUpdateChannels
SndUpdateDivided:  ; (not seen executing; found by linear sweep)
	lda snd_speed_div
	beq @L8158
	inc snd_speed_count
	lda snd_speed_count
	cmp snd_speed_div
	bne @L8158
	lda #$00
	sta snd_speed_count
	rts
@L8158:  ; (not seen executing; found by linear sweep)
	lda snd_pause_req
	cmp snd_pause
	beq SndUpdateChannels
	jsr SndSetPause
; per-frame loop over the 6 channels
SndUpdateChannels:
	ldx #$00
	ldy #$00
@L8167:
	stx snd_cur_channel
	sty snd_cur_regofs
	lda snd_ch_sound,x
	beq @L8175
	jsr SndUpdateChannel
@L8175:
	inx
	cpx #$06
	beq SndUpdateRts
	lda SndChannelRegOffset,x
	tay
	jmp @L8167
; shared RTS of SndUpdateChannels/SndUpdateChannel
SndUpdateRts:
	rts
; count down, read the next event or run envelope/vibrato
SndUpdateChannel:
	jsr SndStub
	lda snd_pause
	beq @L8191
	lda snd_ch_sound,x
	cmp #$27
	bne SndUpdateRts
@L8191:
	dec snd_ch_timer,x
	bne @L81A8
	ldy #$00
	lda snd_ch_ptr_lo,x
	sta snd_data_ptr
	lda snd_ch_ptr_hi,x
	sta snd_data_ptr_hi
	lda snd_ch_flags,x
	jmp SndParseEvent
@L81A8:
	cpx #$02
	beq SndTriDecay
	bcs SndUpdateRts
	lda snd_ch_flags,x
	and #$41
	bne SndUpdateRts
	lda snd_ch_echo,x
	bmi SndUpdateVibrato
	lda snd_ch_unit,x
	sta snd_tmp
	lda snd_ch_echo,x
	and #$10
	beq @L81CB
	lda snd_tmp
	asl a
	sta snd_tmp
@L81CB:  ; (not seen executing; reached by static analysis)
	lda snd_ch_timer,x
@L81CE:  ; (not seen executing; reached by static analysis)
	sec
	sbc snd_tmp
	beq SndEchoReplay
	bcs @L81CE
; per-frame: release check, then vibrato and envelope
SndUpdateEffects:  ; (not seen executing; reached by static analysis)
	lda snd_ch_flags,x
	and #$06
	cmp #$06
	beq SndUpdateEnvelope
; per-frame: count down the vibrato hold
SndUpdateVibrato:
	lda snd_ch_fx,x
	and #$10
	beq SndUpdateEnvelope
	dec snd_ch_vib_hold,x
	bne SndUpdateEnvelope
	inc snd_ch_vib_hold,x
; per-frame: envelope timer, then SndEnvHandlers[phase]
SndUpdateEnvelope:
	dec snd_ch_env_timer,x
	bne @L820C
	inc snd_ch_env_timer,x
	jsr SndCheckRelease
	lda snd_ch_flags,x
	and #$06
	tay
	lda SndEnvHandlers,y
	sta snd_tmp
	iny
	lda SndEnvHandlers,y
	sta snd_tmp_hi
	jmp (snd_tmp)
@L820C:
	rts
; echo: reload the note's base period and SndEchoPush (static only)
SndEchoReplay:  ; (not seen executing; reached by static analysis)
	lda snd_ch_period_lo,x
	sta snd_period
	lda snd_ch_period_hi,x
	sta snd_period_hi
	jsr SndEchoPush
	jmp SndUpdateEffects
; triangle: shorten the linear counter every 16 frames
SndTriDecay:
	inc snd_tri_timer
	lda snd_tri_timer
	and #$40
	bne @L8248
	lda snd_tri_timer
	and #$0F
	bne @L8248
	lda snd_ch_volume,x
	beq @L8248
	cmp #$80
	bcs @L8248
	lda snd_tri_linear
	sec
	sbc #$40
	bcc @L8248
	sta snd_tri_linear
	sta TRI_LINEAR
	jsr SndApuDelay
@L8248:
	rts
; step the volume envelope sequence
SndEnvStep:
	lda snd_ch_envelope,x
	asl a
	tay
	lda SndEnvTable,y
	sta snd_tmp
	iny
	lda SndEnvTable,y
	sta snd_tmp_hi
; read the next envelope byte
SndEnvRead:
	lda snd_ch_env_pos,x
	tay
	lda (snd_tmp),y
	cmp #$FB
	bcs SndEnvControl
	cmp #$10
	bcc @L826E
	lsr a
	lsr a
	lsr a
	lsr a
	sta snd_ch_env_timer,x
@L826E:
	inc snd_ch_env_pos,x
	lda (snd_tmp),y
	and #$0F
	beq SndSetEnvLevel
	sec
	sbc snd_ch_decay,x
	bcc @L8281
	beq @L8281
	bne SndSetEnvLevel
@L8281:  ; (not seen executing; reached by static analysis)
	lda #$01
; A -> snd_ch_env_level, then falls into SndWriteVolume
SndSetEnvLevel:
	sta snd_ch_env_level,x
; level - attenuation (min 1) | ctrl bits -> $4000+x
SndWriteVolume:
	ora snd_ch_env_level,x
	beq @L8293
	sec
	sbc snd_ch_atten,x
	bcc @L82B0
	beq @L82B0
@L8293:
	sta snd_tmp
	lda snd_ch_fx,x
	and #$20
	bne @L82B4
	lda snd_tmp
	ora snd_ch_ctrl,x
@L82A1:
	jsr SndApuGate
	bcs @L82AC
	sta SQ1_VOL,x
	jsr SndApuDelay
@L82AC:
	ldx snd_cur_channel
	rts
@L82B0:  ; (not seen executing; reached by static analysis)
	lda #$01
	bne @L8293
@L82B4:  ; (not seen executing; reached by static analysis)
	lda snd_ch_release_mode,x
	and #$F0
	ora snd_tmp
	jmp @L82A1
; envelope byte >= $FB: loop start / repeat / end
SndEnvControl:
	cmp #$FE
	beq @L82D0
	bcs SndEnvEnd
	inc snd_ch_env_pos,x
	lda snd_ch_env_pos,x
	sta snd_ch_env_loop_pos,x
	jmp SndEnvRead
@L82D0:  ; (not seen executing; reached by static analysis)
	iny
	inc snd_ch_env_loop_count,x
	lda (snd_tmp),y
	cmp snd_ch_env_loop_count,x
	bne @L82EC
	lda #$00
	sta snd_ch_env_loop_count,x
	sta snd_ch_env_loop_pos,x
	inc snd_ch_env_pos,x
	inc snd_ch_env_pos,x
	jmp SndEnvRead
@L82EC:  ; (not seen executing; reached by static analysis)
	lda snd_ch_env_loop_pos,x
	sta snd_ch_env_pos,x
	jmp SndEnvRead
; envelope "off" ($0597 bit7): linear decay
SndEnvLinear:  ; (not seen executing; reached by static analysis)
	dec snd_ch_env_pos,x
	bmi SndEnvEnd
	dec snd_ch_env_level,x
	bmi @L8305
	lda snd_ch_env_level,x
	jmp SndSetEnvLevel
@L8305:  ; (not seen executing; reached by static analysis)
	inc snd_ch_env_level,x
	rts
SndEnvSustain:
	lda snd_ch_flags,x
	and #$02
	bne SndEnvRelease
; enter release phase when frames left < snd_ch_release_at
SndCheckRelease:
	lda snd_ch_flags,x
	and #$06
	cmp #$06
	beq SndEnvRts
	lda snd_ch_timer,x
	cmp snd_ch_release_at,x
	bcs SndEnvRts
	lda snd_ch_flags,x
	ora #$06
	sta snd_ch_flags,x
	lda snd_ch_release_mode,x
	and #$0C
	bne SndReleaseFixedLevel
	jmp SndApplyReleaseMode
; release-mode bit 1 -> snd_ch_fx bit 5 (alternate volume mode)
SndApplyReleaseMode:
	lda snd_ch_release_mode,x
	and #$02
	beq @L8342
	lda snd_ch_fx,x
	ora #$20
	sta snd_ch_fx,x
@L8342:
	rts
; $FF in an envelope: hold
SndEnvEnd:
	lda snd_ch_flags,x
	ora #$04
	and #$FD
	sta snd_ch_flags,x
; shared RTS
SndEnvRts:
	rts
; release mode bits 2-3: write a fixed release level
SndReleaseFixedLevel:  ; (not seen executing; reached by static analysis)
	lsr a
	lsr a
	sta snd_tmp
	jsr SndApplyReleaseMode
	lda snd_tmp
	jmp SndSetEnvLevel
; release phase: echo, then decay by one level every decay_rate frames
SndEnvRelease:
	lda snd_ch_echo,x
	bmi @L8389
	sty snd_tmp
	lda snd_ch_echo,x
	and #$0F
	sta snd_tmp2
	lda snd_ch_echo_pos,x
	sec
	sbc #$01
	and #$03
	sec
	sbc snd_tmp2
	and #$03
	cpx #$01
	bne @L837B
	ora #$04
@L837B:  ; (not seen executing; reached by static analysis)
	tay
	lda snd_echo_lo,y
	sta snd_period
	lda snd_echo_hi,y
	sta snd_period_hi
	jsr SndWritePeriodForce
@L8389:
	lda snd_ch_release_mode,x
	and #$0C
	bne SndEnvRts
	lda snd_ch_envelope,x
	bmi @L83BA
	lda snd_ch_env_pos,x
	bmi @L83BA
	dec snd_ch_decay_timer,x
	beq @L83A2
	jmp SndEnvStep
@L83A2:
	inc snd_ch_decay,x
	lda snd_ch_decay,x
	cmp #$10
	bcc @L83B1
	lda #$0F
	sta snd_ch_decay,x
@L83B1:
	lda snd_ch_decay_rate,x
	sta snd_ch_decay_timer,x
	jmp SndEnvStep
@L83BA:  ; (not seen executing; reached by static analysis)
	dec snd_ch_decay_timer,x
	bne SndEnvRts
	lda snd_ch_decay_rate,x
	sta snd_ch_decay_timer,x
	dec snd_ch_env_level,x
	bmi @L83D3
	lda #$01
	cmp snd_ch_env_level,x
	beq @L83D3
	bcs @L83D9
@L83D3:  ; (not seen executing; reached by static analysis)
	lda snd_ch_env_level,x
	jmp SndWriteVolume
@L83D9:  ; (not seen executing; reached by static analysis)
	inc snd_ch_env_level,x
	rts
SndVibratoStep:  ; (not seen executing; reached by static analysis)
	lda snd_ch_vib_table,x
	asl a
	tay
	lda SndEnvTable,y
	sta snd_tmp
	iny
	lda SndEnvTable,y
	sta snd_tmp_hi
	lda snd_ch_vib_pos,x
	tay
	lda (snd_tmp),y
	cmp #$FB
	bcs SndVibControl
	cmp #$10
	bcc @L8402
	lsr a
	lsr a
	lsr a
	lsr a
	sta snd_ch_vib_hold,x
@L8402:  ; (not seen executing; reached by static analysis)
	inc snd_ch_vib_pos,x
	lda (snd_tmp),y
	and #$0F
	sta snd_tmp
	cmp #$08
	bcs @L8416
	jsr SndVibScale
	jsr SndVibAddPeriod
	rts
@L8416:  ; (not seen executing; reached by static analysis)
	lda #$10
	sec
	sbc snd_tmp
	sta snd_tmp
	jsr SndVibScale
	jsr SndVibSubPeriod
	rts
; snd_tmp *= snd_ch_vib_depth (repeated add)
SndVibScale:  ; (not seen executing; reached by static analysis)
	lda snd_ch_vib_depth,x
	tax
	lda snd_tmp
@L842A:  ; (not seen executing; reached by static analysis)
	dex
	beq @L8433
	clc
	adc snd_tmp
	jmp @L842A
@L8433:  ; (not seen executing; reached by static analysis)
	ldx snd_cur_channel
	sta snd_tmp
	rts
; snd_period = base period + snd_tmp
SndVibAddPeriod:  ; (not seen executing; reached by static analysis)
	clc
	adc snd_ch_period_lo,x
	sta snd_period
	bcc @L8449
	lda snd_ch_period_hi,x
	sta snd_period_hi
	inc snd_period_hi
	rts
@L8449:  ; (not seen executing; reached by static analysis)
	lda snd_ch_period_hi,x
	sta snd_period_hi
	rts
; snd_period = base period - snd_tmp
SndVibSubPeriod:  ; (not seen executing; reached by static analysis)
	lda snd_ch_period_lo,x
	sec
	sbc snd_tmp
	bcs @L8461
	sta snd_period
	lda snd_ch_period_hi,x
	sta snd_period_hi
	dec snd_period_hi
	rts
@L8461:  ; (not seen executing; reached by static analysis)
	sta snd_period
	lda snd_ch_period_hi,x
	sta snd_period_hi
	rts
; vibrato byte >= $FB: loop start / repeat / end
SndVibControl:  ; (not seen executing; reached by static analysis)
	cmp #$FE
	beq @L847B
	bcs @L84A0
	inc snd_ch_vib_pos,x
	lda snd_ch_vib_pos,x
	sta snd_ch_vib_loop_pos,x
	jmp SndVibratoStep
@L847B:  ; (not seen executing; reached by static analysis)
	iny
	inc snd_ch_vib_loop_count,x
	lda (snd_tmp),y
	cmp snd_ch_vib_loop_count,x
	bne @L8497
	lda #$00
	sta snd_ch_vib_loop_count,x
	sta snd_ch_vib_loop_pos,x
	inc snd_ch_vib_pos,x
	inc snd_ch_vib_pos,x
	jmp SndVibratoStep
@L8497:  ; (not seen executing; reached by static analysis)
	lda snd_ch_vib_loop_pos,x
	sta snd_ch_vib_pos,x
	jmp SndVibratoStep
@L84A0:  ; (not seen executing; reached by static analysis)
	lda #$FF
	sta snd_ch_vib_hold,x
	rts
; read events until one takes time; raw or music format by flags bit0
SndParseEvent:
	lsr a
	bcc SndParseMusic
	jmp SndParseRaw
; music format: note/rest/$Dn/$En/$Fn
SndParseMusic:
	lda snd_cur_channel
	cmp #$03
	beq SndParseDrum
	lda (snd_data_ptr),y
	and #$F0
	cmp #$C0
	bcs @L84BE
	jmp SndNote
@L84BE:
	and #$30
	lsr a
	lsr a
	lsr a
	tax
	lda SndCmdGroupTable,x
	sta snd_tmp
	inx
	lda SndCmdGroupTable,x
	sta snd_tmp_hi
	ldx snd_cur_channel
	lda (snd_data_ptr),y
	and #$0F
	jmp (snd_tmp)
; drum-track format (channel 3)
SndParseDrum:  ; (not seen executing; reached by static analysis)
	lda (snd_data_ptr),y
	and #$F0
	cmp #$F0
	bne @L84EF
	lda (snd_data_ptr),y
	and #$0F
	cmp #$0B
	bcs @L84EC
	jmp SndSetDuration
@L84EC:  ; (not seen executing; reached by static analysis)
	jmp SndCmdFlow
@L84EF:  ; (not seen executing; reached by static analysis)
	cmp #$E0
	beq SndCmdDrumKit
	cmp #$D0
	beq @L84FA
	jmp SndSetDuration
@L84FA:  ; (not seen executing; reached by static analysis)
	lda (snd_data_ptr),y
	and #$0F
	sta snd_ch_unit,x
	lda snd_ch_flags,x
	and #$7F
	sta snd_ch_flags,x
	iny
	jmp SndParseDrum
; drum n -> SFX 1-5 on the noise channel or a DMC sample
SndPlayDrum:  ; (not seen executing; reached by static analysis)
	lda (snd_data_ptr),y
	lsr a
	lsr a
	lsr a
	lsr a
	cmp #$0F
	bne @L851D
	lda #$0F
	sta SND_CHN
	rts
@L851D:  ; (not seen executing; reached by static analysis)
	cmp #$0C
	bne @L8522
	rts
@L8522:  ; (not seen executing; reached by static analysis)
	tax
	lda snd_drumtrk_flags
	bmi SndPlayDrumDmc
	lda SndDrumMap,x
	ldx snd_cur_channel
	cmp #$37
	bcs SndPlayDmc
	jmp SndDrumSfx
; drum track $En: choose DMC kit
SndCmdDrumKit:  ; (not seen executing; reached by static analysis)
	lda snd_ch_flags,x
	ora #$80
	sta snd_ch_flags,x
	lda (snd_data_ptr),y
	and #$0F
	cmp #$04
	bne @L854E
	lda #$03
	sta snd_dmc_kit
@L854A:  ; (not seen executing; reached by static analysis)
	iny
	jmp SndParseDrum
@L854E:  ; (not seen executing; reached by static analysis)
	cmp #$03
	bne @L8557
	lda #$0F
	sta snd_dmc_kit
@L8557:  ; (not seen executing; reached by static analysis)
	bne @L854A
	lda #$1B
	sta snd_dmc_kit
	bne @L854A
; drum track in kit mode: DMC entry = drum + snd_dmc_kit
SndPlayDrumDmc:  ; (not seen executing; reached by static analysis)
	txa
	clc
	adc snd_dmc_kit
	bne SndPlayDmcEntry
; A = sound id >= $37: DMC entry id-$35
SndPlayDmc:  ; (not seen executing; reached by static analysis)
	sec
	sbc #$35
	sta snd_cur_sound
	lda snd_cur_sound
; A = DMC table entry: program $4010-$4013 and start
SndPlayDmcEntry:  ; (not seen executing; reached by static analysis)
	asl a
	asl a
	tax
	lda #$0F
	sta SND_CHN
	lda SndDmcTable,x
	sta DMC_FREQ
	lda SndDmcTableDac,x
	sta DMC_RAW
	lda SndDmcTableAddr,x
	sta DMC_START
	lda SndDmcTableLen,x
	sta DMC_LEN
	lda #$1F
	sta SND_CHN
	ldx #$03
	rts
; raw (SFX) format: $0n header, VH LL frames
SndParseRaw:
	lda (snd_data_ptr),y
	cmp #$E6
	bcs @L85A1
	jmp @L85B6
@L85A1:
	cmp #$F0
	bcc @L85B2
	and #$0F
	cmp #$0B
	bcc @L85AE
	jmp SndCmdFlow
@L85AE:
	lda (snd_data_ptr),y
	bne @L85B6
@L85B2:  ; (not seen executing; reached by static analysis)
	cpx #$05
	beq @L85B6
@L85B6:
	and #$F0
	cmp #$00
	bne SndRawFrame
	lda (snd_data_ptr),y
	and #$0F
	bne @L85C5
	jmp SndRawFrame
@L85C5:
	sta snd_ch_unit,x
	lda snd_ch_flags,x
	and #$F9
	sta snd_ch_flags,x
	iny
	lda (snd_data_ptr),y
	cpx #$02
	beq @L861D
	cpx #$05
	bne @L85E3
	lda #$30
	sta snd_ch_ctrl,x
	jmp @L8627
@L85E3:
	sta snd_ch_ctrl,x
	iny
	lda (snd_data_ptr),y
	cmp #$88
	beq @L8610
	lda snd_ch_flags,x
	ora #$80
	sta snd_ch_flags,x
	lda (snd_data_ptr),y
@L85F7:
	cpx #$04
	bne @L85FE
	sta snd_sfx_sweep
@L85FE:
	jsr SndApuGate
	bcs @L8609
	sta SQ1_SWEEP,x
	jsr SndApuDelay
@L8609:
	ldx snd_cur_channel
	iny
@L860D:
	jmp SndParseRaw
@L8610:  ; (not seen executing; reached by static analysis)
	lda snd_ch_flags,x
	and #$7F
	sta snd_ch_flags,x
	lda #$7F
	jmp @L85F7
@L861D:  ; (not seen executing; reached by static analysis)
	sta TRI_LINEAR
	jsr SndApuDelay
	iny
	jmp SndParseRaw
@L8627:  ; (not seen executing; reached by static analysis)
	cmp #$00
	bne @L860D
	iny
	jmp SndParseRaw
; raw format: one VH LL (pulse) / VP (noise) step -> volume and period
SndRawFrame:
	cpx #$05
	bne @L863A
	lda (snd_data_ptr),y
	cmp #$10
	bne @L863A
	iny
@L863A:
	lda snd_ch_unit,x
	sta snd_ch_timer,x
	lda (snd_data_ptr),y
	cpx #$02
	beq @L8669
	lsr a
	lsr a
	lsr a
	lsr a
	sta snd_ch_volume,x
	cpx #$05
	beq @L865B
	lda snd_ch_ctrl,x
	and #$10
	beq @L8685
	lda snd_ch_volume,x
@L865B:
	ora snd_ch_ctrl,x
@L865E:
	jsr SndApuGate
	bcs @L8669
	sta SQ1_VOL,x
	jsr SndApuDelay
@L8669:
	ldx snd_cur_channel
	lda (snd_data_ptr),y
	and #$0F
	cpx #$05
	beq @L867D
	sta snd_period_hi
	lda (snd_data_ptr),y
	beq @L867D
	iny
	lda (snd_data_ptr),y
@L867D:
	sta snd_period
	jsr SndWritePeriod
	jmp SndSavePtr
@L8685:
	lda snd_ch_ctrl,x
	jmp @L865E
SndTriNote:
	lda (snd_data_ptr),y
	and #$0F
	tax
	inx
	lda #$00
	sta snd_tri_timer
	lda snd_tri_param
	sta snd_tmp
	beq @L86B4
	cmp #$80
	bcs @L86CB
	inc snd_tmp
	lda snd_tmp
@L86A5:
	dex
	beq @L86B0
	clc
	adc snd_tmp
	bcs @L86B4
	jmp @L86A5
@L86B0:
	cmp #$80
	bcc @L86B6
@L86B4:  ; (not seen executing; reached by static analysis)
	lda #$90
@L86B6:
	sta TRI_LINEAR
	jsr SndApuDelay
	sta snd_tri_linear
	ldx snd_cur_channel
	lda snd_ch_fx,x
	bpl @L86C8
	rts
@L86C8:
	jmp SndNotePitch
@L86CB:  ; (not seen executing; reached by static analysis)
	sec
	sbc #$80
	jmp @L86B6
; note with envelope bit 7: start the linear decay instead of a table
SndNoteLinearEnv:  ; (not seen executing; reached by static analysis)
	lda #$01
	sta snd_ch_env_timer,x
	lda snd_ch_volume,x
	jsr SndSetEnvLevel
	lda snd_ch_envelope,x
	and #$0F
	sta snd_ch_env_pos,x
	lda snd_ch_flags,x
	and #$BB
	ora #$02
	sta snd_ch_flags,x
	lda snd_ch_fx,x
	and #$DF
	sta snd_ch_fx,x
	jmp SndNotePitch
; clear snd_ch_fx bit 5, set it again if release-mode bit 0
SndResetVolumeMode:
	lda snd_ch_fx,x
	and #$DF
	sta snd_ch_fx,x
	lda snd_ch_release_mode,x
	lsr a
	bcc @L870F
	lda snd_ch_fx,x
	ora #$20
	sta snd_ch_fx,x
@L870F:
	rts
; negative transpose: index into SndPeriodTableLow
SndNoteTransposeDown:  ; (not seen executing; reached by static analysis)
	and #$7F
	sta snd_tmp2
	txa
	sec
	sbc snd_tmp2
	bcs SndNoteIndex
	sec
	sbc #$E8
	tax
	lda SndPeriodTableLow,x
	sta snd_period
	inx
	lda SndPeriodTableLow,x
	sta snd_period_hi
	jmp SndNoteOctaveShift
; music note $00-$BF
SndNote:
	jsr SndSetDuration
	cpx #$02
	bne @L8736
	jmp SndTriNote
@L8736:
	jsr SndResetVolumeMode
	lda snd_ch_envelope,x
	bmi SndNoteLinearEnv
	lda #$00
	sta snd_ch_decay,x
	sta snd_ch_env_pos,x
	sta snd_ch_env_loop_pos,x
	sta snd_ch_env_loop_count,x
	sta snd_ch_env_timer,x
	inc snd_ch_env_timer,x
	sty snd_tmp2
	jsr SndEnvStep
	ldy snd_tmp2
	lda snd_ch_flags,x
	and #$B9
	sta snd_ch_flags,x
	lda snd_ch_fx,x
	and #$DF
	sta snd_ch_fx,x
; note + transpose -> period table, shifted by octave
SndNotePitch:
	lda (snd_data_ptr),y
	and #$F0
	lsr a
	lsr a
	lsr a
	tax
	tya
	pha
	ldy snd_cur_channel
	lda snd_ch_transpose,y
	beq SndNoteLookup
	bmi SndNoteTransposeDown
	txa
	clc
	adc snd_ch_transpose,y
; X = period-table index (after transpose)
SndNoteIndex:
	tax
; period = SndPeriodTable[X]
SndNoteLookup:
	lda SndPeriodTable,x
	sta snd_period
	inx
	lda SndPeriodTable,x
	sta snd_period_hi
; shift the period right by 5 - octave, store as the base period
SndNoteOctaveShift:
	pla
	tay
	ldx snd_cur_channel
	lda snd_ch_octave,x
	tax
@L8797:
	cpx #$05
	beq @L87A2
	lsr snd_period_hi
	ror snd_period
	inx
	bne @L8797
@L87A2:
	ldx snd_cur_channel
	lda snd_period
	sta snd_ch_period_lo,x
	lda snd_period_hi
	sta snd_ch_period_hi,x
	cpx #$02
	beq @L87CE
	lda snd_ch_echo,x
	bmi @L87BB
	jsr SndEchoPush
@L87BB:
	lda snd_ch_fx,x
	and #$10
	beq @L87CE
	lda snd_ch_vib_delay,x
	bne @L87CE
	tya
	pha
	jsr SndVibratoStep
	pla
	tay
@L87CE:
	jsr SndWritePeriod
	jmp SndSavePtr
; write $4002/$4003 (high byte only when it changed)
SndWritePeriod:
	cpx #$05
	beq SndWritePeriodForce
	jsr SndApplyDetune
	cpx #$02
	beq SndWritePeriodForce
	lda snd_ch_fx,x
	and #$10
	beq @L87EE
	lda snd_ch_vib_hold,x
	cmp #$FF
	bne @L87EE
	rts
@L87EE:
	lda snd_period_hi
	cmp snd_ch_last_hi,x
	bne SndWritePeriodHiA
	lda snd_ch_flags,x
	and #$81
	cmp #$81
	beq SndWritePeriodForce
	lda snd_ch_ctrl,x
	and #$10
	bne SndWritePeriodLo
; write the period high byte (and low) unconditionally
SndWritePeriodForce:
	lda snd_period_hi
; A = period high byte: remember it and write $4003+x
SndWritePeriodHiA:
	sta snd_ch_last_hi,x
	ora #$08
	jsr SndApuGate
	bcs SndWritePeriodLo
	sta SQ1_HI,x
	jsr SndApuDelay
; write the period low byte ($4002+x)
SndWritePeriodLo:
	lda snd_period
	ldx snd_cur_channel
	cpx #$02
	bcs @L8823
	sta snd_ch_last_lo,x
@L8823:
	jsr SndApuGate
	bcs @L882E
	sta SQ1_LO,x
	jsr SndApuDelay
@L882E:
	ldx snd_cur_channel
	rts
SndEchoPush:  ; (not seen executing; reached by static analysis)
	sty snd_tmp
	lda snd_ch_echo_pos,x
	cpx #$01
	bne @L883D
	ora #$04
@L883D:  ; (not seen executing; reached by static analysis)
	tay
	lda snd_period_hi
	sta snd_echo_hi,y
	lda snd_period
	sta snd_echo_lo,y
	lda snd_ch_echo,x
	and #$40
	beq @L886A
	lda snd_ch_echo,x
	and #$BF
	sta snd_ch_echo,x
	lda #$03
	sta snd_tmp2
@L885B:  ; (not seen executing; reached by static analysis)
	iny
	lda snd_period_hi
	sta snd_echo_hi,y
	lda snd_period
	sta snd_echo_lo,y
	dec snd_tmp2
	bne @L885B
@L886A:  ; (not seen executing; reached by static analysis)
	ldy snd_tmp
	inc snd_ch_echo_pos,x
	lda snd_ch_echo_pos,x
	and #$03
	sta snd_ch_echo_pos,x
	rts
SndApplyDetune:
	lda snd_ch_detune,x
	sta snd_tmp
	beq @L8890
	bpl @L8891
	and #$7F
	sta snd_tmp
	lda snd_period
	clc
	adc snd_tmp
	sta snd_period
	bcc @L8890
	inc snd_period_hi
@L8890:
	rts
@L8891:  ; (not seen executing; reached by static analysis)
	lda snd_period
	sec
	sbc snd_tmp
	sta snd_period
	bcs @L889C
	dec snd_period_hi
@L889C:  ; (not seen executing; reached by static analysis)
	rts
; drum track: save pointer, then SndPlayDrum
SndDrumDuration:  ; (not seen executing; reached by static analysis)
	jsr SndSavePtr
	dey
	jmp SndPlayDrum
; timer = unit * (low nibble + 1)
SndSetDuration:
	lda (snd_data_ptr),y
	and #$0F
; A = length nibble: timer = unit * (A+1), vibrato/release reset
SndSetDurationA:
	sta snd_tmp
	beq @L88B9
	lda snd_ch_unit,x
@L88AF:
	clc
	adc snd_ch_unit,x
	dec snd_tmp
	bne @L88AF
	beq @L88BC
@L88B9:  ; (not seen executing; reached by static analysis)
	lda snd_ch_unit,x
@L88BC:
	sta snd_ch_timer,x
	cpx #$02
	bcs @L88DE
	lda snd_ch_fx,x
	and #$10
	beq @L88DE
	lda snd_ch_vib_delay,x
	sta snd_ch_vib_hold,x
	inc snd_ch_vib_hold,x
	lda #$00
	sta snd_ch_vib_pos,x
	sta snd_ch_vib_loop_count,x
	sta snd_ch_vib_loop_pos,x
@L88DE:
	cpx #$02
	beq @L88F4
	cpx #$03
	beq SndDrumDuration
	lda snd_ch_release_frac,x
	jsr SndCalcRelease
	sta snd_ch_release_at,x
	lda #$01
	sta snd_ch_decay_timer,x
@L88F4:
	rts
SndCalcRelease:
	and #$0F
	sta snd_tmp
	lda #$00
	sta snd_tmp2
	sta snd_tmp2_hi
@L88FF:
	dec snd_tmp
	bmi @L8911
	clc
	lda snd_ch_timer,x
	adc snd_tmp2
	sta snd_tmp2
	bcc @L88FF
	inc snd_tmp2_hi
	bne @L88FF
@L8911:
	asl a
	rol snd_tmp2_hi
	asl a
	rol snd_tmp2_hi
	asl a
	rol snd_tmp2_hi
	asl a
	rol snd_tmp2_hi
	lda snd_tmp2_hi
	rts
; X channel -> X register offset; carry set = pulse-1 music muted by SFX
SndApuGate:
	pha
	cpx #$00
	beq @L892C
@L8925:
	clc
@L8926:
	lda SndChannelRegOffset,x
	tax
	pla
	rts
@L892C:
	lda snd_sfx_pulse_sound
	beq @L8925
	sec
	bne @L8926
; $Cn
SndCmdRest:
	jsr SndSetDurationA
	lda #$00
	cpx #$02
	bne @L8943
	jsr SndEndTriangle
	jmp @L8950
@L8943:
	lda #$30
	jsr SndApuGate
	bcs @L8950
	sta SQ1_VOL,x
	jsr SndApuDelay
@L8950:
	ldx snd_cur_channel
	lda snd_ch_flags,x
	ora #$40
	sta snd_ch_flags,x
	jmp SndSavePtr
; $Dn: unit, ctrl/volume, envelope, release
SndCmdInstrument:
	sta snd_ch_unit,x
	iny
	lda (snd_data_ptr),y
	cpx #$02
	beq SndInstrumentTriangle
	and #$F0
	sta snd_ch_ctrl,x
	lda (snd_data_ptr),y
	and #$0F
	sta snd_ch_volume,x
	iny
	lda (snd_data_ptr),y
	and #$40
	bne @L8980
	lda (snd_data_ptr),y
	jmp @L898C
@L8980:  ; (not seen executing; reached by static analysis)
	lda snd_ch_fx,x
	ora #$80
	sta snd_ch_fx,x
	lda (snd_data_ptr),y
	and #$BF
@L898C:
	sta snd_ch_envelope,x
	bpl @L8995
	lda #$00
	beq @L8998
@L8995:
	lda snd_ch_volume,x
@L8998:
	sta snd_ch_atten,x
	iny
; read the release byte (shared by $Dn and $E8)
SndParseRelease:
	lda (snd_data_ptr),y
	and #$0F
	sta snd_ch_release_frac,x
	lda (snd_data_ptr),y
	lsr a
	lsr a
	lsr a
	lsr a
	sta snd_ch_decay_rate,x
	lda snd_ch_decay_rate,x
	bne @L89B6
	lda #$01
	sta snd_ch_decay_rate,x
@L89B6:
	sta snd_ch_decay_timer,x
	iny
	jmp SndParseMusic
; $Dn on the triangle: aa -> snd_tri_param
SndInstrumentTriangle:
	sta snd_tri_param
	iny
	jmp SndParseMusic
; $En: octave (n<6) or extended command via SndExtCmdTable
SndCmdExt:
	sta snd_tmp
	lda snd_ch_fx,x
	and #$7F
	sta snd_ch_fx,x
	lda snd_tmp
	cmp #$06
	bcs @L89DB
	sta snd_ch_octave,x
	iny
	jmp SndParseMusic
@L89DB:
	and #$0F
	sec
	sbc #$06
	asl a
	tax
	lda SndExtCmdTable,x
	sta snd_tmp
	inx
	lda SndExtCmdTable,x
	sta snd_tmp_hi
	ldx snd_cur_channel
	jmp (snd_tmp)
; $E6-$EF handlers
SndExtCmdTable:
	.word SndCmdSetUnit
	.word SndCmdSetEnvelope
	.word SndCmdSetRelease
	.word SndCmdDuty
	.word SndCmdTranspose
	.word SndCmdVibrato
	.word SndCmdEcho
	.word SndCmdDetune
	.word SndCmdSpeed
	.word SndCmdDetune
; $E6 xx
SndCmdSetUnit:  ; (not seen executing; reached by static analysis)
	iny
	lda (snd_data_ptr),y
	sta snd_ch_unit,x
	lda snd_ch_fx,x
	bpl @L8A1A
	lda snd_ch_unit,x
	and #$0F
	sta snd_ch_unit,x
@L8A1A:  ; (not seen executing; reached by static analysis)
	iny
	jmp SndParseMusic
; $E7 xx
SndCmdSetEnvelope:  ; (not seen executing; reached by static analysis)
	iny
	lda (snd_data_ptr),y
	sta snd_ch_envelope,x
	lda snd_ch_fx,x
	and #$7F
	sta snd_ch_fx,x
	iny
	jmp SndParseMusic
; $E8 xx
SndCmdSetRelease:  ; (not seen executing; reached by static analysis)
	iny
	jmp SndParseRelease
; $E9 xx
SndCmdDuty:
	iny
	lda (snd_data_ptr),y
	beq @L8A4E
	and #$0F
	beq @L8A5E
	lda (snd_data_ptr),y
	sta snd_ch_release_mode,x
	lda snd_ch_fx,x
	ora #$20
	sta snd_ch_fx,x
@L8A4A:
	iny
	jmp SndParseMusic
@L8A4E:  ; (not seen executing; reached by static analysis)
	lda snd_ch_fx,x
	and #$DF
	sta snd_ch_fx,x
	lda #$00
	sta snd_ch_release_mode,x
	jmp @L8A4A
@L8A5E:
	lda (snd_data_ptr),y
	sta snd_ch_ctrl,x
	jmp @L8A4A
; $EA xx
SndCmdTranspose:
	iny
	lda (snd_data_ptr),y
	bmi @L8A73
	asl a
@L8A6C:
	sta snd_ch_transpose,x
	iny
	jmp SndParseMusic
@L8A73:  ; (not seen executing; reached by static analysis)
	asl a
	ora #$80
	jmp @L8A6C
; $EB tt dd
SndCmdVibrato:  ; (not seen executing; reached by static analysis)
	iny
	lda (snd_data_ptr),y
	beq @L8ABD
	sec
	sbc #$50
	sta snd_ch_vib_table,x
	lda snd_ch_fx,x
	ora #$10
	sta snd_ch_fx,x
	iny
	lda (snd_data_ptr),y
	and #$F0
	lsr a
	lsr a
	lsr a
	lsr a
	cmp #$00
	beq @L8AAF
	sta snd_tmp
	dec snd_tmp
	beq @L8AAC
	lda snd_ch_unit,x
	clc
@L8AA3:  ; (not seen executing; reached by static analysis)
	adc snd_ch_unit,x
	dec snd_tmp
	bne @L8AA3
	beq @L8AAF
@L8AAC:  ; (not seen executing; reached by static analysis)
	lda snd_ch_unit,x
@L8AAF:  ; (not seen executing; reached by static analysis)
	sta snd_ch_vib_delay,x
	lda (snd_data_ptr),y
	and #$0F
	sta snd_ch_vib_depth,x
	iny
	jmp SndParseMusic
@L8ABD:  ; (not seen executing; reached by static analysis)
	lda snd_ch_fx,x
	and #$EF
	sta snd_ch_fx,x
	iny
	jmp SndParseMusic
; $EC xx
SndCmdEcho:  ; (not seen executing; reached by static analysis)
	iny
	lda snd_ch_fx,x
	bpl @L8AD7
	lda (snd_data_ptr),y
	and #$0F
	beq @L8AF2
	bne @L8ADB
@L8AD7:  ; (not seen executing; reached by static analysis)
	lda (snd_data_ptr),y
	beq @L8AF2
@L8ADB:  ; (not seen executing; reached by static analysis)
	cmp #$04
	bcc @L8AE4
	sec
	sbc #$03
	ora #$10
@L8AE4:  ; (not seen executing; reached by static analysis)
	ora #$40
	sta snd_ch_echo,x
	lda #$00
	sta snd_ch_echo_pos,x
@L8AEE:  ; (not seen executing; reached by static analysis)
	iny
	jmp SndParseMusic
@L8AF2:  ; (not seen executing; reached by static analysis)
	lda #$80
	sta snd_ch_echo,x
	bne @L8AEE
; $ED xx / $EF xx
SndCmdDetune:  ; (not seen executing; reached by static analysis)
	iny
	lda (snd_data_ptr),y
	sta snd_ch_detune,x
	lda snd_ch_flags,x
	iny
	jmp SndParseMusic
; $EE xx (speed divider, has no effect: its reader is dead code)
SndCmdSpeed:  ; (not seen executing; reached by static analysis)
	iny
	lda (snd_data_ptr),y
	sta snd_speed_div
	lda #$00
	sta snd_speed_count
	iny
	jmp SndParseMusic
; $FE nn: continue at the saved loop address
SndLoopBack:  ; (not seen executing; reached by static analysis)
	lda snd_ch_loop_lo,x
	sta snd_ch_ptr_lo,x
	lda snd_ch_loop_hi,x
	sta snd_ch_ptr_hi,x
	jmp SndJumpToChannelPtr
; $FE nn (nn=$FF: $FE $FF lo hi = jump)
SndCmdLoop:
	iny
	lda (snd_data_ptr),y
	cmp #$FF
	bne SndLoopCount
	iny
	lda (snd_data_ptr),y
	sta snd_ch_ptr_lo,x
	sta snd_tmp
	iny
	lda (snd_data_ptr),y
	sta snd_ch_ptr_hi,x
	sta snd_data_ptr_hi
	lda snd_tmp
	sta snd_data_ptr
	ldy #$00
; after a jump/loop: parse in the channel's format
SndContinueParse:
	lda snd_ch_flags,x
	lsr a
	bcs @L8B4A
	jmp SndParseMusic
@L8B4A:  ; (not seen executing; reached by static analysis)
	jmp SndParseRaw
; $FE nn: count the pass, loop back or fall through
SndLoopCount:  ; (not seen executing; reached by static analysis)
	inc snd_ch_loop_count,x
	cmp snd_ch_loop_count,x
	beq SndLoopDone
	bcs SndLoopBack
; reload snd_data_ptr from the channel pointer and keep parsing
SndJumpToChannelPtr:  ; (not seen executing; reached by static analysis)
	ldy #$00
	lda snd_ch_ptr_lo,x
	sta snd_data_ptr
	lda snd_ch_ptr_hi,x
	sta snd_data_ptr_hi
	bne SndContinueParse
; $FE nn: last pass, continue after the command
SndLoopDone:  ; (not seen executing; reached by static analysis)
	lda #$00
	sta snd_ch_loop_count,x
	lda snd_ch_flags,x
	and #$F7
	sta snd_ch_flags,x
	iny
	tya
	clc
	adc snd_data_ptr
	sta snd_data_ptr
	lda #$00
	tay
	adc snd_data_ptr_hi
	sta snd_data_ptr_hi
	lda snd_ch_flags,x
	lsr a
	bcs @L8B89
	jmp SndParseMusic
@L8B89:  ; (not seen executing; reached by static analysis)
	lda snd_ch_flags,x
	and #$FB
	sta snd_ch_flags,x
	jmp SndParseRaw
; $Fn dispatcher: $F0-$FA attenuation, $FB-$FF flow control
SndCmdFlow:
	cmp #$0E
	beq SndCmdLoop
	bcc @L8B9D
	jmp SndCmdEnd
@L8B9D:  ; (not seen executing; reached by static analysis)
	cmp #$0D
	beq SndCmdCall
	cmp #$0C
	beq SndCmdClearCall
	cmp #$0B
	beq SndCmdLoopStart
	lda (snd_data_ptr),y
	and #$0F
	sta snd_ch_atten,x
	iny
	jmp SndParseMusic
; $FB
SndCmdLoopStart:  ; (not seen executing; reached by static analysis)
	iny
	tya
	clc
	adc snd_data_ptr
	sta snd_ch_loop_lo,x
	lda #$00
	adc snd_data_ptr_hi
	sta snd_ch_loop_hi,x
	lda snd_ch_flags,x
	ora #$08
	sta snd_ch_flags,x
	jmp SndParseEvent
; $FC
SndCmdClearCall:  ; (not seen executing; reached by static analysis)
	iny
	lda snd_ch_flags,x
	and #$DF
	sta snd_ch_flags,x
	jmp SndParseEvent
; $FD lo hi = call, $FD inside a call = return
SndCmdCall:  ; (not seen executing; reached by static analysis)
	lda snd_ch_flags,x
	and #$20
	beq @L8BE4
	jmp SndCmdReturn
@L8BE4:  ; (not seen executing; reached by static analysis)
	jsr SndReadCallTarget
	iny
	tya
	clc
	adc snd_data_ptr
	sta snd_ch_ret_lo,x
	lda #$00
	tay
	adc snd_data_ptr_hi
	sta snd_ch_ret_hi,x
	lda snd_ch_flags,x
	ora #$20
	sta snd_ch_flags,x
	jmp SndJumpToChannelPtr
; $FD inside a call: return to snd_ch_ret
SndCmdReturn:  ; (not seen executing; reached by static analysis)
	lda snd_ch_ret_lo,x
	sta snd_data_ptr
	lda snd_ch_ret_hi,x
	sta snd_data_ptr_hi
	lda snd_ch_flags,x
	and #$DF
	sta snd_ch_flags,x
	ldy #$00
	jmp SndParseEvent
; $FF: free the channel, run its SndEndHandlers entry
SndCmdEnd:
	lda snd_ch_sound,x
	sta snd_tmp2
	lda #$00
	sta snd_ch_sound,x
	txa
	asl a
	tax
	lda SndEndHandlers,x
	sta snd_tmp
	inx
	lda SndEndHandlers,x
	sta snd_tmp_hi
	ldx snd_cur_channel
	jmp (snd_tmp)
SndEndMute:  ; (not seen executing; reached by static analysis)
	lda #$30
	jsr SndApuGate
	bcs @L8C44
	sta SQ1_VOL,x
	jsr SndApuDelay
@L8C44:  ; (not seen executing; reached by static analysis)
	ldx snd_cur_channel
	rts
SndEndTriangle:
	lda #$0B
	sta SND_CHN
	lda #$00
	sta TRI_LINEAR
	lda #$0F
	sta SND_CHN
	rts
; pulse SFX finished: give pulse 1 back to the music
SndEndSfxPulse:
	ldx snd_cur_regofs
	lda #$30
	sta SQ1_VOL,x
	jsr SndApuDelay
	lda #$7F
	sta SQ1_SWEEP,x
	jsr SndApuDelay
	lda snd_sfx_pulse_flags
	and #$F9
	sta snd_sfx_pulse_flags
	stx snd_unused_58a
	lda snd_ch_sound,x
	beq @L8C81
	ldy snd_cur_regofs
	jsr SndRestorePulse1
@L8C81:
	ldx snd_cur_channel
	rts
SndEndNoise:  ; (not seen executing; reached by static analysis)
	lda #$30
	sta NOISE_VOL
	jsr SndApuDelay
	rts
SndSavePtr:
	iny
	tya
	clc
	adc snd_data_ptr
	sta snd_ch_ptr_lo,x
	lda #$00
	adc snd_data_ptr_hi
	sta snd_ch_ptr_hi,x
	rts
; channel pointer = operand word (used by $FD call)
SndReadCallTarget:  ; (not seen executing; reached by static analysis)
	iny
	lda (snd_data_ptr),y
	sta snd_ch_ptr_lo,x
	iny
	lda (snd_data_ptr),y
	sta snd_ch_ptr_hi,x
	rts
; 10 NOPs after every APU write
SndApuDelay:
	nop
	nop
	nop
	nop
	nop
	nop
	nop
	nop
	nop
	nop
	rts
; NMI entry: handle sound_request, then SndUpdateChannels
SoundUpdate:
	lda sound_request
	cmp #$FF
	beq @L8CC9
	cmp #$FE
	beq @L8CCD
	jsr SndStartRequest
	lda #$FF
	sta sound_request
@L8CC9:
	jsr SndUpdateChannels
	rts
@L8CCD:
	lda #$00
	sta snd_ch_sound
	sta snd_pulse2_sound
	sta snd_tri_sound
	sta snd_drumtrk_sound
	sta snd_sfx_pulse_sound
	sta snd_sfx_noise_sound
	jsr SndSilenceApu
	jsr SndUpdateChannels
	lda #$FF
	sta sound_request
	rts
; sound_request -> SndRequestTable -> SndStart
SndStartRequest:
	ldy sound_request
	lda SndRequestTable,y
	jsr SndStart
	rts
SndDrumSfx:  ; (not seen executing; reached by static analysis)
	sta snd_drum_pending
	lda #$3D
	jsr SndStub
	lda snd_drum_pending
	jsr SndStart
	tay
	lda #$07
	rts
; leftover: returns A=7, Y=$31/$3D; result unused
SndStub:
	ldy #$31
	cmp #$32
	beq @L8D15
	cmp #$36
	beq @L8D15
	ldy #$3D
@L8D15:
	lda #$07
	rts
; ---- mixed: $8D18-$945B (1860 bytes) -- music, effects, envelopes, pitch/DMC tables (sound.md §4-§9)  [data/regions.txt]
; drum 0-B -> sound id (1-5 noise SFX, $37-$3B DMC)
SndDrumMap:
	.byte $01,$02,$03,$04,$05,$3A,$3A,$37,$38,$39,$3A,$3B
; channel -> APU register offset 0,4,8,C,0,C
SndChannelRegOffset:
	.byte $00,$04,$08,$0C,$00,$0C
SndEnvHandlers:
	.word SndEnvStep
	.word SndEnvLinear
	.word SndEnvSustain
	.word SndEnvRelease
SndEndHandlers:
	.word SndEndMute
	.word SndEndMute
	.word SndEndTriangle
	.word SndEndNoise
	.word SndEndSfxPulse
	.word SndEndMute
; $Cx,$Dx,$Ex,$Fx handlers
SndCmdGroupTable:
	.word SndCmdRest
	.word SndCmdInstrument
	.word SndCmdExt
	.word SndCmdFlow
; 12 NTSC periods C1-B1 (reached by downward transpose)
SndPeriodTableLow:
	.byte $5C,$0D,$9C,$0C,$E8,$0B,$3C,$0B,$9C,$0A,$02,$0A,$72,$09,$EC,$08
	.byte $6C,$08,$F2,$07,$80,$07,$14,$07
; 24 NTSC periods C2-B3 ($06AE..$01C5)
SndPeriodTable:
	.byte $AE,$06,$4E,$06,$F4,$05,$9E,$05,$4E,$05
	.byte $01,$05
	.byte $B9,$04
	.byte $76,$04,$36,$04,$F9,$03,$C0,$03
	.byte $8A,$03
	.byte $57,$03,$27,$03,$FA,$02,$CF,$02,$A7,$02
	.byte $81,$02,$5D,$02,$3B,$02,$1B,$02,$FD,$01,$E0,$01,$C5,$01
; headers of sounds 1-5 (noise hits, drum-track only)
SndHdrNoise:
	.byte $00,$05,$DC,$8F
; header of sound 2 (same stream as sound 1)
SndHdrNoise2:
	.byte $00,$05,$DC,$8F
; header of sound 3
SndHdrNoise3:
	.byte $00,$05,$E2,$8F
; header of sound 4
SndHdrNoise4:
	.byte $00,$05,$EF,$8F
; header of sound 5 (same stream as sound 4)
SndHdrNoise5:
	.byte $00,$05,$EF,$8F
; 49 pointers: envelopes $00-$28, vibrato shapes $29-$30
SndEnvTable:
	.byte $04,$8E,$0A,$8E,$10,$8E,$16,$8E,$1C,$8E,$23,$8E,$29,$8E,$2F,$8E
	.byte $35,$8E,$3C,$8E,$40,$8E,$46,$8E,$4C,$8E,$56,$8E,$5C,$8E,$62,$8E
	.byte $67,$8E,$6E,$8E,$75,$8E,$7B,$8E,$80,$8E,$86,$8E,$8D,$8E
	.byte $93,$8E
	.byte $9A,$8E,$A0,$8E,$A9,$8E,$AE,$8E,$B5,$8E,$BB,$8E,$C2,$8E,$C8,$8E
	.byte $CE,$8E,$D7,$8E,$DF,$8E,$E5,$8E,$EA,$8E,$F0,$8E,$F7,$8E,$FE,$8E
	.byte $04,$8F,$0B,$8F,$1A,$8F,$29,$8F,$38,$8F,$47,$8F,$4C,$8F,$4D,$8F
	.byte $5D,$8F
; envelope bytes; envelope $00 starts here
SndEnvData:
	.byte $14,$25,$34,$30,$11,$FF
; volume envelope $01
SndEnv01:
	.byte $16,$25,$34,$30,$11,$FF
; volume envelope $02
SndEnv02:
	.byte $15,$16,$15,$14,$13,$FF
; volume envelope $03
SndEnv03:
	.byte $14,$25,$34,$43,$52,$FF
; volume envelope $04
SndEnv04:
	.byte $18,$17,$16,$15,$14,$13,$FF
; volume envelope $05
SndEnv05:
	.byte $14,$25,$36,$35,$34,$FF
; volume envelope $06
SndEnv06:
	.byte $17,$28,$37,$30,$12,$FF
; volume envelope $07
SndEnv07:
	.byte $17,$16,$15,$14,$13,$FF
; volume envelope $08
SndEnv08:
	.byte $14,$15,$16,$15,$14,$13,$FF
; volume envelope $09
SndEnv09:
	.byte $16,$25,$34,$FF
; volume envelope $0A
SndEnv0A:
	.byte $16,$15,$34,$43,$52,$FF
; volume envelope $0B
SndEnv0B:
	.byte $14,$14,$34,$43,$52,$FF
; volume envelope $0C
SndEnv0C:
	.byte $17,$16,$25,$44,$63,$FB,$53,$52,$FE,$FF
; volume envelope $0D
SndEnv0D:
	.byte $16,$15,$34,$43,$52,$FF
; volume envelope $0E
SndEnv0E:
	.byte $1A,$24,$23,$12,$11,$FF
; volume envelope $0F
SndEnv0F:
	.byte $19,$25,$34,$43,$FF
; volume envelope $10
SndEnv10:
	.byte $1A,$16,$15,$44,$30,$11,$FF
; volume envelope $11
SndEnv11:
	.byte $1F,$17,$26,$35,$44,$53,$FF
; volume envelope $12
SndEnv12:
	.byte $16,$15,$24,$33,$43,$FF
; volume envelope $13
SndEnv13:
	.byte $17,$15,$14,$43,$FF
; volume envelope $14
SndEnv14:
	.byte $1B,$16,$25,$34,$43,$FF
; volume envelope $15
SndEnv15:
	.byte $1F,$18,$27,$36,$45,$54,$FF
; volume envelope $16
SndEnv16:
	.byte $19,$16,$25,$34,$43,$FF
; volume envelope $17 (the only one used: all music parts)
SndEnv17:
	.byte $1B,$17,$26,$35,$44,$53,$FF
; volume envelope $18
SndEnv18:
	.byte $16,$16,$15,$14,$13,$FF
; volume envelope $19
SndEnv19:
	.byte $1F,$19,$28,$37,$46,$55,$64,$73,$FF
; volume envelope $1A
SndEnv1A:
	.byte $18,$35,$24,$13,$FF
; volume envelope $1B
SndEnv1B:
	.byte $17,$16,$35,$34,$33,$12,$FF
; volume envelope $1C
SndEnv1C:
	.byte $15,$16,$15,$14,$13,$FF
; volume envelope $1D
SndEnv1D:
	.byte $1B,$17,$26,$35,$44,$53,$FF
; volume envelope $1E
SndEnv1E:
	.byte $1A,$18,$17,$16,$15,$FF
; volume envelope $1F
SndEnv1F:
	.byte $18,$16,$25,$34,$43,$FF
; volume envelope $20
SndEnv20:
	.byte $1F,$17,$26,$35,$44,$33,$20,$12,$FF
; volume envelope $21
SndEnv21:
	.byte $1B,$18,$26,$35,$44,$53,$62,$FF
; volume envelope $22
SndEnv22:
	.byte $16,$15,$24,$33,$42,$FF
; volume envelope $23
SndEnv23:
	.byte $14,$25,$34,$43,$FF
; volume envelope $24
SndEnv24:
	.byte $15,$27,$16,$15,$14,$FF
; volume envelope $25
SndEnv25:
	.byte $1D,$29,$28,$37,$46,$55,$FF
; volume envelope $26
SndEnv26:
	.byte $1C,$18,$17,$16,$15,$14,$FF
; volume envelope $27
SndEnv27:
	.byte $14,$16,$15,$14,$13,$FF
; volume envelope $28
SndEnv28:
	.byte $14,$14,$35,$44,$53,$42,$FF
; vibrato shape $29 (via $EB $79)
SndVib29:
	.byte $FB,$11,$12,$13,$12,$11,$10,$1F,$1E,$1D,$1E,$1F,$10,$FE,$FF
; vibrato shape $2A (via $EB $7A)
SndVib2A:
	.byte $FB,$11,$12,$23,$12,$11,$20,$1F,$1E,$2D,$1E,$1F,$10,$FE,$FF
; vibrato shape $2B (via $EB $7B)
SndVib2B:
	.byte $FB,$11,$12,$13,$12,$11,$10,$1F,$1E,$2D,$1E,$1F,$10,$FE,$FF
; vibrato shape $2C (via $EB $7C)
SndVib2C:
	.byte $FB,$11,$12,$13,$12,$11,$20,$1F,$1E,$1D,$1E,$1F,$20,$FE,$FF
; vibrato shape $2D (via $EB $7D)
SndVib2D:
	.byte $FB,$10,$17,$FE,$FF
; vibrato shape $2E (via $EB $7E)
SndVib2E:
	.byte $FF
; vibrato shape $2F (via $EB $7F)
SndVib2F:
	.byte $50,$FB,$11,$12,$13,$12,$11,$10,$1F,$1E,$1D,$1E,$1F,$10,$FE,$FF
; vibrato shape $30 (via $EB $80)
SndVib30:
	.byte $FB,$11,$12,$14,$12,$11,$10,$1F,$1E,$2D,$1E,$1F,$10,$FE,$FF
; 28 x (rate, DAC, address, length) - points into bank 14 code
SndDmcTable:
	.byte $0F
; byte 1 of each SndDmcTable entry -> $4011
SndDmcTableDac:
	.byte $00
; byte 2 -> $4012
SndDmcTableAddr:
	.byte $05
; byte 3 -> $4013
SndDmcTableLen:
	.byte $20,$0C,$00,$00,$14,$0D,$00,$00,$14,$0E,$00,$00,$14,$0F,$00,$00
	.byte $14,$0F,$00,$05,$20,$09,$00,$0D,$01,$0D,$00,$0E,$2C,$0D,$00,$0E
	.byte $2C,$0D,$00,$0E,$2C,$0D,$00,$0E,$2C,$0D,$00,$0E,$2C,$0D,$00,$0E
	.byte $2C,$0D,$00,$0E,$2C,$0D,$00,$0E,$2C,$0D,$00,$0E,$2C,$0D,$00,$0E
	.byte $2C,$0D,$00,$0E,$2C,$0D,$00,$19,$2C,$0D,$00,$24,$2C,$0D,$00,$2F
	.byte $2C,$0D,$00,$3A,$2C,$0D,$00,$3A,$2C,$0D,$00,$45,$2C,$0D,$00,$50
	.byte $2C,$0D,$00,$5B,$2C,$0D,$00,$66,$2C,$0D,$00,$71,$2C
; noise hits used by sounds 1-5
SndNoiseData:
	.byte $01,$45,$24,$21,$11,$FF
; noise stream of sound 3 (11 frames)
SndNoiseHit03:
	.byte $01,$A2,$A1,$71,$61,$51,$50,$51,$50,$51,$50,$41,$FF
; noise stream of sounds 4 and 5 (8 frames)
SndNoiseHit04:
	.byte $01,$EE,$86,$34,$33,$24,$13,$12,$12,$FF
; 48 bytes: request number -> sound id
SndRequestTable:
	.byte $28
	.byte $29,$2A,$2B,$2C,$2D,$2E,$2F,$30,$31,$32,$33,$34,$35,$36,$37
	.byte $06
	.byte $07
	.byte $08,$09
	.byte $0A,$0B
	.byte $0C,$0D
	.byte $0E,$0F,$10,$11,$12,$13,$14,$15,$16,$17,$18,$19,$1A,$1B,$1C,$1D
	.byte $1E,$1F,$20,$21,$22,$23,$24,$25
; sound id -> header (count-1, then channel, pointer per channel)
SndHeaderTable:
	.byte $00,$00,$8E,$8D,$92,$8D,$96,$8D,$9A,$8D,$9E,$8D
	.byte $A9,$92
	.byte $BE,$92
	.byte $C8,$92,$D6,$92
	.byte $EE,$92,$5C,$93
	.byte $D2,$93,$DC,$93
	.byte $E6,$93,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00
	.byte $7B,$90
; sound $28 header (the only music)
SndHdrMusic:
	.byte $02,$00,$85,$90,$01,$47,$91,$02,$FF,$91
SndMusicPulse1:
	.byte $E9,$30,$EA,$05,$D5,$B1,$17,$72,$E4,$71,$71,$E3,$01,$71,$E4,$71
	.byte $71,$E3,$21,$71,$E4,$71,$71,$71,$71,$E3,$51,$41,$21,$E2,$21,$E4
	.byte $91,$91,$E3,$21,$C1,$E4,$91,$91,$E3,$51,$C1,$E4,$91,$91,$E3,$51
	.byte $51,$41,$21,$01,$C1,$C1,$E5,$71,$C1,$81,$C1,$91,$C1,$A1,$C1,$71
	.byte $C1,$81,$C1,$91,$C1,$A1,$C1,$E4,$21,$C1,$31,$C1,$41,$C1,$51,$C1
	.byte $21,$C1,$31,$C1,$41,$C1,$51,$E3,$51,$C1,$21,$C1,$E4,$B1,$C1,$71
	.byte $C1,$E3,$71,$C1,$51,$C1,$21,$C1,$E4,$B1,$C1,$E3,$B1,$C1,$71,$C1
	.byte $51,$C1,$21,$C1,$03,$C3,$E2,$03,$C3,$C1,$E5,$71,$C1,$81,$C1,$91
	.byte $C1,$A1,$C1,$71,$C1,$81,$C1,$91,$C1,$A1,$C1,$E4,$21,$C1,$31,$C1
	.byte $41,$C1,$51,$C1,$21,$C1,$31,$C1,$41,$C1,$51,$E3,$51,$C1,$21,$C1
	.byte $E4,$B1,$C1,$71,$C1,$E3,$71,$C1,$51,$C1,$21,$C1,$E4,$B1,$C1,$E3
	.byte $B1,$C1,$71,$C1,$51,$C1,$21,$C1,$03,$C3,$E2,$03,$C3,$FE,$FF,$85
	.byte $90
	.byte $FD
SndMusicPulse2:
	.byte $EA,$05,$D5,$B1,$17,$72,$E4,$01,$71,$41,$71,$21,$71,$21,$71,$21
	.byte $71,$B1,$71,$21,$41,$51,$71,$21,$91,$51,$91,$21,$91,$51,$91,$21
	.byte $51,$91,$51,$41,$21,$01,$41,$01,$21,$01,$71,$01,$51,$01,$71,$01
	.byte $21,$01,$41,$01,$51,$01,$71,$21,$51,$21,$71,$21,$91,$21,$51,$21
	.byte $21,$21,$C1,$41,$C1,$51,$C1,$21,$71,$21,$71,$21,$71,$21,$71,$21
	.byte $51,$21,$51,$21,$51,$21,$51,$21,$21,$21,$21,$21,$21,$21,$21,$01
	.byte $21,$41,$71,$91,$E3,$01,$21,$41,$71,$C1,$71,$C1,$71,$C1,$71,$C1
	.byte $E2,$21,$C1,$21,$C1,$21,$C1,$21,$C1,$E3,$51,$C1,$51,$C1,$51,$C1
	.byte $51,$C1,$21,$C1,$21,$C1,$21,$C1,$21,$C1,$51,$21,$E4,$B1,$71,$E3
	.byte $51,$21,$E4,$B1,$71,$E3,$71,$51,$21,$E4,$B1,$E3,$71,$51,$21,$E4
	.byte $B1,$E3,$B1,$71,$51,$21,$B1,$71,$51,$21,$01,$41,$71,$41,$01,$41
	.byte $71,$E2,$01,$FE,$FF,$47,$91
	.byte $FD
SndMusicTriangle:
	.byte $EA,$05,$D5,$02,$E3,$01,$C1,$71,$C1,$21,$C1,$71,$C1,$21,$C1,$21
	.byte $C1,$51,$C1,$21,$C1,$21,$C1,$21,$C1,$21,$21,$21,$C1,$41,$C1,$51
	.byte $C1,$41,$C1,$01,$C1,$41,$C1,$41,$C1,$41,$C1,$41,$C1,$01,$C1,$01
	.byte $C1,$01,$C1,$01,$C1,$21,$C1,$21,$C1,$21,$C1,$21,$C1,$21,$C1,$21
	.byte $C1,$21,$C1,$21,$C1,$71,$C1,$71,$C1,$71,$C1,$71,$C1,$21,$C1,$21
	.byte $C1,$21,$C1,$21,$C1,$21,$C1,$21,$C1,$21,$C1,$21,$C1,$01,$C1,$41
	.byte $C1,$21,$C1,$C1,$41,$21,$C1,$21,$C1,$21,$C1,$21,$C1,$71,$C1,$71
	.byte $C1,$71,$C1,$71,$C1,$21,$C1,$21,$C1,$21,$C1,$21,$C1,$71,$C1,$71
	.byte $C1,$71,$C1,$71,$C1,$71,$C1,$71,$C1,$71,$C1,$C1,$71,$21,$C1,$21
	.byte $C1,$21,$C1,$C1,$21,$71,$C1,$71,$71,$71,$C1,$C1,$71,$01,$C1,$01
	.byte $01,$01,$01,$01,$01,$FE,$FF,$FF,$91
	.byte $FD
SndHdrSfx06:
	.byte $00,$04,$AD,$92
; SFX $06 pulse stream
SndSfx06Ch4:
	.byte $03,$33,$83,$64,$33,$B1,$7D,$70,$7F,$50,$5F,$40,$5F,$30,$5F,$00
	.byte $FF
SndHdrSfx07:
	.byte $00,$04,$C2,$92
; SFX $07 pulse stream
SndSfx07Ch4:
	.byte $0F,$10,$AA,$F0,$EF,$FF
SndHdrSfx08:
	.byte $00,$04,$CC,$92
; SFX $08 pulse stream
SndSfx08Ch4:
	.byte $08,$50,$8B,$00,$00,$51,$05,$60,$52,$FF
SndHdrSfx09:
	.byte $00,$04,$DA,$92
; SFX $09 pulse stream
SndSfx09Ch4:
	.byte $08,$B0,$8B,$A3,$FA,$B1,$7D,$70,$7F,$50,$5F,$40,$5F,$30,$5F,$20
	.byte $5F,$10,$5F,$FF
SndHdrSfx0A:
	.byte $01,$04,$F5,$92,$05,$46,$93
; SFX $0A pulse stream
SndSfx0ACh4:
	.byte $03,$F0,$81,$F0,$FE,$70,$FE,$30,$02,$30,$00,$02,$30,$83,$F0,$8E
	.byte $F0,$97,$F0,$9B,$F0,$AD,$F0,$AD,$F0,$B7,$F0,$CD,$F0,$D9,$F0,$F4
	.byte $E1,$02,$E1,$21,$E1,$32,$E1,$57,$D1,$68,$D1,$97,$D1,$AF,$D1,$E4
	.byte $C2,$01,$C2,$3F,$C2,$61,$C2,$AB,$B2,$D3,$B3,$2B,$B3,$5B,$B3,$C4
	.byte $B3,$FA,$B4,$76,$B4,$BA,$B5,$4E,$B5,$9E,$B6,$4E,$B6,$AE,$B6,$AE
	.byte $FF
; SFX $0A noise stream
SndSfx0ACh5:
	.byte $03,$5C,$46,$33,$02,$00,$04,$52,$53,$54,$55,$56,$57,$68,$69,$6A
	.byte $6B,$7C,$7D,$7E,$7F,$FF
SndHdrSfx0B:
	.byte $01,$04,$63,$93,$05,$93,$93
; SFX $0B pulse stream
SndSfx0BCh4:
	.byte $01,$70,$A2,$FB,$F3,$BA,$83,$97,$53,$37,$23,$17,$FE,$18,$FB,$B3
	.byte $8A,$33,$37,$23,$27,$13,$27,$FE,$03,$FB,$73,$8A,$33,$37,$23,$27
	.byte $13,$27,$FE,$03,$FB,$43,$8A,$33,$37,$23,$27,$13,$27,$FE,$03,$FF
; SFX $0B noise stream
SndSfx0BCh5:
	.byte $02,$FB,$6E,$5E,$FE,$03,$02,$FB,$EA,$EF,$FE,$02,$0A,$EE,$01,$EF
	.byte $02,$FB,$EA,$EF,$FE,$04,$0A,$ED,$01,$EF,$0A,$ED,$ED,$03,$FB,$E9
	.byte $EF,$FE,$04,$0A,$ED,$01,$EF,$03,$EA,$EF,$0A,$ED,$01,$EF,$07,$EC
	.byte $EB,$DB,$CB,$BB,$AB,$9B,$8B,$7B,$6B,$5C,$4B,$3B,$2C,$1C,$FF
SndHdrSfx0C:
	.byte $00,$04,$D6,$93
; SFX $0C pulse stream
SndSfx0CCh4:
	.byte $0F,$A0,$C0,$F0,$EF,$FF
SndHdrSfx0D:
	.byte $00,$04,$E0,$93
; SFX $0D pulse stream (copy of $07)
SndSfx0DCh4:
	.byte $0F,$10,$AA,$F0,$EF,$FF
SndHdrSfx0E:
	.byte $01,$04,$ED,$93,$05,$1D,$94
; SFX $0E pulse stream (copy of $0B)
SndSfx0ECh4:
	.byte $01,$70,$A2,$FB,$F3,$BA,$83,$97,$53,$37,$23,$17,$FE,$18,$FB,$B3
	.byte $8A,$33,$37,$23,$27,$13,$27,$FE,$03,$FB,$73,$8A,$33,$37,$23,$27
	.byte $13,$27,$FE,$03,$FB,$43,$8A,$33,$37,$23,$27,$13,$27,$FE,$03,$FF
; SFX $0E noise stream (copy of $0B)
SndSfx0ECh5:
	.byte $02,$FB,$6E,$5E,$FE,$03,$02,$FB,$EA,$EF,$FE,$02,$0A,$EE,$01,$EF
	.byte $02,$FB,$EA,$EF,$FE,$04,$0A,$ED,$01,$EF,$0A,$ED,$ED,$03,$FB,$E9
	.byte $EF,$FE,$04,$0A,$ED,$01,$EF,$03,$EA,$EF,$0A,$ED,$01,$EF,$07,$EC
	.byte $EB,$DB,$CB,$BB,$AB,$9B,$8B,$7B,$6B,$5C,$4B,$3B,$2C,$1C,$FF
; ---- pad: $945C-$9FFF (2980 bytes) -- zero fill to the end of the sound bank  [data/regions.txt]
; $945C-$9FFF: zeros, end of the sound data
SndUnusedSpace:
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00
