; PixelAnt - SID: sound effects on voice 3, a two-voice tune on voices 1 and 2
;
; sound_tick runs in the bottom interrupt: it slides the effect's pitch and
; ends it, and steps the tune every TUNE_STEP frames when music is on.

SFX_PICK    = 0
SFX_DIG     = 1
SFX_DROP    = 2
SFX_BUZZ    = 3
SFX_WIN     = 4
SFX_LOSE    = 5
SFX_MOVE    = 6
TUNE_STEP   = 9
TUNE_LENGTH = 32
GATE_OFF_AT = 6

sound_init
        ldx #24
        lda #0
-       sta SID,x
        dex
        bpl -
        lda #$0f
        sta SID_VOL
        lda #$08
        sta SID_V1+3
        sta SID_V2+3
        lda #$09
        sta SID_V1+5
        lda #$00
        sta SID_V1+6
        lda #$0a
        sta SID_V2+5
        lda #$40
        sta SID_V2+6
        rts

; sfx: starts effect A on voice 3
sfx
        tax
        lda #0
        sta SID_V3+4
        lda sfx_ad,x
        sta SID_V3+5
        lda sfx_sr,x
        sta SID_V3+6
        lda sfx_freq,x
        sta sfx_hi
        sta SID_V3+1
        lda #0
        sta SID_V3
        lda sfx_step,x
        sta sfx_slide
        lda sfx_len,x
        sta sfx_left
        lda sfx_wave,x
        sta sfx_gate
        sta SID_V3+4
        rts

sound_tick
        lda sfx_left
        beq sound_tune
        dec sfx_left
        bne +
        lda sfx_gate
        and #$fe
        sta SID_V3+4
        jmp sound_tune
+       lda sfx_hi
        clc
        adc sfx_slide
        sta sfx_hi
        sta SID_V3+1
sound_tune
        lda music_on
        bne +
        rts
+       inc tune_tick
        lda tune_tick
        cmp #GATE_OFF_AT
        bne +
        lda #$40
        sta SID_V1+4
        lda #$10
        sta SID_V2+4
+       lda tune_tick
        cmp #TUNE_STEP
        bcs +
        rts
+       lda #0
        sta tune_tick
        ldy tune_pos
        ldx tune_bass,y
        beq +
        lda freq_lo-1,x
        sta SID_V1
        lda freq_hi-1,x
        sta SID_V1+1
        lda #$41
        sta SID_V1+4
+       ldx tune_lead,y
        beq +
        lda freq_lo-1,x
        sta SID_V2
        lda freq_hi-1,x
        sta SID_V2+1
        lda #$11
        sta SID_V2+4
+       iny
        cpy #TUNE_LENGTH
        bcc +
        ldy #0
+       sty tune_pos
        rts

; music_toggle: turns the tune on or off
music_toggle
        lda music_on
        eor #1
        sta music_on
        bne +
        lda #0
        sta SID_V1+4
        sta SID_V2+4
+       rts

;               pick  dig   drop  buzz  win   lose  move
sfx_wave  !byte $11,  $81,  $11,  $21,  $11,  $21,  $11
sfx_ad    !byte $09,  $08,  $05,  $0a,  $0a,  $0c,  $02
sfx_sr    !byte $00,  $00,  $00,  $00,  $00,  $00,  $00
sfx_freq  !byte $18,  $30,  $40,  $08,  $20,  $30,  $30
sfx_step  !byte $02,  $fe,  $04,  $00,  $03,  $ff,  $00
sfx_len   !byte 8,    4,    3,    12,   24,   40,   2

freq_lo !byte $5a, $9c, $e2, $2d, $7b, $cf, $27, $85, $e8, $51, $c1, $37, $b4, $38, $c4, $59, $f7, $9d, $4e, $0a, $d0, $a2, $81, $6d
        !byte $67, $70, $89, $b2, $ed, $3b, $9c, $13, $a0, $45, $02, $da, $ce, $e0, $11, $64, $da, $76, $39, $26, $40, $89, $04, $b4
freq_hi !byte $04, $04, $04, $05, $05, $05, $06, $06, $06, $07, $07, $08, $08, $09, $09, $0a, $0a, $0b, $0c, $0d, $0d, $0e, $0f, $10
        !byte $11, $12, $13, $14, $15, $17, $18, $1a, $1b, $1d, $1f, $20, $22, $24, $27, $29, $2b, $2e, $31, $34, $37, $3a, $3e, $41
tune_lead !byte 29, 32, 34, 32, 29, 27, 25, 0, 27, 29, 32, 29, 27, 0, 0, 0, 29, 32, 34, 37, 34, 32, 29, 0, 27, 29, 27, 25, 25, 0, 0, 0
tune_bass !byte 13, 0, 8, 0, 10, 0, 5, 0, 6, 0, 13, 0, 8, 0, 8, 0, 13, 0, 8, 0, 10, 0, 5, 0, 6, 0, 8, 0, 13, 0, 0, 0
