; SC-DOS interactive shell
; Owns banner, $ prompt, and line-edit loop. Dispatches via dos_exec_line.

.export shell_start

.import console_reveal, console_puts, console_putc
.import dos_init, dos_exec_line
.importzp cmd_ptr
.import linedit_read

.segment "CODE"

.proc shell_start
        jsr dos_init
        jsr console_reveal

        lda #<banner1
        ldx #>banner1
        jsr console_puts
        lda #$0D
        jsr console_putc

        lda #<banner2
        ldx #>banner2
        jsr console_puts
        lda #$0D
        jsr console_putc

@loop:  lda #'$'
        jsr console_putc
        jsr linedit_read            ; fills line_buf, sets cmd_ptr
        jsr dos_exec_line
        jmp @loop
.endproc

.segment "RODATA"
banner1:
        .byte "SC-DOS V0.1", 0
banner2:
        .byte $A9, "SPAGHETTI COMPUTER", 0   ; © from Groria
