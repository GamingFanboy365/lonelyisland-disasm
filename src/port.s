; NES (MMC3) port routines -- assembled only with -D NES_PORT, into the 584 bytes of
; free space before Reset in bank 15.  See docs/NES_CONVERSION.md.

PortCodeStart:

; Reset: MMC3 initialisation, then Init (replaces "lda #$0A / sta VT_PRGMODE /
; jmp Init").  Entered with JMP, not JSR: Init reads boot parameters from $01FD-$01FF,
; which a JSR here would overwrite with a return address.
PortReset:
	lda #$00
	sta MMC3_IRQ_DISABLE
	sta MMC3_MIRRORING
	lda #$80
	sta MMC3_PRG_RAM
	lda #$06
	sta mmc3_select
	sta MMC3_BANK_SELECT
	jmp Init

; prg_bank_8000 -> MMC3 R6 ($8000 window).
PortApplyPrg8000:
	lda #$06
	sta mmc3_select
	sta MMC3_BANK_SELECT
	lda prg_bank_8000
	sta MMC3_BANK_DATA
	rts

; prg_bank_a000 -> MMC3 R7 ($A000 window).
PortApplyPrgA000:
	lda #$07
	sta mmc3_select
	sta MMC3_BANK_SELECT
	lda prg_bank_a000
	sta MMC3_BANK_DATA
	rts

; chr_bank_* shadows -> MMC3 R0-R5.  The background banks keep their VT03 values (the
; converted background sets sit at CHR 1 KiB bank = the VT03 $2016 value); the sprite
; slots get the current scene's repacked 4 KiB sprite set, chosen by the background
; bank (one per scene).  Also points port_sprmap at the scene's sprite lookup table.
PortApplyChrBanks:
	lda chr_bank_bg0                ; runs every vblank: skip unless a scene changed the
	eor #$FF                        ; banks (keeps vblank as short as the original's).
	cmp port_last_bg                ; Stored inverted, so the 0 left by Init's RAM clear
	bne @change                     ; means "nothing programmed yet".
	lda chr_bank_bg1
	eor #$FF
	cmp port_last_bg+1
	bne @change
	rts
@change:
	lda chr_bank_bg0
	eor #$FF
	sta port_last_bg
	lda chr_bank_bg1
	eor #$FF
	sta port_last_bg+1
	txa                             ; the original used only A: keep X and Y
	pha
	tya
	pha
	lda #$00
	sta MMC3_BANK_SELECT
	lda chr_bank_bg0
	sta MMC3_BANK_DATA
	lda #$01
	sta MMC3_BANK_SELECT
	lda chr_bank_bg1
	sta MMC3_BANK_DATA
	lda chr_bank_bg0
	lsr a
	lsr a
	and #$0F
	tax
	lda PortSceneSprChr,x
	ldy #$02
@spr:
	sty MMC3_BANK_SELECT
	sta MMC3_BANK_DATA
	clc
	adc #$01
	iny
	cpy #$06
	bne @spr
	lda PortSceneSprMapLo,x
	sta port_sprmap
	lda PortSceneSprMapHi,x
	sta port_sprmap+1
	lda mmc3_select                 ; restore the main program's bank select
	sta MMC3_BANK_SELECT
	pla
	tay
	pla
	tax
	rts

; NMI entry/exit: keep the main program's bank-select value intact across the NMI,
; which switches banks itself (sound driver, CHR banks).
PortNmiEnter:
	lda mmc3_select
	sta nmi_saved_select
	jmp CallNmiVector

PortNmiLeave:
	jsr PortApplyPrg8000
	lda nmi_saved_select
	sta mmc3_select
	sta MMC3_BANK_SELECT
	rts

; Palette: 32 bytes palette_buf -> $3F00 (replaces the VT03 128-byte palette DMA).
; Unrolled (8 cycles per colour) so vblank is no longer than with the VT03's DMA.
PortUploadPalette:
	lda ppuctrl_shadow
	and #$7B                        ; NMI off, VRAM increment 1
	sta PPUCTRL
	lda #$3F
	sta PPUADDR
	lda #$00
	sta PPUADDR
.repeat 32, I
	lda palette_buf+I
	sta PPUDATA
.endrepeat
	rts

; DrawMetaspriteData helper.  In: Y = offset of a sprite's tile byte in the metasprite
; definition (ptr2), X = OAM offset.  Writes the NES tile (via the scene's lookup
; table: VT03 page in attribute bits 2-4 and tile bit 6, pair in tile bits 1-5) and
; the attribute (sub-palette in bits 0-1 from the converted definitions, flips kept,
; page bits cleared, msprite_attr applied as before).  Out: Y advanced by 2.
PortSpriteTileAttr:
	lda (ptr2),y
	sta port_tile
	iny
	lda (ptr2),y
	sta port_attr
	iny
	sty port_y
	lda tmp0                        ; borrow tmp0/tmp1 as a pointer
	sta port_save
	lda tmp1
	sta port_save+1
	lda port_attr                   ; pseudo-page: 0-7 = slot 4 page, 8 = slot 5
	lsr a
	lsr a
	and #$07
	bit port_tile
	bvc @slot4
	lda #$08
@slot4:
	sta tmp1                        ; pseudo-page * 32 as a 16-bit value in tmp0/tmp1
	lda #$00
	lsr tmp1
	ror a
	lsr tmp1
	ror a
	lsr tmp1
	ror a
	clc
	adc port_sprmap
	sta tmp0
	lda tmp1
	adc port_sprmap+1
	sta tmp1
	lda port_tile
	and #$3E
	lsr a
	tay
	lda (tmp0),y
	sta oam_tile,x
	lda msprite_attr
	and #$21
	sta tmp0
	lda port_attr
	and #$E3
	eor tmp0
	sta oam_attr,x
	lda port_save
	sta tmp0
	lda port_save+1
	sta tmp1
	ldy port_y
	rts

; Per scene (index = background CHR bank / 4): first 1 KiB CHR bank of the sprite set
; and the address of the sprite lookup table (bank 7).  Scenes: 0 island map, 1 janken,
; 2 shape house, 3 maze, 4 bell game, 8 runner; others unused.
PortSceneSprChr:
	.byte PORT_SPR_CHR+0, PORT_SPR_CHR+4, PORT_SPR_CHR+8, PORT_SPR_CHR+12, PORT_SPR_CHR+16
	.byte PORT_SPR_CHR+0, PORT_SPR_CHR+0, PORT_SPR_CHR+0, PORT_SPR_CHR+20
PortSceneSprMapLo:
	.byte <(PORT_SPRMAP_BASE+0*PORT_SPRMAP_SIZE), <(PORT_SPRMAP_BASE+1*PORT_SPRMAP_SIZE)
	.byte <(PORT_SPRMAP_BASE+2*PORT_SPRMAP_SIZE), <(PORT_SPRMAP_BASE+3*PORT_SPRMAP_SIZE)
	.byte <(PORT_SPRMAP_BASE+4*PORT_SPRMAP_SIZE), <(PORT_SPRMAP_BASE+0*PORT_SPRMAP_SIZE)
	.byte <(PORT_SPRMAP_BASE+0*PORT_SPRMAP_SIZE), <(PORT_SPRMAP_BASE+0*PORT_SPRMAP_SIZE)
	.byte <(PORT_SPRMAP_BASE+5*PORT_SPRMAP_SIZE)
PortSceneSprMapHi:
	.byte >(PORT_SPRMAP_BASE+0*PORT_SPRMAP_SIZE), >(PORT_SPRMAP_BASE+1*PORT_SPRMAP_SIZE)
	.byte >(PORT_SPRMAP_BASE+2*PORT_SPRMAP_SIZE), >(PORT_SPRMAP_BASE+3*PORT_SPRMAP_SIZE)
	.byte >(PORT_SPRMAP_BASE+4*PORT_SPRMAP_SIZE), >(PORT_SPRMAP_BASE+0*PORT_SPRMAP_SIZE)
	.byte >(PORT_SPRMAP_BASE+0*PORT_SPRMAP_SIZE), >(PORT_SPRMAP_BASE+0*PORT_SPRMAP_SIZE)
	.byte >(PORT_SPRMAP_BASE+5*PORT_SPRMAP_SIZE)

PortCodeEnd:
	.assert PortCodeEnd - PortCodeStart <= 584, error, "port code does not fit the free space"
