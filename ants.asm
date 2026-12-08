; PixelAnt - the ants that show the transfer queue
;
; Every DISPATCH frames an ant leaves the slot of the next transfer, walks to
; the heap cell (the block disappears from the screen there), then to the nest
; cell (the block appears there) and goes in. The ants are the multiplexer's
; virtual sprites; holding fire makes them faster. With instant set the queue
; is shown at once, without ants.

ANT_FREE    = 0
ANT_TO_HEAP = 1
ANT_TO_NEST = 2
SLOT_PY     = SLOT_ROW * 8 + 40
CELL_PX     = 16                        ; sprite x of screen column 0
CELL_PY     = 48                        ; sprite y of screen row 0

; ants_clear: no ant walks
ants_clear
        ldx #MAXV-1
        lda #ANT_FREE
-       sta a_state,x
        dex
        bpl -
        lda #0
        sta disp_timer
        jmp mux_clear

; animating: Z clear while ants walk or transfers wait
animating
        lda q_head
        cmp q_tail
        bne +
        ldx #MAXV-1
-       lda a_state,x
        bne +
        dex
        bpl -
        lda #0
+       rts

ants_update
        lda instant
        beq +
        jmp ants_instant
+       lda joy
        ora fast
        and #JOY_FIRE
        beq +
        lda #FAST_SPEED
        ldx #FAST_DISPATCH
        bne ++
+       lda #SPEED
        ldx #DISPATCH
++      sta ant_speed
        stx ant_rate
        lda disp_timer
        beq +
        dec disp_timer
        jmp ants_move
+       lda q_head
        cmp q_tail
        beq ants_move
        ldx #MAXV-1
-       lda a_state,x
        beq +
        dex
        bpl -
        jmp ants_move
+       ldy q_head
        inc q_head
        tya
        sta a_q,x
        lda Q_SLOT,y
        tay
        lda slot_px,y
        sta a_xl,x
        lda #0
        sta a_xh,x
        lda #SLOT_PY
        sta a_y,x
        ldy a_q,x
        lda Q_FROM,y
        ldy #HEAP_X
        jsr ant_target
        lda #ANT_TO_HEAP
        sta a_state,x
        lda ant_rate
        sta disp_timer

ants_move
        ldx #MAXV-1
ants_move_one
        lda a_state,x
        bne +
        sta v_y,x
        jmp ants_move_next
+       jsr ant_step
        bcc ants_show
        lda a_state,x
        cmp #ANT_TO_HEAP
        bne ants_delivered
        ldy a_q,x                       ; at the heap: the block is taken
        lda Q_FROM,y
        stx ant_x
        tax
        jsr draw_heap_cell
        lda #SFX_DIG
        jsr sfx
        ldx ant_x
        ldy a_q,x
        lda Q_TO,y
        ldy #NEST_X
        jsr ant_target
        lda #ANT_TO_NEST
        sta a_state,x
        jmp ants_show
ants_delivered
        stx ant_x
        ldy a_q,x
        jsr deliver
        lda #SFX_DROP
        jsr sfx
        ldx ant_x
        lda #ANT_FREE
        sta a_state,x
        sta v_y,x
        jmp ants_move_next
ants_show
        lda a_y,x
        sta v_y,x
        lda a_xl,x
        sta v_xl,x
        lda a_xh,x
        sta v_xh,x
        ldy a_q,x
        lda Q_COL,y
        sta v_col,x
        lda frame_count
        lsr
        lsr
        and #1
        ldy a_state,x
        cpy #ANT_TO_NEST
        bne +
        ora #2
+       clc
        adc #ANTPTR
        sta v_ptr,x
ants_move_next
        dex
        bmi +
        jmp ants_move_one
+       rts

; deliver: transfer Y reaches the nest: the block and the slot's count
deliver
        lda Q_TO,y
        tax
        lda Q_SLOT,y
        pha
        jsr draw_nest_cell
        pla
        tay
        lda vslotn,y
        beq +
        sec
        sbc #1
        sta vslotn,y
        bne +
        sta vslotc,y
+       jmp draw_slot

; ants_instant: shows every waiting transfer at once
ants_instant
        lda q_head
        cmp q_tail
        beq +
        ldy q_head
        inc q_head
        lda Q_FROM,y
        tax
        sty ant_x
        jsr draw_heap_cell
        ldy ant_x
        jsr deliver
        jmp ants_instant
+       rts

; ant_target: ant X walks to heap cell A of the board at screen column Y
ant_target
        sta tmp1
        sty tmp2
        and #HEAP_W-1
        clc
        adc tmp2
        sta tmp2                        ; screen column
        lda #0
        sta tmp3
        lda tmp2
        asl
        rol tmp3
        asl
        rol tmp3
        asl
        rol tmp3
        clc
        adc #CELL_PX
        sta a_txl,x
        lda tmp3
        adc #0
        sta a_txh,x
        lda tmp1
        lsr
        lsr
        lsr
        lsr
        clc
        adc #HEAP_Y
        asl
        asl
        asl
        clc
        adc #CELL_PY
        sta a_ty,x
        rts

; ant_step: moves ant X toward its target by ant_speed; C set when it is there
ant_step
        lda a_y,x
        cmp a_ty,x
        beq ant_step_x
        bcc +
        sbc ant_speed
        bcc ++
        cmp a_ty,x
        bcs +++
++      lda a_ty,x
        jmp +++
+       adc ant_speed
        cmp a_ty,x
        bcc +++
        lda a_ty,x
+++     sta a_y,x
ant_step_x
        lda a_xh,x
        cmp a_txh,x
        bne +
        lda a_xl,x
        cmp a_txl,x
        bne +
        lda a_y,x
        cmp a_ty,x
        bne ant_step_no
        sec
        rts
+       bcs ant_left
        lda a_xl,x                      ; right
        clc
        adc ant_speed
        sta a_xl,x
        lda a_xh,x
        adc #0
        sta a_xh,x
        cmp a_txh,x
        bcc ant_step_no
        bne +
        lda a_xl,x
        cmp a_txl,x
        bcc ant_step_no
+       lda a_txl,x
        sta a_xl,x
        lda a_txh,x
        sta a_xh,x
        jmp ant_step_no
ant_left
        lda a_xl,x
        sec
        sbc ant_speed
        sta a_xl,x
        lda a_xh,x
        sbc #0
        sta a_xh,x
        bmi +
        cmp a_txh,x
        bcc +
        bne ant_step_no
        lda a_xl,x
        cmp a_txl,x
        bcs ant_step_no
+       lda a_txl,x
        sta a_xl,x
        lda a_txh,x
        sta a_xh,x
ant_step_no
        clc
        rts

slot_px
!for s, 0, SLOTS - 1 { !byte (SLOT_X0 + 1 + s * 6) * 8 + CELL_PX - 4 }
