; PixelAnt - sprite multiplexer
;
; Up to MAXV virtual sprites (v_y = 0: not shown). mux_build sorts them by y
; and lays out the display list in the back buffer: the sprites take the
; hardware sprites in turn, and one is shown only when its hardware sprite's
; previous ant ends at least 3 lines above it (else it is left out for this
; frame). Every entry after the first eight has the raster line to write it
; on. The bottom interrupt swaps the buffers when a new list is ready.

; mux_clear: hides every virtual sprite
mux_clear
        ldx #MAXV-1
        lda #0
-       sta v_y,x
        dex
        bpl -
        rts

; mux_hide: hides every sprite and waits until the screen shows it
mux_hide
        jsr mux_clear
        jsr wait_frame                  ; a pending list is swapped in
        jsr mux_build
        jsr wait_frame                  ; the empty list is swapped in
        jmp wait_frame

; mux_build: the display list of the virtual sprites, into the back buffer
mux_build
        lda mux_ready
        beq +
        rts
+       ldx #0                          ; collect the shown sprites
        ldy #0
-       lda v_y,x
        beq +
        txa
        sta m_sort,y
        iny
+       inx
        cpx #MAXV
        bne -
        sty m_count
        cpy #2                          ; insertion sort by y
        bcc mux_layout
        ldx #1
mux_sort_next
        lda m_sort,x
        sta tmp1
        tay
        lda v_y,y
        sta tmp2
        txa
        tay
-       dey
        bmi +
        lda m_sort,y
        sty tmp3
        tay
        lda v_y,y
        ldy tmp3
        cmp tmp2
        bcc +
        beq +
        lda m_sort,y
        sta m_sort+1,y
        jmp -
+       iny
        lda tmp1
        sta m_sort,y
        inx
        cpx m_count
        bne mux_sort_next

mux_layout
        ldx #7
        lda #0
-       sta m_hwend,x
        dex
        bpl -
        lda #0
        sta tmp3                        ; next hardware sprite
        sta tmp4                        ; entries laid out
        lda mux_back
        sta tmp5                        ; the entry's place in the buffer
        ldx #0
mux_layout_next
        cpx m_count
        beq mux_layout_done
        stx tmp1
        lda m_sort,x
        tay                             ; y = virtual sprite
        ldx tmp3
        lda m_hwend,x
        beq +                           ; hardware sprite not used yet
        clc
        adc #3
        bcs mux_skip
        cmp v_y,y
        beq +
        bcs mux_skip
+       lda v_y,y                       ; take it
        clc
        adc #22
        bcc +
        lda #$ff
+       pha
        lda m_hwend,x
        ldx tmp5
        sta d_trig,x
        lda v_y,y
        sta d_y,x
        lda v_xl,y
        sta d_xl,x
        lda v_xh,y
        beq +
        ldy tmp3
        lda bit_of,y
+       sta d_xh,x
        ldy tmp1
        lda m_sort,y
        tay
        lda v_col,y
        sta d_col,x
        lda v_ptr,y
        sta d_ptr,x
        lda tmp3
        sta d_hw,x
        asl
        sta d_hw2,x
        ldx tmp3
        pla
        sta m_hwend,x
        inc tmp5
        inc tmp4
        inx
        txa
        and #7
        sta tmp3
mux_skip
        ldx tmp1
        inx
        jmp mux_layout_next
mux_layout_done
        lda tmp4
        ldx mux_back
        beq +
        sta d_count+1
        jmp ++
+       sta d_count
++      lda #1
        sta mux_ready
        rts

; mux_swap: makes a ready back buffer the front one (bottom interrupt)
mux_swap
        lda mux_ready
        beq +
        lda mux_back
        sta mux_front
        eor #MAXV
        sta mux_back
        lda #0
        sta mux_ready
+       rts

; mux_top: the first eight entries of the front list, then the chain
mux_top
        ldx mux_front
        lda d_count
        cpx #0
        beq +
        lda d_count+1
+       sta m_left
        tay
        cpy #8
        bcc +
        ldy #8
+       lda enable_mask,y
        sta VIC_SPREN
        lda m_left
        beq mux_chain_end
-       jsr mux_write
        inx
        dec m_left
        beq mux_chain_end
        lda d_trig,x
        beq -
        stx m_next
        sta VIC_RASTER
        lda #<irq_mux
        sta IRQVEC
        lda #>irq_mux
        sta IRQVEC+1
        rts
mux_chain_end
        lda #RASTER_BOT
        sta VIC_RASTER
        lda #<irq_bottom
        sta IRQVEC
        lda #>irq_bottom
        sta IRQVEC+1
        rts

; mux_next: writes the entries that are due, then waits for the next one
mux_next
        ldx m_next
-       jsr mux_write
        inx
        dec m_left
        beq mux_chain_end
        lda VIC_RASTER
        clc
        adc #2
        cmp d_trig,x
        bcs -
        stx m_next
        lda d_trig,x
        sta VIC_RASTER
        rts

; mux_write: puts display entry x into its hardware sprite
mux_write
        ldy d_hw2,x
        lda d_xl,x
        sta VIC_SPRX,y
        lda d_y,x
        sta VIC_SPRY,y
        ldy d_hw,x
        lda d_col,x
        sta VIC_SPRCOL,y
        lda d_ptr,x
        sta SPRPTR,y
        lda VIC_SPRXHI
        and bit_clear,y
        ora d_xh,x
        sta VIC_SPRXHI
        rts

bit_of      !byte $01, $02, $04, $08, $10, $20, $40, $80
bit_clear   !byte $fe, $fd, $fb, $f7, $ef, $df, $bf, $7f
enable_mask !byte $00, $01, $03, $07, $0f, $1f, $3f, $7f, $ff
