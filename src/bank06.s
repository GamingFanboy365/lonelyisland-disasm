; Bank 06 (ROM $0C000-$0DFFF), mapped at $A000
; Hand-maintained source (first produced by tools/disasm.py; see docs/TOOLCHAIN.md).
; Comments "(not seen executing ...)" and "; unaccessed:" record what the emulator
; traces observed when the source was frozen.

.segment "BANK06"

; nametable 8 (bell parts sheet of the space screen), read at $8000; $0C400-$0CFFF zero
NametableBellParts:
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $6A,$6B,$6C,$6D,$16,$17,$18,$19,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $6E,$6F,$70,$71,$1C,$1D,$1E,$1F,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $20,$21,$22,$23,$20,$21,$22,$23,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $24,$25,$26,$27,$24,$25,$26,$27,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $28,$29,$2A,$2B,$28,$29,$2A,$2B,$00,$00,$00,$00,$00,$00,$00,$00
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
; ---- pad: $A400-$AFFF (3072 bytes) -- room for nametables 9-11, all zero  [data/regions.txt]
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
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
; Y=walker: coll_class[Y] = GetMapAttrAt(cam + (x+1, or x-2 if move_left), y) (foot point)
RunnerProbeCollision:
	ldy loop_index
	lda move_left,y
	beq @LB014
	lda walker_x,y
	sec
	sbc #$02
	sta walker_x_tmp,y
	jmp @LB01D
@LB014:
	lda walker_x,y
	clc
	adc #$01
	sta walker_x_tmp,y
@LB01D:
	lda walker_y,y
	sta walker_y_tmp,y
	lda cam_y
	clc
	adc walker_y_tmp,y
	sta arg0
	lda #$00
	sta arg1
	ldy loop_index
	lda cam_x
	clc
	adc walker_x_tmp,y
	sta arg2
	lda cam_x_hi
	adc #$00
	sta arg3
	jsr GetMapAttrAt
	ldy loop_index
	sta coll_class,y
	rts
; run the coll_class handler; skipped while rising, and after an A jump until fall speed >= 4
RunnerCollide:
	ldy loop_index
	lda jump_active,y
	cmp #$01
	bne @LB06A
	lda jump_falling,y
	cmp #$01
	bne RunnerCollideDone
	lda jump_from_pad
	beq @LB06A
	ldy loop_index
	lda jump_velocity,y
	cmp #$04
	bcc RunnerCollideDone
@LB06A:
	ldy loop_index
	lda coll_class,y
	jsr JumpTableDispatch
	.word CollAir
	.word CollFloor
	.word CollWall
	.word CollSlopeUp
	.word CollSlopeDown
; common tail of the handlers: class != 0 while falling -> land (clear jump state)
RunnerLandCheck:
	ldy loop_index
	lda coll_class,y
	cmp #$00
	beq RunnerCollideDone
	ldy loop_index
	lda jump_active,y
	cmp #$01
	bne RunnerCollideDone
	lda jump_falling,y
	cmp #$00
	beq RunnerCollideDone
	lda #$00
	sta jump_active,y
	sta jump_falling,y
	sta a_lock
	sta jump_velocity,y
	sta jump_timer,y
	lda loop_index
	bne RunnerCollideDone
	lda #$00
	sta move_left,y
	sta move_right,y
	sta dpad_lock
	sta jump_face_left,y
	sta jump_from_pad
	jmp RunnerCollideDone
; shared rts of RunnerCollide / RunnerLandCheck
RunnerCollideDone:
	rts
; class 0: start falling (speed 1) if not airborne; a_lock = 1
CollAir:
	ldy loop_index
	lda jump_active,y
	cmp #$01
	bne @LB0D0
	jmp @LB0F0
@LB0D0:
	ldy loop_index
	lda jump_active,y
	cmp #$01
	beq @LB0F0
	ldy loop_index
	lda #$01
	sta jump_active,y
	lda #$01
	sta jump_falling,y
	sta jump_velocity,y
	sta dpad_lock
	sta jump_timer,y
@LB0F0:
	lda #$01
	sta a_lock
	jmp RunnerLandCheck
; class 1: walk step (+1 right / -3 left), snap y to 8, step up 8 px if the cell above is floor
CollFloor:
	lda loop_index
	beq @LB100
	jmp @LB180
@LB100:
	ldy loop_index
	lda move_left,y
	beq @LB119
	lda walker_x,y
	sec
	sbc #$03
	sta walker_x,y
	lda #$00
	sta move_left,y
	jmp @LB12F
@LB119:
	ldy loop_index
	lda move_right,y
	beq @LB12F
	lda walker_x,y
	clc
	adc #$01
	sta walker_x,y
	lda #$00
	sta move_right,y
@LB12F:
	lda #$00
	sta walker_moving
	sta walker1_moving
	sta dpad_lock
	lda #$00
	sta a_lock
	lda loop_index
	bne @LB180
	lda #$00
	sta loop_index
	ldy loop_index
	jsr RunnerSnapToCell
	lda snap_y
	sta walker_y,y
	lda walker_y,y
	sta nt_step
	lda coll_class
	sta nt_step+1
	lda walker_y,y
	sec
	sbc #$08
	sta walker_y,y
	jsr RunnerProbeCollision
	lda coll_class
	cmp #$01
	beq @LB180
	lda nt_step
	sta walker_y,y
	lda nt_step+1
	sta coll_class
@LB180:
	jmp RunnerLandCheck
