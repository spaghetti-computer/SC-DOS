; Read-only file commands for SC-DOS V0.2.
.export cmd_catalog, cmd_type, cmd_bload, cmd_brun, cmd_save, cmd_delete, cmd_rename
.import ram_alloc, ram_delete
.importzp disk_writable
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
fs_argpos: .res 1
fs_save_len: .res 2
fs_save_addr: .res 2
fs_num: .res 2
fs_digits: .res 1
fs_digit: .res 1
.segment "BSS"
fs_name: .res 33
fs_oldname: .res 33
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
 sty fs_argpos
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
: cmp #$70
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
: cmp #$70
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
msg_catalog: .byte "ROM / RAM DISK",0
msg_syntax: .byte "SYNTAX ERROR",0
msg_missing: .byte "FILE NOT FOUND",0
msg_unready: .byte "DISK NOT READY",0
msg_type: .byte "FILE TYPE MISMATCH",0
msg_range: .byte "LOAD ADDRESS ERROR",0
msg_loaded: .byte "LOADED",0

.segment "KERNEL"
; Read filename from Y, return Y at delimiter; no trailing-argument check.
.proc fs_word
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
 clc
 rts
.endproc
; Parse 1..4 hexadecimal digits (optional $ prefix).
.proc fs_hex
 jsr fs_skip
 cmp #'$'
 bne :+
 iny
: lda #0
 sta fs_num
 sta fs_num+1
 sta fs_digits
@next:
 lda (cmd_ptr),y
 cmp #'0'
 bcc @end
 cmp #'9'+1
 bcc @decimal
 cmp #'A'
 bcc @bad
 cmp #'F'+1
 bcs @bad
 sec
 sbc #'A'-10
 jmp @digit
@decimal:
 sec
 sbc #'0'
@digit:
 sta fs_digit
 inc fs_digits
 lda fs_digits
 cmp #5
 bcs @bad
 ldx #4
: asl fs_num
 rol fs_num+1
 dex
 bne :-
 lda fs_num
 ora fs_digit
 sta fs_num
 iny
 bne @next
@bad: sec
 rts
@end:
 lda (cmd_ptr),y
 beq @finish
 cmp #' '
 bne @bad
@finish:
 lda fs_digits
 beq @bad
 clc
 rts
.endproc
.proc fs_readonly
 lda #<msg_readonly
 ldx #>msg_readonly
 jmp fs_message
.endproc
.proc fs_exists
 lda #<msg_exists
 ldx #>msg_exists
 jmp fs_message
.endproc
.proc fs_full
 lda #<msg_full
 ldx #>msg_full
 jmp fs_message
.endproc
.proc fs_ok
 lda #<msg_ok
 ldx #>msg_ok
 jsr console_puts
 lda #13
 jsr console_putc
 lda #0
 rts
.endproc
.proc fs_lookup_name
 lda #<fs_name
 ldx #>fs_name
 jmp disk_find
.endproc
.proc cmd_delete
 jsr fs_open
 beq :+
 rts
: lda disk_writable
 bne :+
 jmp fs_readonly
: jsr ram_delete
 jmp fs_ok
.endproc
.proc cmd_rename
 ldy parse_idx
 jsr fs_word
 bcc :+
 jmp fs_syntax
: sty fs_argpos
 jsr fs_lookup_name
 beq :+
 jmp fs_missing
: lda disk_writable
 bne :+
 jmp fs_readonly
: lda disk_name
 sta fs_dest
 lda disk_name+1
 sta fs_dest+1
 ldy fs_argpos
 jsr fs_word
 bcc :+
 jmp fs_syntax
: jsr fs_skip
 beq :+
 jmp fs_syntax
: jsr fs_lookup_name
 bne :+
 jmp fs_exists
: ldy #0
@copy:
 lda fs_name,y
 sta (fs_dest),y
 beq @done
 iny
 bne @copy
@done: jmp fs_ok
.endproc
; SAVE name address length — hex, binary only, up to 512 bytes.
.proc cmd_save
 ldy parse_idx
 jsr fs_word
 bcc :+
 jmp fs_syntax
: jsr fs_hex
 bcc :+
 jmp fs_syntax
: lda fs_num
 sta fs_save_addr
 lda fs_num+1
 sta fs_save_addr+1
 jsr fs_hex
 bcc :+
 jmp fs_syntax
: lda fs_num
 sta fs_save_len
 lda fs_num+1
 sta fs_save_len+1
 jsr fs_skip
 beq :+
 jmp fs_syntax
: lda fs_save_len
 ora fs_save_len+1
 bne :+
 jmp fs_range
: lda fs_save_len+1
 cmp #2
 bcc @lenok
 beq :+
 jmp fs_range
: lda fs_save_len
 beq @lenok
 jmp fs_range
@lenok:
 lda fs_save_addr+1
 cmp #$60
 bcs :+
 jmp fs_range
: cmp #$70
 bcc :+
 jmp fs_range
: clc
 lda fs_save_addr
 adc fs_save_len
 sta fs_end
 lda fs_save_addr+1
 adc fs_save_len+1
 cmp #$70
 bcc @rangeok
 beq :+
 jmp fs_range
: lda fs_end
 beq @rangeok
 jmp fs_range
@rangeok:
 jsr fs_lookup_name
 bne :+
 jmp fs_exists
: jsr ram_alloc
 beq :+
 jmp fs_full
: ldy #33
 lda fs_save_len
 sta (disk_name),y
 iny
 lda fs_save_len+1
 sta (disk_name),y
 iny
 lda fs_save_addr
 sta (disk_name),y
 iny
 lda fs_save_addr+1
 sta (disk_name),y
 iny
 lda #'B'
 sta (disk_name),y
 lda fs_save_addr
 sta fs_ptr
 lda fs_save_addr+1
 sta fs_ptr+1
 lda fs_save_len
 sta fs_count
 lda fs_save_len+1
 sta fs_count+1
 lda disk_data
 sta fs_dest
 lda disk_data+1
 sta fs_dest+1
@data:
 ldy #0
 lda (fs_ptr),y
 sta (fs_dest),y
 inc fs_dest
 bne :+
 inc fs_dest+1
: jsr fs_advance
 lda fs_count
 ora fs_count+1
 bne @data
 ; Publish filename last.
 ldy #0
@name:
 lda fs_name,y
 sta (disk_name),y
 beq @done
 iny
 bne @name
@done: jmp fs_ok
.endproc
.segment "RODATA"
msg_readonly: .byte "READ ONLY",0
msg_exists: .byte "FILE EXISTS",0
msg_full: .byte "DISK FULL",0
msg_ok: .byte "OK",0
