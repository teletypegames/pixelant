; PixelAnt - raster interrupts: the multiplexer's chain, the frame tick and the sound
;
; irq_top (line RASTER_TOP) shows the first eight sprites of the display list,
; irq_mux reuses a hardware sprite once its previous ant has been drawn, and
; irq_bottom (line RASTER_BOT) swaps in the display list the main loop built,
; ticks the sound and counts the frame.

irq_init
        sei
        lda #$7f
        sta CIA1_ICR
        sta CIA2_ICR
        lda CIA1_ICR
        lda CIA2_ICR
        lda #<irq_top
        sta IRQVEC
        lda #>irq_top
        sta IRQVEC+1
        lda #RASTER_TOP
        sta VIC_RASTER
        lda #CR1_ON
        sta VIC_CR1
        lda #1
        sta VIC_IRQEN
        lda #$ff
        sta VIC_IRQ
        cli
        rts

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

irq_bottom
        lda #$ff
        sta VIC_IRQ
        jsr mux_swap
        jsr sound_tick
        inc frame_count
        lda #1
        sta frame_flag
        lda #<irq_top
        sta IRQVEC
        lda #>irq_top
        sta IRQVEC+1
        lda #RASTER_TOP
        sta VIC_RASTER
        jmp IRQ_EXIT

; wait_frame: waits for the next bottom interrupt
wait_frame
        lda #0
        sta frame_flag
-       lda frame_flag
        beq -
        rts

; wait_frames: waits A frames
wait_frames
        sta tmp6
-       jsr wait_frame
        dec tmp6
        bne -
        rts