; class 2: player x -= 1 (wall pushes back); monkey: start a jump
CollWall:
	lda loop_index
	beq @LB19E
	lda #$01
	sta monkey_jump_active
	lda #$00
	sta monkey_jump_timer
	sta monkey_falling
	lda jump_speed_init
	sta monkey_jump_velocity
	jmp @LB1CE
@LB19E:
	ldy loop_index
	lda walker_x,y
	sec
	sbc #$01
	sta walker_x,y
	ldy loop_index
	lda move_left,y
	beq @LB1CE
	lda walker_x,y
	cmp unset_0c
	beq @LB1C9
	lda walker_x,y
	cmp unset_0c
	bcc @LB1C9
	lda walker_x,y
	clc
	adc #$01
	sta walker_x,y
@LB1C9:
	lda #$00
	sta move_left,y
@LB1CE:
	ldy loop_index
	lda move_right,y
	beq @LB1DB
	lda #$00
	sta move_right,y
@LB1DB:
	jmp RunnerLandCheck
; class 3 ("/"): on the ground y -= 1 (+ walk step along the slope)
CollSlopeUp:
	lda jump_active
	cmp #$01
	bne @LB22B
	jsr RunnerSnapToCell
	lda walker_x_tmp,y
	sec
	sbc snap_x
	sta pending_cell
	lda pending_cell
	cmp #$04
	bcc @LB21E
	lda snap_y
	cmp walker_y_tmp
	bne @LB20E
	lda snap_y
	sec
	sbc pending_cell
	sta walker_y_tmp
	jmp @LB22B
@LB20E:  ; (not seen executing; reached by static analysis)
	lda snap_y
	sec
	sbc #$08
	clc
	adc pending_cell
	sta walker_y_tmp,y
	jmp @LB22B
@LB21E:  ; (not seen executing; reached by static analysis)
	lda snap_y
	clc
	adc #$08
	sec
	sbc pending_cell
	sta walker_y_tmp,y
@LB22B:
	ldy loop_index
	lda walker_y,y
	sec
	sbc #$01
	sta walker_y,y
	ldy loop_index
	lda move_left,y
	beq @LB259
	lda walker_x,y
	sec
	sbc #$03
	sta walker_x,y
	lda walker_y,y
	clc
	adc #$03
	sta walker_y,y
	lda #$00
	sta move_left,y
	jmp @LB278
@LB259:
	ldy loop_index
	lda move_right,y
	beq @LB278
	lda walker_y,y
	sec
	sbc #$01
	sta walker_y,y
	lda walker_x,y
	clc
	adc #$01
	sta walker_x,y
	lda #$00
	sta move_right,y
@LB278:
	jmp RunnerLandCheck
