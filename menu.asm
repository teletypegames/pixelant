; PixelAnt - title, level intro, password, gallery and the end

LOGO_X      = 4
LOGO_Y      = 3
LOGO_W      = 32
LOGO_ROWS   = 4
TITLE_ANT_Y = 128
GROUP       = 5
GALLERY_X   = 12
GALLERY_Y   = 5

; title: the title screen until the player starts; then the game
title
        jsr mux_hide
        jsr clear_screen
        jsr draw_logo
        lda #<title_texts
        sta ptr4
        lda #>title_texts
        sta ptr4+1
        jsr print_list
        jsr draw_title_state
        lda #0
        sta title_x
        jsr wait_release
title_loop
        jsr wait_frame
        jsr title_ants
        jsr mux_build
        jsr read_input
        jsr any_press
        bcc +
        lda start_level
        jmp game
+       lda key
        cmp #'P'
        bne +
        jsr password
        jmp title
+       cmp #'G'
        bne +
        jsr gallery
        jmp title
+       cmp #'M'
        bne title_loop
        jsr music_toggle
        jsr draw_title_state
        jmp title_loop

; draw_title_state: the music switch and the starting level
draw_title_state
        lda #GREY
        sta text_col
        lda #<txt_music_on
        ldx #>txt_music_on
        ldy music_on
        bne +
        lda #<txt_music_off
        ldx #>txt_music_off
+       jsr set_text
        ldx #25
        ldy #17
        jsr print
        lda #WHITE
        sta text_col
        lda #<txt_start_at
        ldx #>txt_start_at
        jsr set_text
        ldx #12
        ldy #20
        jsr print
        lda start_level
        clc
        adc #1
        ldx #26
        ldy #20
        jmp print_num2

; draw_logo: PIXELANT in the logo characters, a colour a letter
draw_logo
        lda #0
        sta tmp5                        ; row
-       ldx #LOGO_X
        lda tmp5
        clc
        adc #LOGO_Y
        tay
        jsr set_pos
        ldy #0
--      tya
        and #$10
        asl
        asl
        sta tmp1                        ; right half: + 64
        lda tmp5
        asl
        asl
        asl
        asl
        ora tmp1
        sta tmp1
        tya
        and #$0f
        ora tmp1
        ora #CH_LOGO
        sta (ptr1),y
        tya
        lsr
        lsr
        tax
        lda logo_colours,x
        sta (ptr2),y
        iny
        cpy #LOGO_W
        bne --
        inc tmp5
        lda tmp5
        cmp #LOGO_ROWS
        bne -
        rts

; title_ants: two ants carry blocks across the title
title_ants
        inc title_x
        lda title_x
        sta v_xl
        clc
        adc #128
        sta v_xl+1
        lda #0
        sta v_xh
        sta v_xh+1
        lda #TITLE_ANT_Y
        sta v_y
        sta v_y+1
        lda #RED
        sta v_col
        lda #LBLUE
        sta v_col+1
        lda frame_count
        lsr
        lsr
        and #1
        ora #2
        clc
        adc #ANTPTR
        sta v_ptr
        sta v_ptr+1
        rts

; print_list: texts at ptr4: column, row, colour, zero-terminated text; column $ff ends
print_list
        ldy #0
        lda (ptr4),y
        cmp #$ff
        bne +
        rts
+       pha
        iny
        lda (ptr4),y
        pha
        iny
        lda (ptr4),y
        sta text_col
        lda ptr4
        clc
        adc #3
        sta ptr3
        lda ptr4+1
        adc #0
        sta ptr3+1
        pla
        tay
        pla
        tax
        jsr print
        tya                             ; y = text length
        sec
        adc ptr3
        sta ptr4
        lda ptr3+1
        adc #0
        sta ptr4+1
        jmp print_list

; game: plays from level A to the end or until the player quits
game
        sta level_cur
game_level
        jsr level_intro
        lda level_cur
        jsr play_level
        cmp #RESULT_QUIT
        bne +
        jmp title
+       inc level_cur
        lda level_cur
        cmp maxdone
        bcc +
        sta maxdone
+       cmp #LEVEL_COUNT
        bcc game_level
        jmp ending

