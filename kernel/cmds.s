; Built-in DOS commands for V0.1: HOME, HELP, VER

.export cmd_home, cmd_help, cmd_ver

.import console_clear, console_puts, console_putc

.segment "KERNEL"

.proc cmd_home
        jsr console_clear
        lda #0
        rts
.endproc

.proc cmd_help
        lda #<help_msg
        ldx #>help_msg
        jsr console_puts
        lda #$0D
        jsr console_putc
        lda #0
        rts
.endproc

.proc cmd_ver
        lda #<ver_msg
        ldx #>ver_msg
        jsr console_puts
        lda #$0D
        jsr console_putc
        lda #0
        rts
.endproc

.segment "RODATA"
help_msg:
        .byte "HOME HELP VER CATALOG", $0D, "TYPE BLOAD BRUN", $0D, "SAVE DELETE RENAME", 0
ver_msg:
        .byte "SC-DOS V0.3", 0
