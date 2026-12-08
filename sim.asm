; PixelAnt - the rules (the same as tools/levelgen/sim.go)
;
; The ants come from below: a block is free when it is in the bottom row, when
; the spade loosened it, or when one of its four neighbours is an empty cell
; the ants reach from the bottom edge (REACH). Picking a column moves its top
; box into the first empty slot; then the slots work in rounds until a whole
; round moves nothing: every occupied slot, in slot order, takes the first free
; block of its colour (rows from the bottom up, columns from the left) to the
; first empty nest cell of that colour. Every block moved goes into the
; transfer queue for the ants to show.
;
; A stone (STONE) fills a cell and is never carried. A level may use fewer
; slots (nslots) and lock one column (lock_col) until the key block (key_cell)
; is carried away; with every slot busy or only the locked column left the
; colony stops.

OUT_PLAYING = 0
OUT_WON     = 1
OUT_LOST    = 2
STATE_LEN   = sim_state_end - sim_state

; reach_init: REACH from the empty cells of the bottom row
reach_init
        ldx #HEAP_CELLS-1
        lda #0
-       sta REACH,x
        dex
        cpx #$ff
        bne -
        ldx #BOTTOM_ROW
-       lda HEAP,x
        bne +
        lda REACH,x
        bne +
        jsr flood
+       inx
        cpx #HEAP_CELLS
        bne -
        rts

; flood: the empty cell X is reached; so is every empty cell connected to it
flood
        stx flood_save
        lda #1
        sta REACH,x
        txa
        sta STACK
        lda #1
        sta flood_sp
flood_loop
        ldy flood_sp
        beq flood_done
        dey
        sty flood_sp
        ldx STACK,y
        cpx #HEAP_W
        bcc +
        txa
        sbc #HEAP_W
        jsr flood_try
+       cpx #BOTTOM_ROW
        bcs +
        txa
        adc #HEAP_W
        jsr flood_try
+       txa
        and #HEAP_W-1
        beq +
        dex
        txa
        inx
        jsr flood_try
+       txa
        and #HEAP_W-1
        cmp #HEAP_W-1
        beq +
        inx
        txa
        dex
        jsr flood_try
+       jmp flood_loop
flood_done
        ldx flood_save
        rts

flood_try
        stx flood_cur
        tax
        lda HEAP,x
        bne +
        lda REACH,x
        bne +
        lda #1
        sta REACH,x
        txa
        ldy flood_sp
        sta STACK,y
        inc flood_sp
+       ldx flood_cur
        rts

; is_free: C set when the block in cell X is free
is_free
        lda HEAP,x
        beq not_free
        lda LOOSE,x
        bne free_yes
reachable
        cpx #BOTTOM_ROW
        bcs free_yes
        lda REACH+HEAP_W,x
        bne free_yes
        cpx #HEAP_W
        bcc +
        lda REACH-HEAP_W,x
        bne free_yes
+       txa
        and #HEAP_W-1
        beq +
        lda REACH-1,x
        bne free_yes
+       txa
        and #HEAP_W-1
        cmp #HEAP_W-1
        beq not_free
        lda REACH+1,x
        bne free_yes
not_free
        clc
        rts
free_yes
        sec
        rts

; first_free: X = the first free block of colour A, C clear when there is none
first_free
        sta ff_col
        lda #BOTTOM_ROW
        sta ff_row
--      ldx ff_row
        ldy #HEAP_W
-       lda HEAP,x
        cmp ff_col
        bne +
        jsr is_free
        bcs ++
+       inx
        dey
        bne -
        lda ff_row
        sec
        sbc #HEAP_W
        sta ff_row
        bcs --
        clc
++      rts

; nest_target: X = the first empty nest cell of colour ff_col
nest_target
        ldx #0
-       lda PICTURE,x
        cmp ff_col
        bne +
        lda NEST,x
        beq ++
+       inx
        cpx #HEAP_CELLS
        bne -
++      rts

; free_slot: Y = the first empty slot, C clear when there is none
free_slot
        ldy #0
-       lda slotn,y
        beq +
        iny
        cpy nslots
        bne -
        clc
        rts
