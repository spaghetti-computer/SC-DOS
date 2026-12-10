; Groria tile data in PRG-ROM; boot copies into CHR-RAM.
; PT0 only (4 KiB) for 0.1.

.export font_data

.segment "FONT"
font_data:
        .incbin "font.chr", 0, $1000