; level_intro: the level's number, name, the rules on the first, a password every five
level_intro
        jsr mux_hide
        jsr clear_screen
        lda #WHITE
        sta text_col
        lda #<txt_level
        ldx #>txt_level
        jsr set_text
        ldx #15
        ldy #4
        jsr print
        lda level_cur
        clc
        adc #1
        ldx #21
        ldy #4
        jsr print_num2
        lda level_cur
        jsr level_ptr
        lda ptr4
        clc
        adc #LV_NAME
        sta ptr3
        lda ptr4+1
        adc #0
        sta ptr3+1
        ldy #0                          ; the name, without its padding
-       lda (ptr3),y
        sta level_name,y
        iny
        cpy #NAME_LEN
        bne -
-       dey
        lda level_name,y
        cmp #CH_SPACE
        beq -
        iny
        lda #0
        sta level_name,y
        lda #YELLOW
        sta text_col
        lda #<level_name
        ldx #>level_name
        jsr set_text
        ldy #6
        jsr print_centre
        lda level_cur
        bne +
        lda #<rules_texts
        sta ptr4
        lda #>rules_texts
        sta ptr4+1
        jsr print_list
        jmp intro_wait
+       ldx #0                          ; a password at the start of every group
        lda level_cur
-       cmp #GROUP
        bcc +
        sbc #GROUP
        inx
        bne -
+       cmp #0
        bne intro_wait
        stx tmp1
        lda #LBLUE
        sta text_col
        lda #<txt_password_is
        ldx #>txt_password_is
        jsr set_text
        ldx #12
        ldy #10
        jsr print
        lda tmp1
        asl
        asl
        clc
        adc #<passwords
        sta ptr3
        lda #>passwords
        adc #0
        sta ptr3+1
        ldy #0
-       lda (ptr3),y
        sta level_name,y
        iny
        cpy #4
        bne -
        lda #0
        sta level_name,y
        lda #WHITE
        sta text_col
        lda #<level_name
        ldx #>level_name
        jsr set_text
        ldx #24
        ldy #10
        jsr print
intro_wait
        lda #GREY
        sta text_col
        lda #<txt_press_fire
        ldx #>txt_press_fire
        jsr set_text
        ldy #22
        jsr print_centre
!ifdef AUTOPLAY {
        rts
}
        jsr wait_release
-       jsr wait_frame
        jsr read_input
        jsr any_press
        bcc -
        rts

; password: four letters lead to the start of a group of levels
password
        jsr mux_hide
        jsr clear_screen
        lda #WHITE
        sta text_col
        lda #<txt_enter_password
        ldx #>txt_enter_password
        jsr set_text
        ldy #8
        jsr print_centre
        lda #0
        sta pw_len
        jsr wait_release
        jmp password_show
password_loop
        jsr wait_frame
        jsr read_input
        lda key
        beq password_loop
        cmp #KEY_STOP
        bne +
        rts
+       cmp #KEY_DEL
        bne +
        lda pw_len
        beq password_loop
        dec pw_len
        ldx pw_len
        lda #CH_DOT
        sta pw_text,x
        jmp password_show
+       cmp #KEY_RETURN
        beq password_check
        cmp #'A'
        bcc password_loop
        cmp #'Z'+1
        bcs password_loop
        ldx pw_len
        cpx #4
        bcs password_loop
        sec
        sbc #'A'-1
        sta pw_text,x
        inc pw_len
password_show
        ldx pw_len
-       cpx #4
        bcs +
        lda #CH_DOT
        sta pw_text,x
        inx
        bne -
+       lda #0
        sta pw_text+4
        lda #YELLOW
        sta text_col
        lda #<pw_text
        ldx #>pw_text
        jsr set_text
        ldx #18
        ldy #11
        jsr print
        jmp password_loop
password_check
        lda pw_len
        cmp #4
        bne password_loop
        lda #0
        sta tmp1                        ; group
        lda #<passwords
        sta ptr3
        lda #>passwords
        sta ptr3+1
--      ldy #3
-       lda (ptr3),y
        cmp pw_text,y
        bne +
        dey
        bpl -
        lda tmp1                        ; found: the group's first level
        asl
        asl
        adc tmp1
        sta start_level
        cmp maxdone
        bcc ++
        sta maxdone
