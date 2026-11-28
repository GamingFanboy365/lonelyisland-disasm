; Tiny NROM program: shows NES colour N (N = frame/4) as the backdrop, so
; furb_cli frame dumps give the emulator's RGB for every palette index.
; Built by tools/nes_palette.py.
.segment "HEADER"
	.byte "NES", $1A, 1, 1, $00, $00, 0,0,0,0,0,0,0,0
.segment "CODE"
reset:	sei
	ldx #$FF
	txs
	lda #0
	sta $2000
	sta $2001
:	bit $2002
	bpl :-
:	bit $2002
	bpl :-
	lda #$80
	sta $2000
	ldx #0
loop:	jmp loop
nmi:	lda #$3F
	sta $2006
	lda #$00
	sta $2006
	inc $00
	lda $00
	lsr
	lsr
	and #$3F
	sta $2007
	lda #$3F
	sta $2006
	lda #$00
	sta $2006
	sta $2006
	sta $2006
	lda #$08
	sta $2001
irq:	rti
.segment "VECTORS"
	.word nmi, reset, irq
.segment "CHR"
	.res 8192, 0
