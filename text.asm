; PixelAnt - texts (screen codes: lowercase in the source)

txt_heap            !scr " heap ", 0
txt_nest            !scr " nest ", 0
txt_level           !scr "level", 0
txt_hint            !scr "fire send  u undo  s dig  r restart", 0
tip_lo  !byte <txt_tip1, <txt_tip2, <txt_tip3, <txt_tip4, <txt_tip5
tip_hi  !byte >txt_tip1, >txt_tip2, >txt_tip3, >txt_tip4, >txt_tip5
txt_tip1            !scr "grey boxes show their colour on top", 0
txt_tip2            !scr "stones stay: the ants dig around", 0
txt_tip3            !scr "only four slots from now on", 0
txt_tip4            !scr "carry the key away to open the lock", 0
txt_tip5            !scr "only three slots now: plan ahead", 0
txt_spade_hint      !scr "dig: move, fire loosens a block", 0
txt_complete        !scr "the picture is complete!", 0
txt_stopped         !scr "the colony stopped!  r: again", 0
txt_stopped_undo    !scr "colony stopped!  u: undo  r: again", 0
txt_press_fire      !scr "press fire", 0
txt_password_is     !scr "password:", 0
txt_enter_password  !scr "enter the password, then return", 0
txt_gallery_empty   !scr "finish a level to fill the gallery", 0
txt_gallery_keys    !scr "left/right: browse   fire: back", 0
txt_music_on        !scr "on ", 0
txt_music_off       !scr "off", 0
txt_start_at        !scr "start: level", 0

; column, row, colour, text
title_texts
        !byte 10, 9, WHITE
        !scr "an ant colony puzzle", 0
        !byte 10, 14, YELLOW
        !scr "fire     start", 0
        !byte 10, 15, GREY
        !scr "p        password", 0
        !byte 10, 16, GREY
        !scr "g        gallery", 0
        !byte 10, 17, GREY
        !scr "m        music", 0
        !byte 8, 23, DGREY
        !scr "2026 teletype games", 0
        !byte $ff

rules_texts
        !byte 3, 9, WHITE
        !scr "send ant crews out of their boxes.", 0
        !byte 3, 10, WHITE
        !scr "each ant carries a block of its", 0
        !byte 3, 11, WHITE
        !scr "colour from the heap to the nest.", 0
        !byte 3, 13, LGREEN
        !scr "the ants dig in from below: a block", 0
        !byte 3, 14, LGREEN
        !scr "is free on the bottom row or next", 0
        !byte 3, 15, LGREEN
        !scr "to a tunnel they reach.", 0
        !byte 3, 17, LRED
        !scr "no free block: the crew waits in", 0
        !byte 3, 18, LRED
        !scr "its slot. every slot waiting and", 0
        !byte 3, 19, LRED
        !scr "the colony stops.", 0
        !byte $ff

ending_texts
        !byte 6, 10, YELLOW
        !scr "every picture is complete!", 0
        !byte 7, 12, WHITE
        !scr "the colony thanks you.", 0
        !byte 5, 14, GREY
        !scr "the gallery keeps them all.", 0
        !byte $ff
