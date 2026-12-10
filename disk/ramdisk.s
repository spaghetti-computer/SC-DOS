; Volatile RAM disk: 7 fixed 512-byte slots in $7200-$7FFF.
; Directory at $7000, 40 bytes per slot. Name[33], size[2], load[2], type.
.export ram_init, ram_entry, ram_alloc, ram_delete
.importzp disk_name, disk_data, disk_size, disk_type, disk_load, disk_writable
.segment "ZEROPAGE": zeropage
ram_ptr: .res 2
ram_slot: .res 1
ram_index: .res 1
.segment "KERNEL"
.proc ram_init
 lda #0
 ldx #0
: sta $7000,x
 sta $7100,x
 inx
 bne :-
 rts
.endproc
.proc ram_address
 ldx ram_slot
 lda ram_offsets,x
 sta ram_ptr
 lda ram_pages,x
 sta ram_ptr+1
 rts
.endproc
.proc ram_fields
 jsr ram_address
 lda ram_ptr
 sta disk_name
 lda ram_ptr+1
 sta disk_name+1
 ldy #33
 lda (ram_ptr),y
 sta disk_size
 iny
 lda (ram_ptr),y
 sta disk_size+1
 iny
 lda (ram_ptr),y
 sta disk_load
 iny
 lda (ram_ptr),y
 sta disk_load+1
 iny
 lda (ram_ptr),y
 sta disk_type
 lda #0
 sta disk_data
 lda ram_slot
 asl a
 clc
 adc #$72
 sta disk_data+1
 lda #1
 sta disk_writable
 lda #0
 rts
.endproc
.proc ram_entry
 stx ram_index
 lda #0
 sta ram_slot
@next:
 jsr ram_address
 ldy #0
 lda (ram_ptr),y
 beq @skip
 lda ram_index
 beq @found
 dec ram_index
@skip:
 inc ram_slot
 lda ram_slot
 cmp #7
 bcc @next
 lda #1
 rts
@found: jmp ram_fields
.endproc
; Allocate first unused slot. Caller must populate name/metadata/data.
.proc ram_alloc
 lda #0
 sta ram_slot
@next:
 jsr ram_address
 ldy #0
 lda (ram_ptr),y
 beq @found
 inc ram_slot
 lda ram_slot
 cmp #7
 bcc @next
 lda #1
 rts
@found: jmp ram_fields
.endproc
.proc ram_delete
 ldy #0
 lda #0
 sta (disk_name),y
 rts
.endproc
.segment "RODATA"
ram_offsets: .byte 0,40,80,120,160,200,240
ram_pages: .byte $70,$70,$70,$70,$70,$70,$70
