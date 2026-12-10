; SC-DOS kernel — command dispatch callable from shell or (later) SC-BASIC
;
; Public API:
;   dos_init       — initialize kernel + disk abstraction
;   dos_exec_line  — execute zero-terminated command at (cmd_ptr)
;                    returns: A=0 ok, A=1 syntax/unknown
;
; Shell owns the prompt / line editor. Kernel owns verbs.

.export dos_init, dos_exec_line
.exportzp cmd_ptr, parse_idx

.import cmd_home, cmd_help, cmd_ver, cmd_catalog, cmd_type, cmd_bload, cmd_brun, cmd_save, cmd_delete, cmd_rename
.import disk_init
.import console_puts, console_putc

.segment "ZEROPAGE": zeropage
cmd_ptr:      .res 2
parse_idx:    .res 1
tbl_idx:      .res 1
jmp_vec:      .res 2

.segment "KERNEL"

.proc dos_init
        jsr disk_init
        rts
.endproc

; Execute command line pointed to by cmd_ptr (zero-terminated).
.proc dos_exec_line
        ldy #0
        jsr skip_spaces
        lda (cmd_ptr),y
        bne @have
        lda #0                      ; empty line
        rts
@have:  ldx #0
@next_cmd:
        lda cmd_table,x
        bne @try
        jmp @unknown                ; end of table
@try:   stx tbl_idx
        ldy #0
        jsr skip_spaces
        sty parse_idx
@cmp:   lda cmd_table,x
        beq @name_done              ; end of command name
        sta jmp_vec                 ; temp expected char
        ldy parse_idx
        lda (cmd_ptr),y
        beq @nomatch
        cmp jmp_vec
        bne @nomatch
        inx
        iny
        sty parse_idx
        jmp @cmp
@name_done:
        ldy parse_idx
        lda (cmd_ptr),y
        beq @dispatch
        cmp #' '
        beq @dispatch
@nomatch:
        ldx tbl_idx
@skip:  lda cmd_table,x
        beq @skip_vec
        inx
        bne @skip
@skip_vec:
        inx                         ; NUL
        inx                         ; lo
        inx                         ; hi
        jmp @next_cmd
@dispatch:
        ldx tbl_idx
@find0: lda cmd_table,x
        beq @got
        inx
        bne @find0
@got:   inx
        lda cmd_table,x
        sta jmp_vec
        inx
        lda cmd_table,x
        sta jmp_vec+1
        jmp do_jump
@unknown:
        lda #<msg_syntax
        ldx #>msg_syntax
        jsr console_puts
        lda #$0D
        jsr console_putc
        lda #1
        rts
.endproc

.proc do_jump
        jmp (jmp_vec)
.endproc

.proc skip_spaces
@lp:    lda (cmd_ptr),y
        cmp #' '
        bne @done
        iny
        bne @lp
@done:  rts
.endproc

.segment "RODATA"
msg_syntax:
        .byte "SYNTAX ERROR", 0

; name,0, vector_lo, vector_hi … 0 terminates table
cmd_table:
        .byte "HOME", 0
        .word cmd_home
        .byte "HELP", 0
        .word cmd_help
        .byte "VER", 0
        .word cmd_ver
        .byte "CATALOG", 0
        .word cmd_catalog
        .byte "TYPE", 0
        .word cmd_type
        .byte "BLOAD", 0
        .word cmd_bload
        .byte "BRUN", 0
        .word cmd_brun
        .byte "SAVE",0
        .word cmd_save
        .byte "DELETE",0
        .word cmd_delete
        .byte "RENAME",0
        .word cmd_rename
        .byte 0
