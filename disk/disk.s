; Disk abstraction — swappable backends (ROM Disk / ESP32 SD Disk)
;
; V0.1: stub only. Storage I/O lands in V0.2+.
; Callers use disk_* entry points; link exactly one backend.

.export disk_init, disk_status
.import disk_backend_init, disk_backend_status

.segment "KERNEL"

.proc disk_init
        jmp disk_backend_init
.endproc

; Returns A = status byte (0 = ready, nonzero = not ready / error)
.proc disk_status
        jmp disk_backend_status
.endproc
