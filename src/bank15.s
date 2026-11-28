; Bank 15 (ROM $1E000-$1FFFF), mapped at $E000
; Hand-maintained source (first produced by tools/disasm.py; see docs/TOOLCHAIN.md).
; Comments "(not seen executing ...)" and "; unaccessed:" record what the emulator
; traces observed when the source was frozen.

.segment "BANK15"

; unaccessed: $E000-$E000 (1 bytes)
	.byte $0F
; soft_sp = $FF (unused software stack in $0600 page)
SoftStackInit:  ; (not seen executing; found by linear sweep)
	lda #$FF
	sta soft_sp
	rts
; push A (via X) (unused)
SoftStackPush:  ; (not seen executing; found by linear sweep)
	ldx soft_sp
	dex
	sta game_rng,x
	stx soft_sp
	rts
; pop A (via X) (unused)
SoftStackPop:  ; (not seen executing; found by linear sweep)
	ldx soft_sp
	lda game_rng,x
	inc soft_sp
	rts
; push A (via Y) (unused)
SoftStackPushY:  ; (not seen executing; found by linear sweep)
	ldy soft_sp
	dey
	sta game_rng,y
	sty soft_sp
	rts
; pop A (via Y) (unused)
SoftStackPopY:  ; (not seen executing; found by linear sweep)
	ldy soft_sp
	lda game_rng,y
	inc soft_sp
	rts
; rng_seed = rng_seed * 21 + 1
RandomStep:
	lda rng_seed
	asl a
	asl a
	sta tmp1
	asl a
	asl a
	clc
	adc tmp1
	sec
	adc rng_seed
	sta rng_seed
	rts
; copy ($04) -> ($02), $06/$07 bytes (unused)
MemCopy:  ; (not seen executing; found by linear sweep)
	ldy #$00
@LE03B:  ; (not seen executing; found by linear sweep)
	lda (ptr2),y
	sta (ptr1),y
	lda ptr2
	clc
	adc #$01
	sta ptr2
	lda ptr2_hi
	adc #$00
	sta ptr2_hi
	lda ptr1
	clc
	adc #$01
	sta ptr1
	lda ptr1_hi
	adc #$00
	sta ptr1_hi
	lda count
	sec
	sbc #$01
	sta count
	lda count_hi
	sbc #$00
	sta count_hi
	lda count
	ora count_hi
	bne @LE03B
	rts
; fill (ptr1) with the byte in ptr0, count/count_hi bytes
MemFill:
	ldy #$00
@LE06F:
	lda ptr0
	sta (ptr1),y
	lda ptr1
	clc
	adc #$01
	sta ptr1
	lda ptr1_hi
	adc #$00
	sta ptr1_hi
	lda count
	sec
	sbc #$01
	sta count
	lda count_hi
	sbc #$00
	sta count_hi
	lda count
	ora count_hi
	bne @LE06F
	rts
; wait until frame_counter changes
WaitForVblank:
	lda frame_counter
@LE096:
	cmp frame_counter
	beq @LE096
	rts
; poll $2002 until a new vblank starts (used with NMI off)
WaitVblankPoll:
	lda PPUSTATUS
	bmi WaitVblankPoll
@LE0A0:
	lda PPUSTATUS
	bpl @LE0A0
	rts
; poll $2002 until vblank ends (unused)
WaitVblankEndPoll:  ; (not seen executing; found by linear sweep)
	lda PPUSTATUS
	bpl WaitVblankEndPoll
@LE0AB:  ; (not seen executing; found by linear sweep)
	lda PPUSTATUS
	bmi @LE0AB
	rts
; VT DMA 128 bytes $0400 -> $3F00 (NTSC: start at $3F01 to undo the DMA off-by-one)
UploadPalette:
.ifdef NES_PORT
@port1:
	jmp PortUploadPalette
	.res 3 - (* - @port1), $EA
.else
@port1:
	lda $4119
	.assert * - @port1 = 3, error, "NES_PORT patch size"
.endif
	and #$18
	beq @LE0D6
	lda ppuctrl_shadow
	and #$7F
	and #$FB
	sta PPUCTRL
	lda #$3F
	sta PPUADDR
	lda #$00
	sta PPUADDR
	lda #$0F
	sta VT_DMACTRL
	lda #$04
	sta OAMDMA
	rts
@LE0D6:
	lda ppuctrl_shadow
	and #$7F
	and #$FB
	sta PPUCTRL
	lda #$3F
	sta PPUADDR
	lda #$01
	sta PPUADDR
	lda #$0F
	sta VT_DMACTRL
	lda #$04
	sta OAMDMA
	lda #$3F
	sta PPUADDR
	lda #$FF
	sta PPUADDR
	lda pal_hi_last
	sta PPUDATA
	rts
; write queued records from $0300 ring buffer to the PPU
FlushVramQueue:
	ldy vram_queue_read
	cpy vram_queue_write
	beq @LE14F
@LE10A:
	lda vram_queue,y
	sta PPUADDR
	iny
	lda vram_queue,y
	sta PPUADDR
	iny
	lda vram_queue,y
	and #$80
	beq @LE128
	lda ppuctrl_shadow
	and #$7F
	ora #$04
	sta PPUCTRL
@LE128:
	lda vram_queue,y
	and #$40
	beq @LE138
	lda ppuctrl_shadow
	and #$7F
	and #$FB
	sta PPUCTRL
@LE138:
	lda vram_queue,y
	and #$3F
	tax
	iny
@LE13F:
	lda vram_queue,y
	sta PPUDATA
	iny
	dex
	bpl @LE13F
	cpy vram_queue_write
	bne @LE10A
	sty vram_queue_read
@LE14F:
	rts
; JSR here with A = index; an inline .word table follows the JSR
JumpTableDispatch:
	asl a
	tay
	iny
	pla
	sta ptr4
	pla
	sta ptr4_hi
	lda (ptr4),y
	sta arg0
	iny
	lda (ptr4),y
	sta arg1
	jmp (arg0)
; cursor_row = A, cursor_col = 0 (unused)
CursorSetRow:  ; (not seen executing; found by linear sweep)
	sta cursor_row
	lda #$00
	sta cursor_col
	rts
; cursor_row = (cursor_row & $F0) + $10, cursor_col = 0 (unused)
CursorNextRowBlock:  ; (not seen executing; found by linear sweep)
	lda cursor_row
	and #$F0
	clc
	adc #$10
	sta cursor_row
	lda #$00
	sta cursor_col
	rts
; cursor_row += 1, cursor_col = 0 (unused)
CursorNewline:  ; (not seen executing; found by linear sweep)
	inc cursor_row
	lda #$00
	sta cursor_col
	rts
; cursor_col = A (unused)
CursorSetCol:  ; (not seen executing; found by linear sweep)
	sta cursor_col
	rts
; cursor_col = (cursor_col & $F0) + $10 (unused)
CursorNextColBlock:  ; (not seen executing; found by linear sweep)
	lda cursor_col
	and #$F0
	clc
	adc #$10
	sta cursor_col
	rts
; cursor_col += 1 (unused)
CursorAdvance:  ; (not seen executing; found by linear sweep)
	inc cursor_col
	rts
; prg_bank_8000 -> $4107
ApplyPrg8000:
.ifdef NES_PORT
@port2:
	jmp PortApplyPrg8000
	.res 5 - (* - @port2), $EA
.else
@port2:
	lda prg_bank_8000
	sta VT_PRG8000
	.assert * - @port2 = 5, error, "NES_PORT patch size"
.endif
	rts
; prg_bank_a000 -> $4108
ApplyPrgA000:
.ifdef NES_PORT
@port3:
	jmp PortApplyPrgA000
	.res 5 - (* - @port3), $EA
.else
@port3:
	lda prg_bank_a000
	sta VT_PRGA000
	.assert * - @port3 = 5, error, "NES_PORT patch size"
.endif
	rts
; chr_bank_* shadows -> $2016-$2017, $2012-$2015
ApplyChrBanks:
.ifdef NES_PORT
@port4:
	jmp PortApplyChrBanks
	.res 5 - (* - @port4), $EA
.else
@port4:
	lda chr_bank_bg0
	sta VT_CHRBANK_BG0
	.assert * - @port4 = 5, error, "NES_PORT patch size"
.endif
	lda chr_bank_bg1
	sta VT_CHRBANK_BG1
	lda chr_bank_sp0
	sta VT_CHRBANK_SP0
	lda chr_bank_sp1
	sta VT_CHRBANK_SP1
	lda chr_bank_sp2
	sta VT_CHRBANK_SP2
	lda chr_bank_sp3
	sta VT_CHRBANK_SP3
	rts
; JSR ReadPadsSafe
ReadPadsWrap:
	jsr ReadPadsSafe
	rts
; read both pads twice; if the reads differ, report nothing this frame
ReadPadsSafe:
	ldx #$00
	jsr ReadPadsRaw
	ldx #$02
	jsr ReadPadsRaw
	lda ptr0
	cmp ptr1
	bne ClearPadState
	lda ptr0_hi
	cmp ptr1_hi
	bne ClearPadState
	ldx #$00
	jsr UpdatePadState
	inx
; X = port: pad_new = raw & ~held; pad_held = raw
UpdatePadState:
	lda ptr0,x
	sta tmp1
	eor pad1_held,x
	and ptr0,x
	sta pad1_new,x
	lda tmp1
	sta pad1_held,x
	rts
; ReadPadsSafe: the two reads differed -> pad1/pad2 new and held = 0 (static only)
ClearPadState:  ; (not seen executing; reached by static analysis)
	lda #$00
	sta pad1_held
	sta pad2_held
	sta pad1_new
	sta pad2_new
	rts
; strobe and shift 8 bits of $4016/$4017 (D0|D1) into $00,X / $01,X
ReadPadsRaw:
	lda #$01
	sta JOY1
	lda #$00
	sta JOY1
	ldy #$08
@LE202:
	lda JOY1
	and #$01
	sta ptr2
	lsr a
	ora ptr2
	lsr a
	rol ptr0,x
	lda JOY2
	and #$01
	sta ptr2_hi
	lsr a
	ora ptr2_hi
	lsr a
	rol ptr0_hi,x
	dey
	bne @LE202
	rts
; shared RTS for FlushRowBuffer (nothing pending)
FlushRowBufferNone:
	rts
; if scroll_flags bit4: 32 bytes $0100-$011F -> PPU row at row_buf_vram (stack-pull trick)
FlushRowBuffer:
	lda scroll_flags
	and #$10
	beq FlushRowBufferNone
	lda scroll_flags
	and #$EF
	sta scroll_flags
	lda ppuctrl_shadow
	and #$7F
	and #$FB
	sta PPUCTRL
	tsx
	stx saved_sp
	ldx #$FF
	txs
	lda row_buf_vram_hi
	sta PPUADDR
	lda row_buf_vram
	sta PPUADDR
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	ldx saved_sp
	txs
	rts
; shared RTS for FlushColumnBuffer (nothing pending)
FlushColumnBufferNone:
	rts
; if scroll_flags bit5: 32 bytes $0120-$013F -> PPU column at col_buf_vram (+32 mode)
FlushColumnBuffer:
	lda scroll_flags
	and #$20
	beq FlushColumnBufferNone
	lda scroll_flags
	and #$DF
	sta scroll_flags
	lda ppuctrl_shadow
	and #$7F
	ora #$04
	sta PPUCTRL
	tsx
	stx saved_sp
	ldx #$1F
	txs
	lda col_buf_vram_hi
	sta PPUADDR
	lda col_buf_vram
	clc
	adc #$00
	sta PPUADDR
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	pla
	sta PPUDATA
	ldx saved_sp
	txs
	rts
; ($16,$17)+scroll -> nametable address in $04/$05 (unused, guess)
ScreenPosToVramAddr:  ; (not seen executing; found by linear sweep)
	lda scroll_y
	clc
	adc tmp3
	lsr a
	lsr a
	lsr a
	and #$1F
	sta ptr2
	lda #$00
	sta ptr2_hi
	asl ptr2
	rol ptr2_hi
	asl ptr2
	rol ptr2_hi
	asl ptr2
	rol ptr2_hi
	asl ptr2
	rol ptr2_hi
	asl ptr2
	rol ptr2_hi
	asl ptr2
	rol ptr2_hi
	lda scroll_x
	clc
	adc tmp2
	lsr a
	lsr a
	lsr a
	and #$1F
	asl a
	clc
	adc ptr2
	sta ptr2
	lda ptr2_hi
	clc
	adc #$20
	sta ptr2_hi
	rts
; queue 2 bytes $00/$01 at ScreenPosToVramAddr (unused)
QueueTilePair:  ; (not seen executing; found by linear sweep)
	jsr ScreenPosToVramAddr
	ldy vram_queue_write
	lda ptr2_hi
	sta vram_queue,y
	iny
	lda ptr2
	sta vram_queue,y
	iny
	lda #$01
	sta vram_queue,y
	iny
	lda ptr0
	sta vram_queue,y
	iny
	lda ptr0_hi
	sta vram_queue,y
	iny
	sty vram_queue_write
	rts
; fill palette_buf $0400-$043F with $0E (black)
BlankPalette:
	lda #$0E
	sta ptr0
	lda #$00
	sta ptr1
	lda #$04
	sta ptr1_hi
	lda #$40
	sta count
	lda #$00
	sta count_hi
	jsr MemFill
	rts
; $00 * $01 -> A:$02 (hi also in $03)
Mul8:
	lda #$00
	sta ptr1
	ldy #$08
@LE3F3:
	lsr ptr0
	bcc @LE3FA
	clc
	adc ptr0_hi