; class 4 ("\"): on the ground y += 1 (+ walk step along the slope)
CollSlopeDown:
	lda jump_active
	cmp #$01
	bne @LB2C5
	jsr RunnerSnapToCell
	lda walker_x_tmp,y
	sec
	sbc snap_x
	sta pending_cell
	lda pending_cell
	cmp #$04
	bcs @LB2BB
	lda snap_y
	cmp walker_y_tmp,y
	beq @LB2AE
	lda snap_y
	clc
	adc #$08
	sec
	sbc pending_cell
	sta walker_y_tmp,y
	jmp @LB2B8
@LB2AE:  ; (not seen executing; reached by static analysis)
	lda snap_y
	sec
	sbc pending_cell
	sta walker_y_tmp,y
@LB2B8:  ; (not seen executing; reached by static analysis)
	jmp @LB2C5
@LB2BB:  ; (not seen executing; reached by static analysis)
	lda snap_y
	clc
	adc pending_cell
	sta walker_y_tmp,y
@LB2C5:
	ldy loop_index
	lda walker_y,y
	clc
	adc #$01
	sta walker_y,y
	ldy loop_index
	lda move_left,y
	beq @LB2F3
	lda walker_x,y
	sec
	sbc #$03
	sta walker_x,y
	lda walker_y,y
	sec
	sbc #$03
	sta walker_y,y
	lda #$00
	sta move_left,y
	jmp @LB312
@LB2F3:
	ldy loop_index
	lda move_right,y
	beq @LB312
	lda walker_y,y
	clc
	adc #$01
	sta walker_y,y
	lda walker_x,y
	clc
	adc #$01
	sta walker_x,y
	lda #$00
	sta move_right,y
@LB312:
	jmp RunnerLandCheck
; Left/Right walk
RunnerReadDpad:
	lda cam_x_hi
	cmp #$0B
	bcc @LB31E
	jmp @LB35F
@LB31E:
	lda dpad_lock
	cmp #$01
	bne @LB328
	jmp @LB35F
@LB328:
	lda pad1_held
	and #$01
	beq @LB345
	lda #$03
	sta player_facing
	lda blocked_right
	bne @LB345
	lda #$00
	sta move_left
	lda #$01
	sta move_right
	jmp @LB35F
@LB345:
	lda pad1_held
	and #$02
	beq @LB35F
	lda #$02
	sta player_facing
	lda blocked_left
	bne @LB35F
	lda #$01
	sta move_left
	lda #$00
	sta move_right
@LB35F:
	rts
; RunnerProbeCollision up to 3 times until class != 0 (the 3 probes are identical, see doc)
RunnerProbeGround:
	lda $5002
	lda loop_index
	pha
	lda #$00
	sta loop_index
@LB36C:
	lda probe_try
	cmp #$03
	bcs @LB388
	jsr RunnerProbeOffsetY
	jsr RunnerProbeCollision
	ldy loop_index
	lda coll_class,y
	bne @LB388
	clc
	inc probe_try
	jmp @LB36C
@LB388:
	lda #$00
	sta probe_try
	pla
	sta loop_index
	rts
; walker_y_tmp -8/0/+8 for probe_try 0/1/2 (overwritten by RunnerProbeCollision)
RunnerProbeOffsetY:
	lda probe_try
	cmp #$00
	bne @LB3A8
	ldy loop_index
	lda walker_y_tmp,y
	sec
	sbc #$08
	sta walker_y_tmp,y
	jmp @LB3CE
@LB3A8:
	lda probe_try
	cmp #$01
	bne @LB3BB
	ldy loop_index
	lda walker_y_tmp,y
	sta walker_y_tmp,y
	jmp @LB3CE
@LB3BB:
	lda probe_try
	cmp #$02
	bne @LB3CE
	ldy loop_index
	lda walker_y_tmp,y
	clc
	adc #$08
	sta walker_y_tmp,y
@LB3CE:
	rts
; Y=walker: A starts a jump; airborne: x -= scroll_dx (+pad), y -= / += jump_velocity, gravity
RunnerAirPhysics:
	lda cam_x_hi
	cmp #$0B
	bcs @LB424
	ldy loop_index
	lda jump_active,y
	cmp #$01
	beq @LB424
	lda loop_index
	bne @LB421
	lda a_lock
	cmp #$01
	beq @LB421
	lda pad1_held
	ldy loop_index
	and #$80
	beq @LB421
	lda #$00
	sta jump_timer,y
	sta jump_falling,y
	lda #$01
	sta jump_active,y
	lda jump_speed_init
	sta jump_velocity,y
	lda loop_index
	bne @LB424
	lda #$00
	sta move_right
	sta move_left
	lda #$01
	sta dpad_lock
	lda #$01
	sta jump_from_pad
	jmp @LB424
@LB421:
	jmp @LB533
@LB424:
	lda loop_index
	beq @LB435
	lda walker_x_tmp,y
	sec
	sbc scroll_dx
	sta walker_x_tmp,y
	jmp @LB491
@LB435:
	lda pad1_held
	and #$02
	beq @LB459
	lda walker_x_tmp
	sec
	sbc scroll_dx
	sta walker_x_tmp
	lda #$01
	sta move_left
	sta jump_face_left
	lda #$00
	sta move_right
	lda #$02
	sta player_facing
	jmp @LB491
@LB459:
	lda pad1_held
	and #$01
	beq @LB485
	ldy loop_index
	lda walker_x_tmp,y
	clc
	adc scroll_dx
	sta walker_x_tmp,y
	lda loop_index
	bne @LB491
	lda #$00
	sta move_left
	sta jump_face_left
	lda #$01
	sta move_right
	lda #$03
	sta player_facing
	jmp @LB491
@LB485:
	ldy loop_index
	lda walker_x_tmp,y
	clc
	adc scroll_dx
	sta walker_x_tmp,y
@LB491:
	ldy loop_index
	lda walker_x_tmp,y
	sec
	sbc scroll_dx
	sta walker_x_tmp,y
	ldy loop_index
	lda jump_falling,y
	cmp #$00
	bne @LB4F8
	ldy loop_index
	lda walker_y_tmp,y
	sec
	sbc jump_velocity,y
	sta walker_y_tmp,y
	lda jump_velocity,y
	beq @LB4E3
	ldy loop_index
	lda jump_timer,y
	clc
	adc #$01
	sta jump_timer,y
	lda jump_timer,y
	cmp #$04
	bcc @LB4F5
	ldy loop_index
	lda jump_velocity,y
	sec
	sbc #$01
	sta jump_velocity,y
	jsr RunnerAirDrift
	lda #$00
	sta jump_timer,y
	jmp @LB4F5
@LB4E3:
	ldy loop_index
	lda #$01
	sta jump_falling,y
	lda #$00
	sta jump_timer,y
	lda #$01
	sta jump_velocity,y
@LB4F5:
	jmp @LB533
@LB4F8:
	ldy loop_index
	lda walker_y_tmp,y
	clc
	adc jump_velocity,y
	sta walker_y_tmp,y
	ldy loop_index
	lda jump_timer,y
	clc
	adc #$01
	sta jump_timer,y
	lda jump_timer,y
	cmp #$03
	bcc @LB533
	jsr RunnerAirDrift
	ldy loop_index
	lda jump_velocity,y
	cmp #$06
	bcs @LB52E
	lda jump_velocity,y
	clc
	adc #$01
	sta jump_velocity,y
@LB52E:
	lda #$00
	sta jump_timer,y
@LB533:
	rts
; 1-px x drift from move_left/move_right, then clear both (at each speed change)
RunnerAirDrift:
	ldy loop_index
	lda move_left,y
	cmp #$01
	bne @LB54A
	lda walker_x_tmp,y
	sec
	sbc #$01
	sta walker_x_tmp,y
	jmp @LB55D
@LB54A:
	ldy loop_index
	lda move_right,y
	cmp #$01
	bne @LB55D
	lda walker_x_tmp,y
	clc
	adc #$01
	sta walker_x_tmp,y
@LB55D:
	lda #$00
	sta move_left,y
	sta move_right,y
	rts
; at the left edge (x <= $0C): lose if a wall (collision class 2) is at the feet, else clamp x (see runner.md)
RunnerCheckLeftEdge:
	lda walker_x
	cmp #$0C
	beq @LB574
	lda walker_x
	cmp #$0C
	bcs @LB5A6
@LB574:
	lda coll_class
	cmp #$02
	bne @LB58F
	lda walker_x
	cmp #$0D
	bcs @LB5CF
	lda #$01
	sta stage_lost
	lda #$16
	sta sound_request
	jmp @LB5CF
@LB58F:
	lda #$0C
	sta walker_x
	lda loop_index
	bne @LB5CF
	lda #$01
	sta blocked_left
	lda #$00
	sta blocked_right
	jmp @LB5CF
@LB5A6:
	ldy loop_index
	lda walker_x
	cmp #$F0
	bcc @LB5C7
	lda #$F0
	sta walker_x
	lda loop_index
	bne @LB5CF
	lda #$00
	sta blocked_left
	lda #$01
	sta blocked_right
	jmp @LB5CF
@LB5C7:
	lda #$00
	sta blocked_left
	sta blocked_right
@LB5CF:
	rts
; fell into the water (y >= $E0) -> lose
RunnerCheckFall:
	lda walker_y
	cmp #$E0
	bcc @LB5FF
	lda stage_lost
	cmp #$01
	beq @LB5FF
	lda #$01
	sta stage_lost
	lda #$16
	sta sound_request
	lda #$01
	sta player_hidden
	lda #$02
	sta scene_wait_seconds
	lda #$00
	sta scene_seconds
	sta scene_frames
	lda #$13
	sta sound_request
@LB5FF:
	rts
; monkeys appear at fixed scroll positions
RunnerSpawnMonkey:
	lda monkey_active
	cmp #$01
	bne @LB60A
	jmp @LB663
@LB60A:
	lda cam_x_hi
	clc
	adc #$01
	cmp #$03
	bne @LB630
	lda cam_x
	cmp #$01
	bcs @LB663
	lda #$02
	sta monkey_type
	lda #$FF
	sta walker1_x
	lda #$98
	sta walker1_y
	lda #$01
	sta monkey_active
	jmp @LB656
@LB630:
	lda cam_x_hi
	cmp #$07
	bne @LB653
	lda cam_x
	cmp #$60
	bne @LB663
	lda #$FF
	sta walker1_x
	lda #$A8
	sta walker1_y
	lda #$01
	sta monkey_type
	lda #$01
	sta monkey_active
	jmp @LB656
@LB653:
	jmp @LB663
@LB656:
	lda #$01
	sta monkey_active
	lda #$00
	sta monkey_anim_timer
	sta monkey_anim_frame
@LB663:
	rts
; animate (delay 10, 4 in the air) and draw the monkey at (walker1_x, walker1_y)
RunnerDrawMonkey:
	lda monkey_active
	cmp #$01
	bcc @LB6C9
	lda monkey_jump_active
	cmp #$01
	bne @LB677
	lda #$04
	jmp @LB679
@LB677:
	lda #$0A
@LB679:
	sta follower_anim_len
	lda stage_lost
	bne @LB6AC
	lda monkey_anim_timer
	clc
	adc #$01
	sta monkey_anim_timer
	lda monkey_anim_timer
	cmp follower_anim_len
	bcc @LB6AC
	lda #$00
	sta monkey_anim_timer
	lda monkey_anim_frame
	clc
	adc #$01
	sta monkey_anim_frame
	lda monkey_anim_frame
	cmp #$04
	bcc @LB6AC
	lda #$00
	sta monkey_anim_frame
@LB6AC:
	lda monkey_anim_frame
	tay
	lda monkey_jump_active
	cmp #$01
	beq @LB6BD
	lda MonkeyFramesLeft,y
	jmp @LB6C0
@LB6BD:
	lda MonkeyJumpFrames,y
@LB6C0:
	ldx walker1_x
	ldy walker1_y
	jsr DrawMetasprite
@LB6C9:
	rts
; monkey type 1: walks left 1 px/frame in the world, jumps at walls, falls off ledges
MonkeyWalker:
	lda #$01
	sta loop_index
	sta monkey_move_left
	ldy loop_index
	lda walker_x,y
	sta walker_x_tmp,y
	lda walker_y,y
	sta walker_y_tmp,y
	jsr RunnerAirPhysics
	lda walker_x_tmp,y
	sta walker_x,y
	lda walker_y_tmp,y
	sta walker_y,y
	lda #$01
	sta loop_index
	ldy loop_index
	lda jump_active,y
	bne @LB706
	lda walker_x,y
	sec
	sbc #$02
	sta walker_x,y
@LB706:
	lda walker_x,y
	sec
	sbc #$08
	sta walker_x,y
	jsr RunnerProbeCollision
	lda walker_x,y
	sta walker_x_tmp,y
	lda walker_y,y
	sta walker_y_tmp,y
	jsr RunnerCollide
	lda walker_x_tmp,y
	clc
	adc #$08
	sta walker_x,y
	lda walker_y_tmp,y
	sta walker_y,y
	lda walker_y_tmp,y
	sta walker_y,y
	lda #$00
	sta loop_index
	jmp MonkeyUpdateDone
; monkey type 2: stands still in the world, jumps (speed 6) every 2 s
MonkeyHopper:
	lda #$01
	sta loop_index
	lda #$00
	sta monkey_move_left
	lda monkey_jump_active
	cmp #$01
	beq @LB787
	lda #$02
	sta scene_wait_seconds
	jsr RunnerTickSeconds
	lda scene_seconds
	cmp scene_wait_seconds
	bcs @LB76B
	lda walker1_x
	sec
	sbc scroll_dx
	sta walker1_x
	jmp @LB7D3
@LB76B:
	lda #$01
	sta monkey_jump_active
	lda #$00
	sta monkey_falling
	lda #$00
	sta monkey_jump_timer
	lda #$06
	sta monkey_jump_velocity
	lda #$00
	sta scene_frames
	sta scene_seconds
@LB787:
	ldy loop_index
	lda walker_x,y
	clc
	adc scroll_dx
	sta walker_x_tmp,y
	lda walker_y,y
	sta walker_y_tmp,y
	jsr RunnerAirPhysics
	ldy loop_index
	lda walker_x_tmp,y
	sta walker_x,y
	lda walker_y_tmp,y
	sta walker_y,y
	lda #$01
	sta loop_index
	jsr RunnerProbeCollision
	lda walker_x,y
	sta walker_x_tmp,y
	lda walker_y,y
	sta walker_y_tmp,y
	jsr RunnerCollide
	lda walker_x_tmp,y
	sta walker_x,y
	lda walker_y_tmp,y
	sta walker_y,y
	lda #$00
	sta loop_index
@LB7D3:
	jmp MonkeyUpdateDone
; monkey type 0: nothing
MonkeyNone:
	jmp MonkeyUpdateDone
; JumpTableDispatch on monkey_type
RunnerUpdateMonkey:
	lda monkey_type
	jsr JumpTableDispatch
	.word MonkeyNone
	.word MonkeyWalker
	.word MonkeyHopper
; shared rts of RunnerUpdateMonkey and the monkey handlers
MonkeyUpdateDone:
	rts
; monkey x < 4 -> monkey_active = monkey_type = 0
RunnerDespawnMonkey:
	lda monkey_active
	cmp #$01
	beq @LB7F0
	jmp @LB802
@LB7F0:
	lda walker1_x
	cmp #$04
	bcs @LB802
	lda #$00
	sta monkey_active
	sta monkey_type
	sta monkey_type
@LB802:
	rts
; bananas appear at fixed scroll positions
RunnerSpawnBananas:
	lda cam_x_hi
	cmp #$00
	bne @LB82B
	lda cam_x
	cmp #$20
	bne @LB82B
	ldy banana_slot
	lda #$40
	sta banana_y,y
	lda #$FF
	sta banana_x,y
	ldy banana_slot
	lda #$01
	sta banana_active,y
	clc
	inc banana_slot
	jmp BananaSpawnWrap
@LB82B:
	lda cam_x_hi
	cmp #$00
	bne @LB853
	lda cam_x
	cmp #$C0
	bne @LB853
	ldy banana_slot
	lda #$50
	sta banana_y,y
	lda #$FF
	sta banana_x,y
	ldy banana_slot
	lda #$01
	sta banana_active,y
	clc
	inc banana_slot
	jmp BananaSpawnWrap
@LB853:
	lda cam_x_hi
	cmp #$01
	bne @LB87B
	lda cam_x
	cmp #$98
	bne @LB87B
	ldy banana_slot
	lda #$50
	sta banana_y,y
	lda #$FF
	sta banana_x,y
	ldy banana_slot
	lda #$01
	sta banana_active,y
	clc
	inc banana_slot
	jmp BananaSpawnWrap
@LB87B:
	lda cam_x_hi
	cmp #$02
	bne @LB8A3
	lda cam_x
	cmp #$40
	bne @LB8A3
	ldy banana_slot
	lda #$40
	sta banana_y,y
	lda #$FF
	sta banana_x,y
	ldy banana_slot
	lda #$01
	sta banana_active,y
	clc
	inc banana_slot
	jmp BananaSpawnWrap
@LB8A3:
	lda cam_x_hi
	cmp #$02
	bne @LB8CB
	lda cam_x
	cmp #$90
	bne @LB8CB
	ldy banana_slot
	lda #$38
	sta banana_y,y
	lda #$FF
	sta banana_x,y
	ldy banana_slot
	lda #$01
	sta banana_active,y
	clc
	inc banana_slot
	jmp BananaSpawnWrap
@LB8CB:
	lda cam_x_hi
	cmp #$03
	bne @LB8F3
	lda cam_x
	cmp #$60
	bne @LB8F3
	ldy banana_slot
	lda #$50
	sta banana_y,y
	lda #$FF
	sta banana_x,y
	ldy banana_slot
	lda #$01
	sta banana_active,y
	clc
	inc banana_slot
	jmp BananaSpawnWrap
@LB8F3:
	lda cam_x_hi
	cmp #$03
	bne @LB91B
	lda cam_x
	cmp #$D0
	bne @LB91B
	ldy banana_slot
	lda #$70
	sta banana_y,y
	lda #$FF
	sta banana_x,y
	ldy banana_slot
	lda #$01
	sta banana_active,y
	clc
	inc banana_slot
	jmp BananaSpawnWrap
@LB91B:
	lda cam_x_hi
	cmp #$04
	bne @LB943
	lda cam_x
	cmp #$00
	bne @LB943
	ldy banana_slot
	lda #$70
	sta banana_y,y
	lda #$FF
	sta banana_x,y
	ldy banana_slot
	lda #$01
	sta banana_active,y
	clc
	inc banana_slot
	jmp BananaSpawnWrap
@LB943:
	lda cam_x_hi
	cmp #$04
	bne @LB96B
	lda cam_x
	cmp #$A0
	bne @LB96B
	ldy banana_slot
	lda #$30
	sta banana_y,y
	lda #$FF
	sta banana_x,y
	ldy banana_slot
	lda #$01
	sta banana_active,y
	clc
	inc banana_slot
	jmp BananaSpawnWrap
@LB96B:
	lda cam_x_hi
	cmp #$05
	bne @LB993
	lda cam_x
	cmp #$A0
	bne @LB993
	ldy banana_slot
	lda #$30
	sta banana_y,y
	lda #$FF
	sta banana_x,y
	ldy banana_slot
	lda #$01
	sta banana_active,y
	clc
	inc banana_slot
	jmp BananaSpawnWrap
@LB993:
	lda cam_x_hi
	cmp #$05
	bne @LB9BB
	lda cam_x
	cmp #$C0
	bne @LB9BB
	ldy banana_slot
	lda #$88
	sta banana_y,y
	lda #$FF
	sta banana_x,y
	ldy banana_slot
	lda #$01
	sta banana_active,y
	clc
	inc banana_slot
	jmp BananaSpawnWrap
@LB9BB:
	lda cam_x_hi
	cmp #$05
	bne @LB9E3
	lda cam_x
	cmp #$E0
	bne @LB9E3
	ldy banana_slot
	lda #$30
	sta banana_y,y
	lda #$FF
	sta banana_x,y
	ldy banana_slot
	lda #$01
	sta banana_active,y
	clc
	inc banana_slot
	jmp BananaSpawnWrap
@LB9E3:
	lda cam_x_hi
	cmp #$06
	bne @LBA0B
	lda cam_x
	cmp #$B0
	bne @LBA0B
	ldy banana_slot
	lda #$50
	sta banana_y,y
	lda #$FF
	sta banana_x,y
	ldy banana_slot
	lda #$01
	sta banana_active,y
	clc
	inc banana_slot
	jmp BananaSpawnWrap
@LBA0B:
	lda cam_x_hi
	cmp #$07
	bne @LBA33
	lda cam_x
	cmp #$40
	bne @LBA33
	ldy banana_slot
	lda #$70
	sta banana_y,y
	lda #$FF
	sta banana_x,y
	ldy banana_slot
	lda #$01
	sta banana_active,y
	clc
	inc banana_slot
	jmp BananaSpawnWrap
@LBA33:
	lda cam_x_hi
	cmp #$07
	bne @LBA5B
	lda cam_x
	cmp #$80
	bne @LBA5B
	ldy banana_slot
	lda #$70
	sta banana_y,y
	lda #$FF
	sta banana_x,y
	ldy banana_slot
	lda #$01
	sta banana_active,y
	clc
	inc banana_slot
	jmp BananaSpawnWrap
@LBA5B:
	lda cam_x_hi
	cmp #$08
	bne @LBA83
	lda cam_x
	cmp #$10
	bne @LBA83
	ldy banana_slot
	lda #$60
	sta banana_y,y
	lda #$FF
	sta banana_x,y
	ldy banana_slot
	lda #$01
	sta banana_active,y
	clc
	inc banana_slot
	jmp BananaSpawnWrap
@LBA83:
	lda cam_x_hi
	cmp #$08
	bne @LBAC4
	lda cam_x
	cmp #$88
	bne @LBAC4
	ldy banana_slot
	lda #$28
	sta banana_y,y
	lda #$FF
	sta banana_x,y
	ldy banana_slot
	lda #$01
	sta banana_active,y
	clc
	inc banana_slot
	ldy banana_slot
	lda #$80
	sta banana_y,y
	lda #$FF
	sta banana_x,y
	ldy banana_slot
	lda #$01
	sta banana_active,y
	clc
	inc banana_slot
	jmp BananaSpawnWrap
@LBAC4:
	lda cam_x_hi
	cmp #$09
	bne @LBAEC
	lda cam_x
	cmp #$70
	bne @LBAEC
	ldy banana_slot
	lda #$50
	sta banana_y,y
	lda #$FF
	sta banana_x,y
	ldy banana_slot
	lda #$01
	sta banana_active,y
	clc
	inc banana_slot
	jmp BananaSpawnWrap
@LBAEC:
	lda cam_x_hi
	cmp #$09
	bne @LBB14
	lda cam_x
	cmp #$B0
	bne @LBB14
	ldy banana_slot
	lda #$28
	sta banana_y,y
	lda #$FF
	sta banana_x,y
	ldy banana_slot
	lda #$01
	sta banana_active,y
	clc
	inc banana_slot
	jmp BananaSpawnWrap
@LBB14:
	lda cam_x_hi
	cmp #$0A
	bne @LBB3C
	lda cam_x
	cmp #$10
	bne @LBB3C
	ldy banana_slot
	lda #$60
	sta banana_y,y
	lda #$FF
	sta banana_x,y
	ldy banana_slot
	lda #$01
	sta banana_active,y
	clc
	inc banana_slot
	jmp BananaSpawnWrap
@LBB3C:
	jmp BananaSpawnWrap
; common tail of RunnerSpawnBananas: banana_slot wraps at 4
BananaSpawnWrap:
	lda banana_slot
	cmp #$04
	bcc @LBB4B
	lda #$00
	sta banana_slot
@LBB4B:
	rts
; move active bananas with the scroll (unless lost/end_walk), draw metasprite $47
RunnerDrawBananas:
	lda banana_slot
	pha
	lda #$00
	sta banana_slot
@LBB55:
	ldy banana_slot
	lda banana_active,y
	cmp #$01
	bne @LBB89
	lda stage_lost
	cmp #$01
	beq @LBB79
	lda end_walk
	cmp #$01
	beq @LBB79
	ldy banana_slot
	lda banana_x,y
	sec
	sbc scroll_dx
	sta banana_x,y
@LBB79:
	ldy banana_slot
	lda banana_x,y
	tax
	lda banana_y,y
	tay
	lda #$47
	jsr DrawMetasprite
@LBB89:
	inc banana_slot
	lda banana_slot
	cmp #$04
	bcc @LBB55
	pla
	sta banana_slot
	rts
; banana x = 0 -> slot cleared
RunnerDespawnBananas:
	lda #$00
	sta loop_index
@LBB9D:
	ldy loop_index
	lda banana_active,y
	cmp #$01
	bne @LBBBC
	ldy loop_index
	lda banana_x,y
	cmp #$01
	bcs @LBBBC
	lda #$00
	sta banana_active,y
	sta banana_x,y
	sta banana_y,y
@LBBBC:
	clc
	inc loop_index
	lda loop_index
	cmp #$04
	bcc @LBB9D
	lda #$00
	sta loop_index
	rts
; Y=walker: hitbox_a = x-8..x+8, y-$16..y
RunnerPlayerHitbox:
	lda walker_x,y
	sec
	sbc #$08
	sta hitbox_a_left
	lda walker_x,y
	clc
	adc #$08
	sta hitbox_a_right
	lda walker_y,y
	sta hitbox_a_bottom
	lda walker_y,y
	sec
	sbc #$16
	sta hitbox_a_top
	rts
; hitbox_b = monkey x-3..x+3, y-$12 (y-$10 in the air)..y
RunnerMonkeyHitbox:
	lda walker1_x
	sec
	sbc #$03
	sta hitbox_b_left
	lda walker1_x
	clc
	adc #$03
	sta hitbox_b_right
	lda walker1_y
	sta hitbox_b_bottom
	lda monkey_jump_active
	bne @LBC18
	lda walker1_y
	sec
	sbc #$12
	sta hitbox_b_top
	jmp @LBC21
@LBC18:
	lda walker1_y
	sec
	sbc #$10
	sta hitbox_b_top
@LBC21:
	rts
; Y=slot: hitbox_b = banana x-8..x+8, y-$10..y
RunnerBananaHitbox:
	lda banana_x,y
	sec
	sbc #$08
	sta hitbox_b_left
	lda banana_x,y
	clc
	adc #$08
	sta hitbox_b_right
	lda banana_y,y
	sta hitbox_b_bottom
	lda banana_y,y
	sec
	sbc #$10
	sta hitbox_b_top
	rts
; touching the monkey -> lose
RunnerCheckMonkeyHit:
	lda #$00
	sta loop_index
	ldy loop_index
	lda monkey_active,y
	cmp #$01
	beq @LBC56
	jmp @LBC9A
@LBC56:
	ldy loop_index
	jsr RunnerPlayerHitbox
@LBC5C:
	ldy loop_index
	jsr RunnerMonkeyHitbox
	lda hitbox_a_right
	cmp hitbox_b_left
	bcc @LBC8F
	lda hitbox_a_left
	cmp hitbox_b_right
	bcs @LBC8F
	lda hitbox_a_top
	cmp hitbox_b_bottom
	bcs @LBC8F
	lda hitbox_a_bottom
	cmp hitbox_b_top
	bcc @LBC8F
	lda #$01
	sta stage_lost
	lda #$16
	sta sound_request
	jmp @LBC9A
@LBC8F:
	clc
	inc loop_index
	lda loop_index
	cmp #$01
	bcc @LBC5C
@LBC9A:
	lda #$00
	sta loop_index
	sta hitbox_b_top
	sta hitbox_b_bottom
	sta hitbox_b_left
	sta hitbox_b_right
	sta hitbox_a_left
	sta hitbox_a_right
	sta hitbox_a_top
	sta hitbox_a_bottom
	rts
; touching a banana removes it (sound only, no score)
RunnerCollectBananas:
	ldy #$00
	sta loop_index
	ldy loop_index
	jsr RunnerPlayerHitbox
@LBCC3:
	ldy loop_index
	jsr RunnerBananaHitbox
	lda hitbox_a_right
	cmp hitbox_b_left
	bcc @LBCF9
	lda hitbox_a_left
	cmp hitbox_b_right
	bcs @LBCF9
	lda hitbox_a_top
	cmp hitbox_b_bottom
	bcs @LBCF9
	lda hitbox_a_bottom
	cmp hitbox_b_top
	bcc @LBCF9
	lda #$00
	sta banana_active,y
	sta banana_x,y
	sta banana_y,y
	lda #$12
	sta sound_request
@LBCF9:
	clc
	inc loop_index
	lda loop_index
	cmp #$05
	bcc @LBCC3
	lda #$00
	sta loop_index
	sta hitbox_b_top
	sta hitbox_b_bottom
	sta hitbox_b_left
	sta hitbox_b_right
	sta hitbox_a_left
	sta hitbox_a_right
	sta hitbox_a_top
	sta hitbox_a_bottom
	rts
; runner per-frame logic
RunnerFrameUpdate:
	jsr RunnerCheckEnd
	lda cam_x_hi
	cmp #$0B
	bcs RunnerEndOfCourse
	jmp RunnerPlayFrame
; camera at page $0B and on the ground: auto-walk to x $C8, then stage_won (y >= $A8)
RunnerEndOfCourse:
	lda jump_active
	cmp #$01
	bne @LBD38
	jmp RunnerPlayFrame
@LBD38:
	lda walker_x
	cmp #$C8
	bcc @LBD6F
	lda walker_y
	cmp #$A8
	bcc @LBD6F
	lda #$02
	sta player_facing
	lda stage_won
	cmp #$01
	bne @LBD55
	jmp RunnerPlayFrame
@LBD55:
	lda #$02
	sta scene_wait_seconds
	lda #$00
	sta scene_seconds
	sta scene_frames
	lda #$01
	sta stage_won
	lda #$13
	sta sound_request
	jmp RunnerPlayFrame
@LBD6F:
	lda #$03
	sta player_facing
	lda #$01
	sta dpad_lock
	sta a_lock
	lda #$01
	sta end_walk
	lda walker_x
	cmp #$C8
	bcc @LBD94
	lda walker_x
	sec
	sbc #$01
	sta walker_x
	jmp @LBD9D
@LBD94:
	lda walker_x
	clc
	adc #$01
	sta walker_x
@LBD9D:
	lda #$00
	sta loop_index
	ldy loop_index
	jsr RunnerProbeGround
	jsr RunnerCollide
	jmp RunnerFrameDraw
; normal frame (not lost/won): edge, scroll, pad, collision, physics, enemies, items
RunnerPlayFrame:
	lda stage_lost
	cmp #$01
	bne @LBDB8
	jmp RunnerFrameDraw
@LBDB8:
	lda stage_won
	cmp #$01
	bne @LBDC2
	jmp RunnerFrameDraw
@LBDC2:
	jsr RunnerCheckLeftEdge
	jsr StartScrollRight
	jsr RunnerReadDpad
	jsr UpdateScroll
	lda #$00
	sta loop_index
	ldy loop_index
	jsr RunnerProbeGround
	jsr RunnerCollide
	lda walker_x,y
	sta walker_x_tmp,y
	lda walker_y,y
	sta walker_y_tmp,y
	jsr RunnerAirPhysics
	lda walker_x_tmp,y
	sta walker_x,y
	lda walker_y_tmp,y
	sta walker_y,y
	jsr RunnerCheckFall
	jsr RunnerCheckMonkeyHit
	jsr RunnerCollectBananas
	jsr RunnerSpawnBananas
	jsr RunnerDespawnMonkey
	jsr RunnerSpawnMonkey
	jsr RunnerUpdateMonkey
	jsr RunnerDespawnBananas
; per-frame drawing (also after win/loss): RunnerDrawPlayer, RunnerDrawMonkey, RunnerDrawBananas
RunnerFrameDraw:
	jsr RunnerDrawPlayer
	jsr RunnerDrawMonkey
	jsr RunnerDrawBananas
	rts
; local copy of TickSeconds
RunnerTickSeconds:
	lda scene_seconds
	cmp scene_wait_seconds
	bcc @LBE24
	jmp @LBE38
@LBE24:
	clc
	inc scene_frames
	lda scene_frames
	cmp #$3C
	bcc @LBE38
	clc
	inc scene_seconds
	lda #$00
	sta scene_frames
@LBE38:
	rts
; on the ground DrawPlayerSprite; airborne metasprite $60 ($61 if jump_face_left); hidden if fell
RunnerDrawPlayer:
	lda player_hidden
	cmp #$01
	beq @LBE64
	lda jump_active
	cmp #$01
	beq @LBE4D
	jsr DrawPlayerSprite
	jmp @LBE64
@LBE4D:
	lda jump_face_left
	cmp #$01
	bne @LBE59
	lda #$61
	jmp @LBE5B
@LBE59:
	lda #$60
@LBE5B:
	ldx walker_x
	ldy walker_y
	jsr DrawMetasprite
@LBE64:
	lda #$00
	sta jump_face_left
	rts
; lost: wait 3 s, won: wait scene_wait_seconds (2), then scene_done (runner's CheckSceneEnd)
RunnerCheckEnd:
	lda stage_lost
	cmp #$01
	bcc @LBE8E
	lda #$03
	sta scene_wait_seconds
	lda #$01
	sta input_frozen
	jsr RunnerTickSeconds
	lda scene_seconds
	cmp scene_wait_seconds
	bcc @LBE8B
	lda #$01
	sta scene_done
@LBE8B:
	jmp @LBEAA
@LBE8E:
	lda stage_won
	cmp #$01
	bcc @LBEAA
	lda #$01
	sta input_frozen
	jsr RunnerTickSeconds
	lda scene_seconds
	cmp scene_wait_seconds
	bcc @LBEAA
	lda #$01
	sta scene_done
@LBEAA:
	rts
; A -> div8_floor = A & ~7 (returned in A), div8_rem = A & 7 (by repeated subtraction)
SplitBy8:
	sta div8_rem
	lda #$00
	sta div8_floor
@LBEB3:
	lda div8_rem
	cmp #$08
	bcc @LBECF
	lda div8_rem
	sec
	sbc #$08
	sta div8_rem
	lda div8_floor
	clc
	adc #$08
	sta div8_floor
	jmp @LBEB3
@LBECF:
	lda div8_floor
	rts
; snap_x/snap_y = walker x/y rounded down to 8, snap_x_frac/snap_y_frac = remainders
RunnerSnapToCell:
	lda #$00
	sta snap_x
	sta snap_y
	sta snap_x_frac
	sta snap_y_frac
	ldy loop_index
	lda walker_x,y
	jsr SplitBy8
	ldy loop_index
	sta snap_x
	lda div8_rem
	sta snap_x_frac
	ldy loop_index
	lda walker_y,y
	jsr SplitBy8
	ldy loop_index
	sta snap_y
	lda div8_rem
	sta snap_y_frac
	rts
; unaccessed: $BF0C-$BFFF (244 bytes)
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