++      lda #SFX_WIN
        jmp sfx
+       lda ptr3
        clc
        adc #4
        sta ptr3
        bcc +
        inc ptr3+1
+       inc tmp1
        lda tmp1
        cmp #GROUP_COUNT
        bne --
        lda #SFX_BUZZ
        jsr sfx
        lda #0
        sta pw_len
        jmp password_show

; gallery: the pictures of the levels done, one at a time
gallery
        jsr mux_hide
        lda #0
        sta gal_index
        jsr wait_release
gallery_show
        jsr clear_screen
        lda maxdone
        bne +
        lda #WHITE
        sta text_col
        lda #<txt_gallery_empty
        ldx #>txt_gallery_empty
        jsr set_text
        ldy #11
        jsr print_centre
        jmp gallery_wait
+       lda #GREY
        sta text_col
        lda #HEAP_W
        sta frame_w
        lda #HEAP_H
        sta frame_h
        ldx #GALLERY_X-1
        ldy #GALLERY_Y-1
        jsr draw_frame
        lda gal_index
        jsr level_ptr
        jsr load_picture
        ldx #HEAP_CELLS-1
-       stx tmp3
        txa
        and #HEAP_W-1
        clc
        adc #GALLERY_X
        sta tmp4
        txa
        lsr
        lsr
        lsr
        lsr
        clc
        adc #GALLERY_Y
        tay
        ldx tmp4
        jsr set_pos
        ldx tmp3
        ldy #0
        lda PICTURE,x
        sta (ptr2),y
        lda #CH_BLOCK
        sta (ptr1),y
        dex
        cpx #$ff
        bne -
        lda #WHITE
        sta text_col
        lda gal_index
        clc
        adc #1
        ldx #17
        ldy #2
        jsr print_num2
        lda #CH_SPACE + 15
        ldx #19
        ldy #2
        jsr put_char
        lda maxdone
        ldx #20
        ldy #2
        jsr print_num2
        lda gal_index
        jsr level_ptr
        lda ptr4
        clc
        adc #LV_NAME
        sta ptr3
        lda ptr4+1
        adc #0
        sta ptr3+1
        lda #YELLOW
        sta text_col
        ldy #0
-       lda (ptr3),y
        sta level_name,y
        iny
        cpy #NAME_LEN
        bne -
        lda #0
        sta level_name,y
        lda #<level_name
        ldx #>level_name
        jsr set_text
        ldx #GALLERY_X
        ldy #GALLERY_Y + HEAP_H + 2
        jsr print
        lda #GREY
        sta text_col
        lda #<txt_gallery_keys
        ldx #>txt_gallery_keys
        jsr set_text
        ldy #22
        jsr print_centre
gallery_wait
        jsr wait_frame
        jsr read_input
        lda key
        cmp #KEY_STOP
        beq +
        jsr any_press
        bcc ++
+       rts
++      lda joy_new
        and #JOY_LEFT
        bne gallery_prev
        lda key
        cmp #KEY_LEFT
        beq gallery_prev
        lda joy_new
        and #JOY_RIGHT
        bne gallery_next
        lda key
        cmp #KEY_RIGHT
        beq gallery_next
        jmp gallery_wait
gallery_prev
        lda gal_index
        beq gallery_wait
        dec gal_index
        jmp gallery_show
gallery_next
        ldx gal_index
        inx
        cpx maxdone
        bcs gallery_wait
        stx gal_index
        jmp gallery_show

; ending: every picture is complete
ending
        jsr mux_hide
        jsr clear_screen
        jsr draw_logo
        lda #<ending_texts
        sta ptr4
        lda #>ending_texts
        sta ptr4+1
        jsr print_list
        lda #SFX_WIN
        jsr sfx
!ifdef AUTOPLAY {
-       jmp -
}
        jsr wait_release
-       jsr wait_frame
        jsr read_input
        jsr any_press
        bcc -
        lda #0
        sta start_level
        jmp title

logo_colours !byte LRED, YELLOW, LGREEN, CYAN, LBLUE, PURPLE, ORANGE, WHITE
