package main

import (
	"math/rand"
	"testing"
)

func smallState() *state {
	s := &state{}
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
	s := &state{}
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
	s := &state{blocks: 1}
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
		s, err := build(lc, picture, seed, 0.3)
		if err != nil {
			continue
		}
		if solve(s) == nil {
			t.Fatalf("seed %d: a built level is solvable by construction", seed)
		}
		if winRate(s, 20, rand.New(rand.NewSource(seed))) < 0 {
			t.Fatal("win rate is a share")
		}
		return
	}
	t.Fatal("no seed built a level")
}

func TestUnpack(t *testing.T) {
	out, err := unpack([]byte{0x01, 7, 8, 0x80, 9}, 5)
	if err != nil || string(out) != string([]byte{7, 8, 9, 9, 9}) {
		t.Fatalf("got %v %v", out, err)
	}
}
