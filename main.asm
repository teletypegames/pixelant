; PixelAnt - a colour-sorting ant puzzle for the Commodore 64
;
; Build: acme -f cbm -o pixelant.prg main.asm
; Self-test: -DAUTOPLAY=n plays the solutions from level n to the end without
; ants (add -DANTS=1 to watch the ants); it stops on a lost level.
; Screen test: -DTESTKEYS=1 -I <folder> presses the keys of <folder>/testkeys.asm
; (!text "gp", 0) about a second apart; a space stands for the fire button.

!source "lib/acmelib/core/c64/hw.asm"
!source "defs.asm"

* = $0801
        !word basic_end, 10
        !byte $9e
        !text "2064"
        !byte 0
basic_end
        !word 0

* = $0810
start
        sei
        cld
        lda #$36                    ; BASIC ROM out: its RAM holds the unpacked picture
        sta $01
        jsr screen_init
        jsr sound_init
        jsr mux_clear
        jsr irq_init
!ifdef AUTOPLAY {
        lda #0
        sta music_on
!ifndef ANTS {
        lda #1
        sta instant
}
        lda #JOY_FIRE
        sta fast
        lda #AUTOPLAY - 1
        jmp game
}
        jmp title

!source "irq.asm"
!source "mux.asm"
!source "lib/acmelib/core/c64/input.asm"
!source "sound.asm"
!source "screen.asm"
!source "level.asm"
!source "sim.asm"
!source "ants.asm"
!source "play.asm"
!source "menu.asm"
!source "vars.asm"
!if sim_state_end - sim_state > 64 { !error "the undo buffer is too small for the state" }
!if * > CHARSET { !error "the program runs into the character set" }

* = CHARSET
!source "gfx/charset.asm"

* = SPRITES
!source "gfx/ant.asm"

* = DATA
!source "text.asm"
!source "levels/levels.asm"
!ifdef AUTOPLAY {
!source "levels/solutions.asm"
}
!if * > UNPACK { !error "the program runs into the buffers" }
