; Built-in DOS commands for V0.1: HOME, HELP, VER

.export cmd_home, cmd_help, cmd_ver

.import console_clear, console_puts, console_putc

.segment "KERNEL"

.proc cmd_home
        jmp console_clear
.endproc

.proc cmd_help
        lda #<help_msg
        ldx #>help_msg
        jsr console_puts
        lda #$0D
        jsr console_putc
        rts
.endproc

.proc cmd_ver
        lda #<ver_msg
        ldx #>ver_msg
        jsr console_puts
        lda #$0D
        jsr console_putc
        rts
.endproc

.segment "RODATA"
help_msg:
        .byte "HOME HELP VER", 0
ver_msg:
        .byte "SC-DOS V0.1", 0
