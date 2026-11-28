; Lonely Island (VT03 / OneBus) -- top-level assembly file.
; Build with tools/build.py (assembles, links, re-scrambles opcodes, verifies).

.listbytes unlimited
.include "hardware.inc"
.include "ram.inc"
.ifdef NES_PORT
.include "port.inc"
.endif

.segment "HEADER"
.ifdef NES_PORT
	; NES 2.0: mapper 4 (MMC3), 128 KiB PRG, CHR-ROM (size filled in by tools/port.py),
	; 8 KiB work RAM, NTSC, standard controllers
	.byte "NES", $1A, $08, $00, $40, $08, $00, $00, $07, $00, $00, $00, $00, $01
.else
	.byte $4E,$45,$53,$1A,$08,$00,$00,$0B,$F1,$00,$07,$00,$00,$07,$00,$01
.endif

.segment "BANK00"
	.incbin "../build/gfx/bank00.bin"  ; graphics (4bpp), extracted by tools/extract.py
.segment "BANK01"
	.incbin "../build/gfx/bank01.bin"  ; graphics (4bpp), extracted by tools/extract.py
.segment "BANK02"
	.incbin "../build/gfx/bank02.bin"  ; graphics (4bpp), extracted by tools/extract.py
.segment "BANK03"
	.incbin "../build/gfx/bank03.bin"  ; graphics (4bpp), extracted by tools/extract.py
.segment "BANK04"
	.incbin "../build/gfx/bank04.bin"  ; graphics (4bpp), extracted by tools/extract.py
.include "bank05.s"
.include "bank06.s"
.include "bank07.s"
.segment "BANK08"
	.incbin "../build/gfx/bank08.bin"  ; graphics (4bpp), extracted by tools/extract.py
.include "bank09.s"
.include "bank10.s"
.include "bank11.s"
.segment "BANK12"
	.incbin "../build/gfx/bank12.bin"  ; graphics (4bpp), extracted by tools/extract.py
.segment "BANK13"
	.incbin "../build/gfx/bank13.bin"  ; graphics (4bpp), extracted by tools/extract.py
.include "bank14.s"
.include "bank15.s"
