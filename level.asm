; PixelAnt - loading a level and its picture
;
; A level record (levels/levels.asm): the picture's address, the name (16
; screen codes), the column count, six columns of a height and five boxes
; (colour << 4 | ants, bottom first), the heap (two cells a byte), the slot
; count, the flags, the locked column, the key cell, the tip, the stone count
; and the stones' cells. The picture
; is WarpEngine Paint's packed hires export: the cell dictionary, then the
; run-length packed tables of 1000 dictionary indexes and 1000 colour pairs;
; a cell's colour is its pair's high nibble.

LV_NAME     = 2
LV_COLS     = 18
LV_COLUMNS  = 19
LV_HEAP     = 55
LV_EXTRA    = LV_HEAP + 96
NAME_LEN    = 16
PAIRS       = UNPACK + 1000

; load_level: level A (0-based) into the play state
load_level
        sta level
        jsr level_ptr
        jsr load_picture
        ldy #LV_NAME
        ldx #0
-       lda (ptr4),y
        sta level_name,x
        iny
        inx
        cpx #NAME_LEN
        bne -
        lda #0
        sta level_name,x
        ldy #LV_COLS
        lda (ptr4),y
        sta ncols
        ldx #0                          ; x = column
        ldy #LV_COLUMNS
-       lda (ptr4),y
        sta colh,x
        iny
        stx tmp1
        lda col_base,x
        tax
        lda #MAX_HEIGHT
        sta tmp2
--      lda (ptr4),y
        sta tbox,x
        iny
        inx
        dec tmp2
        bne --
        ldx tmp1
        inx
        cpx #MAX_COLS
        bne -
        ldx #0                          ; the heap, two cells a byte
        ldy #LV_HEAP
-       lda (ptr4),y
        lsr
        lsr
        lsr
        lsr
        sta HEAP,x
        lda (ptr4),y
        and #$0f
        sta HEAP+1,x
        iny
        inx
        inx
        cpx #HEAP_CELLS
        bne -
        ldy #LV_EXTRA
        lda (ptr4),y
        sta nslots
        iny
        lda (ptr4),y
        sta lv_flags
        iny
        lda (ptr4),y
        sta lock_col
        iny
        lda (ptr4),y
        sta key_cell
        iny
        lda (ptr4),y
        sta tip
        iny
        lda (ptr4),y                    ; the stones
        beq ++
        sta tmp2
-       iny
        lda (ptr4),y
        tax
        lda #STONE
        sta HEAP,x
        dec tmp2
        bne -
++      ldx #0
        stx blocks
-       lda #0
        sta NEST,x
        sta LOOSE,x
        lda HEAP,x
        beq +
        cmp #STONE
        beq +
        inc blocks
+       inx
        cpx #HEAP_CELLS
        bne -
        ldx #SLOTS-1
        lda #0
-       sta slotc,x
        sta slotn,x
        sta vslotc,x
        sta vslotn,x
        dex
        bpl -
        lda #1
        sta undo_left
        sta spade_left
        lda #0
        sta undo_saved
        sta q_head
        sta q_tail
        sta cursor
        jmp reach_init

; level_ptr: ptr4 = the record of level A
level_ptr
        tax
        lda level_lo,x
        sta ptr4
        lda level_hi,x
        sta ptr4+1
        rts

; load_picture: PICTURE = the picture of the record at ptr4
load_picture
        ldy #0
        lda (ptr4),y
        sta ptr1
        iny
        lda (ptr4),y
        sta ptr1+1
        ldy #0                          ; skip the dictionary: 1 + 8 * count
        lda (ptr1),y
        sta tmp1
        lda #0
        sta tmp2
        lda tmp1
        bne +
        inc tmp2                        ; 0 means 256
+       asl tmp1
        rol tmp2
        asl tmp1
        rol tmp2
        asl tmp1
        rol tmp2
        lda ptr1
        sec                             ; + 1 for the count byte
        adc tmp1
        sta ptr1
        lda ptr1+1
        adc tmp2
        sta ptr1+1
        jsr unpack
        ldx #0                          ; x = cell, y = row
        ldy #0
-       lda pair_row_lo,y
        sta ptr2
        lda pair_row_hi,y
        sta ptr2+1
        sty tmp1
        ldy #0
--      lda (ptr2),y
        lsr
        lsr
        lsr
        lsr
        sta PICTURE,x
        inx
        iny
        cpy #HEAP_W
        bne --
        ldy tmp1
        iny
        cpy #HEAP_H
        bne -
        rts

; unpack: run-length decodes ptr1 into UNPACK, 2000 bytes
unpack
        lda #<UNPACK
        sta ptr2
        lda #>UNPACK
        sta ptr2+1
        lda #<2000
        sta tmp3
        lda #>2000
        sta tmp4
unpack_run
        lda tmp3
        ora tmp4
        bne +
        rts
+       ldy #0
        lda (ptr1),y
        jsr unpack_step
        bcs unpack_repeat
        clc                             ; literal: A + 1 bytes
        adc #1
        sta tmp5
-       lda (ptr1),y
        jsr unpack_put
        jsr unpack_step
        dec tmp5
        bne -
        jmp unpack_run
unpack_repeat
        sec
        sbc #$7d
        sta tmp5
        lda (ptr1),y
        sta tmp6
        jsr unpack_step
-       lda tmp6
        jsr unpack_put
        dec tmp5
        bne -
        jmp unpack_run

unpack_step
        inc ptr1
        bne +
        inc ptr1+1
+       cmp #$80
        rts

unpack_put
        sta (ptr2),y
        inc ptr2
        bne +
        inc ptr2+1
+       lda tmp3
        bne +
        dec tmp4
+       dec tmp3
        rts

col_base    !byte 0, 5, 10, 15, 20, 25
pair_row_lo
!for r, 0, 11 { !byte <(PAIRS + r * 40) }
pair_row_hi
!for r, 0, 11 { !byte >(PAIRS + r * 40) }
