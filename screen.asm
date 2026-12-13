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

!source "lib/acmelib/core/c64/screen/clear.asm"
!source "lib/acmelib/core/c64/screen/text.asm"
!source "lib/acmelib/core/c64/screen/centre.asm"
!source "lib/acmelib/core/c64/screen/num2.asm"
!source "lib/acmelib/core/c64/screen/frame.asm"
!source "lib/acmelib/core/c64/screen/set_text.asm"
!source "lib/acmelib/core/c64/screen/rows.asm"
