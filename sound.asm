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

!source "lib/acmelib/core/c64/sfx.asm"

;               pick  dig   drop  buzz  win   lose  move
sfx_wave  !byte $11,  $81,  $11,  $21,  $11,  $21,  $11
sfx_ad    !byte $09,  $08,  $05,  $0a,  $0a,  $0c,  $02
sfx_sr    !byte $00,  $00,  $00,  $00,  $00,  $00,  $00
sfx_freq  !byte $18,  $30,  $40,  $08,  $20,  $30,  $30
sfx_step  !byte $02,  $fe,  $04,  $00,  $03,  $ff,  $00
sfx_len   !byte 8,    4,    3,    12,   24,   40,   2

!source "lib/acmelib/core/c64/sfx_freq.asm"
tune_lead !byte 29, 32, 34, 32, 29, 27, 25, 0, 27, 29, 32, 29, 27, 0, 0, 0, 29, 32, 34, 37, 34, 32, 29, 0, 27, 29, 27, 25, 25, 0, 0, 0
tune_bass !byte 13, 0, 8, 0, 10, 0, 5, 0, 6, 0, 13, 0, 8, 0, 8, 0, 13, 0, 8, 0, 10, 0, 5, 0, 6, 0, 8, 0, 13, 0, 0, 0
