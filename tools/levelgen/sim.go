package main

// The rules of PixelAnt, the same as the C64 program's sim.asm: a heap of
// coloured blocks, a tower of ant boxes in columns and five slots.
//
// The heap is 16x12 cells, row 0 at the top. A cell holds 0 (empty), a C64
// colour 1-15 or a stone (16), which no ant carries. The ants come from below: a block is free when it is in the
// bottom row, or when one of its four neighbours is an empty cell the ants
// reach from the bottom edge through empty cells (an open cell). The top of
// the heap is not open until a tunnel breaks through.
//
// Picking a column moves its top box into the first empty slot. Then the
// slots work in rounds until a whole round moves nothing: in a round every
// occupied slot, in slot order, takes the first free block of its colour
// (rows from the bottom up, columns from the left), the block goes to the
// first empty nest cell of that colour in the picture (row by row), the box
// loses one ant, and a box without ants leaves its slot.
//
// A level may use fewer than five slots, and may lock one column of the tower
// until the ants carry away the key block (a block of the heap); hidden boxes
// only change what the player sees, not the rules.

const (
	heapW     = 16
	heapH     = 12
	heapCells = heapW * heapH
	slotCount = 5
	maxCols   = 6
	maxHeight = 5
	stone     = 16
	none      = -1
)

// box is one ant box: its colour and how many ants it holds.
type box struct {
	colour byte
	ants   byte
}

// transfer is one block an ant carries: from slot, heap cell, to nest cell.
type transfer struct {
	slot, from, to int
	colour         byte
}

// state is a level in play.
type state struct {
	heap    [heapCells]byte
	nest    [heapCells]byte
	picture [heapCells]byte
	cols    [][]box // bottom first
	slots   [slotCount]box
	blocks  int
	nslots  int
	lockCol int
	keyCell int
	hidden  bool
}

// outcome of a state after a move.
const (
	playing = iota
	won
	lost
)

// newState is an empty level with n slots, no lock and no key.
func newState(picture [heapCells]byte, n int) *state {
	return &state{picture: picture, nslots: n, lockCol: none, keyCell: none}
}

func (s *state) clone() *state {
	c := *s
	c.cols = make([][]box, len(s.cols))
	for i, col := range s.cols {
		c.cols[i] = append([]box(nil), col...)
	}
	return &c
}

func (s *state) free(i int) bool {
	if s.heap[i] == 0 {
		return false
	}
	row, col := i/heapW, i%heapW
	if row == heapH-1 {
		return true
	}
	if row > 0 && s.open(i-heapW) || s.open(i+heapW) {
		return true
	}
	if col > 0 && s.open(i-1) {
		return true
	}
	return col < heapW-1 && s.open(i+1)
}

// open tells whether cell i is empty and the ants reach it from the bottom
// edge through empty cells.
func (s *state) open(i int) bool {
	if s.heap[i] != 0 {
		return false
	}
	seen := [heapCells]bool{}
	stack := []int{i}
	seen[i] = true
	for len(stack) > 0 {
		c := stack[len(stack)-1]
		stack = stack[:len(stack)-1]
		if c/heapW == heapH-1 {
			return true
		}
		for _, n := range [4]int{c - heapW, c + heapW, c - 1, c + 1} {
			if n < 0 || n >= heapCells || seen[n] || s.heap[n] != 0 {
				continue
			}
			if (n == c-1 || n == c+1) && n/heapW != c/heapW {
				continue
			}
			seen[n] = true
			stack = append(stack, n)
		}
	}
	return false
}

func (s *state) firstFree(colour byte) int {
	for row := heapH - 1; row >= 0; row-- {
		for col := 0; col < heapW; col++ {
			i := row*heapW + col
			if s.heap[i] == colour && s.free(i) {
				return i
			}
		}
	}
	return -1
}

func (s *state) nestTarget(colour byte) int {
	for i := 0; i < heapCells; i++ {
		if s.picture[i] == colour && s.nest[i] == 0 {
			return i
		}
	}
	return -1
}

func (s *state) freeSlot() int {
	for i, b := range s.slots[:s.nslots] {
		if b.ants == 0 {
			return i
		}
	}
	return -1
}

// canPick tells whether column col has a box, is not locked and a slot is
// empty.
func (s *state) canPick(col int) bool {
	return col < len(s.cols) && col != s.lockCol && len(s.cols[col]) > 0 && s.freeSlot() >= 0
}

// pick plays column col and returns the blocks carried. It does nothing when
// the move is not allowed.
func (s *state) pick(col int) []transfer {
	if !s.canPick(col) {
		return nil
	}
	slot := s.freeSlot()
	column := s.cols[col]
	s.slots[slot] = column[len(column)-1]
	s.cols[col] = column[:len(column)-1]
	return s.settle()
}

func (s *state) settle() []transfer {
	var moved []transfer
	for {
		progress := false
		for slot := range s.slots {
			b := &s.slots[slot]
			if b.ants == 0 {
				continue
			}
			from := s.firstFree(b.colour)
			if from < 0 {
				continue
			}
			to := s.nestTarget(b.colour)
			if from == s.keyCell {
				s.lockCol = none
			}
			s.heap[from] = 0
			s.nest[to] = b.colour
			s.blocks--
			b.ants--
			if b.ants == 0 {
				b.colour = 0
			}
			moved = append(moved, transfer{slot, from, to, s.nest[to]})
			progress = true
		}
		if !progress {
			return moved
		}
	}
}

// stuck tells whether no column can be picked: every slot is busy, or the
// boxes left are all in the locked column.
func (s *state) stuck() bool {
	for col := range s.cols {
		if s.canPick(col) {
			return false
		}
	}
	return true
}

// outcome tells whether the level is won, lost or still playing.
func (s *state) outcome() int {
	if s.blocks == 0 {
		return won
	}
	if s.stuck() {
		return lost
	}
	return playing
}

// key identifies a state for the solver's memo.
func (s *state) key() string {
	k := make([]byte, 0, heapCells+maxCols+2*slotCount+1)
	k = append(k, s.heap[:]...)
	k = append(k, byte(s.lockCol))
	for _, col := range s.cols {
		k = append(k, byte(len(col)))
	}
	for _, b := range s.slots {
		k = append(k, b.colour, b.ants)
	}
	return string(k)
}
