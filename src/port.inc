; NES (MMC3) port definitions -- used only when assembling with -D NES_PORT.
; See docs/NES_CONVERSION.md.  The VT03 build does not include this file.

; MMC3 registers
MMC3_BANK_SELECT   = $8000      ; bits 0-2 register, bit 6 PRG mode, bit 7 CHR A12 inversion
MMC3_BANK_DATA     = $8001
MMC3_MIRRORING     = $A000      ; 0 vertical, 1 horizontal (same sense as the VT03's $4106)
MMC3_PRG_RAM       = $A001      ; $80 = work RAM enabled
MMC3_IRQ_DISABLE   = $E000

; Port variables in RAM page $07, which the game never uses (docs/RAM.md)
port_dummy         = $07F0      ; target for writes to VT03-only registers
mmc3_select        = $07F1      ; last bank-select value written by the main program
nmi_saved_select   = $07F2      ; mmc3_select at NMI entry, restored at NMI exit
port_tile          = $07F3      ; PortSpriteTileAttr: VT03 tile byte
port_attr          = $07F4      ; PortSpriteTileAttr: VT03 attribute byte
port_y             = $07F5      ; PortSpriteTileAttr: saved Y
port_sprmap        = $07F6      ; [2] pointer to the current scene's sprite lookup table
port_save          = $07F8      ; [2] saved tmp0/tmp1
port_last_bg       = $07FA      ; [2] chr_bank_bg0/bg1 last written to MMC3, inverted (0 = none)

; Sprite lookup tables, written into bank 7's free space by tools/port.py:
; per scene, 9 pseudo-pages x 32 pairs -> NES 8x16 tile number (pages 0-7 = sprite
; slot 4 pages, page 8 = slot 5 page 0).
PORT_SPRMAP_BASE   = $90B0      ; bank 7, CPU address while bank 7 is mapped at $8000
PORT_SPRMAP_SIZE   = 288
; Sprite CHR sets: scene i uses 1 KiB CHR banks PORT_SPR_CHR + 4*i .. +3
PORT_SPR_CHR       = 40
