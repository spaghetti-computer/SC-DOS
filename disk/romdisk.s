; ROM disk, directory entries are 9 bytes.
.export disk_backend_init, disk_backend_status, disk_backend_entry
.importzp disk_name, disk_data, disk_size, disk_type, disk_load
.import console_putc
.segment "KERNEL"
disk_backend_init:
disk_backend_status:
 lda #0
 rts
.proc disk_backend_entry
 cpx #2
 bcs @end
 txa
 asl a
 asl a
 asl a
 sta disk_type
 txa
 clc
 adc disk_type
 tax
 lda directory,x
 sta disk_name
 lda directory+1,x
 sta disk_name+1
 lda directory+2,x
 sta disk_type
 lda directory+3,x
 sta disk_data
 lda directory+4,x
 sta disk_data+1
 lda directory+5,x
 sta disk_size
 lda directory+6,x
 sta disk_size+1
 lda directory+7,x
 sta disk_load
 lda directory+8,x
 sta disk_load+1
 lda #0
 rts
@end: lda #1
 rts
.endproc
directory:
 .word readme_name
 .byte 'T'
 .word readme_data, readme_end-readme_data, 0
 .word demo_name
 .byte 'B'
 .word demo_data, demo_end-demo_data, $6000
readme_name: .byte "README",0
demo_name: .byte "DEMO",0
readme_data: .byte "SPAGHETTI COMPUTER",13,"SC-DOS ROM DISK",13
readme_end:
; Position-independent demo except absolute call into resident BIOS.
demo_data:
 lda #'O'
 jsr console_putc
 lda #'K'
 jsr console_putc
 lda #13
 jsr console_putc
 rts
demo_end:
