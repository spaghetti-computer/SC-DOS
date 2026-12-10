; Simple line editor for Family BASIC Keyboard
; Echoes printable chars, handles BS and CR. Buffer at line_buf.

.export linedit_read
.export line_buf

.import keyboard_get
.import console_putc
.importzp cmd_ptr

LINE_MAX = 64

.segment "BSS"
line_buf:     .res LINE_MAX+1

.segment "ZEROPAGE": zeropage
line_len:     .res 1

.segment "CODE"

.proc linedit_read
        lda #0
        sta line_len
@wait:  jsr keyboard_get
        cmp #$0D
        beq @enter
        cmp #$08
        beq @bs
        cmp #$0C
        beq @clrkey
        cmp #$20
        bcc @wait                   ; ignore other controls
        cmp #$7F
        bcs @wait
        ; printable
        ldx line_len
        cpx #LINE_MAX
        bcs @wait
        sta line_buf,x
        inx
        stx line_len
        jsr console_putc
        jmp @wait
@bs:    lda line_len
        beq @wait
        dec line_len
        lda #$08
        jsr console_putc
        jmp @wait
@clrkey:
        ; treat as clear-line: wipe typed chars visually
        lda line_len
        beq @wait
@wipe:  lda #$08
        jsr console_putc
        dec line_len
        bne @wipe
        jmp @wait
@enter: lda #$0D
        jsr console_putc
        ldx line_len
        lda #0
        sta line_buf,x
        lda #<line_buf
        sta cmd_ptr
        lda #>line_buf
        sta cmd_ptr+1
        rts
.endproc
