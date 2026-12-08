; PixelAnt - playing a level: the board, the input and the result

RESULT_WON  = 1
RESULT_QUIT = 2
SPADE_START = 5 * HEAP_W + 8
WON_WAIT    = 150

; play_level: plays level A; A = RESULT_WON or RESULT_QUIT
play_level
        jsr load_level
!ifdef AUTOPLAY {
        ldx level
        lda solution_lo,x
        sta sol_ptr
        lda solution_hi,x
        sta sol_ptr+1
        lda #0
        sta sol_pos
}
play_redraw
        jsr ants_clear
        jsr draw_board
play_loop
        jsr wait_frame
        jsr read_input
        lda key
        cmp #'M'
        bne +
        jsr music_toggle
+       jsr ants_update
        jsr mux_build
        jsr animating
        bne play_loop
        jsr outcome
        cmp #OUT_WON
        bne +
        jmp play_won
+       cmp #OUT_LOST
        bne +
        jmp play_lost
+
!ifdef AUTOPLAY {
        jsr auto_move
        jmp play_loop
} else {
        jsr play_input
        bcc play_loop
        lda #RESULT_QUIT
        rts
}

; play_input: one frame of the player's input; C set to quit
play_input
        lda key
        cmp #KEY_STOP
        bne +
        sec
        rts
+       cmp #'U'
        bne +
        jsr undo
        bcs pi_undone
        jmp play_buzz
pi_undone
        jmp play_redrawn
+       cmp #'R'
        bne +
        lda level
        jsr load_level
        jmp play_redrawn
+       cmp #'S'
        bne +
        jmp spade_mode
+       cmp #'1'
        bcc +
        cmp #'1' + MAX_COLS
        bcs +
        sec
        sbc #'1'
        cmp ncols
        bcs play_buzz
        sta cursor
        jsr draw_cursor
        jmp play_send
+       lda joy_new
        and #JOY_LEFT
        bne play_left
        lda key
        cmp #KEY_LEFT
        beq play_left
        lda joy_new
        and #JOY_RIGHT
        bne play_right
        lda key
        cmp #KEY_RIGHT
        beq play_right
        jsr any_press
        bcs play_send
        clc
        rts
play_left
        lda cursor
        beq play_buzz
        dec cursor
        jmp play_moved
play_right
        ldx cursor
        inx
        cpx ncols
        bcs play_buzz
        stx cursor
play_moved
        lda #SFX_MOVE
        jsr sfx
        jsr draw_cursor
        clc
        rts
play_send
        lda cursor
        jsr pick
        bcc play_buzz
        lda #SFX_PICK
        jsr sfx
        jsr draw_slots
        jsr draw_tower
        jsr draw_cursor
        lda tip
        beq +
        lda #0
        sta tip
        jsr draw_hint
+       clc
        rts
play_buzz
        lda #SFX_BUZZ
        jsr sfx
        clc
        rts
play_redrawn
        jsr ants_clear
        jsr draw_board
        clc
        rts

!ifdef AUTOPLAY {
; auto_move: plays the next pick of the level's solution
auto_move
        ldy sol_pos
        lda (sol_ptr),y
        cmp #$ff
        beq +
        inc sol_pos
        sta cursor
        jsr draw_cursor
        jmp play_send
+       rts
}

; spade_mode: the player picks a heap block for the spade to loosen
spade_mode
        lda spade_left
        beq play_buzz
        lda #SPADE_START
        sta spade_cell
        lda #<txt_spade_hint
        ldx #>txt_spade_hint
        jsr show_message
spade_loop
        jsr wait_frame
        jsr read_input
        ldx spade_cell
        lda frame_count
        and #8
        beq +
        lda #CH_SPADE
        sta tmp1
        lda #WHITE
        jsr draw_cell_as
        jmp ++
+       jsr draw_heap_cell
++      lda key
        cmp #'S'
        beq spade_done
        cmp #KEY_STOP
        beq spade_done
        jsr any_press
        bcs spade_dig
        lda joy_new
        ldx spade_cell
        lsr
        bcc +
        cpx #HEAP_W
        bcc spade_loop
        txa
        sbc #HEAP_W
        jmp spade_move
+       lsr
        bcc +
        cpx #BOTTOM_ROW
        bcs spade_loop
        txa
        adc #HEAP_W
        jmp spade_move
+       lsr
        bcc +
        txa
        and #HEAP_W-1
        beq spade_loop
        dex
        txa
        jmp spade_move
+       lsr
        bcc spade_loop
        txa
        and #HEAP_W-1
        cmp #HEAP_W-1
        beq spade_loop
        inx
        txa
spade_move
        pha
        ldx spade_cell
        jsr draw_heap_cell
        pla
        sta spade_cell
        jmp spade_loop
spade_dig
        lda spade_cell
        jsr dig
        bcs +
        lda #SFX_BUZZ
        jsr sfx
        jmp spade_loop
+       lda #SFX_DIG
        jsr sfx