@LE3FA:
	ror a
	ror ptr1
	dey
	bne @LE3F3
	sta ptr1_hi
	rts
; $00-$03 / $04-$05 -> quotient $00-$03, remainder $06-$07 (not seen executing)
Div32By16:  ; (not seen executing; found by linear sweep)
	lda #$00
	sta count
	sta count_hi
	ldy #$20
	clc
	rol ptr0
	rol ptr0_hi
	rol ptr1
	rol ptr1_hi
@LE414:  ; (not seen executing; found by linear sweep)
	rol count
	rol count_hi
	bcs @LE42A
	lda count_hi
	cmp ptr2_hi
	beq @LE424
	bcc @LE437
	bcs @LE42A
@LE424:  ; (not seen executing; found by linear sweep)
	lda count
	cmp ptr2
	bcc @LE437
@LE42A:  ; (not seen executing; found by linear sweep)
	lda count
	sbc ptr2
	sta count
	lda count_hi
	sbc ptr2_hi
	sta count_hi
	sec
@LE437:  ; (not seen executing; found by linear sweep)
	rol ptr0
	rol ptr0_hi
	rol ptr1
	rol ptr1_hi
	dey
	bne @LE414
	rts
; $06/$07 -> 5 decimal digits in $10-$14 (unused)
WordToDecimal:  ; (not seen executing; found by linear sweep)
	ldy #$00
@LE445:  ; (not seen executing; found by linear sweep)
	lda count
	sta ptr0
	lda count_hi
	sta ptr0_hi
	lda #$00
	sta ptr1
	sta ptr1_hi
	lda PowersOfTenLo,y
	sta ptr2
	lda PowersOfTenHi,y
	sta ptr2_hi
	jsr Div32By16
	lda ptr0
	sta a:ptr4,y
	iny
	cpy #$05
	bne @LE445
	rts
; 10000,1000,100,10,1 low bytes
PowersOfTenLo:
; unaccessed: $E46B-$E46F (5 bytes)
	.byte $10,$E8,$64,$0A,$01
; 10000,1000,100,10,1 high bytes
PowersOfTenHi:
; unaccessed: $E470-$E474 (5 bytes)
	.byte $27,$03,$00,$00,$00
; word_array[word_array_index] += tmp0/tmp1 (unreferenced; was shown scrambled in round 1)
AddToWordArray:  ; (not seen executing; reached by static analysis)
	lda word_array_index
	asl a
	tay
	lda a:word_array,y
	clc
	adc tmp0
	sta a:word_array,y
	lda a:word_array_hi,y
	adc tmp1
	sta a:word_array_hi,y
	rts
; vblank: if irq_enable, program $4101/$4102 from irq_scanline and enable; else disable
SetupScanlineIrq:
	ldx irq_enable
	beq @LE497
	lda irq_scanline
	sta VT_IRQLATCH
	sta VT_IRQRELOAD
@LE497:
	lda #$00
	sta VT_IRQDISABLE,x
	rts
; A = metasprite id, X = x, Y = y (bank 7 must be at $8000)
DrawMetasprite:
	pha
	stx msprite_x
	sty msprite_y
	lda #$00
	sta msprite_attr
	lda #$0C
	sta msprite_chr
	pla
	jsr DrawMetaspriteById
	rts
; A = screen id (0-4): LoadScreenData with bank save/restore
LoadScreen:
	sta screen_id
	lda #$00
	sta screen_nt_select
	lda prg_bank_8000
	pha
	jsr LoadScreenData
	pla
	sta prg_bank_8000
	jsr ApplyPrg8000
	rts
; A = scroll map id; camera from $8C-$8F; LoadScrollMapData with bank save/restore
LoadScrollMap:
	sta scrollmap_id
	lda cam_y_hi
	sta cam_screen_row
	lda cam_y
	lsr a
	lsr a
	lsr a
	lsr a
	sta cam_meta_row
	lda cam_x_hi
	sta cam_screen_col
	lda cam_x
	lsr a
	lsr a
	lsr a
	lsr a
	sta cam_meta_col
	lda prg_bank_8000
	pha
	jsr LoadScrollMapData
	pla
	sta prg_bank_8000
	jsr ApplyPrg8000
	rts
; ScrollEngineStep with bank save/restore (called from bank 6)
UpdateScroll:
	lda prg_bank_8000
	pha
	jsr ScrollEngineStep
	pla
	sta prg_bank_8000
	jsr ApplyPrg8000
	rts
; ppumask_shadow |= $1E
ScreenOn:
	lda ppumask_shadow
	ora #$1E
	sta ppumask_shadow
	rts
; BlankPalette, ppumask_shadow &= ~$18 (BG and sprites off)
ScreenOff:
	jsr BlankPalette
	lda ppumask_shadow
	and #$F7
	and #$EF
	sta ppumask_shadow
	rts
; ppuctrl_shadow |= $20
SetSprites8x16:
	lda ppuctrl_shadow
	ora #$20
	sta ppuctrl_shadow
	rts
; ppuctrl_shadow &= ~$20 (unused)
SetSprites8x8:  ; (not seen executing; found by linear sweep)
	lda ppuctrl_shadow
	and #$DF
	sta ppuctrl_shadow
	rts
; sound_request = $FE (unused)
StopSound:  ; (not seen executing; found by linear sweep)
	lda #$FE
	sta sound_request
	rts
; sound_request = A (unused)
PlaySound:  ; (not seen executing; found by linear sweep)
	sta sound_request
	rts
; JMP HideAllSprites
ClearOam:
	jmp HideAllSprites
; JMP ReadPadsWrap
ReadPads:
	jmp ReadPadsWrap
; step RNG, open nmi_flags gate, wait one frame, close gate
EndFrame:
	jsr RandomStep
	lda pad1_new
	beq @LE531
	jsr RandomStep
@LE531:
	lda nmi_flags
	and #$7F
	sta nmi_flags
	jsr WaitForVblank
	lda nmi_flags
	ora #$80
	sta nmi_flags
	rts
; unreferenced: A = 128 + screen_scroll_x + T[z][|x|/4]*sign(x); z = arg0, x = arg2 (perspective? guess)
ProjectWorldX:  ; (not seen executing; found by linear sweep)
	lda #$00
	sta ptr2_hi
	sta ptr2
	lda #$00
	sta tmp1
	lda arg3
	bpl @LE559
	lda #$FF
	sta ptr2_hi
	sta ptr2
	lda #$01
	sta tmp1
@LE559:  ; (not seen executing; found by linear sweep)
	lda arg2
	eor ptr2
	clc
	adc tmp1
	sta ptr0
	lda arg3
	eor ptr2_hi
	adc #$00
	sta ptr0_hi
	lda arg1
	sta count_hi
	lda arg0
	sta count
	lda prg_bank_8000
	pha
	jsr ProjectXLookup
	pla
	sta prg_bank_8000
	jsr ApplyPrg8000
	lda ptr1
	clc
	adc #$80
	clc
	adc screen_scroll_x
	rts
; unreferenced: A = screen_scroll_y + T[z/8]; z = arg0 (perspective? guess)
ProjectWorldY:  ; (not seen executing; found by linear sweep)
	lda #$00
	sta ptr0
	lda #$00
	sta ptr0_hi
	lda arg1
	sta count_hi
	lda arg0
	sta count
	lda prg_bank_8000
	pha
	jsr ProjectYLookup
	pla
	sta prg_bank_8000
	jsr ApplyPrg8000
	lda ptr1
	clc
	adc screen_scroll_y
	rts
; word from bank $20+(z>>7), $8000 + ((z>>3)&15)*512 + (|x|>>2)*2 -> ptr1, negated if tmp1=1 (banks >= $20 do not exist)
ProjectXLookup:  ; (not seen executing; found by linear sweep)
	lda count
	lsr count_hi
	ror a
	lsr count_hi
	ror a
	lsr count_hi
	ror a
	lsr count_hi
	ror a
	lsr count_hi
	ror a
	lsr count_hi
	ror a
	lsr count_hi
	ror a
	clc
	adc #$20
	sta prg_bank_8000
	jsr ApplyPrg8000
	lsr ptr0_hi
	ror ptr0
	lsr ptr0_hi
	ror ptr0
	lsr count_hi
	ror count
	lsr count_hi
	ror count
	lsr count_hi
	ror count
	lda count
	and #$0F
	sta ptr0_hi
	asl ptr0
	rol ptr0_hi
	lda ptr0_hi
	ora #$80
	sta ptr0_hi
	ldy #$00
	lda (ptr0),y
	sta ptr1
	iny
	lda (ptr0),y
	sta ptr1_hi
	lda ptr1
	eor ptr2
	clc
	adc tmp1
	sta ptr1
	lda ptr1_hi
	eor ptr2_hi
	adc #$00
	sta ptr1_hi
	rts
; word from bank $20+(z>>9), $8000 + ((z>>3)&63)*128 -> ptr1 (banks >= $20 do not exist)
ProjectYLookup:  ; (not seen executing; found by linear sweep)
	lda count_hi
	lsr a
	clc
	adc #$20
	sta prg_bank_8000
	jsr ApplyPrg8000
	lsr ptr0_hi
	ror ptr0
	lsr ptr0_hi
	ror ptr0
	lda count_hi
	and #$01
	sta count_hi
	lsr count_hi
	ror count
	lsr count_hi
	ror count
	lsr count_hi
	ror count
	asl count
	rol count_hi
	asl count
	rol count_hi
	asl count
	rol count_hi
	asl count
	rol count_hi
	asl count
	rol count_hi
	asl count
	rol count_hi
	lda count
	ora ptr0
	sta ptr0
	lda count_hi
	sta ptr0_hi
	asl ptr0
	rol ptr0_hi
	lda ptr0_hi
	ora #$80
	sta ptr0_hi
	ldy #$00
	lda (ptr0),y
	sta ptr1
	iny
	lda (ptr0),y
	sta ptr1_hi
	rts
; rendering off; read 12-byte header from ScreenTable; nametables, CHR, BG palette
LoadScreenData:
	lda #$00
	sta scroll_flags
	lda ppuctrl_shadow
	and #$7F
	sta PPUCTRL
	lda ppumask_shadow
	and #$F7
	and #$EF
	sta PPUMASK
	jsr BlankPalette
	jsr WaitVblankPoll
	jsr UploadPalette
	lda mirroring_shadow
.ifdef NES_PORT
@port18:
	sta MMC3_MIRRORING
	.res 3 - (* - @port18), $EA
.else
@port18:
	sta VT_MIRRORING
	.assert * - @port18 = 3, error, "NES_PORT patch size"
.endif
	lda screen_id
	asl a
	tay
	lda ScreenTable,y
	sta ptr2
	lda ScreenTable+1,y
	sta ptr2_hi
	bcc @LE6A2
	lda ScreenTablePage2,y
	sta ptr2
	lda ScreenTablePage2Hi,y
	sta ptr2_hi
@LE6A2:
	ldy #$00
	lda (ptr2),y
	sta screen_layout
	iny
	lda (ptr2),y
	sta screen_videoctrl
	iny
	lda (ptr2),y
	sta screen_hdr2
	iny
	lda (ptr2),y
	sta screen_hdr3
	iny
	lda (ptr2),y
	sta screen_chr_bg0
	iny
	lda (ptr2),y
	sta screen_chr_bg1
	iny
	lda (ptr2),y
	sta screen_chrhigh
	iny
	lda (ptr2),y
	sta screen_hdr7
	iny
	lda (ptr2),y
	sta screen_nt_index
	iny
	lda (ptr2),y
	sta screen_nt_offset
	iny
	lda (ptr2),y
	sta screen_palette_ptr
	iny
	lda (ptr2),y
	sta screen_palette_ptr_hi
	lda vt_videoctrl_shadow
	and #$6D
	ora #$04
	ora screen_videoctrl
	sta vt_videoctrl_shadow
.ifdef NES_PORT
@port9:
	sta port_dummy
	.res 3 - (* - @port9), $EA
.else
@port9:
	sta VT_VIDEOCTRL
	.assert * - @port9 = 3, error, "NES_PORT patch size"
.endif
	lda vt_videoctrl_shadow
	and #$10
	beq @LE708
	lda chr_base
	clc
	adc #$00
	asl a
	clc
	adc screen_chr_bg0
	sta screen_chr_bg0
	lda chr_base
	clc
	adc #$00
	asl a
	clc
	adc screen_chr_bg1
	sta screen_chr_bg1
@LE708:
	lda vt_videoctrl_shadow
	and #$10
	bne @LE72A
	lda chr_base
	clc
	adc #$00
	asl a
	asl a
	asl a
	asl a
	clc
	adc screen_chr_bg0
	sta screen_chr_bg0
	lda chr_base
	clc
	adc #$00
	asl a
	asl a
	asl a
	asl a
	clc
	adc screen_chr_bg1
	sta screen_chr_bg1
@LE72A:
	lda screen_chr_bg0
	sta chr_bank_bg0
	lda screen_chr_bg1
	sta chr_bank_bg1
	jsr ApplyChrBanks
	lda vt_chrhigh_shadow
	and #$F7
	ora screen_chrhigh
	sta vt_chrhigh_shadow
.ifdef NES_PORT
@port14:
	sta port_dummy
	.res 3 - (* - @port14), $EA
.else
@port14:
	sta VT_CHRHIGH
	.assert * - @port14 = 3, error, "NES_PORT patch size"
.endif
	jsr LoadScreenNametables
	lda screen_palette_ptr
	sta ptr2
	lda screen_palette_ptr_hi
	sta ptr2_hi
	ldy #$00
	ldx #$00
