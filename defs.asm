; PixelAnt - constants, memory map and zero page

; memory map (VIC bank 0)
SCREEN      = $0400
SPRPTR      = SCREEN + $3f8
COLRAM      = $d800
CHARSET     = $3000
SPRITES     = $3800
DATA        = $3900
COLOFF      = $d4                       ; (>COLRAM) - (>SCREEN)
!if COLOFF != (((>COLRAM) - (>SCREEN)) & $ff) { !error "COLOFF does not match the screen and colour RAM" }
MEM_GAME    = $1c                       ; screen $0400, characters $3000
!if MEM_GAME != (((SCREEN / $0400) << 4) | ((CHARSET / $0800) << 1)) { !error "MEM_GAME does not match" }
ANTPTR      = SPRITES / 64              ; ant0..ant3

; buffers outside the program file
BUF         = $c000
HEAP        = BUF                       ; 192 cells: 0 or a colour
NEST        = BUF + $0c0                ; 192 cells: the picture as built
PICTURE     = BUF + $180                ; 192 cells: the target picture
REACH       = BUF + $240                ; 192: 1 = an empty cell the ants reach
LOOSE       = BUF + $300                ; 192: 1 = loosened by the spade
STACK       = BUF + $3c0                ; 192: flood fill stack
Q_SLOT      = BUF + $500                ; the transfer queue, 256 entries
Q_FROM      = BUF + $600
Q_TO        = BUF + $700
Q_COL       = BUF + $800
UNDO        = BUF + $900                ; the state before the last move
UNPACK      = $a000                     ; 2000 bytes: a packed picture's tables (RAM under BASIC, $01 = $36)
UNDO_SIZE   = 192 * 4 + 64
!if UNDO + UNDO_SIZE > $d000 { !error "the buffers run into the I/O area" }
!if UNPACK + 2000 > $c000 { !error "the buffers run into the I/O area" }

; VIC-II
VIC_SPRX    = $d000
VIC_SPRY    = $d001
VIC_SPRXHI  = $d010
VIC_CR1     = $d011
VIC_RASTER  = $d012
VIC_SPREN   = $d015
VIC_CR2     = $d016
VIC_SPRDH   = $d017
VIC_MEM     = $d018
VIC_IRQ     = $d019
VIC_IRQEN   = $d01a
VIC_SPRPRI  = $d01b
VIC_SPRMC   = $d01c
VIC_SPRDW   = $d01d
VIC_BORDER  = $d020
VIC_BG      = $d021
VIC_SPRMC0  = $d025
VIC_SPRMC1  = $d026
VIC_SPRCOL  = $d027
CR1_ON      = $1b                       ; text mode, screen on, raster bit 8 clear
CR1_OFF     = $0b
CR2_HIRES   = $08

; CIA
CIA1_PRA    = $dc00
CIA1_PRB    = $dc01
CIA1_ICR    = $dc0d
CIA2_ICR    = $dd0d

; SID
SID         = $d400
SID_V1      = SID
SID_V2      = SID + 7
SID_V3      = SID + 14
SID_VOL     = SID + 24

; KERNAL
IRQVEC      = $0314
SCNKEY      = $ff9f
GETIN       = $ffe4
IRQ_EXIT    = $ea81

; raster lines
RASTER_TOP  = 20
RASTER_BOT  = 250

; colours
BLACK = 0
WHITE = 1
RED = 2
CYAN = 3
PURPLE = 4
GREEN = 5
BLUE = 6
YELLOW = 7
ORANGE = 8
BROWN = 9
LRED = 10
DGREY = 11
GREY = 12
LGREEN = 13
LBLUE = 14
LGREY = 15

; screen codes of the character set
CH_SPACE    = 32
CH_BLOCK    = 64
CH_LOOSE    = 65
CH_FTL      = 66
CH_FT       = 67
CH_FTR      = 68
CH_FL       = 69
CH_FR       = 70
CH_FBL      = 71
CH_FB       = 72
CH_FBR      = 73
CH_SLOTL    = 74
CH_SLOTR    = 75
CH_DOT      = 76
CH_CURSOR   = 77
CH_BOX      = 78
CH_ANT      = 79
CH_SPADE    = 80
CH_UNDO     = 81
CH_GROUND   = 82
CH_HEART    = 83
CH_STAR     = 84
CH_STONE    = 85
CH_KEY      = 86
CH_LOCK     = 87
CH_QUESTION = 63
CH_ZERO     = 48
CH_LOGO     = 128

; the board
STONE       = $10                       ; a heap cell no ant carries
NONE        = $ff                       ; no locked column, no key cell
FLAG_HIDDEN = 1                         ; boxes below a column's top hide their colour
HEAP_W      = 16
HEAP_H      = 12
HEAP_CELLS  = 192
BOTTOM_ROW  = 176                       ; first cell of the bottom row
SLOTS       = 5
MAX_COLS    = 6
MAX_HEIGHT  = 5
HEAP_X      = 2                         ; screen column of the heap's first cell
HEAP_Y      = 2
NEST_X      = 22
NEST_Y      = 2
SLOT_ROW    = 17
SLOT_X0     = 5                         ; first slot's screen column, 6 apart
TOWER_ROW   = 23                        ; screen row of the bottom boxes
TOWER_X0    = 4                         ; first column's screen column, 6 apart
CURSOR_ROW  = 24
HINT_ROW    = 15

; ants (virtual sprites)
MAXV        = 16
DISPATCH    = 6                         ; frames between two ants leaving
SPEED       = 2                         ; pixels a frame
FAST_SPEED  = 4
FAST_DISPATCH = 2

; zero page
ptr1        = $fb
ptr2        = $fd
ptr3        = $22
ptr4        = $24
tmp1        = $26
tmp2        = $27
tmp3        = $28
tmp4        = $29
tmp5        = $2a
tmp6        = $2b
sol_ptr     = $2c                       ; the self-test's solution pointer
