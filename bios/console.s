; 32-column nametable console — NMI-only VRAM queue + soft scroll
;
; Rules:
; 1. While render_on == 0 (boot): write directly to PPU.
; 2. While render_on == 1 (live): main thread NEVER touches $2005/$2006/$2007
;    except via console_clear / console_scroll (which blank safely).
; 3. Soft scroll: when cursor leaves row 29, shift nametable up one row.

.include "nes.inc"

CURSOR_TILE = $7F
BLINK_RATE  = 20
VQ_MAX      = 24
COLS        = 32
ROWS        = 30
LAST_ROW    = 29

.export console_init, console_putc, console_puts, console_clear
.export console_nmi, console_cursor_install, console_reveal
.exportzp cursor_x, cursor_y

.segment "ZPBIOS": zeropage
cursor_x:     .res 1
cursor_y:     .res 1
puts_ptr:     .res 2
cur_timer:    .res 1
cur_visible:  .res 1
cur_enabled:  .res 1
render_on:    .res 1
putc_char:    .res 1
nmi_flag:     .res 1
q_len:        .res 1
q_lock:       .res 1
ppu_hi:       .res 1
ppu_lo:       .res 1
scroll_row:   .res 1
scroll_col:   .res 1
src_hi:       .res 1
src_lo:       .res 1

.segment "BSS"
vq_hi:        .res VQ_MAX
vq_lo:        .res VQ_MAX
vq_tile:      .res VQ_MAX

.segment "CODE"

.proc wait_vblank
        lda render_on
        beq @poll
        lda #0
        sta nmi_flag
:       lda nmi_flag
        beq :-
        rts
@poll:  bit PPUSTATUS
:       bit PPUSTATUS
        bpl :-
        rts
.endproc

.proc console_cursor_install
        bit PPUSTATUS
        lda #$07
        sta PPUADDR
        lda #$F0
        sta PPUADDR
        ldx #8
        lda #$FF
:       sta PPUDATA
        dex
        bne :-
        ldx #8
        lda #0
:       sta PPUDATA
        dex
        bne :-
        rts
.endproc

.proc console_init
        lda #0
        sta cursor_x
        sta cursor_y
        sta cur_timer
        sta cur_visible
        sta cur_enabled
        sta render_on
        sta nmi_flag
        sta q_len
        sta q_lock
        jsr wait_vblank
        bit PPUSTATUS
        lda #$3F
        sta PPUADDR
        lda #$00
        sta PPUADDR
        lda #$0F
        sta PPUDATA
        lda #$30
        sta PPUDATA
        lda #$30
        sta PPUDATA
        lda #$30
        sta PPUDATA
        jsr console_clear
        lda #%00001000
        sta PPUCTRL
        lda #0
        sta PPUMASK
        sta PPUSCROLL
        sta PPUSCROLL
        rts
.endproc

.proc console_reveal
        jsr wait_vblank
        lda #1
        sta render_on
        sta cur_enabled
        lda #0
        sta q_len
        sta q_lock
        sta cur_visible
        lda #BLINK_RATE-1
        sta cur_timer
        lda #%00001110
        sta PPUMASK
        lda #0
        sta PPUSCROLL
        sta PPUSCROLL
        lda #%10001000
        sta PPUCTRL
        rts
.endproc

.proc calc_ppu_addr
        lda cursor_y
        lsr a
        lsr a
        lsr a
        ora #$20
        sta ppu_hi
        lda cursor_y
        asl a
        asl a
        asl a
        asl a
        asl a
        clc
        adc cursor_x
        sta ppu_lo
        rts
.endproc

.proc drain_queue
        lda render_on
        beq @done
@wait:  lda q_len
        beq @done
        jsr wait_vblank
        jmp @wait
@done:  rts
.endproc

; Blank rendering (and NMI when live) for safe bulk VRAM work.
.proc blank_display
        lda render_on
        beq @boot
        jsr drain_queue
        jsr wait_vblank
        lda #%00001000
        sta PPUCTRL
        lda #0
        sta PPUMASK
@boot:  lda #0
        sta cur_visible
        rts
.endproc

.proc unblank_display
        lda render_on
        beq @boot
        bit PPUSTATUS
:       bit PPUSTATUS
        bpl :-
        lda #0
        sta PPUSCROLL
        sta PPUSCROLL
        lda #%00001110
        sta PPUMASK
        lda #%10001000
        sta PPUCTRL
        rts
@boot:  lda #0
        sta PPUSCROLL
        sta PPUSCROLL
        rts
.endproc

.proc console_clear
        jsr blank_display
        bit PPUSTATUS
        lda #$20
        sta PPUADDR
        lda #$00
        sta PPUADDR
        lda #' '
        ldx #0
@row:   ldy #32
@col:   sta PPUDATA
        dey
        bne @col
        inx
        cpx #30
        bcc @row
        lda #0
        ldy #64
@attr:  sta PPUDATA
        dey
        bne @attr
        lda #0
        sta cursor_x
        sta cursor_y
        lda #BLINK_RATE-1
        sta cur_timer
        jmp unblank_display
.endproc

