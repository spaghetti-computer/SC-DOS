; ROM Disk backend stub (default for V0.1 — no media yet)
; Later: catalog / read from PRG-ROM or PRG-RAM image.
; Swap with sddisk.s at link time for ESP32 SD Disk.

.export disk_backend_init, disk_backend_status

DISK_NOT_READY = $FF

.segment "KERNEL"

.proc disk_backend_init
        rts
.endproc

.proc disk_backend_status
        lda #DISK_NOT_READY
        rts
.endproc
