; ESP32 SD Disk backend stub (not linked in V0.1)
; Future: serial/mailbox protocol to ESP32 hosting SD card.
; To switch backends, link sddisk.o instead of romdisk.o.

.export disk_backend_init, disk_backend_status, disk_backend_entry

DISK_NOT_READY = $FF

.segment "KERNEL"

.proc disk_backend_init
        ; TODO V0.2+: reset ESP32 mailbox / probe SD
        rts
.endproc

.proc disk_backend_status
        lda #DISK_NOT_READY
        rts
.endproc

.proc disk_backend_entry
 lda #$FF
 rts
.endproc