@LE74F:
	lda (ptr2),y
	sta palette_buf,x
	iny
	lda (ptr2),y
	sta palette_buf_hi,x
	iny
	inx
	cpx #$10
	bne @LE74F
	ldx #$00
@LE762:
	lda (ptr2),y
	sta pal_bg_c4_7,x
	iny
	lda (ptr2),y
	sta pal_hi_bg_c4_7,x
	iny
	inx
	cpx #$10
	bne @LE762
	ldx #$00
@LE775:
	lda (ptr2),y
	sta pal_bg_c8_11,x
	iny
	lda (ptr2),y
	sta pal_hi_bg_c8_11,x
	iny
	inx
	cpx #$10
	bne @LE775
	ldx #$00
@LE788:
	lda (ptr2),y
	sta pal_bg_c12_15,x
	iny
	lda (ptr2),y
	sta pal_hi_bg_c12_15,x
	iny
	inx
	cpx #$10
	bne @LE788
	lda palette_buf
	sta pal_bg2_c0
	sta pal_spr_c0_3
	sta pal_spr2_c0
	lda screen_nt_select
	and #$03
	sta tmp1
	lda ppuctrl_shadow
	and #$FC
	ora tmp1
	sta ppuctrl_shadow
	lda screen_scroll_y
	sta scroll_y
	lda screen_scroll_x
	sta scroll_x
	jsr WaitVblankPoll
	jsr UploadPalette
	lda scroll_x
	sta PPUSCROLL
	lda scroll_y
	sta PPUSCROLL
	lda vt_videoctrl_shadow
.ifdef NES_PORT
@port10:
	sta port_dummy
	.res 3 - (* - @port10), $EA
.else
@port10:
	sta VT_VIDEOCTRL
	.assert * - @port10 = 3, error, "NES_PORT patch size"
.endif
	lda ppuctrl_shadow
	sta PPUCTRL
	lda ppumask_shadow
	sta PPUMASK
	rts
; JumpTableDispatch on header byte 0 (1 or 2 nametables)
LoadScreenNametables:
	lda screen_layout
	and #$03
	jsr JumpTableDispatch
	.word LoadScreenLayout0
	.word LoadScreenLayout1
	.word LoadScreenLayout2
	.word LoadScreenLayout3
; screen_layout 0: one nametable -> $2000
LoadScreenLayout0:
	lda #$00
	sta tmp3
	lda #$00
	sta ptr0
	lda #$20
	sta ptr0_hi
	jsr UploadNametable
	rts
; screen_layout 1: nametable N -> $2000, N+1 -> $2C00 (used by 4 of the 5 screens)
LoadScreenLayout1:
	lda #$00
	sta tmp3
	lda #$00
	sta ptr0
	lda #$20
	sta ptr0_hi
	jsr UploadNametable
	lda #$01
	sta tmp3
	lda #$00
	sta ptr0
	lda #$2C
	sta ptr0_hi
	jsr UploadNametable
	rts
; screen_layout 2: same as layout 1 (no screen uses it)
LoadScreenLayout2:  ; (not seen executing; reached by static analysis)
	lda #$00
	sta tmp3
	lda #$00
	sta ptr0
	lda #$20
	sta ptr0_hi
	jsr UploadNametable
	lda #$01
	sta tmp3
	lda #$00
	sta ptr0
	lda #$2C
	sta ptr0_hi
	jsr UploadNametable
	rts
; screen_layout 3: same as layout 0 (no screen uses it)
LoadScreenLayout3:  ; (not seen executing; reached by static analysis)
	lda #$00
	sta tmp3
	lda #$00
	sta ptr0
	lda #$20
	sta ptr0_hi
	jsr UploadNametable
	rts
; copy 1 KiB nametable from bank 5+ to PPU ($00/$01), attributes to attr_shadow
UploadNametable:
	lda screen_nt_index
	clc
	adc tmp3
	sta count
	lda screen_nt_offset
	adc #$00
	sta count_hi
	lsr count
	ror count_hi
	lsr count
	ror count_hi
	lsr count
	ror count_hi
	lda #$05
	clc
	adc count
	sta ptr1
	lda #$00
	clc
	adc count_hi
	sta ptr1_hi
	lda ptr1
	sta prg_bank_8000
	jsr ApplyPrg8000
	lda screen_nt_index
	clc
	adc tmp3
	and #$07
	sta count_hi
	lda screen_nt_offset
	adc #$00
	sta count
	asl count_hi
	asl count_hi
	lda count_hi
	clc
	adc #$80
	sta ptr2_hi
	lda count
	sta ptr2
	lda ptr0_hi
	sta PPUADDR
	lda ptr0
	sta PPUADDR
	lda #$00
	sta count
	lda #$04
	sta count_hi
	ldy #$00
@LE8A8:
	lda (ptr2),y
	sta PPUDATA
	lda ptr2
	clc
	adc #$01
	sta ptr2
	lda ptr2_hi
	adc #$00
	sta ptr2_hi
	lda count
	sec
	sbc #$01
	sta count
	lda count_hi
	sbc #$00
	sta count_hi
	lda count
	ora count_hi
	bne @LE8A8
	lda ptr2
	sec
	sbc #$40
	sta ptr2
	lda ptr2_hi
	sbc #$00
	sta ptr2_hi
	lda ptr0_hi
	and #$04
	sta ptr0
	lda ptr0_hi
	and #$08
	lsr a
	ora ptr0
	asl a
	asl a
	asl a
	asl a
	tax
	ldy #$00
@LE8EE:
	lda (ptr2),y
	sta attr_shadow,x
	inx
	iny
	cpy #$40
	bne @LE8EE
	rts
; queue a w*h tile rectangle from the screen's nametable data to VRAM ($02/$03)
QueueNametableRect:
	tya
	pha
	txa
	pha
	lda prg_bank_8000
	pha
	lda ptr2_hi
	lsr a
	lsr a
	clc
	adc screen_nt_index
	lsr a
	lsr a
	lsr a
	clc
	adc #$05
	sta prg_bank_8000
	jsr ApplyPrg8000
	lda ptr2_hi
	and #$03
	sta ptr0_hi
	lda ptr2_hi
	lsr a
	lsr a
	clc
	adc screen_nt_index
	and #$07
	asl a
	asl a
	clc
	adc ptr0_hi
	clc
	adc #$80
	sta ptr2_hi
	lda ptr1_hi
	clc
	and #$0F
	adc #$20
	sta ptr1_hi
	ldx #$00
@LE937:
	ldy #$00
	txa
	pha
	ldx vram_queue_write
	lda ptr1_hi
	sta vram_queue,x
	inx
	lda ptr1
	sta vram_queue,x
	inx
	lda count
	sec
	sbc #$01
	ora #$40
	sta vram_queue,x
	inx
@LE954:
	lda (ptr2),y
	sta vram_queue,x
	inx
	iny
	cpy count
	bne @LE954
	stx vram_queue_write
	pla
	tax
	lda ptr2
	clc
	adc #$20
	sta ptr2
	lda ptr2_hi
	adc #$00
	sta ptr2_hi
	lda ptr1
	clc
	adc #$20
	sta ptr1
	lda ptr1_hi
	adc #$00
	sta ptr1_hi
	inx
	cpx count_hi
	bne @LE937
	pla
	sta prg_bank_8000
	jsr ApplyPrg8000
	pla
	tax
	pla
	tay
	rts
; attribute counterpart of QueueNametableRect: palette bits from the nametable data -> attr_shadow + queue (bank 11 L11_BC41)
QueueAttributeRect:
	tya
	pha
	txa
	pha
	lda prg_bank_8000
	pha
	lda ptr2_hi
	lsr a
	lsr a
	clc
	adc screen_nt_index
	lsr a
	lsr a
	lsr a
	clc
	adc #$05
	sta prg_bank_8000
	jsr ApplyPrg8000
	ldx #$00
@LE9A8:
	ldy #$00
@LE9AA:
	tya
	pha
	sta tmp3
	clc
	adc ptr2
	sta ptr0
	lda ptr2_hi
	adc #$00
	and #$03
	sta ptr0_hi
	lsr ptr0_hi
	ror ptr0
	lsr ptr0_hi
	ror ptr0
	lsr ptr0_hi
	ror ptr0
	lsr ptr0_hi
	ror ptr0
	lsr ptr0_hi
	ror ptr0
	lsr ptr0_hi
	ror ptr0
	lsr ptr0_hi
	ror ptr0
	asl ptr0
	asl ptr0
	asl ptr0
	lda ptr2
	clc
	adc tmp3
	and #$1F
	lsr a
	lsr a
	clc
	adc ptr0
	clc
	adc #$C0
	sta ptr0
	lda #$03
	sta ptr0_hi
	lda ptr2_hi
	lsr a
	lsr a
	clc
	adc screen_nt_index
	and #$07
	asl a
	asl a
	clc
	adc ptr0_hi
	clc
	adc #$80
	sta ptr0_hi
	ldy #$00
	lda (ptr0),y
	sta tmp0
	lda ptr2
	clc
	adc tmp3
	and #$40
	lsr a
	lsr a
	lsr a
	lsr a
	lsr a
	sta tmp1
	lda ptr2
	clc
	adc tmp3
	and #$02
	lsr a
	clc
	adc tmp1
	tay
	lda tmp0
	and AttrQuadrantMask,y
@LEA2A:
	cpy #$00
	beq @LEA34
	lsr a
	lsr a
	dey
	jmp @LEA2A
@LEA34:
	sta tmp1
	pla
	tay
	clc
	adc ptr1
	sta ptr0
	lda ptr1_hi
	adc #$00
	and #$03
	sta ptr0_hi
	txa
	pha
	tya
	pha
	lsr ptr0_hi
	ror ptr0
	lsr ptr0_hi
	ror ptr0
	lsr ptr0_hi
	ror ptr0
	lsr ptr0_hi
	ror ptr0
	lsr ptr0_hi
	ror ptr0
	lsr ptr0_hi
	ror ptr0
	lsr ptr0_hi
	ror ptr0
	asl ptr0
	asl ptr0
	asl ptr0
	lda ptr1
	clc
	adc tmp3
	and #$1F
	lsr a
	lsr a
	clc
	adc ptr0
	sta ptr0
	lda ptr1_hi
	and #$04
	asl a
	asl a
	asl a
	asl a
	clc
	adc ptr0
	tax
	lda ptr1_hi
	and #$FC
	clc
	adc #$03
	clc
	adc #$20
	sta ptr0_hi
	lda ptr0
	clc
	adc #$C0
	sta ptr0
	lda ptr1
	clc
	adc tmp3
	and #$40
	lsr a
	lsr a
	lsr a
	lsr a
	lsr a
	sta tmp0
	lda ptr1
	clc
	adc tmp3
	and #$02
	lsr a
	clc
	adc tmp0
	asl a
	asl a
	clc
	adc tmp1
	tay
	lda attr_shadow,x
	and AttrQuadrantClear,y
	ora AttrQuadrantBits,y
	sta attr_shadow,x
	lda attr_shadow,x
	sta tmp0
	ldx vram_queue_write
	lda ptr0_hi
	sta vram_queue,x
	inx
	lda ptr0
	sta vram_queue,x
	inx
	lda #$40
	sta vram_queue,x
	inx
	lda tmp0
	sta vram_queue,x
	inx
	stx vram_queue_write
	pla
	tay
	pla
	tax
	iny
	iny
	cpy count
	beq @LEAF1
	jmp @LE9AA
@LEAF1:
	lda ptr2
	clc
	adc #$40
	sta ptr2
	lda ptr2_hi
	adc #$00
	sta ptr2_hi
	lda ptr1
	clc
	adc #$40
	sta ptr1
	lda ptr1_hi
	adc #$00
	sta ptr1_hi
	inx
	inx
	cpx count_hi
	beq @LEB14
	jmp @LE9A8
@LEB14:
	pla
	sta prg_bank_8000
	jsr ApplyPrg8000
	pla
	tax
	pla
	tay
	rts
; 4 bytes $03,$0C,$30,$C0: attribute bits of quadrant 0-3 (QueueAttributeRect)
AttrQuadrantMask:
	.byte $03,$0C
; unaccessed: $EB21-$EB22 (2 bytes)
	.byte $30,$C0
; 16 bytes: palette v placed in quadrant q, index q*4+v (QueueAttributeRect)
AttrQuadrantBits:
; unaccessed: $EB23-$EB26 (4 bytes)
	.byte $00,$01,$02,$03
	.byte $00
; unaccessed: $EB28-$EB2A (3 bytes)
	.byte $04,$08,$0C
	.byte $00
; unaccessed: $EB2C-$EB2E (3 bytes)
	.byte $10,$20,$30
	.byte $00
; unaccessed: $EB30-$EB32 (3 bytes)
	.byte $40,$80,$C0
; 16 bytes: AND mask clearing quadrant q, index q*4+v (QueueAttributeRect)
AttrQuadrantClear:
; unaccessed: $EB33-$EB36 (4 bytes)
	.byte $FC,$FC,$FC,$FC
	.byte $F3
; unaccessed: $EB38-$EB3A (3 bytes)
	.byte $F3,$F3,$F3
	.byte $CF
; unaccessed: $EB3C-$EB3E (3 bytes)
	.byte $CF,$CF,$CF
	.byte $3F
; unaccessed: $EB40-$EB42 (3 bytes)
	.byte $3F,$3F,$3F
; read map header, CHR, palette, draw the first screen column by column
LoadScrollMapData:
	lda ppuctrl_shadow
	and #$7F
	sta PPUCTRL
	lda ppumask_shadow
	and #$F7
	and #$EF
	sta PPUMASK
	jsr BlankPalette
	jsr WaitVblankPoll
	jsr UploadPalette
	lda mirroring_shadow
.ifdef NES_PORT
@port19:
	sta MMC3_MIRRORING
	.res 3 - (* - @port19), $EA
.else
@port19:
	sta VT_MIRRORING
	.assert * - @port19 = 3, error, "NES_PORT patch size"
.endif
	lda scrollmap_id
	asl a
	tay
	lda ScrollMapTable,y
	sta ptr2
	lda ScrollMapTableHi,y
	sta ptr2_hi
	bcc @LEB7B
	lda MapLoopCheckDone,y
	sta ptr2
	lda MapLoopCheckDone+1,y
	sta ptr2_hi
@LEB7B:
	ldy #$00
	lda (ptr2),y
	sta scrollmap_bank
	iny
	lda (ptr2),y
	sta scrollmap_videoctrl
	iny
	lda (ptr2),y
	sta ptr0
	iny
	lda (ptr2),y
	sta ptr0_hi
	lda scrollmap_bank
	sta prg_bank_8000
	jsr ApplyPrg8000
	ldy #$00
	lda (ptr0),y
	sta map_height
	iny
	lda (ptr0),y
	sta map_width
	iny
	lda (ptr0),y
	sta map_height_meta
	iny
	lda (ptr0),y
	sta map_height_meta_hi
	iny
	lda (ptr0),y
	sta map_width_meta
	iny
	lda (ptr0),y
	sta map_width_meta_hi
	iny
	lda (ptr0),y
	sta scrollmap_chr_bg0
	iny
	lda (ptr0),y
	sta scrollmap_chr_bg1
	iny
	lda (ptr0),y
	sta scrollmap_chrhigh
	iny
	lda (ptr0),y
	sta scrollmap_hdr9
	iny
	lda (ptr0),y
	sta scrollmap_screens
	iny
	lda (ptr0),y
	sta scrollmap_screens_hi
	iny
	lda (ptr0),y
	sta scrollmap_metatiles
	iny
	lda (ptr0),y
	sta scrollmap_metatiles_hi
	iny
	lda (ptr0),y
	sta scrollmap_pal_ptr
	iny
	lda (ptr0),y
	sta scrollmap_pal_ptr_hi
	iny
	lda (ptr0),y
	sta scrollmap_screen_flags
	iny
	lda (ptr0),y
	sta scrollmap_screen_flags_hi
	iny
	lda (ptr0),y
	sta scrollmap_coll_screens
	iny
	lda (ptr0),y
	sta scrollmap_coll_screens_hi
	iny
	lda (ptr0),y
	sta scrollmap_coll_blocks
	iny
	lda (ptr0),y
	sta scrollmap_coll_blocks_hi
	lda #$00
	sta scroll_y
	sta scroll_x
	sta cam_tile_row
	sta cam_tile_col
	lda #$00
	sta scrollmap_unused92
	sta scrollmap_unused93
	sta scroll_flags
	lda vt_videoctrl_shadow
	and #$6D
	ora #$04
	ora scrollmap_videoctrl
	sta vt_videoctrl_shadow
.ifdef NES_PORT
@port11:
	sta port_dummy
	.res 3 - (* - @port11), $EA
.else
@port11:
	sta VT_VIDEOCTRL
	.assert * - @port11 = 3, error, "NES_PORT patch size"
.endif
	lda vt_videoctrl_shadow
	and #$10
	beq @LEC41
	lda chr_base
	clc
	adc #$02
	asl a
	clc
	adc scrollmap_chr_bg0
	sta scrollmap_chr_bg0
	lda chr_base
	clc
	adc #$02
	asl a
	clc
	adc scrollmap_chr_bg1
	sta scrollmap_chr_bg1
@LEC41:
	lda vt_videoctrl_shadow
	and #$10
	bne @LEC63
	lda chr_base
	clc
	adc #$02
	asl a
	asl a
	asl a
	asl a
	clc
	adc scrollmap_chr_bg0
	sta scrollmap_chr_bg0
	lda chr_base
	clc
	adc #$02
	asl a
	asl a
	asl a
	asl a
	clc
	adc scrollmap_chr_bg1
	sta scrollmap_chr_bg1
@LEC63:
	lda scrollmap_chr_bg0
	sta chr_bank_bg0
	lda scrollmap_chr_bg1
	sta chr_bank_bg1
	jsr ApplyChrBanks
	lda vt_chrhigh_shadow
	and #$F7
	ora scrollmap_chrhigh
	sta vt_chrhigh_shadow
.ifdef NES_PORT
@port15:
	sta port_dummy
	.res 3 - (* - @port15), $EA
.else
@port15:
	sta VT_CHRHIGH
	.assert * - @port15 = 3, error, "NES_PORT patch size"
.endif
	jsr ScrollMapFillScreen
	lda scrollmap_pal_ptr
	sta ptr2
	lda scrollmap_pal_ptr_hi
	sta ptr2_hi
	ldy #$00
	ldx #$00
@LEC88:
	lda (ptr2),y
	sta palette_buf,x
	iny
	lda (ptr2),y
	sta palette_buf_hi,x
	iny
	inx
	cpx #$10
	bne @LEC88
	ldx #$00
@LEC9B:
	lda (ptr2),y
	sta pal_bg_c4_7,x
	iny
	lda (ptr2),y
	sta pal_hi_bg_c4_7,x
	iny
	inx
	cpx #$10
	bne @LEC9B
	ldx #$00
@LECAE:
	lda (ptr2),y
	sta pal_bg_c8_11,x
	iny
	lda (ptr2),y
	sta pal_hi_bg_c8_11,x
	iny
	inx
	cpx #$10
	bne @LECAE
	ldx #$00
@LECC1:
	lda (ptr2),y
	sta pal_bg_c12_15,x
	iny
	lda (ptr2),y
	sta pal_hi_bg_c12_15,x
	iny
	inx
	cpx #$10
	bne @LECC1
	lda palette_buf
	sta pal_bg2_c0
	sta pal_spr_c0_3
	sta pal_spr2_c0
	jsr WaitVblankPoll
	jsr UploadPalette
	lda scroll_x
	sta PPUSCROLL
	lda scroll_y
	sta PPUSCROLL
	lda vt_videoctrl_shadow
.ifdef NES_PORT
@port12:
	sta port_dummy
	.res 3 - (* - @port12), $EA
.else
@port12:
	sta VT_VIDEOCTRL
	.assert * - @port12 = 3, error, "NES_PORT patch size"
.endif
	lda ppuctrl_shadow
	sta PPUCTRL
	lda ppumask_shadow
	sta PPUMASK
	lda scrollmap_attr_bank
	sta prg_bank_8000
	jsr ApplyPrg8000
	lda cam_screen_row
	sta build_screen_row
	lda cam_screen_col
	sta build_screen_col
	lda cam_meta_row
	sta build_meta_row
	lda cam_meta_col
	sta build_meta_col
	lda cam_tile_row
	sta build_tile_row
	lda cam_tile_col
	sta build_tile_col
	jsr GetMapScreenFlags
	sta scroll_allow
	rts
; unreferenced: draw 30 rows with BuildMapRow/FlushRowBuffer (NMI off), row twin of ScrollMapFillScreen
ScrollMapFillRows:  ; (not seen executing; found by linear sweep)
	lda cam_screen_row
	sta build_screen_row
	lda cam_meta_row
	sta build_meta_row
	lda cam_tile_row
	sta build_tile_row
	lda #$1E
@LED30:  ; (not seen executing; found by linear sweep)
	pha
	lda cam_screen_col
	sta build_screen_col
	lda cam_meta_col
	sta build_meta_col
	lda cam_tile_col
	sta build_tile_col
	jsr BuildMapRow
	jsr WaitVblankPoll
	jsr FlushRowBuffer
	inc build_tile_row
	lda build_tile_row
	cmp #$1E
	bne @LED50
	lda #$00
@LED50:  ; (not seen executing; found by linear sweep)
	sta build_tile_row
	and #$01
	bne @LED64
	inc build_meta_row
	lda build_meta_row
	cmp #$10
	bcc @LED64
	lda #$00
	sta build_meta_row
	inc build_screen_row
@LED64:  ; (not seen executing; found by linear sweep)
	pla
	sec
	sbc #$01
	bne @LED30
	rts
; draw 32 columns with NMI off (initial screen)
ScrollMapFillScreen:
	lda cam_screen_col
	sta build_screen_col
	lda cam_meta_col
	sta build_meta_col
	lda cam_tile_col
	sta build_tile_col
	lda #$20
@LED79:
	pha
	lda cam_screen_row
	sta build_screen_row
	lda cam_meta_row
	sta build_meta_row
	lda cam_tile_row
	sta build_tile_row
	jsr BuildMapColumn
	jsr WaitVblankPoll
	jsr FlushColumnBuffer
	jsr FlushVramQueue
	inc build_tile_col
	lda build_tile_col
	and #$3F
	sta build_tile_col
	and #$01
	bne @LEDAC
	inc build_meta_col
	lda build_meta_col
	cmp #$10
	bcc @LEDAC
	lda #$00
	sta build_meta_col
	inc build_screen_col
@LEDAC:
	pla
	sec
	sbc #$01
	bne @LED79
	rts
; build one 32-tile row into row_buffer + queue its attributes
BuildMapRow:  ; (not seen executing; reached by static analysis)
	jsr MapCalcRowBase
	lda #$10
	sta ptr4
@LEDBA:  ; (not seen executing; reached by static analysis)
	jsr MapCalcScreenOffset
	jsr MapCalcMetatileIndex
	jsr GetMetatilePtr
	lda build_tile_col
	and #$1F
	tax
	lda (ptr2),y
	sta row_buffer,x
	iny
	inx
	lda (ptr2),y
	sta row_buffer,x
	jsr SetMetatileAttrRow
	inc build_tile_col
	inc build_tile_col
	lda build_tile_col
	and #$1F
	sta build_tile_col
	and #$01
	bne @LEDF3
	inc build_meta_col
	lda build_meta_col
	cmp #$10
	bcc @LEDF3
	lda #$00
	sta build_meta_col
	inc build_screen_col
@LEDF3:  ; (not seen executing; reached by static analysis)
	dec ptr4
	bne @LEDBA
	lda scroll_flags
	ora #$10
	sta scroll_flags
	lda build_tile_row
	sta row_buf_vram
	lda #$00
	sta row_buf_vram_hi
	asl row_buf_vram
	rol row_buf_vram_hi
	asl row_buf_vram
	rol row_buf_vram_hi
	asl row_buf_vram
	rol row_buf_vram_hi
	asl row_buf_vram
	rol row_buf_vram_hi
	asl row_buf_vram
	rol row_buf_vram_hi
	lda row_buf_vram_hi
	clc
	adc #$20
	sta row_buf_vram_hi
	lda #$23
	sta ptr0_hi
	lda build_tile_col
	lsr a
	lsr a
	clc
	adc #$C0
	sta ptr0
	lda build_tile_row
	and #$1C
	asl a
	clc
	adc ptr0
	sta ptr0
	lda #$08
	sta tmp1
	lda ptr0
	and #$3F
	tay
	ldx vram_queue_write
@LEE42:  ; (not seen executing; reached by static analysis)
	lda ptr0_hi
	sta vram_queue,x
	inx
	lda ptr0
	sta vram_queue,x
	inx
	lda #$00
	sta vram_queue,x
	inx
	lda attr_shadow,y
	sta vram_queue,x
	inx
	lda ptr0
	clc
	adc #$01
	sta ptr0
	tya
	clc
	adc #$01
	tay
	dec tmp1
	bne @LEE42
	stx vram_queue_write
	rts
; build one column into col_buffer + queue its attributes
BuildMapColumn:
	jsr MapCalcRowBase
	lda #$0F
	sta ptr4
@LEE75:
	jsr MapCalcScreenOffset
	jsr MapCalcMetatileIndex
	jsr GetMetatilePtr
	lda build_tile_row
	and #$1F
	tax
	lda (ptr2),y
	sta col_buffer,x
	iny
	iny
	inx
	lda (ptr2),y
	sta col_buffer,x
	jsr SetMetatileAttribute
	inc build_tile_row
	inc build_tile_row
	lda build_tile_row
	cmp #$1E
	bne @LEE9F
	lda #$00
@LEE9F:
	sta build_tile_row
	and #$01
	bne @LEEB3
	inc build_meta_row
	lda build_meta_row
	cmp #$10
	bcc @LEEB3
	lda #$00
	sta build_meta_row
	inc build_screen_row
@LEEB3:
	dec ptr4
	bne @LEE75
	lda scroll_flags
	ora #$20
	sta scroll_flags
	lda build_tile_col
	sta col_buf_vram
	lda #$20
	sta col_buf_vram_hi
	lda #$23
	sta ptr0_hi
	lda build_tile_col
	lsr a
	lsr a
	clc
	adc #$C0
	sta ptr0
	lda #$08
	sta tmp1
	lda build_tile_col
	lsr a
	lsr a
	tay
	ldx vram_queue_write
@LEEDD:
	lda ptr0_hi
	sta vram_queue,x
	inx
	lda ptr0
	sta vram_queue,x
	inx
	lda #$00
	sta vram_queue,x
	inx
	lda attr_shadow,y
	sta vram_queue,x
	inx
	lda ptr0
	clc
	adc #$08
	sta ptr0
	tya
	clc
	adc #$08
	tay
	dec tmp1
	bne @LEEDD
	stx vram_queue_write
	rts
; ptr1 = build_screen_row * map_width * 2 (Mul8), ptr1_hi = build_screen_row
MapCalcRowBase:
	lda build_screen_row
	sta ptr0
	lda map_width
	asl a
	sta ptr0_hi
	jsr Mul8
	lda build_screen_row
	sta ptr1_hi
	rts