spade_done
        ldx spade_cell
        jsr draw_heap_cell
        jsr draw_slots
        jsr draw_hud
        jsr draw_hint
        clc
        rts

play_won
        lda #SFX_WIN
        jsr sfx
        lda #<txt_complete
        ldx #>txt_complete
        jsr show_message
        lda #WON_WAIT
        sta tmp5
-       jsr wait_frame
        jsr read_input
        jsr any_press
        bcs +
        dec tmp5
        bne -
+       jsr mux_hide
        lda #RESULT_WON
        rts

play_lost
        lda #SFX_LOSE
        jsr sfx
        lda #<txt_stopped_undo
        ldx #>txt_stopped_undo
        ldy undo_left
        beq +
        ldy undo_saved
        bne ++
+       lda #<txt_stopped
        ldx #>txt_stopped
++      jsr show_message
!ifdef AUTOPLAY {
-       jmp -
}
-       jsr wait_frame
        jsr read_input
        lda key
        cmp #KEY_STOP
        bne +
        lda #RESULT_QUIT
        rts
+       cmp #'U'
        bne +
        jsr undo
        bcc -
        jmp play_redraw
+       cmp #'R'
        beq +
        jsr any_press
        bcc -
+       lda level
        jmp play_level

; show_message: text A (low), X (high) centred on the hint row
show_message
        jsr set_text
        jsr clear_hint
        lda #YELLOW
        sta text_col
        ldy #HINT_ROW
        jmp print_centre

clear_hint
        ldx #39
        lda #CH_SPACE
-       sta SCREEN + HINT_ROW * 40,x
        dex
        bpl -
        rts

; draw_hint: the keys, or the level's tip until the first box goes out
draw_hint
        jsr clear_hint
        ldx tip
        beq +
        lda tip_lo-1,x
        ldy tip_hi-1,x
        tax
        tya
        jsr set_text_ax
        lda #LGREEN
        bne ++
+       lda #<txt_hint
        ldx #>txt_hint
        jsr set_text
        lda #GREY
++      sta text_col
        ldy #HINT_ROW
        jmp print_centre

set_text_ax
        stx ptr3
        sta ptr3+1
        rts

; draw_board: the whole play screen
draw_board
        jsr clear_screen
        lda #GREY
        sta text_col
        lda #HEAP_W
        sta frame_w
        lda #HEAP_H
        sta frame_h
        ldx #HEAP_X-1
        ldy #HEAP_Y-1
        jsr draw_frame
        ldx #NEST_X-1
        ldy #NEST_Y-1
        jsr draw_frame
        lda #<txt_heap
        ldx #>txt_heap
        jsr set_text
        ldx #HEAP_X+1
        ldy #HEAP_Y-1
        jsr print
        lda #<txt_nest
        ldx #>txt_nest
        jsr set_text
        ldx #NEST_X+1
        ldy #NEST_Y-1
        jsr print
        lda #WHITE
        sta text_col
        lda #<txt_level
        ldx #>txt_level
        jsr set_text
        ldx #1
        ldy #0
        jsr print
        lda level
        clc
        adc #1
        ldx #7
        ldy #0
        jsr print_num2
        lda #YELLOW
        sta text_col
        lda #<level_name
        ldx #>level_name
        jsr set_text
        ldx #11
        ldy #0
        jsr print
        jsr draw_hud
        jsr draw_hint
        ldx #HEAP_CELLS-1
-       jsr draw_heap_cell
        jsr draw_nest_cell
        dex
        cpx #$ff
        bne -
        jsr draw_slots
        jsr draw_tower
        jmp draw_cursor

; draw_hud: the undo and spade counts
draw_hud
        lda #LBLUE
        sta text_col
        lda #CH_UNDO
        ldx #31
        ldy #0
        jsr put_char
        lda undo_left
        clc
        adc #CH_ZERO
        ldx #32
        ldy #0
        jsr put_char
        lda #CH_SPADE
        ldx #35
        ldy #0
        jsr put_char
        lda spade_left
        clc
        adc #CH_ZERO
        ldx #36
        ldy #0
        jmp put_char

; draw_heap_cell: heap cell X (X kept)
draw_heap_cell
        lda HEAP,x
        sta tmp2
        beq hc_space
        cmp #STONE
        bne +
        lda #GREY
        sta tmp2
        lda #CH_STONE
        bne hc_put
+       cpx key_cell
        bne +
        lda #CH_KEY
        bne hc_put
+       lda LOOSE,x
        beq +
        lda #CH_LOOSE
        bne hc_put
+       lda #CH_BLOCK
        bne hc_put
hc_space
        lda #CH_SPACE
hc_put
        sta tmp1
        lda tmp2
; draw_cell_as: character tmp1 in colour A at heap cell X (X kept)
draw_cell_as
        sta tmp2
        stx tmp3
        txa
        and #HEAP_W-1
        clc
        adc #HEAP_X
        sta tmp4
        txa
        lsr
        lsr
        lsr
        lsr
        clc
        adc #HEAP_Y
        tay
        ldx tmp4
        jsr set_pos
        ldy #0
        lda tmp1
        sta (ptr1),y
        lda tmp2
        sta (ptr2),y
        ldx tmp3
        rts

