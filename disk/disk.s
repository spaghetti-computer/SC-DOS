; Common read-only disk interface. A=0 success, nonzero error.
.export disk_init, disk_status, disk_entry, disk_find
.exportzp disk_name, disk_data, disk_size, disk_type, disk_load
.import disk_backend_init, disk_backend_status, disk_backend_entry
.import ram_init, ram_entry
.exportzp disk_writable

.segment "ZEROPAGE": zeropage
disk_name: .res 2
disk_data: .res 2
disk_size: .res 2
disk_type: .res 1
disk_load: .res 2
find_name: .res 2
find_index: .res 1
disk_writable: .res 1
entry_index: .res 1
rom_scan: .res 1
.segment "KERNEL"
disk_init: jsr ram_init
 jmp disk_backend_init
disk_status: jmp disk_backend_status
disk_entry:
 stx entry_index
 lda #0
 sta disk_writable
 sta rom_scan
 ldx #0
@rom:
 jsr disk_backend_entry
 bne @ram
 lda entry_index
 beq @ok
 dec entry_index
 ; backend does not preserve X, keep index separately via count
 ldx rom_scan
 inx
 stx rom_scan
 jmp @rom
@ram:
 ldx entry_index
 jmp ram_entry
@ok: lda #0
 rts
; A/X = filename pointer, returns selected entry fields on success.
.proc disk_find
 sta find_name
 stx find_name+1
 lda #0
 sta find_index
@next:
 ldx find_index
 jsr disk_entry
 bne @fail
 ldy #0
@compare:
 lda (find_name),y
 cmp (disk_name),y
 bne @mismatch
 cmp #0
 beq @ok
 iny
 bne @compare
@mismatch:
 inc find_index
 bne @next
@fail: lda #1
 rts
@ok: lda #0
 rts
.endproc
