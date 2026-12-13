; PixelAnt - raster interrupts: the multiplexer's chain, the frame tick and the sound
;
; irq_top (line RASTER_TOP) shows the first eight sprites of the display list,
; irq_mux reuses a hardware sprite once its previous ant has been drawn, and
; irq_bottom (line RASTER_BOT, acmelib's irq.asm) swaps in the display list the main
; loop built, ticks the sound and counts the frame.

ACMELIB_IRQ_FIRST      = irq_top
ACMELIB_IRQ_FIRST_LINE = RASTER_TOP
ACMELIB_FRAME8         = 1

ACMELIB_IRQ_HANDLERS = 1
!macro acmelib_irq_handlers {
irq_top
        lda #$ff
        sta VIC_IRQ
        jsr mux_top
        jmp IRQ_EXIT

irq_mux
        lda #$ff
        sta VIC_IRQ
        jsr mux_next
        jmp IRQ_EXIT
}

ACMELIB_IRQ_BOTTOM_PRE = 1
!macro acmelib_irq_bottom_pre {
        jsr mux_swap
}

ACMELIB_IRQ_BOTTOM_POST = 1
!macro acmelib_irq_bottom_post {
        lda #<irq_top
        sta IRQVEC
        lda #>irq_top
        sta IRQVEC+1
        lda #RASTER_TOP
        sta VIC_RASTER
}

!source "lib/acmelib/core/c64/irq.asm"