; tmp3 = offset of the (build_screen_row, build_screen_col) word in the screen pointer table
MapCalcScreenOffset:
	lda ptr1
	sta tmp3
	lda build_screen_row
	cmp ptr1_hi
	beq MapAddScreenCol
	bcc @LEF34
	lda tmp3
	clc
	adc map_width
	clc
	adc map_width
	sta tmp3
	jsr MapAddScreenCol
	rts
@LEF34:  ; (not seen executing; reached by static analysis)
	lda tmp3
	sec
	sbc map_width
	sec
	sbc map_width
	sta tmp3
	jsr MapAddScreenCol
	rts
; tmp3 += build_screen_col * 2
MapAddScreenCol:
	lda build_screen_col
	asl a
	clc
	adc tmp3
	sta tmp3
	rts
; tmp2 = build_meta_row * 16 + build_meta_col (index into a 16x15 screen)
MapCalcMetatileIndex:
	lda build_meta_row
	asl a
	asl a
	asl a
	asl a
	clc
	adc build_meta_col
	sta tmp2
	rts
; $04/$05 -> 5-byte metatile record, Y = quadrant (0 TL,1 TR,2 BL,3 BR)
GetMetatilePtr:
	lda tmp3
	tay
	lda (scrollmap_screens),y
	sta ptr2
	iny
	lda (scrollmap_screens),y
	sta ptr2_hi
	ldy tmp2
	lda (ptr2),y
	sta ptr2
	sta ptr0
	lda #$00
	sta ptr2_hi
	sta ptr0_hi
	asl ptr2
	rol ptr2_hi
	asl ptr2
	rol ptr2_hi
	lda ptr2
	clc
	adc ptr0
	sta ptr2
	lda ptr2_hi
	adc ptr0_hi
	sta ptr2_hi
	lda ptr2
	clc
	adc scrollmap_metatiles
	sta ptr2
	lda ptr2_hi
	adc scrollmap_metatiles_hi
	sta ptr2_hi
	lda build_tile_row
	and #$01
	asl a
	tay
	lda build_tile_col
	and #$01
	beq @LEFA0
	iny
@LEFA0:
	rts
; unreferenced: 2 collision bytes of the current 8x8 cell row -> WRAM $7C00 grid (+0, +1)
StoreCollisionPairH:  ; (not seen executing; found by linear sweep)
	lda tmp3
	tay
	lda (scrollmap_coll_screens),y
	sta ptr2
	iny
	lda (scrollmap_coll_screens),y
	sta ptr2_hi
	ldy tmp2
	lda (ptr2),y
	sta ptr2
	lda #$00
	sta ptr2_hi
	asl ptr2
	rol ptr2_hi
	asl ptr2
	rol ptr2_hi
	lda ptr2
	clc
	adc scrollmap_coll_blocks
	sta ptr2
	lda ptr2_hi
	adc scrollmap_coll_blocks_hi
	sta ptr2_hi
	lda build_tile_row
	and #$01
	asl a
	tay
	lda build_tile_col
	and #$01
	beq @LEFD9
	iny
@LEFD9:  ; (not seen executing; found by linear sweep)
	lda (ptr2),y
	pha
	iny
	lda (ptr2),y
	pha
	lda build_tile_row
	sta ptr2
	lda #$00
	sta ptr2_hi
	asl ptr2
	rol ptr2_hi
	asl ptr2
	rol ptr2_hi
	asl ptr2
	rol ptr2_hi
	asl ptr2
	rol ptr2_hi
	asl ptr2
	rol ptr2_hi
	lda ptr2
	clc
	adc build_tile_col
	sta ptr2
	lda ptr2_hi
	clc
	adc #$7C
	sta ptr2_hi
	pla
	ldy #$00
	sta (ptr2),y
	pla
	ldy #$01
	sta (ptr2),y
	rts
; unreferenced: 2 collision bytes of the current cell column -> WRAM $7C00 grid (+0, +$20)
StoreCollisionPairV:  ; (not seen executing; found by linear sweep)
	lda tmp3
	tay
	lda (scrollmap_coll_screens),y
	sta ptr2
	iny
	lda (scrollmap_coll_screens),y
	sta ptr2_hi
	ldy tmp2
	lda (ptr2),y
	sta ptr2
	lda #$00
	sta ptr2_hi
	asl ptr2
	rol ptr2_hi
	asl ptr2
	rol ptr2_hi
	lda ptr2
	clc
	adc scrollmap_coll_blocks
	sta ptr2
	lda ptr2_hi
	adc scrollmap_coll_blocks_hi
	sta ptr2_hi
	lda build_tile_row
	and #$01
	asl a
	tay
	lda build_tile_col
	and #$01
	beq @LF04D
	iny
@LF04D:  ; (not seen executing; found by linear sweep)
	lda (ptr2),y
	pha
	iny
	iny
	lda (ptr2),y
	pha
	lda build_tile_row
	sta ptr2
	lda #$00
	sta ptr2_hi
	asl ptr2
	rol ptr2_hi
	asl ptr2
	rol ptr2_hi
	asl ptr2
	rol ptr2_hi
	asl ptr2
	rol ptr2_hi
	asl ptr2
	rol ptr2_hi
	lda ptr2
	clc
	adc build_tile_col
	sta ptr2
	lda ptr2_hi
	clc
	adc #$7C
	sta ptr2_hi
	pla
	ldy #$00
	sta (ptr2),y
	pla
	ldy #$20
	sta (ptr2),y
	rts
; if scroll_flags == $80: clamp dx/dy, move scroll, build new row/column
ScrollEngineStep:
	lda scroll_flags
	cmp #$00
	beq @LF0F3
	cmp #$FF
	beq @LF0F3
	cmp #$80
	bne @LF0F3
	lda scrollmap_attr_bank
	sta prg_bank_8000
	jsr ApplyPrg8000
	jsr ScrollReloadAllow
	jsr ScrollClampMapEdges
	jsr ScrollClampScreenFlags
	jsr ScrollApplySpeed
	lda scrollmap_bank
	sta prg_bank_8000
	jsr ApplyPrg8000
	jsr ScrollBuildRightColumn
	jsr ScrollBuildLeftColumn
	jsr ScrollBuildBottomRow
	jsr ScrollBuildTopRow
	jsr ScrollAdvanceCamera
	lda #$00
	sta ptr0_hi
	lda scroll_dy
	bpl @LF0CD
	lda #$FF
	sta ptr0_hi
@LF0CD:
	lda cam_y
	clc
	adc scroll_dy
	sta cam_y
	lda cam_y_hi
	adc ptr0_hi
	sta cam_y_hi
	lda #$00
	sta ptr0_hi
	lda scroll_dx
	bpl @LF0E6
	lda #$FF
	sta ptr0_hi
@LF0E6:
	lda cam_x
	clc
	adc scroll_dx
	sta cam_x
	lda cam_x_hi
	adc ptr0_hi
	sta cam_x_hi
@LF0F3:
	rts
; add scroll_dx/dy to scroll_x/y where scroll_allow permits; set scroll_flags bits 0-3 on a new 8-px column/row
ScrollApplySpeed:
	lda scroll_allow
	and #$01
	beq @LF114
	lda scroll_dx
	cmp #$80
	bcs @LF114
	lda scroll_x
	clc
	adc scroll_dx
	sta scroll_x
	lsr a
	lsr a
	lsr a
	cmp cam_tile_col
	beq @LF114
	lda scroll_flags
	ora #$01
	sta scroll_flags
@LF114:
	lda scroll_allow
	and #$02
	beq @LF134
	lda scroll_dx
	cmp #$80
	bcc @LF134
	lda scroll_x
	clc
	adc scroll_dx
	sta scroll_x
	lsr a
	lsr a
	lsr a
	cmp cam_tile_col
	beq @LF134
	lda scroll_flags
	ora #$02
	sta scroll_flags
@LF134:
	lda scroll_allow
	and #$04
	beq @LF15A
	lda scroll_dy
	cmp #$80
	bcs @LF15A
	lda scroll_y
	clc
	adc scroll_dy
	cmp #$F0
	bcc @LF14B
	lda #$00
@LF14B:
	sta scroll_y
	lsr a
	lsr a
	lsr a
	cmp cam_tile_row
	beq @LF15A
	lda scroll_flags
	ora #$04
	sta scroll_flags
@LF15A:
	lda scroll_allow
	and #$08
	beq @LF17F
	lda scroll_dy
	cmp #$80
	bcc @LF17F
	lda scroll_y
	clc
	adc scroll_dy
	bcs @LF170
	sec
	sbc #$10
@LF170:  ; (not seen executing; reached by static analysis)
	sta scroll_y
	lsr a
	lsr a
	lsr a
	cmp cam_tile_row
	beq @LF17F
	lda scroll_flags
	ora #$08
	sta scroll_flags
@LF17F:
	rts
; step cam_tile/meta/screen row/col for the pending scroll_flags bits (wraps if map_wrap)
ScrollAdvanceCamera:
	lda scroll_flags
	and #$01
	beq @LF1B0
	inc cam_tile_col
	lda cam_tile_col
	and #$1F
	sta cam_tile_col
	and #$01
	bne @LF1B0
	inc cam_meta_col
	lda cam_meta_col
	cmp #$10
	bcc @LF1B0
	lda #$00
	sta cam_meta_col
	inc cam_screen_col
	lda map_wrap
	and #$40
	beq @LF1B0
	lda cam_screen_col
	cmp map_width
	bne @LF1B0
	lda #$00
	sta cam_screen_col
@LF1B0:
	lda scroll_flags
	and #$02
	beq @LF1E3
	dec cam_tile_col
	lda cam_tile_col
	and #$1F
	sta cam_tile_col
	and #$01
	beq @LF1E3
	dec cam_meta_col
	lda cam_meta_col
	cmp #$FF
	bcc @LF1E3
	lda #$0F
	sta cam_meta_col
	dec cam_screen_col
	lda map_wrap
	and #$40
	beq @LF1E3
	lda cam_screen_col
	cmp #$FF
	bne @LF1E3
	lda map_width
	sec
	sbc #$01
	sta cam_screen_col
@LF1E3:
	lda scroll_flags
	and #$04
	beq @LF217
	inc cam_tile_row
	lda cam_tile_row
	cmp #$1E
	bne @LF1F3
	lda #$00
@LF1F3:  ; (not seen executing; reached by static analysis)
	sta cam_tile_row
	and #$01
	bne @LF217
	inc cam_meta_row
	lda cam_meta_row
	cmp #$10
	bcc @LF217
	lda #$00
	sta cam_meta_row
	inc cam_screen_row
	lda map_wrap
	and #$80
	beq @LF217
	lda cam_screen_row
	cmp map_height
	bne @LF217
	lda #$00
	sta cam_screen_row
@LF217:
	lda scroll_flags
	and #$08
	beq @LF24E
	dec cam_tile_row
	lda cam_tile_row
	cmp #$FF
	bne @LF227
	lda #$1D
@LF227:  ; (not seen executing; reached by static analysis)
	sta cam_tile_row
	and #$01
	beq @LF24E
	dec cam_meta_row
	lda cam_meta_row
	cmp #$FF
	bcc @LF24E
	lda #$0F
	sta cam_meta_row
	dec cam_screen_row
	lda map_wrap
	and #$80
	beq @LF24E
	lda cam_screen_row
	cmp #$FF
	bne @LF24E
	lda map_height
	sec
	sbc #$01
	sta cam_screen_row
@LF24E:
	rts
; scroll_flags bit 0: BuildMapColumn for the column entering on the right
ScrollBuildRightColumn:
	lda scroll_flags
	and #$01
	beq @LF28D
	lda cam_screen_row
	sta build_screen_row
	lda cam_screen_col
	sta build_screen_col
	lda cam_meta_row
	sta build_meta_row
	lda cam_meta_col
	clc
	adc #$10
	cmp #$10
	bcc @LF27B
	inc build_screen_col
	pha
	lda build_screen_col
	cmp map_width
	bne @LF277
	lda #$00
	sta build_screen_col
@LF277:
	pla
	sec
	sbc #$10
@LF27B:
	sta build_meta_col
	lda cam_tile_row
	sta build_tile_row
	lda cam_tile_col
	clc
	adc #$20
	and #$1F
	sta build_tile_col
	jsr BuildMapColumn
@LF28D:
	rts
; scroll_flags bit 1: BuildMapColumn at the camera's left column
ScrollBuildLeftColumn:
	lda scroll_flags
	and #$02
	beq @LF2AF
	lda cam_screen_row
	sta build_screen_row
	lda cam_screen_col
	sta build_screen_col
	lda cam_meta_row
	sta build_meta_row
	lda cam_meta_col
	sta build_meta_col
	lda cam_tile_row
	sta build_tile_row
	lda cam_tile_col
	sta build_tile_col
	jsr BuildMapColumn
@LF2AF:
	rts
; scroll_flags bit 2: BuildMapRow for the row entering at the bottom
ScrollBuildBottomRow:
	lda scroll_flags
	and #$04
	beq @LF2F3
	lda cam_screen_row
	sta build_screen_row
	lda cam_screen_col
	sta build_screen_col
	lda cam_meta_row
	clc
	adc #$0F
	cmp #$10
	bcc @LF2D8
	inc build_screen_row
	pha
	lda build_screen_row
	cmp map_height
	bne @LF2D4
	lda #$00
	sta build_screen_row
@LF2D4:  ; (not seen executing; reached by static analysis)
	pla
	sec
	sbc #$10
