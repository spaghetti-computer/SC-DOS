; SC-DOS boot — Mapper 0, PRG-RAM 8KB, CHR-RAM 8KB

.include "nes.inc"

.import console_init, console_nmi, console_cursor_install
.import font_data
.import keyboard_init
.import shell_start

.export reset, nmi, irq

.segment "CODE"

reset:
        sei
        cld
        ldx #$40
        stx $4017
        ldx #$ff
        txs
        inx
        stx PPUCTRL
        stx PPUMASK
        stx $4010

        lda #0
        tax
@clrzp: sta $00,x
        inx
        bne @clrzp

        bit PPUSTATUS
@v1:    bit PPUSTATUS
        bpl @v1
@v2:    bit PPUSTATUS
        bpl @v2

        jsr upload_font
        jsr console_cursor_install
        jsr keyboard_init
        jsr console_init
        jmp shell_start

.proc upload_font
        bit PPUSTATUS
        lda #$00
        sta PPUADDR
        sta PPUADDR
        lda #<font_data
        sta $F0
        lda #>font_data
        sta $F1
        ldx #16
@page:  ldy #0
@byte:  lda ($F0),y
        sta PPUDATA
        iny
        bne @byte
        inc $F1
        dex
        bne @page
        ldx #16
        lda #0
@clr:   ldy #0
@c2:    sta PPUDATA
        iny
        bne @c2
        dex
        bne @clr
        rts
.endproc

nmi:
        pha
        txa
        pha
        tya
        pha
        jsr console_nmi
        pla
        tay
        pla
        tax
        pla
        rti

irq:
        rti

.segment "VECTORS"
        .word nmi, reset, irq