+       sec
        rts

; pick: plays column A; C clear when the move is not allowed
pick
        sta tmp1
        cmp lock_col
        beq pick_fail
        tax
        lda colh,x
        beq pick_fail
        jsr free_slot
        bcc pick_fail
        sty tmp2
        jsr save_undo
        ldx tmp1
        dec colh,x
        lda colh,x
        clc
        adc col_base,x
        tax
        lda tbox,x
        ldy tmp2
        pha
        lsr
        lsr
        lsr
        lsr
        sta slotc,y
        sta vslotc,y
        pla
        and #$0f
        sta slotn,y
        sta vslotn,y
        jsr settle
        sec
        rts
pick_fail
        clc
        rts

; dig: the spade loosens the block in cell A; C clear when it cannot
dig
        tax
        lda spade_left
        beq dig_fail
        lda HEAP,x
        beq dig_fail
        cmp #STONE
        beq dig_fail
        jsr is_free
        bcs dig_fail
        stx tmp1
        jsr save_undo
        ldx tmp1
        lda #1
        sta LOOSE,x
        dec spade_left
        jsr settle
        sec
        rts
dig_fail
        clc
        rts

; settle: the slots work in rounds until a round moves nothing
settle
        lda #0
        sta progress
        sta st_slot
settle_slot
        ldy st_slot
        lda slotn,y
        beq settle_next
        lda slotc,y
        jsr first_free
        bcc settle_next
        stx st_from
        cpx key_cell
        bne +
        lda #NONE
        sta lock_col
+       lda #0
        sta LOOSE,x
        jsr reachable
        lda #0
        sta HEAP,x
        bcc +
        jsr flood
+       jsr nest_target
        lda ff_col
        sta NEST,x
        ldy q_tail
        txa
        sta Q_TO,y
        lda st_from
        sta Q_FROM,y
        lda ff_col
        sta Q_COL,y
        lda st_slot
        sta Q_SLOT,y
        inc q_tail
        dec blocks
        ldy st_slot
        lda slotn,y
        sec
        sbc #1
        sta slotn,y
        bne +
        sta slotc,y
+       lda #1
        sta progress
settle_next
        inc st_slot
        lda st_slot
        cmp #SLOTS
        bne settle_slot
        lda progress
        beq +
        jmp settle
+       rts

; outcome: A = OUT_WON, OUT_LOST or OUT_PLAYING
outcome
        lda blocks
        bne +
        lda #OUT_WON
        rts
+       jsr free_slot
        bcc out_lost
        ldx #MAX_COLS-1
-       lda colh,x
        beq +
        cpx lock_col
        bne out_playing
+       dex
        bpl -
out_lost
        lda #OUT_LOST
        rts
out_playing
        lda #OUT_PLAYING
        rts

; save_undo: keeps the state before a move
save_undo
        ldx #0
-       lda HEAP,x
        sta UNDO,x
        lda NEST,x
        sta UNDO+192,x
        lda REACH,x
        sta UNDO+384,x
        lda LOOSE,x
        sta UNDO+576,x
        inx
        cpx #HEAP_CELLS
        bne -
        ldx #STATE_LEN-1
-       lda sim_state,x
        sta UNDO+768,x
        dex
        bpl -
        lda #1
        sta undo_saved
        rts

; undo: back to the state before the last move; C clear when there is none
undo
        lda undo_left
        beq undo_none
        lda undo_saved
        bne undo_go
undo_none
        clc
        rts
undo_go
        ldx #0
-       lda UNDO,x
        sta HEAP,x
        lda UNDO+192,x
        sta NEST,x
        lda UNDO+384,x
        sta REACH,x
        lda UNDO+576,x
        sta LOOSE,x
        inx
        cpx #HEAP_CELLS
        bne -
        ldx #STATE_LEN-1
-       lda UNDO+768,x
        sta sim_state,x
        dex
        bpl -
        ldx #SLOTS-1
-       lda slotc,x
        sta vslotc,x
        lda slotn,x
        sta vslotn,x
        dex
        bpl -
        dec undo_left
        lda #0
        sta undo_saved
        sta q_head
        sta q_tail
        sec
        rts