@LF2D8:  ; (not seen executing; reached by static analysis)
	sta build_meta_row
	lda cam_meta_col
	sta build_meta_col
	lda cam_tile_row
	clc
	adc #$1E
	cmp #$1E
	bcc @LF2EA
	sec
	sbc #$1E
@LF2EA:  ; (not seen executing; reached by static analysis)
	sta build_tile_row
	lda cam_tile_col
	sta build_tile_col
	jsr BuildMapRow
@LF2F3:
	rts
; scroll_flags bit 3: BuildMapRow at the camera's top row
ScrollBuildTopRow:
	lda scroll_flags
	and #$08
	beq @LF315
	lda cam_screen_row
	sta build_screen_row
	lda cam_screen_col
	sta build_screen_col
	lda cam_meta_row
	sta build_meta_row
	lda cam_meta_col
	sta build_meta_col
	lda cam_tile_row
	sta build_tile_row
	lda cam_tile_col
	sta build_tile_col
	jsr BuildMapRow
@LF315:
	rts
; stop scroll_dx/dy at the outer map edges (unless map_wrap)
ScrollClampMapEdges:
	lda map_wrap
	and #$40
	bne @LF359
	lda scroll_dx
	cmp #$80
	bcs @LF33B
	lda #$10
	sta tmp1
	jsr MapColPastEdge
	bcc @LF33B
	lda scroll_x
	and #$0F
	beq @LF337
	lda scroll_allow
	and #$01
	bne @LF33B
@LF337:
	lda #$00
	sta scroll_dx
@LF33B:
	lda scroll_dx
	cmp #$80
	bcc @LF359
	lda cam_screen_col
	bne @LF359
	lda cam_meta_col
	bne @LF359
	lda scroll_x
	and #$0F
	beq @LF355
	lda scroll_allow
	and #$02
	bne @LF359
@LF355:  ; (not seen executing; reached by static analysis)
	lda #$00
	sta scroll_dx
@LF359:
	lda map_wrap
	and #$80
	bne @LF39C
	lda scroll_dy
	cmp #$80
	bcs @LF37E
	lda #$0F
	sta tmp1
	jsr MapRowPastEdge
	bcc @LF37E
	lda scroll_y
	and #$0F
	beq @LF37A
	lda scroll_allow
	and #$04
	bne @LF37E
@LF37A:
	lda #$00
	sta scroll_dy
@LF37E:
	lda scroll_dy
	cmp #$80
	bcc @LF39C
	lda cam_screen_row
	bne @LF39C
	lda cam_meta_row
	bne @LF39C
	lda scroll_y
	and #$0F
	beq @LF398
	lda scroll_allow
	and #$08
	bne @LF39C
@LF398:  ; (not seen executing; reached by static analysis)
	lda #$00
	sta scroll_dy
@LF39C:
	rts
; flags byte of map screen (row $60, col $61) from ($7A)
GetMapScreenFlags:
	lda build_screen_row
	sta ptr0
	lda map_width
	sta ptr0_hi
	jsr Mul8
	lda ptr1
	clc
	adc build_screen_col
	tay
	lda (scrollmap_screen_flags),y
	rts
; trim scroll_dx/dy to the 8-px boundary when the next screen forbids that direction
ScrollClampScreenFlags:
	lda map_wrap
	and #$40
	bne @LF426
	lda scroll_dx
	cmp #$80
	bcs @LF3F0
	lda build_tile_col
	and #$01
	beq @LF3F0
	lda scroll_x
	clc
	adc scroll_dx
	lsr a
	lsr a
	lsr a
	cmp build_tile_col
	beq @LF3F0
	lda #$11
	sta tmp1
	jsr MapColPastEdge
	bcs @LF3E7
	lda build_meta_col
	cmp #$0F
	bcc @LF3F0
	inc build_screen_col
	jsr GetMapScreenFlags
	and #$01
	bne @LF3F0
@LF3E7:
	lda #$08
	sec
	sbc scroll_x
	and #$07
	sta scroll_dx
@LF3F0:
	lda scroll_dx
	cmp #$80
	bcc @LF426
	lda build_tile_col
	and #$01
	bne @LF426
	lda scroll_x
	clc
	adc scroll_dx
	lsr a
	lsr a
	lsr a
	cmp build_tile_col
	beq @LF426
	lda build_screen_col
	ora build_meta_col
	beq @LF41B
	lda build_meta_col
	bne @LF426
	dec build_screen_col
	jsr GetMapScreenFlags
	and #$02
	bne @LF426
@LF41B:  ; (not seen executing; reached by static analysis)
	lda scroll_x
	and #$07
	eor #$FF
	clc
	adc #$01
	sta scroll_dx
@LF426:
	lda map_wrap
	and #$80
	bne @LF49B
	lda scroll_dy
	cmp #$80
	bcs @LF465
	lda build_tile_row
	and #$01
	beq @LF465
	lda scroll_y
	clc
	adc scroll_dy
	lsr a
	lsr a
	lsr a
	cmp build_tile_row
	beq @LF465
	lda #$10
	sta tmp1
	jsr MapRowPastEdge
	bcs @LF45C
	lda build_meta_row
	cmp #$0E
	bcc @LF465
	inc build_screen_row
	jsr GetMapScreenFlags
	and #$04
	bne @LF465
@LF45C:  ; (not seen executing; reached by static analysis)
	lda #$08
	sec
	sbc scroll_y
	and #$07
	sta scroll_dy
@LF465:
	lda scroll_dy
	cmp #$80
	bcc @LF49B
	lda build_tile_row
	and #$01
	bne @LF49B
	lda scroll_y
	clc
	adc scroll_dy
	lsr a
	lsr a
	lsr a
	cmp build_tile_row
	beq @LF49B
	lda build_screen_row
	ora build_meta_row
	beq @LF490
	lda build_meta_row
	bne @LF49B
	dec build_screen_row
	jsr GetMapScreenFlags
	and #$08
	bne @LF49B
@LF490:  ; (not seen executing; reached by static analysis)
	lda scroll_y
	and #$07
	eor #$FF
	clc
	adc #$01
	sta scroll_dy
@LF49B:
	rts
; copy cam_* to build_*; at 16-px boundaries reload scroll_allow from GetMapScreenFlags
ScrollReloadAllow:
	lda cam_screen_row
	sta build_screen_row
	lda cam_screen_col
	sta build_screen_col
	lda cam_meta_row
	sta build_meta_row
	lda cam_meta_col
	sta build_meta_col
	lda cam_tile_row
	sta build_tile_row
	lda cam_tile_col
	sta build_tile_col
	lda scroll_allow
	and #$80
	bne @LF4F8
	lda build_meta_row
	bne @LF4D9
	lda build_tile_row
	and #$01
	bne @LF4D9
	lda scroll_y
	and #$07
	bne @LF4D9
	lda scroll_allow
	and #$03
	sta scroll_allow
	jsr GetMapScreenFlags
	and #$0C
	ora scroll_allow
	sta scroll_allow
@LF4D9:
	lda build_meta_col
	bne @LF4F8
	lda build_tile_col
	and #$01
	bne @LF4F8
	lda scroll_x
	and #$07
	bne @LF4F8
	lda scroll_allow
	and #$0C
	sta scroll_allow
	jsr GetMapScreenFlags
	and #$03
	ora scroll_allow
	sta scroll_allow
@LF4F8:
	rts
; carry set if cam_screen_col*16 + cam_meta_col + tmp1 >= map_width_meta
MapColPastEdge:
	lda cam_screen_col
	sta ptr0
	lda #$00
	sta ptr0_hi
	asl ptr0
	rol ptr0_hi
	asl ptr0
	rol ptr0_hi
	asl ptr0
	rol ptr0_hi
	asl ptr0
	rol ptr0_hi
	lda ptr0
	clc
	adc cam_meta_col
	sta ptr0
	lda ptr0_hi
	adc #$00
	sta ptr0_hi
	lda ptr0
	clc
	adc tmp1
	sta ptr0
	lda ptr0_hi
	adc #$00
	sta ptr0_hi
	lda ptr0
	sec
	sbc map_width_meta
	lda ptr0_hi
	sbc map_width_meta_hi
	rts
; carry set if cam_screen_row*16 + cam_meta_row + tmp1 >= map_height_meta
MapRowPastEdge:
	lda cam_screen_row
	sta ptr0
	lda #$00
	sta ptr0_hi
	asl ptr0
	rol ptr0_hi
	asl ptr0
	rol ptr0_hi
	asl ptr0
	rol ptr0_hi
	asl ptr0
	rol ptr0_hi
	lda ptr0
	clc
	adc cam_meta_row
	sta ptr0
	lda ptr0_hi
	adc #$00
	sta ptr0_hi
	lda ptr0
	clc
	adc tmp1
	sta ptr0
	lda ptr0_hi
	adc #$00
	sta ptr0_hi
	lda ptr0
	sec
	sbc map_height_meta
	lda ptr0_hi
	sbc map_height_meta_hi
	rts
; byte-identical copy of SetMetatileAttribute, used by BuildMapRow
SetMetatileAttrRow:  ; (not seen executing; reached by static analysis)
	lda build_tile_row
	and #$1C
	asl a
	asl a
	asl a
	ora build_tile_col
	lsr a
	lsr a
	tax
	lda build_tile_col
	and #$02
	lsr a
	lsr a
	php
	lda build_tile_row
	and #$02
	lsr a
	plp
	rol a
	asl a
	asl a
	ldy #$04
	clc
	adc (ptr2),y
	tay
	lda attr_shadow,x
	and MetatileAttrClear,y
	ora MetatileAttrBits,y
	sta attr_shadow,x
	rts
; metatile byte 4 (palette) -> attribute_shadow
SetMetatileAttribute:
	lda build_tile_row
	and #$1C
	asl a
	asl a
	asl a
	ora build_tile_col
	lsr a
	lsr a
	tax
	lda build_tile_col
	and #$02
	lsr a
	lsr a
	php
	lda build_tile_row
	and #$02
	lsr a
	plp
	rol a
	asl a
	asl a
	ldy #$04
	clc
	adc (ptr2),y
	tay
	lda attr_shadow,x
	and MetatileAttrClear,y
	ora MetatileAttrBits,y
	sta attr_shadow,x
	rts
; 16 bytes: palette v in quadrant q (SetMetatileAttribute; copy of AttrQuadrantBits)
MetatileAttrBits:
	.byte $00
; unaccessed: $F5D0-$F5D2 (3 bytes)
	.byte $01,$02,$03
	.byte $00
; unaccessed: $F5D4-$F5D6 (3 bytes)
	.byte $04,$08,$0C
	.byte $00
; unaccessed: $F5D8-$F5DA (3 bytes)
	.byte $10,$20,$30
	.byte $00
; unaccessed: $F5DC-$F5DE (3 bytes)
	.byte $40,$80,$C0
; 16 bytes: quadrant clear masks (SetMetatileAttribute; copy of AttrQuadrantClear)
MetatileAttrClear:
	.byte $FC
; unaccessed: $F5E0-$F5E2 (3 bytes)
	.byte $FC,$FC,$FC
	.byte $F3
; unaccessed: $F5E4-$F5E6 (3 bytes)
	.byte $F3,$F3,$F3
	.byte $CF
; unaccessed: $F5E8-$F5EA (3 bytes)
	.byte $CF,$CF,$CF
	.byte $3F
; unaccessed: $F5EC-$F5EE (3 bytes)
	.byte $3F,$3F,$3F
; A = attribute/collision byte at world y $12/$13, x $14/$15 (bank $94)
GetMapAttrAt:
	lda prg_bank_8000
	pha
	lda scrollmap_attr_bank
	sta prg_bank_8000
	jsr ApplyPrg8000
	lda arg1
	sta ptr0
	lda map_width
	sta ptr0_hi
	jsr Mul8
	lda ptr1
	clc
	adc arg3
	asl a
	tay
	lda (scrollmap_coll_screens),y
	sta ptr2
	iny
	lda (scrollmap_coll_screens),y
	sta ptr2_hi
	lda arg0
	and #$F0
	sta tmp1
	lda arg2
	lsr a
	lsr a
	lsr a
	lsr a
	clc
	adc tmp1
	tay
	lda (ptr2),y
	sta ptr2
	lda #$00
	sta ptr2_hi
	asl ptr2
	rol ptr2_hi
	asl ptr2
	rol ptr2_hi
	lda ptr2
	clc
	adc scrollmap_coll_blocks
	sta ptr2
	lda ptr2_hi
	adc scrollmap_coll_blocks_hi
	sta ptr2_hi
	lda arg0
	and #$08
	lsr a
	lsr a
	sta tmp1
	lda arg2
	and #$08
	lsr a
	lsr a
	lsr a
	clc
	adc tmp1
	tay
	lda (ptr2),y
	tay
	pla
	sta prg_bank_8000
	jsr ApplyPrg8000
	tya
	rts
; unreferenced: A = metatile index at world y arg0/arg1, x arg2/arg3 (bank scrollmap_bank)
GetMapMetatileAt:  ; (not seen executing; found by linear sweep)
	lda prg_bank_8000
	pha
	lda scrollmap_bank
	sta prg_bank_8000
	jsr ApplyPrg8000
	lda arg1
	sta ptr0
	lda map_width
	sta ptr0_hi
	jsr Mul8
	lda ptr1
	clc
	adc arg3
	asl a
	tay
	lda (scrollmap_screens),y
	sta ptr2
	iny
	lda (scrollmap_screens),y
	sta ptr2_hi
	lda arg0
	and #$F0
	sta tmp1
	lda arg2
	lsr a
	lsr a
	lsr a
	lsr a
	clc
	adc tmp1
	tay
	lda (ptr2),y
	tay
	pla
	sta prg_bank_8000
	jsr ApplyPrg8000
	tya
	rts