; draw_nest_cell: nest cell X (X kept): the block, or a dot where the picture still needs one
draw_nest_cell
        stx tmp3
        lda NEST,x
        beq +
        ldy #CH_BLOCK
        bne ++
+       ldy #CH_SPACE
        lda PICTURE,x
        beq ++
        ldy #CH_DOT
        lda #DGREY
++      sty tmp1
        sta tmp2
        txa
        and #HEAP_W-1
        clc
        adc #NEST_X
        sta tmp4
        txa
        lsr
        lsr
        lsr
        lsr
        clc
        adc #NEST_Y
        tay
        ldx tmp4
        jsr set_pos
        ldy #0
        lda tmp1
        sta (ptr1),y
        lda tmp2
        sta (ptr2),y
        ldx tmp3
        rts

; draw_slots: every slot
draw_slots
        ldy #SLOTS-1
-       sty tmp6
        jsr draw_slot
        ldy tmp6
        dey
        bpl -
        rts

; draw_slot: slot Y as the ants show it; a slot the level does not use is closed
draw_slot
        sty tmp5
        lda slot_col,y
        tax
        ldy #SLOT_ROW
        jsr set_pos
        ldy tmp5
        cpy nslots
        bcc slot_open
        ldy #3
-       lda slot_closed,y
        sta (ptr1),y
        lda #DGREY
        sta (ptr2),y
        dey
        bpl -
        rts
slot_open
        ldy #0
        lda #CH_SLOTL
        sta (ptr1),y
        lda #GREY
        sta (ptr2),y
        ldy #3
        lda #CH_SLOTR
        sta (ptr1),y
        lda #GREY
        sta (ptr2),y
        ldx tmp5
        lda vslotn,x
        bne +
        ldy #1
        lda #CH_DOT
        sta (ptr1),y
        lda #DGREY
        sta (ptr2),y
        iny
        lda #CH_SPACE
        sta (ptr1),y
        rts
+       clc
        adc #CH_ZERO
        ldy #2
        sta (ptr1),y
        lda #WHITE
        sta (ptr2),y
        dey
        lda #CH_BOX
        sta (ptr1),y
        lda vslotc,x
        sta (ptr2),y
        rts

; draw_tower: the columns of boxes
draw_tower
        lda #0
        sta tmp5                        ; column
tower_col
        ldx tmp5
        lda tower_x,x
        sta tmp6
        lda #0
        sta tmp4                        ; height
tower_box
        ldx tmp6
        lda #TOWER_ROW
        sec
        sbc tmp4
        tay
        jsr set_pos
        ldx tmp5
        lda tmp4
        cmp colh,x
        bcs tower_empty
        clc
        adc col_base,x
        tax
        lda tbox,x
        pha
        lsr
        lsr
        lsr
        lsr
        ldy #0
        sta (ptr2),y
        lda #CH_BOX
        sta (ptr1),y
        pla
        and #$0f
        clc
        adc #CH_ZERO
        iny
        sta (ptr1),y
        lda #WHITE
        sta (ptr2),y
        lda lv_flags                    ; a hidden box below the top: grey, ?
        and #FLAG_HIDDEN
        beq tower_next
        ldx tmp5
        ldy tmp4
        iny
        tya
        cmp colh,x
        bcs tower_next
        ldy #0
        lda #DGREY
        sta (ptr2),y
        iny
        sta (ptr2),y
        lda #CH_QUESTION
        sta (ptr1),y
        jmp tower_next
tower_empty
        ldy #0
        lda #CH_SPACE
        sta (ptr1),y
        iny
        sta (ptr1),y
tower_next
        inc tmp4
        lda tmp4
        cmp #MAX_HEIGHT
        bne tower_box
        inc tmp5
        lda tmp5
        cmp ncols
        bne tower_col
        rts

; draw_cursor: the column numbers, the arrow under the chosen one
draw_cursor
        ldx #0
-       stx tmp5
        lda tower_x,x
        tax
        ldy #CURSOR_ROW
        jsr set_pos
        ldy #0
        lda #CH_SPACE
        ldx tmp5
        cpx cursor
        bne +
        lda #CH_CURSOR
+       sta (ptr1),y
        lda #YELLOW
        sta (ptr2),y
        iny
        cpx lock_col
        bne +
        lda #CH_LOCK
        sta (ptr1),y
        lda #YELLOW
        sta (ptr2),y
        bne ++
+       txa
        clc
        adc #'1' - '0' + CH_ZERO
        sta (ptr1),y
        lda #GREY
        sta (ptr2),y
++      inx
        cpx ncols
        bne -
        rts

slot_closed !byte CH_SLOTL, CH_LOOSE, CH_LOOSE, CH_SLOTR
slot_col
!for s, 0, SLOTS - 1 { !byte SLOT_X0 + s * 6 }
tower_x
!for c, 0, MAX_COLS - 1 { !byte TOWER_X0 + c * 6 }
