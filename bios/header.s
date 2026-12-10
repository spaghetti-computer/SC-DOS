; iNES / NES 2.0 — mapper 0, 32KB PRG-ROM, CHR-RAM 8KB, PRG-RAM 8KB
; Default expansion: Family BASIC Keyboard (so Mesen auto-attaches)

.segment "HEADER"
        .byte "NES", $1A
        .byte 2                 ; 32KB PRG-ROM
        .byte 0                 ; 0 CHR-ROM (CHR-RAM)
        .byte $00               ; mapper 0, vertical arrangement
        .byte $08               ; NES 2.0
        .byte $00               ; submapper
        .byte $00               ; PRG-ROM MSB
        .byte $07               ; PRG-RAM 8KB
        .byte $07               ; CHR-RAM 8KB
        .byte $00               ; NTSC
        .byte $00               ; Vs / extended
        .byte $00               ; misc ROMs
        .byte $23               ; Family BASIC Keyboard + Data Recorder (NES 2.0)