; unreferenced: A = nametable tile of the 8x8 cell at that world position (metatile record lookup)
GetMapTileAt:  ; (not seen executing; found by linear sweep)
	lda prg_bank_8000
	pha
	lda scrollmap_bank
	sta prg_bank_8000
	jsr ApplyPrg8000
	lda arg1
	sta ptr0
	lda map_width
	sta ptr0_hi
	jsr Mul8
	lda ptr1
	clc
	adc arg3
	asl a
	tay
	lda (scrollmap_screens),y
	sta ptr2
	iny
	lda (scrollmap_screens),y
	sta ptr2_hi
	lda arg0
	and #$F0
	sta tmp1
	lda arg2
	lsr a
	lsr a
	lsr a
	lsr a
	clc
	adc tmp1
	tay
	lda (ptr2),y
	sta ptr2
	sta tmp1
	lda #$00
	sta ptr2_hi
	asl ptr2
	rol ptr2_hi
	asl ptr2
	rol ptr2_hi
	lda ptr2
	clc
	adc tmp1
	sta ptr2
	lda ptr2_hi
	adc #$00
	sta ptr2_hi
	lda ptr2
	clc
	adc scrollmap_metatiles
	sta ptr2
	lda ptr2_hi
	adc scrollmap_metatiles_hi
	sta ptr2_hi
	lda arg0
	and #$08
	lsr a
	lsr a
	sta tmp1
	lda arg2
	and #$08
	lsr a
	lsr a
	lsr a
	clc
	adc tmp1
	tay
	lda (ptr2),y
	tay
	pla
	sta prg_bank_8000
	jsr ApplyPrg8000
	tya
	rts
; unreferenced: queue tile 0 at the screen cell of world (arg0, arg2) minus camera; clobbers arg0-arg1
QueueBlankTileAt:  ; (not seen executing; found by linear sweep)
	lda #$00
	sta tmp1
	lda arg0
	clc
	adc scroll_y
	sec
	sbc cam_y
	lsr a
	lsr a
	lsr a
	sta arg0
	lda arg2
	clc
	adc scroll_x
	sec
	sbc cam_x
	lsr a
	lsr a
	lsr a
	sta arg2
	lda #$00
	sta arg1
	asl arg0
	rol arg1
	asl arg0
	rol arg1
	asl arg0
	rol arg1
	asl arg0
	rol arg1
	asl arg0
	rol arg1
	lda arg0
	clc
	adc arg2
	sta arg0
	lda arg1
	clc
	adc #$20
	sta arg1
	ldx vram_queue_write
	lda arg1
	sta vram_queue,x
	inx
	lda arg0
	sta vram_queue,x
	inx
	lda #$00
	ora #$40
	sta vram_queue,x
	inx
	lda tmp1
	sta vram_queue,x
	inx
	stx vram_queue_write
	rts
; unreferenced: draw 8 objects from WRAM tables $6020-$61EF
DrawObjects:  ; (not seen executing; found by linear sweep)
	lda nmi_flags
	ora #$20
	sta nmi_flags
	ldx #$00
	stx tmp2
@LF78B:  ; (not seen executing; found by linear sweep)
	ldx tmp2
	lda obj_flags,x
	and #$C0
	beq @LF7E1
	lda obj_msprite,x
	cmp #$FF
	beq @LF7E1
	lda obj_flags2,x
	and #$80
	bne @LF7C2
	lda obj_y,x
	sec
	sbc cam_y
	sta obj_screen_y,x
	lda obj_y_hi,x
	sbc cam_y_hi
	bne @LF7E1
	lda obj_x,x
	sec
	sbc cam_x
	sta obj_screen_x,x
	lda obj_x_hi,x
	sbc cam_x_hi
	bne @LF7E1
@LF7C2:  ; (not seen executing; found by linear sweep)
	lda obj_screen_y,x
	sta msprite_y
	lda obj_screen_x,x
	sta msprite_x
	lda saved_result,x
	sta msprite_attr
	lda obj_chr,x
	sta msprite_chr
	lda obj_bank,x
	sta prg_bank_8000
	jsr ApplyPrg8000
	jsr DrawObject
@LF7E1:  ; (not seen executing; found by linear sweep)
	ldx tmp2
	inx
	stx tmp2
	cpx #$08
	bne @LF78B
	lda nmi_flags
	and #$DF
	sta nmi_flags
	rts
; unreferenced: one object (palette/hitbox load + metasprite)
DrawObject:  ; (not seen executing; found by linear sweep)
	lda obj_msprite,x
	asl a
	tay
	lda $8001,y
	sta ptr2
	lda $8002,y
	sta ptr2_hi
	bcc @LF80C
	lda $8101,y
	sta ptr2
	lda $8102,y
	sta ptr2_hi
@LF80C:  ; (not seen executing; found by linear sweep)
	lda obj_reload,x
	and #$80
	beq @LF824
	jsr SetSpriteChrFromHeader
	jsr LoadMetaspritePalettes
	jsr LoadObjectHeaderData
	lda obj_reload,x
	and #$7F
	sta obj_reload,x
@LF824:  ; (not seen executing; found by linear sweep)
	jsr DrawMetaspriteData
	rts
; dead object system: metasprite header bytes $0A-$11 -> WRAM $6130-$6148/$61D0-$61E8 [X]
LoadObjectHeaderData:  ; (not seen executing; found by linear sweep)
	ldy #$0A
	lda (ptr2),y
	sta obj_hdr0A,x
	iny
	lda (ptr2),y
	sta obj_hdr0B,x
	iny
	lda (ptr2),y
	sta obj_hdr0C,x
	iny
	lda (ptr2),y
	sta obj_hdr0D,x
	iny
	lda (ptr2),y
	sta obj_hdr0E,x
	iny
	lda (ptr2),y
	sta obj_hdr0F,x
	iny
	lda (ptr2),y
	sta obj_hdr10,x
	iny
	lda (ptr2),y
	sta obj_hdr11,x
	rts
; (dead object system) metasprite header bytes 0-1 -> SetSpriteChrBanks
SetSpriteChrFromHeader:  ; (not seen executing; found by linear sweep)
	ldy #$00
	lda (ptr2),y
	sta ptr0
	iny
	lda (ptr2),y
	sta ptr0_hi
; $00/$01 = CHR address; msprite_chr: bits0-2 count, bits6-7 first slot
SetSpriteChrBanks:
	lsr ptr0_hi
	ror ptr0
	lsr ptr0_hi
	ror ptr0
	lsr ptr0_hi
	ror ptr0
	lsr ptr0_hi
	ror ptr0
	lsr ptr0_hi
	ror ptr0
	lsr ptr0_hi
	ror ptr0
	lda vt_videoctrl_shadow
	and #$08
	beq @LF88E
	lda chr_base
	asl a
	clc
	adc #$06
	clc
	adc ptr0
	sta ptr0
@LF88E:
	lda vt_videoctrl_shadow
	and #$08
	bne @LF8A2
	lda chr_base
	asl a
	clc
	adc #$06
	asl a
	asl a
	asl a
	clc
	adc ptr0
	sta ptr0
@LF8A2:
	lda msprite_chr
	and #$07
	sta ptr0_hi
	lda msprite_chr
	and #$F0
	lsr a
	lsr a
	lsr a
	lsr a
	lsr a
	lsr a
	tay
@LF8B3:
	lda ptr0
	sta a:chr_bank_sp0,y
	iny
	tya
	and #$03
	tay
	inc ptr0
	dec ptr0_hi
	bne @LF8B3
	rts
; (dead object system) header bytes 2-9 -> sprite palettes
LoadMetaspritePalettes:  ; (not seen executing; found by linear sweep)
	ldx #$00
	ldy #$02
	sty ptr1_hi
@LF8CA:  ; (not seen executing; found by linear sweep)
	ldy ptr1_hi
	lda (ptr2),y
	sta ptr0
	iny
	lda (ptr2),y
	sta ptr0_hi
	iny
	sty ptr1_hi
	lda ptr0
	ora ptr0_hi
	bne @LF8E1
	jmp @LF970
@LF8E1:  ; (not seen executing; found by linear sweep)
	lda ptr1_hi
	sec
	sbc #$04
	asl a
	clc
	adc #$10
	tax
	ldy #$00
	iny
	inx
	lda (ptr0),y
	iny
	sta palette_buf,x
	inx
	lda (ptr0),y
	iny
	sta palette_buf,x
	inx
	lda (ptr0),y
	iny
	sta palette_buf,x
	inx
	txa
	sec
	sbc #$04
	clc
	adc #$20
	tax
	lda (ptr0),y
	iny
	sta palette_buf,x
	inx
	lda (ptr0),y
	iny
	sta palette_buf,x
	inx
	lda (ptr0),y
	iny
	sta palette_buf,x
	inx
	lda (ptr0),y
	iny
	sta palette_buf,x
	inx
	txa
	sec
	sbc #$04
	clc
	adc #$20
	tax
	lda (ptr0),y
	iny
	sta palette_buf,x
	inx
	lda (ptr0),y
	iny
	sta palette_buf,x
	inx
	lda (ptr0),y
	iny
	sta palette_buf,x
	inx
	lda (ptr0),y
	iny
	sta palette_buf,x
	inx
	txa
	sec
	sbc #$04
	clc
	adc #$20
	tax
	lda (ptr0),y
	iny
	sta palette_buf,x
	inx
	lda (ptr0),y
	iny
	sta palette_buf,x
	inx
	lda (ptr0),y
	iny
	sta palette_buf,x
	inx
	lda (ptr0),y
	iny
	sta palette_buf,x
	inx
@LF970:  ; (not seen executing; found by linear sweep)
	ldy ptr1_hi
	cpy #$0A
	beq @LF979
	jmp @LF8CA
@LF979:  ; (not seen executing; found by linear sweep)
	ldx tmp2
	rts
; emit (count at +$13) 4-byte entries dy,dx,tile,attr into OAM at oam_index
DrawMetaspriteData:
	ldy #$13
	lda (ptr2),y
	sta count
	iny
@LF983:
	ldx oam_index
	lda (ptr2),y
	clc
	adc msprite_y
	sta oam_buffer,x
	iny
	lda (ptr2),y
	clc
	adc msprite_x
	sta oam_x,x
	iny
.ifdef NES_PORT
@port8:
	jsr PortSpriteTileAttr
	jmp @portSprDone
	.res 21 - (* - @port8), $EA
.else
@port8:
	lda msprite_chr
	and #$F0
	clc
	adc (ptr2),y
	sta oam_tile,x
	iny
	lda msprite_attr
	and #$21
	eor (ptr2),y
	sta oam_attr,x
	iny
	.assert * - @port8 = 21, error, "NES_PORT patch size"
.endif
@portSprDone:
	lda msprite_x
	sec
	sbc oam_x,x
	bcs @LF9B6
	eor #$FF
@LF9B6:
	cmp #$80
	bcc @LF9BF
	lda #$F4
	sta oam_buffer,x
@LF9BF:
	lda oam_index
	clc
	adc #$04
	sta oam_index
	dec count
	bne @LF983
	rts
; Y=$F8 for all 64 OAM entries, oam_index = 0
HideAllSprites:
	lda #$F8
	sta oam_buffer
	sta oam_buffer+4
	sta oam_buffer+8
	sta oam_buffer+12
	sta oam_buffer+16
	sta oam_buffer+20
	sta oam_buffer+24
	sta oam_buffer+28
	sta oam_buffer+32
	sta oam_buffer+36
	sta oam_buffer+40
	sta oam_buffer+44
	sta oam_buffer+48
	sta oam_buffer+52
	sta oam_buffer+56
	sta oam_buffer+60
	sta oam_buffer+64
	sta oam_buffer+68
	sta oam_buffer+72
	sta oam_buffer+76
	sta oam_buffer+80
	sta oam_buffer+84
	sta oam_buffer+88
	sta oam_buffer+92
	sta oam_buffer+96
	sta oam_buffer+100
	sta oam_buffer+104
	sta oam_buffer+108
	sta oam_buffer+112
	sta oam_buffer+116
	sta oam_buffer+120
	sta oam_buffer+124
	sta oam_buffer+128
	sta oam_buffer+132
	sta oam_buffer+136
	sta oam_buffer+140
	sta oam_buffer+144
	sta oam_buffer+148
	sta oam_buffer+152
	sta oam_buffer+156
	sta oam_buffer+160
	sta oam_buffer+164
	sta oam_buffer+168
	sta oam_buffer+172
	sta oam_buffer+176
	sta oam_buffer+180
	sta oam_buffer+184
	sta oam_buffer+188
	sta oam_buffer+192
	sta oam_buffer+196
	sta oam_buffer+200
	sta oam_buffer+204
	sta oam_buffer+208
	sta oam_buffer+212
	sta oam_buffer+216
	sta oam_buffer+220
	sta oam_buffer+224
	sta oam_buffer+228
	sta oam_buffer+232
	sta oam_buffer+236
	sta oam_buffer+240
	sta oam_buffer+244
	sta oam_buffer+248
	sta oam_buffer+252
	lda #$00
	sta oam_index
	rts
; look up id in bank 7 table at $8001, then DrawMetaspriteData
DrawMetaspriteById:
	asl a
	tay
	lda MetaspriteTable,y
	sta ptr2
	lda MetaspriteTable+1,y
	sta ptr2_hi
	bcc @LFAAA
	lda $8101,y
	sta ptr2
	lda $8102,y
	sta ptr2_hi
@LFAAA:
	jsr DrawMetaspriteData
	rts
