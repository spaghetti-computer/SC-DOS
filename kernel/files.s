; Read-only file commands for SC-DOS V0.2.
.export cmd_catalog, cmd_type, cmd_bload, cmd_brun
.import disk_status, disk_entry, disk_find
.importzp disk_name, disk_data, disk_size, disk_type, disk_load
.importzp cmd_ptr, parse_idx
.import console_putc, console_puts
.segment "ZEROPAGE": zeropage
fs_idx: .res 1
fs_ptr: .res 2
fs_count: .res 2
fs_dest: .res 2
fs_end: .res 2
fs_run: .res 1
.segment "BSS"
fs_name: .res 33
.segment "KERNEL"
.proc fs_message
 jsr console_puts
 lda #13
 jsr console_putc
 lda #1
 rts
.endproc
.proc fs_syntax
 lda #<msg_syntax
 ldx #>msg_syntax
 jmp fs_message
.endproc
.proc fs_missing
 lda #<msg_missing
 ldx #>msg_missing
 jmp fs_message
.endproc
.proc fs_unready
 lda #<msg_unready
 ldx #>msg_unready
 jmp fs_message
.endproc
.proc fs_wrongtype
 lda #<msg_type
 ldx #>msg_type
 jmp fs_message
.endproc
.proc fs_range
 lda #<msg_range
 ldx #>msg_range
 jmp fs_message
.endproc
.proc fs_skip
 lda (cmd_ptr),y
 cmp #' '
 bne @done
 iny
 bne fs_skip
@done: rts
.endproc
.proc fs_filename
 ldy parse_idx
 jsr fs_skip
 ldx #0
@loop:
 lda (cmd_ptr),y
 beq @end
 cmp #' '
 beq @end
 cpx #32
 bcs @bad
 sta fs_name,x
 inx
 iny
 bne @loop
@bad: sec
 rts
@end:
 cpx #0
 beq @bad
 lda #0
 sta fs_name,x
 jsr fs_skip
 cmp #0
 bne @bad
 clc
 rts
.endproc
.proc fs_open
 jsr fs_filename
 bcc :+
 jmp fs_syntax
: jsr disk_status
 beq :+
 jmp fs_unready
: lda #<fs_name
 ldx #>fs_name
 jsr disk_find
 beq :+
 jmp fs_missing
: lda #0
 rts
.endproc
.proc cmd_catalog
 ldy parse_idx
 jsr fs_skip
 cmp #0
 beq :+
 jmp fs_syntax
: jsr disk_status
 beq :+
 jmp fs_unready
: lda #<msg_catalog
 ldx #>msg_catalog
 jsr console_puts
 lda #13
 jsr console_putc
 lda #0
 sta fs_idx
@loop:
 ldx fs_idx
 jsr disk_entry
 bne @done
 lda disk_type
 jsr console_putc
 lda #' '
 jsr console_putc
 lda disk_name
 ldx disk_name+1
 jsr console_puts
 lda #13
 jsr console_putc
 inc fs_idx
 bne @loop
@done: lda #0
 rts
.endproc
.proc fs_setup
 lda disk_data
 sta fs_ptr
 lda disk_data+1
 sta fs_ptr+1
 lda disk_size
 sta fs_count
 lda disk_size+1
 sta fs_count+1
 rts
.endproc
.proc fs_advance
 inc fs_ptr
 bne :+
 inc fs_ptr+1
: lda fs_count
 bne :+
 dec fs_count+1
: dec fs_count
 rts
.endproc
.proc cmd_type
 jsr fs_open
 beq :+
 rts
: lda disk_type
 cmp #'T'
 beq :+
 jmp fs_wrongtype
: jsr fs_setup
@loop:
 lda fs_count
 ora fs_count+1
 beq @done
 ldy #0
 lda (fs_ptr),y
 cmp #10
 beq @next
 cmp #13
 beq @emit
 cmp #32
 bcc @next
 cmp #127
 bcs @next
@emit: jsr console_putc
@next: jsr fs_advance
 jmp @loop
@done: lda #13
 jsr console_putc
 lda #0
 rts
.endproc
.proc cmd_bload
 lda #0
 sta fs_run
 jmp fs_binary
.endproc
.proc cmd_brun
 lda #1
 sta fs_run
 jmp fs_binary
.endproc
.proc fs_binary
 jsr fs_open
 beq :+
 rts
: lda disk_type
 cmp #'B'
 beq :+
 jmp fs_wrongtype
: lda disk_load+1
 cmp #$60
 bcs :+
 jmp fs_range
: cmp #$80
 bcc :+
 jmp fs_range
: lda disk_size
 ora disk_size+1
 bne :+
 jmp fs_range
: clc
 lda disk_load
 adc disk_size
 sta fs_end
 lda disk_load+1
 adc disk_size+1
 bcc :+
 jmp fs_range
: cmp #$80
 bcc @valid
 beq :+
 jmp fs_range
: lda fs_end
 beq @valid
 jmp fs_range
@valid:
 jsr fs_setup
 lda disk_load
 sta fs_dest
 lda disk_load+1
 sta fs_dest+1
@copy:
 ldy #0
 lda (fs_ptr),y
 sta (fs_dest),y
 inc fs_dest
 bne :+
 inc fs_dest+1
: jsr fs_advance
 lda fs_count
 ora fs_count+1
 bne @copy
 lda fs_run
 beq @loaded
 jsr fs_execute
 lda #0
 rts
@loaded:
 lda #<msg_loaded
 ldx #>msg_loaded
 jsr console_puts
 lda #13
 jsr console_putc
 lda #0
 rts
.endproc
.proc fs_execute
 jmp (disk_load)
.endproc
.segment "RODATA"
msg_catalog: .byte "ROM DISK",0
msg_syntax: .byte "SYNTAX ERROR",0
msg_missing: .byte "FILE NOT FOUND",0
msg_unready: .byte "DISK NOT READY",0
msg_type: .byte "FILE TYPE MISMATCH",0
msg_range: .byte "LOAD ADDRESS ERROR",0
msg_loaded: .byte "LOADED",0
