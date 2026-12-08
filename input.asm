; PixelAnt - joystick (port 2) and keyboard
;
; read_input sets joy (the directions and fire held: bit 0 up, 1 down, 2 left,
; 3 right, 4 fire), joy_new (pressed this frame) and key (the PETSCII key
; typed, 0 for none).

JOY_UP      = $01
JOY_DOWN    = $02
JOY_LEFT    = $04
JOY_RIGHT   = $08
JOY_FIRE    = $10

KEY_RETURN  = $0d
KEY_SPACE   = $20
KEY_STOP    = $03
KEY_DEL     = $14
KEY_LEFT    = $9d
KEY_RIGHT   = $1d
KEY_UP      = $91
KEY_DOWN    = $11

read_input
        lda #$ff
        sta CIA1_PRA
        lda CIA1_PRA
        eor #$ff
        and #$1f
        tax
        lda joy
        eor #$ff
        sta tmp1
        txa
        and tmp1
        sta joy_new
        stx joy
        jsr SCNKEY
        jsr GETIN
        sta key
!ifdef TESTKEYS {
        lda frame_count
        and #$3f
        bne +
        ldx test_pos
        lda test_keys,x
        beq +
        inc test_pos
        sta key
        cmp #KEY_SPACE
        bne +
        lda #JOY_FIRE                   ; space stands for the fire button
        sta joy_new
+
}
        rts
!ifdef TESTKEYS {
test_pos !byte 0
test_keys !source "testkeys.asm"            ; !text "...", 0 in a folder given with -I
}

; wait_release: waits until no key and no joystick input is held
wait_release
-       jsr wait_frame
        jsr read_input
        lda joy
        ora key
        bne -
        rts

; any_press: C set when fire, space or return was pressed this frame
any_press
        lda joy_new
        and #JOY_FIRE
        bne +
        lda key
        cmp #KEY_SPACE
        beq +
        cmp #KEY_RETURN
        beq +
        clc
        rts
+       sec
        rts