; 4 x 16 colours from ($04) into the sprite half of palette_buf
LoadSpritePalettes:
	jsr LoadSpritePalette0
	jsr LoadSpritePalette1
	jsr LoadSpritePalette2
	jsr LoadSpritePalette3
	rts
; LoadSpritePalette with source offset 0, X = 0
LoadSpritePalette0:
	ldy #$00
	ldx #$00
	jsr LoadSpritePalette
	rts
; source offset $10, X = 4
LoadSpritePalette1:
	ldy #$10
	ldx #$04
	jsr LoadSpritePalette
	rts
; source offset $20, X = 8
LoadSpritePalette2:
	ldy #$20
	ldx #$08
	jsr LoadSpritePalette
	rts
; source offset $30, X = 12
LoadSpritePalette3:
	ldy #$30
	ldx #$0C
	jsr LoadSpritePalette
	rts
; one 16-colour sprite palette, X = 0/4/8/12
LoadSpritePalette:
	lda (ptr2),y
	sta pal_spr_c0_3,x
	iny
	lda (ptr2),y
	sta palette_buf+17,x
	iny
	lda (ptr2),y
	sta palette_buf+18,x
	iny
	lda (ptr2),y
	sta palette_buf+19,x
	iny
	lda (ptr2),y
	sta pal_spr_c4_7,x
	iny
	lda (ptr2),y
	sta palette_buf+49,x
	iny
	lda (ptr2),y
	sta palette_buf+50,x
	iny
	lda (ptr2),y
	sta palette_buf+51,x
	iny
	lda (ptr2),y
	sta pal_spr_c8_11,x
	iny
	lda (ptr2),y
	sta palette_buf+81,x
	iny
	lda (ptr2),y
	sta palette_buf+82,x
	iny
	lda (ptr2),y
	sta palette_buf+83,x
	iny
	lda (ptr2),y
	sta pal_spr_c12_15,x
	iny
	lda (ptr2),y
	sta palette_buf+113,x
	iny
	lda (ptr2),y
	sta palette_buf+114,x
	iny
	lda (ptr2),y
	sta palette_buf+115,x
	lda palette_buf,x
	sta pal_spr_c0_3,x
	rts
; hardware init, clear VRAM/RAM, install NMI/IRQ vectors, falls into MainLoop
Init:
	cld
	sei
	ldx #$FF
	txs
	lda #$00
	sta PPUCTRL
	sta PPUMASK
	sta PPUSCROLL
	sta PPUSCROLL
	sta VT_IRQDISABLE
	ldx #$02
@LFB59:
	bit PPUSTATUS
	bpl @LFB59
@LFB5E:
	bit PPUSTATUS
	bmi @LFB5E
	dex
	bne @LFB59
	lda #$C0
	sta JOY2
	ldx #$00
	lda #$3F
	sta PPUADDR
	lda #$00
	sta PPUADDR
@LFB77:
	lda #$3F
	sta PPUDATA
	dex
	bne @LFB77
	lda #$20
	sta PPUADDR
	lda #$00
	sta PPUADDR
	ldx #$00
	ldy #$00
@LFB8D:
	lda #$00
	sta PPUDATA
	iny
	bne @LFB8D
	inx
	cpx #$10
	bne @LFB8D
	lda #$00
	ldx #$00
@LFB9E:
	sta ptr0,x
	sta oam_buffer,x
	sta vram_queue,x
	sta palette_buf,x
	sta snd_pause_req,x
	sta game_rng,x
	sta unused_page7,x
	inx
	bne @LFB9E
	lda boot_in_chrhigh
	sta vt_chrhigh_shadow
	lda boot_in_chr_base
	sta chr_base
	lda boot_in_param
	sta boot_param
	lda #$00
	sta SND_CHN
	lda #$36
	sta nmi_vector
	lda #$FC
	sta nmi_vector_hi
	lda #$C3
	sta irq_vector
	lda #$FC
	sta irq_vector_hi
	lda #$00
	sta irq_enable
	lda #$FF
	sta irq_scanline
	lda #$80
	sta PPUCTRL
	lda #$1E
	sta PPUMASK
	cli
; one-shot start: set PPU shadows, stop sound, clear OAM, JSR GameLoop (never returns)
MainLoop:
	lda #$80
	sta nmi_flags
	lda #$88
	sta ppuctrl_shadow
	lda #$00
	sta ppumask_shadow
	lda #$FE
	sta sound_request
	jsr HideAllSprites
	jsr GameLoop
	lda nmi_flags
	and #$7F
	sta nmi_flags
	jsr WaitForVblank
	jmp MainLoop
; NMI: call the vblank handler in nmi_vector, then the bank-10 driver
NMI:
	php
	pha
	txa
	pha
	tya
	pha
.ifdef NES_PORT
@port5:
	jsr PortNmiEnter
	.res 3 - (* - @port5), $EA
.else
@port5:
	jsr CallNmiVector
	.assert * - @port5 = 3, error, "NES_PORT patch size"
.endif
	lda prg_bank_8000
	pha
	lda #$0A
	sta prg_bank_8000
	jsr ApplyPrg8000
	jsr SoundUpdate
	pla
.ifdef NES_PORT
@port6:
	sta prg_bank_8000
	jsr PortNmiLeave
	pla
	tay
	.res 7 - (* - @port6), $EA
.else
@port6:
	sta prg_bank_8000
	jsr ApplyPrg8000
	pla
	tay
	.assert * - @port6 = 7, error, "NES_PORT patch size"
.endif
	pla
	tax
	pla
	plp
	rti
; JMP (nmi_vector)
CallNmiVector:
	jmp (nmi_vector)
; unaccessed: $FC35-$FC35 (1 bytes)
	.byte $60
; default vblank handler: CHR banks, row/col buffers, VRAM queue, palette DMA, OAM DMA, scroll, video regs
VblankDefault:
	lda PPUSTATUS
	lda #$00
	sta vblank_clear0
	sta vblank_clear1
	sta vblank_clear2
	jsr SetupScanlineIrq
	lda ppuctrl_shadow
	and #$7F
	sta PPUCTRL
	lda ppumask_shadow
	and #$E7
	sta PPUMASK
	lda nmi_flags
	and #$80
	bne @LFC89
	lda frame_counter
	clc
	adc #$01
	sta frame_counter
	lda frame_counter_mid
	adc #$00
	sta frame_counter_mid
	lda frame_counter_hi
	adc #$00
	sta frame_counter_hi
	jsr ApplyChrBanks
	jsr FlushRowBuffer
	jsr FlushColumnBuffer
	jsr FlushVramQueue
	jsr UploadPalette
	lda #$00
	sta VT_DMACTRL
	lda #$00
	sta OAMADDR
	lda #$02
	sta OAMDMA
@LFC89:
	lda scroll_x
	sta PPUSCROLL
	lda scroll_y
	sta PPUSCROLL
	lda mirroring_shadow
.ifdef NES_PORT
@port20:
	sta MMC3_MIRRORING
	.res 3 - (* - @port20), $EA
.else
@port20:
	sta VT_MIRRORING
	.assert * - @port20 = 3, error, "NES_PORT patch size"
.endif
	lda vt_videoctrl_shadow
.ifdef NES_PORT
@port13:
	sta port_dummy
	.res 3 - (* - @port13), $EA
.else
@port13:
	sta VT_VIDEOCTRL
	.assert * - @port13 = 3, error, "NES_PORT patch size"
.endif
	lda vt_chrhigh_shadow
.ifdef NES_PORT
@port16:
	sta port_dummy
	.res 3 - (* - @port16), $EA
.else
@port16:
	sta VT_CHRHIGH
	.assert * - @port16 = 3, error, "NES_PORT patch size"
.endif
	lda ppuctrl_shadow
	ora #$80
	sta PPUCTRL
	lda ppumask_shadow
	sta PPUMASK
	rts
; IRQ/BRK vector: save regs, JMP (irq_vector); never fires in play
IRQ:  ; (not seen executing; found by linear sweep)
	php
	pha
	txa
	pha
	tya
	pha
	jsr CallIrqVector
	pla
	tay
	pla
	tax
	pla
	plp
	rti
; JMP (irq_vector)
CallIrqVector:  ; (not seen executing; found by linear sweep)
	jmp (irq_vector)
	rts
; default irq_vector: delay, ack IRQ, reload PPUADDR/scroll/$2000/$2001 from $1C-$23 (unused)
IrqRasterSplit:  ; (not seen executing; found by linear sweep)
	ldy #$0A
@LFCC5:  ; (not seen executing; found by linear sweep)
	dey
	bne @LFCC5
	lda #$00
	sta VT_IRQDISABLE
	lda irq_ppuaddr_hi
	sta PPUADDR
	lda irq_ppuaddr_lo
	sta PPUADDR
	lda irq_scroll_x
	sta PPUSCROLL
	lda irq_scroll_y
	sta PPUSCROLL
	lda irq_ppuctrl
	sta PPUCTRL
	lda irq_ppumask
	sta PPUMASK
	rts
; 6 bytes for the launcher stub below (unused)
MulticartBootTable:
; unaccessed: $FCEC-$FCEC (1 bytes)
	.byte $00
; launcher table byte 1: -> $2018, left at $01FD for Init
MulticartBootChrHigh:
; unaccessed: $FCED-$FCED (1 bytes)
	.byte $00
; byte 2: -> $201A
MulticartBootChrMask:
; unaccessed: $FCEE-$FCEE (1 bytes)
	.byte $00
; byte 3: -> $410A; minus 2/3/4 -> $4109/$4108/$4107
MulticartBootPrgOuter:
; unaccessed: $FCEF-$FCEF (1 bytes)
	.byte $00
; byte 4: -> $410B ($08)
MulticartBootPrgMode:
; unaccessed: $FCF0-$FCF0 (1 bytes)
	.byte $08
; byte 5: -> $4100
MulticartBootOuterBank:
; unaccessed: $FCF1-$FCF1 (1 bytes)
	.byte $00
; unreferenced multicart launcher (declared in data/code_entries.txt): sets $4100/$410x from table, JMP ($FFFC)
MulticartLauncher:  ; (not seen executing; reached by static analysis)
	ldy #$00
	cld
	sei
	ldx #$FF
	txs
	lda #$00
	sta PPUCTRL
	sta PPUMASK
	sta PPUSCROLL
	sta PPUSCROLL
	sta VT_IRQDISABLE
	lda #$00
	sta SND_CHN
	lda #$C0
	sta JOY2
@LFD14:  ; (not seen executing; reached by static analysis)
	lda PPUSTATUS
	bmi @LFD14
@LFD19:  ; (not seen executing; reached by static analysis)
	lda PPUSTATUS
	bpl @LFD19
	lda #$3F
	sta PPUADDR
	lda #$00
	sta PPUADDR
	ldx #$FF
@LFD2A:  ; (not seen executing; reached by static analysis)
	lda #$3F
	sta PPUDATA
	dex
	bpl @LFD2A
	tya
	pha
	lda MulticartBootTable,y
	pha
	lda MulticartBootChrHigh,y
	pha
	lda MulticartBootChrMask,y
	pha
	lda MulticartBootPrgOuter,y
	pha
	lda MulticartBootPrgMode,y
	pha
	lda MulticartBootOuterBank,y
	pha
	ldx #$00
@LFD4E:  ; (not seen executing; reached by static analysis)
	lda MulticartBankSwitch,x
	sta row_buffer,x
	inx
	txa
	clc
	adc #$60
	cmp #$8C
	bne @LFD4E
	jmp row_buffer
; 44-byte stub copied to $0100: pop launcher values into $4100/$410B/$410A-$4107/$201A/$2018, JMP ($FFFC)
MulticartBankSwitch:  ; (not seen executing; found by linear sweep)
	pla
	sta VT_OUTERBANK
	pla
	sta VT_PRGMODE
	pla
	sta VT_PRGOUTER
	sec
	sbc #$02
	sta VT_PRGC000
	sec
	sbc #$01
	sta VT_PRGA000
	sec
	sbc #$01
	sta VT_PRG8000
	pla
	sta VT_CHRMASK
	pla
.ifdef NES_PORT
@port17:
	sta port_dummy
	.res 3 - (* - @port17), $EA
.else
@port17:
	sta VT_CHRHIGH
	.assert * - @port17 = 3, error, "NES_PORT patch size"
.endif
	ldx #$FF
	txs
	jmp (ResetVectorWord)
; ---- pad: $FD8C-$FFD3 (584 bytes) -- zero fill in the fixed bank before Reset (free space for the NES port)  [data/regions.txt]
.ifdef NES_PORT
	.include "port.s"
	.res 584 - (PortCodeEnd - PortCodeStart), $00
.else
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
	.byte $00,$00,$00,$00,$00,$00,$00,$00
.endif
; CPU reset vector: clear RAM and work RAM, set $410B, go to Init
Reset:
	sei
	lda #$00
	sta PPUCTRL
	sta PPUMASK
	tay
	ldx #$7F
	sta ptr0
@LFFE2:
	stx ptr0_hi
@LFFE4:
	sta (ptr0),y
	iny
	bne @LFFE4
	cpx #$60
	bne @LFFEF
	ldx #$08
@LFFEF:
	dex
	bpl @LFFE2
.ifdef NES_PORT
@port7:
	jmp PortReset                   ; no JSR: Init reads boot parameters from the stack page
	.res 8 - (* - @port7), $EA
.else
@port7:
	lda #$0A
	sta VT_PRGMODE
	jmp Init
	.assert * - @port7 = 8, error, "NES_PORT patch size"
.endif
	.word NMI
; the $FFFC vector word (read by MulticartBankSwitch's JMP ($FFFC))
ResetVectorWord:
	.word Reset
	.word IRQ
