; Family BASIC Keyboard matrix → US QWERTY glyphs
; (hardware is still HVC-007; labels follow US ASCII + Shift)

.export keyboard_init, keyboard_get, keyboard_get_nb, keyboard_stop_pressed
.exportzp key_last

JOY1 = $4016
JOY2 = $4017

RSHIFT_ROW = 0
RSHIFT_MASK = %00000010
LSHIFT_ROW = 7
LSHIFT_MASK = %00000001

.segment "ZPBIOS": zeropage
key_last:   .res 1
k_result:   .res 1
k_tmp:      .res 1
k_row:      .res 1
k_bit:      .res 1
k_shift:    .res 1
stop_prev:  .res 1
keys:       .res 9
keys_old:   .res 9

.segment "CODE"

.proc keyboard_init
        lda #0
        sta key_last
        sta k_result
        sta k_shift
        lda #$FF
        sta stop_prev
        ldx #8
        lda #$FF
:       sta keys,x
        sta keys_old,x
        dex
        bpl :-
        jsr read_matrix
        jsr commit_old
        rts
.endproc

; STOP edge-triggered — level would BREAK mid-LIST / page-flip noise
.proc keyboard_stop_pressed
        jsr read_matrix
        jsr matrix_usable
        bcc @absent
        lda keys+0
        and #%00001000          ; 0 = held
        tax
        lda stop_prev
        stx stop_prev
        and #%00001000          ; prev released?
        beq @no                 ; was already held
        txa
        bne @no                 ; now released
        lda #1
        rts
@absent:
        lda #$FF
        sta stop_prev
@no:    lda #0
        rts
.endproc

.proc keyboard_get
@w:     jsr keyboard_get_nb
        beq @w
        rts
.endproc

.proc keyboard_get_nb
        lda #0
        sta k_result
        jsr read_matrix
        jsr matrix_usable
        bcc @out
        jsr note_shift
        jsr decode_edges
@out:   lda k_result
        rts
.endproc

.proc note_shift
        lda #0
        sta k_shift
        lda keys+RSHIFT_ROW
        and #RSHIFT_MASK
        beq @yes
        lda keys+LSHIFT_ROW
        and #LSHIFT_MASK
        beq @yes
        rts
@yes:   lda #1
        sta k_shift
        rts
.endproc

.proc matrix_usable
        ldx #0
        lda #$FF
        sta k_tmp
        lda #0
        sta k_row
@lp:    lda keys,x
        sta k_bit
        and k_tmp
        sta k_tmp
        lda k_row
        ora k_bit
        sta k_row
        inx
        cpx #9
        bcc @lp
        lda k_tmp
        cmp #$FF
        beq @bad
        lda k_row
        beq @bad
        sec
        rts
@bad:   jsr commit_old
        clc
        rts
.endproc

.proc delay50
        pha
        lda #12
:       sec
        sbc #1
        bne :-
        pla
        rts
.endproc

.proc read_matrix
        lda #$05
        sta JOY1
        nop
        nop
        nop
        nop
        nop
        nop
        ldx #0
@row:   lda #$04
        sta JOY1
        jsr delay50
        lda JOY2
        asl a
        asl a
        asl a
        and #$F0
        sta keys,x
        lda #$06
        sta JOY1
        jsr delay50
        lda JOY2
        lsr a
        and #$0F
        ora keys,x
        sta keys,x
        inx
        cpx #9
        bcc @row
        rts
.endproc

.proc decode_edges
        lda #0
        sta k_result
        ldx #0
@row:   stx k_row
        lda keys_old,x
        sta k_tmp
        lda keys,x
        eor #$FF
        and k_tmp
        beq @next
        sta k_tmp
        lda #0
        sta k_bit
@bit:   asl k_tmp
        bcc @nb
        lda k_row
        asl a
        asl a
        asl a
        ora k_bit
        tay
        lda keymap,y
        beq @nb
        cmp #$FF
        beq @nb
        sta k_result
        lda k_shift
        beq @got
        lda keymap_shift,y
        beq @got                ; $00 = same as unshifted (letters)
        cmp #$FF
        beq @got
        sta k_result
@got:   jmp commit_old
@nb:    inc k_bit
        lda k_bit
        cmp #8
        bcc @bit
@next:  inx
        cpx #9
        bcc @row
        jmp commit_old
.endproc

.proc commit_old
        ldx #8
:       lda keys,x
        sta keys_old,x
        dex
        bpl :-
        rts
.endproc

.segment "RODATA"
; Matrix order unchanged (HVC-007). Glyphs = US QWERTY.
; $00 = unused/fn  $FF = modifier (shift/kana/grph/stop)
keymap:
        .byte ']', '[', $0D, $00, $FF, '\', $FF, $FF   ; ] [ Ret F8 Stop \  Rs Kn
        .byte ';', "'", '@', $00, '`', '-', '/', '='   ; ; ' F9  F7 `    -  /  =
        .byte 'K', 'L', 'O', $00, '0', 'P', ',', '.'
        .byte 'J', 'U', 'I', $00, '8', '9', 'N', 'M'
        .byte 'H', 'G', 'Y', $00, '6', '7', 'V', 'B'
        .byte 'D', 'R', 'T', $00, '4', '5', 'C', 'F'
        .byte 'A', 'S', 'W', $00, '3', 'E', 'Z', 'X'
        .byte $FF, 'Q', $1B, $00, '2', '1', $FF, $FF   ; Ct Q Esc F1 2 1 Gp Ls
        .byte $1C, $1D, $1E, $0C, $00, $08, ' ', $1F

; Shift layer: $00 = keep unshifted
keymap_shift:
        .byte '}', '{', $0D, $00, $FF, '|', $FF, $FF   ; } {      |
        .byte ':', '"', '@', $00, '~', '_', '?', '+'   ; : " F9   ~ _ ? +
        .byte $00, $00, $00, $00, ')', $00, '<', '>'   ;     )   < >
        .byte $00, $00, $00, $00, '*', '(', $00, $00   ;     * (
        .byte $00, $00, $00, $00, '^', '&', $00, $00   ;     ^ &
        .byte $00, $00, $00, $00, '$', '%', $00, $00   ;     $ %
        .byte $00, $00, $00, $00, '#', $00, $00, $00   ;     #
        .byte $FF, $00, $1B, $00, '@', '!', $FF, $FF   ;     @ !
        .byte $1C, $1D, $1E, $0C, $00, $08, ' ', $1F