; Soft-scroll nametable up one row; leave cursor on last row.
.proc console_scroll
        jsr blank_display
        lda #0
        sta scroll_row
@rows:  ; source = scroll_row+1
        lda scroll_row
        clc
        adc #1
        sta cursor_y
        lda #0
        sta cursor_x
        jsr calc_ppu_addr
        lda ppu_hi
        sta src_hi
        lda ppu_lo
        sta src_lo
        ; dest = scroll_row
        lda scroll_row
        sta cursor_y
        jsr calc_ppu_addr
        lda #0
        sta scroll_col
@cols:  bit PPUSTATUS
        lda src_hi
        sta PPUADDR
        lda src_lo
        sta PPUADDR
        lda PPUDATA             ; dummy read
        lda PPUDATA
        tax
        inc src_lo
        bne @ns
        inc src_hi
@ns:    bit PPUSTATUS
        lda ppu_hi
        sta PPUADDR
        lda ppu_lo
        sta PPUADDR
        stx PPUDATA
        inc ppu_lo
        bne @nd
        inc ppu_hi
@nd:    inc scroll_col
        lda scroll_col
        cmp #COLS
        bcc @cols
        inc scroll_row
        lda scroll_row
        cmp #LAST_ROW
        bcc @rows
        ; clear last row
        lda #LAST_ROW
        sta cursor_y
        lda #0
        sta cursor_x
        jsr calc_ppu_addr
        bit PPUSTATUS
        lda ppu_hi
        sta PPUADDR
        lda ppu_lo
        sta PPUADDR
        lda #' '
        ldx #COLS
@clr:   sta PPUDATA
        dex
        bne @clr
        lda #0
        sta cursor_x
        lda #LAST_ROW
        sta cursor_y
        lda #BLINK_RATE-1
        sta cur_timer
        jmp unblank_display
.endproc

.proc plot_tile
        sta putc_char
        lda render_on
        bne @queued
        jsr calc_ppu_addr
        bit PPUSTATUS
        lda ppu_hi
        sta PPUADDR
        lda ppu_lo
        sta PPUADDR
        lda putc_char
        sta PPUDATA
        lda #0
        sta PPUSCROLL
        sta PPUSCROLL
        rts
@queued:
@full:  lda q_len
        cmp #VQ_MAX
        bcc @push
        jsr wait_vblank
        jmp @full
@push:  lda #1
        sta q_lock
        jsr calc_ppu_addr
        ldx q_len
        lda ppu_hi
        sta vq_hi,x
        lda ppu_lo
        sta vq_lo,x
        lda putc_char
        sta vq_tile,x
        inx
        stx q_len
        lda #0
        sta q_lock
        rts
.endproc

.proc console_putc
        cmp #$0D
        beq @cr_line
        cmp #$0A
        beq @done
        cmp #$08
        beq @backspace
        cmp #$0C
        beq @doclr
        jsr plot_tile
        inc cursor_x
        lda cursor_x
        cmp #COLS
        bcc @done
        jmp @advance_line
@cr_line:
        lda #' '
        jsr plot_tile
@advance_line:
        lda #0
        sta cursor_x
        lda cursor_y
        cmp #LAST_ROW
        bcs @dosroll
        inc cursor_y
@done:  rts
@dosroll:
        jmp console_scroll
@backspace:
        lda cursor_x
        beq @done
        lda #' '
        jsr plot_tile
        dec cursor_x
        lda #' '
        jsr plot_tile
        rts
@doclr: jmp console_clear
.endproc

.proc console_nmi
        lda #1
        sta nmi_flag
        lda render_on
        beq @out
        lda q_lock
        bne @out
        lda q_len
        beq @blink
        bit PPUSTATUS
        ldx #0
@loop:  lda vq_hi,x
        sta PPUADDR
        lda vq_lo,x
        sta PPUADDR
        lda vq_tile,x
        sta PPUDATA
        inx
        cpx q_len
        bcc @loop
        lda #0
        sta q_len
        sta cur_visible
        lda #BLINK_RATE-1
        sta cur_timer
        jmp @finish_ppu
@blink: lda cur_enabled
        beq @out
        inc cur_timer
        lda cur_timer
        cmp #BLINK_RATE
        bcc @out
        lda #0
        sta cur_timer
        lda cur_visible
        eor #1
        sta cur_visible
        jsr calc_ppu_addr
        bit PPUSTATUS
        lda ppu_hi
        sta PPUADDR
        lda ppu_lo
        sta PPUADDR
        lda cur_visible
        beq @sp
        lda #CURSOR_TILE
        bne @wr
@sp:    lda #' '
@wr:    sta PPUDATA
@finish_ppu:
        lda #%10001000
        sta PPUCTRL
        lda #0
        sta PPUSCROLL
        sta PPUSCROLL
@out:   rts
.endproc

.proc console_puts
        sta puts_ptr
        stx puts_ptr+1
        ldy #0
@loop:  lda (puts_ptr),y
        beq @done
        tya
        pha
        lda (puts_ptr),y
        jsr console_putc
        pla
        tay
        iny
        bne @loop
@done:  rts
.endproc
