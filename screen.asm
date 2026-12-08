; PixelAnt - screen helpers

; screen_init: the game's video setup
screen_init
        lda #BLACK
        sta VIC_BORDER
        sta VIC_BG
        lda #MEM_GAME
        sta VIC_MEM
        lda #CR2_HIRES
        sta VIC_CR2
        lda #$ff
        sta VIC_SPRMC
        lda #0
        sta VIC_SPRDW
        sta VIC_SPRDH
        sta VIC_SPRPRI
        lda #LGREY
        sta VIC_SPRMC0
        lda #DGREY
        sta VIC_SPRMC1
        rts

; clear_screen: spaces in light grey
clear_screen
        ldx #0
-       lda #CH_SPACE
        sta SCREEN,x
        sta SCREEN+$100,x
        sta SCREEN+$200,x
        sta SCREEN+$2e8,x
        lda #LGREY
        sta COLRAM,x
        sta COLRAM+$100,x
        sta COLRAM+$200,x
        sta COLRAM+$2e8,x
        inx
        bne -
        rts

; set_pos: ptr1 = screen, ptr2 = colour RAM at column X, row Y
set_pos
        stx sp_col
        lda row_lo,y
        clc
        adc sp_col
        sta ptr1
        sta ptr2
        lda row_hi,y
        adc #0
        sta ptr1+1
        clc
        adc #COLOFF
        sta ptr2+1
        rts

; put_char: character A in colour text_col at column X, row Y
put_char
        pha
        jsr set_pos
        pla
        ldy #0
        sta (ptr1),y
        lda text_col
        sta (ptr2),y
        rts

; print: the zero-terminated screen-code text at ptr3, at column X, row Y, in text_col
print
        jsr set_pos
        ldy #0
-       lda (ptr3),y
        beq +
        sta (ptr1),y
        lda text_col
        sta (ptr2),y
        iny
        bne -
+       rts

; print_centre: like print, centred on row Y
print_centre
        sty tmp2
        ldy #0
-       lda (ptr3),y
        beq +
        iny
        bne -
+       tya
        lsr
        sta tmp1
        lda #20
        sec
        sbc tmp1
        tax
        ldy tmp2
        jmp print

; print_num2: A (0-99) as two digits at column X, row Y, in text_col
print_num2
        stx tmp3
        sty tmp4
        ldx #CH_ZERO-1
        sec
-       inx
        sbc #10
        bcs -
        adc #10+CH_ZERO
        sta tmp5
        txa
        ldx tmp3
        ldy tmp4
        jsr put_char
        lda tmp5
        ldx tmp3
        inx
        ldy tmp4
        jmp put_char

; draw_frame: a frame at column X, row Y, frame_w x frame_h inside, in text_col
draw_frame
        stx tmp3
        sty tmp4
        jsr set_pos
        ldy #0
        lda #CH_FTL
        jsr frame_put
        lda #CH_FT
-       iny
        jsr frame_put
        cpy frame_w
        bne -
        iny
        lda #CH_FTR
        jsr frame_put
        lda frame_h
        sta tmp5
-       inc tmp4
        ldx tmp3
        ldy tmp4
        jsr set_pos
        ldy #0
        lda #CH_FL
        jsr frame_put
        ldy frame_w
        iny
        lda #CH_FR
        jsr frame_put
        dec tmp5
        bne -
        inc tmp4
        ldx tmp3
        ldy tmp4
        jsr set_pos
        ldy #0
        lda #CH_FBL
        jsr frame_put
        lda #CH_FB
-       iny
        jsr frame_put
        cpy frame_w
        bne -
        iny
        lda #CH_FBR
frame_put
        sta (ptr1),y
        pha
        lda text_col
        sta (ptr2),y
        pla
        rts

; set_text: ptr3 = A (low), X (high)
set_text
        sta ptr3
        stx ptr3+1
        rts

row_lo
!for r, 0, 24 { !byte <(SCREEN + r * 40) }
row_hi
!for r, 0, 24 { !byte >(SCREEN + r * 40) }
