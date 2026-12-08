package main

import (
	"math/rand"
	"testing"
)

func smallState() *state {
	s := newState([heapCells]byte{}, slotCount)
	s.picture[0] = 2
	s.picture[1] = 2
	s.picture[2] = 5
	s.heap[(heapH-2)*heapW] = 5
	s.heap[(heapH-1)*heapW] = 2
	s.heap[(heapH-1)*heapW+1] = 2
	s.blocks = 3
	s.cols = [][]box{{{2, 2}}, {{5, 1}}}
	return s
}

func TestFree(t *testing.T) {
	s := newState([heapCells]byte{}, slotCount)
	for i := range s.heap {
		s.heap[i] = 1
	}
	if !s.free(heapCells-1) || s.free(0) {
		t.Fatal("the bottom row is free, the top of a full heap is not")
	}
	mid := 5*heapW + 5
	s.heap[mid+1] = 0
	if s.free(mid) {
		t.Fatal("a hole the ants cannot reach does not free its neighbours")
	}
	for row := 6; row < heapH; row++ {
		s.heap[row*heapW+6] = 0
	}
	if !s.free(mid) {
		t.Fatal("a tunnel from the bottom reaches the hole")
	}
	s.heap[(heapH-1)*heapW+6] = 1
	if s.free(mid) {
		t.Fatal("a blocked tunnel does not reach the bottom edge")
	}
}

func TestPickSettles(t *testing.T) {
	s := smallState()
	moved := s.pick(0)
	if len(moved) != 2 || s.slots[0].ants != 0 || s.blocks != 1 {
		t.Fatalf("the red box should carry both red blocks: %+v", moved)
	}
	if s.nest[0] != 2 || s.nest[1] != 2 {
		t.Fatal("the red blocks fill the red nest cells in picture order")
	}
	s.pick(1)
	if s.outcome() != won {
		t.Fatal("the level is won when the heap is empty")
	}
}

func TestClogLoses(t *testing.T) {
	s := newState([heapCells]byte{}, slotCount)
	s.blocks = 1
	s.picture[0] = 3
	s.heap[(heapH-1)*heapW] = 3
	s.cols = [][]box{{{4, 1}}, {{4, 1}}, {{4, 1}}, {{4, 1}}, {{4, 1}}, {{3, 1}}}
	for col := range 5 {
		s.pick(col)
	}
	if s.outcome() != lost {
		t.Fatalf("five clogged slots lose, slots %+v", s.slots)
	}
}

func TestBuildIsSolvable(t *testing.T) {
	var picture [heapCells]byte
	for i := range 100 {
		picture[i] = byte(1 + i%4)
	}
	lc := levelConfig{Columns: 5, Box: 8}
	for seed := int64(1); seed < 20; seed++ {
		s, err := build(lc, picture, seed, 0.3, featuresOf(40))
		if err != nil {
			continue
		}
		if solve(s) == nil {
			t.Fatalf("seed %d: a built level is solvable by construction", seed)
		}
		if winRate(s, 20, rand.New(rand.NewSource(seed)), greedyPick) < 0 {
			t.Fatal("win rate is a share")
		}
		return
	}
	t.Fatal("no seed built a level")
}

func TestFewerSlotsClogSooner(t *testing.T) {
	s := newState([heapCells]byte{}, 3)
	s.blocks = 1
	s.picture[0] = 3
	s.heap[(heapH-1)*heapW] = 3
	s.cols = [][]box{{{4, 1}}, {{4, 1}}, {{4, 1}}, {{3, 1}}}
	for col := range 3 {
		s.pick(col)
	}
	if s.outcome() != lost {
		t.Fatal("three clogged slots lose when the level has three")
	}
}

func TestStoneStaysAndBlocks(t *testing.T) {
	s := newState([heapCells]byte{}, slotCount)
	s.picture[0] = 2
	s.blocks = 1
	s.heap[(heapH-1)*heapW] = stone
	s.heap[(heapH-2)*heapW] = 2
	s.heap[(heapH-2)*heapW+1] = stone
	s.heap[(heapH-1)*heapW+1] = stone
	s.heap[(heapH-3)*heapW] = stone
	s.cols = [][]box{{{2, 1}}}
	s.pick(0)
	if s.outcome() != lost || s.heap[(heapH-1)*heapW] != stone {
		t.Fatal("a block walled in by stones cannot be carried, the stones stay")
	}
}

func TestKeyOpensLock(t *testing.T) {
	s := smallState()
	s.lockCol = 1
	s.keyCell = (heapH - 1) * heapW
	if s.canPick(1) {
		t.Fatal("the locked column cannot be picked")
	}
	s.pick(0)
	if s.lockCol != none || !s.canPick(1) {
		t.Fatal("carrying the key block opens the lock")
	}
	s.pick(1)
	if s.outcome() != won {
		t.Fatal("the level is won after the lock opens")
	}
}

func TestLockedTowerIsLost(t *testing.T) {
	s := smallState()
	s.lockCol = 0
	s.keyCell = (heapH - 2) * heapW
	s.cols[1] = nil
	if s.outcome() != lost {
		t.Fatal("only a locked column left: the colony stops")
	}
}

func TestUnpack(t *testing.T) {
	out, err := unpack([]byte{0x01, 7, 8, 0x80, 9}, 5)
	if err != nil || string(out) != string([]byte{7, 8, 9, 9, 9}) {
		t.Fatalf("got %v %v", out, err)
	}
}
