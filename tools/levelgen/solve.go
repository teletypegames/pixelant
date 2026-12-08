package main

import "math/rand"

// solve searches every pick order and returns one that wins, or nil when the
// level cannot be won.
func solve(s *state) []int {
	seen := map[string]bool{}
	var path []int
	var search func(*state) bool
	search = func(cur *state) bool {
		switch cur.outcome() {
		case won:
			return true
		case lost:
			return false
		}
		k := cur.key()
		if seen[k] {
			return false
		}
		seen[k] = true
		for col := range cur.cols {
			if !cur.canPick(col) {
				continue
			}
			next := cur.clone()
			next.pick(col)
			path = append(path, col)
			if search(next) {
				return true
			}
			path = path[:len(path)-1]
		}
		return false
	}
	if !search(s.clone()) {
		return nil
	}
	return path
}

// A player picks a column from the legal ones.
type player func(s *state, legal []int, rng *rand.Rand) int

// randomPick picks any legal column.
func randomPick(_ *state, legal []int, rng *rand.Rand) int {
	return legal[rng.Intn(len(legal))]
}

// greedyPick picks a column whose top box has a free block of its colour
// when there is one, any legal column otherwise: the obvious move.
func greedyPick(s *state, legal []int, rng *rand.Rand) int {
	var useful []int
	for _, col := range legal {
		top := s.cols[col][len(s.cols[col])-1]
		if s.firstFree(top.colour) >= 0 {
			useful = append(useful, col)
		}
	}
	if len(useful) > 0 {
		return useful[rng.Intn(len(useful))]
	}
	return randomPick(s, legal, rng)
}

// winRate plays the level n times with a player and returns the share of
// wins.
func winRate(s *state, n int, rng *rand.Rand, p player) float64 {
	wins := 0
	for range n {
		cur := s.clone()
		for cur.outcome() == playing {
			var legal []int
			for col := range cur.cols {
				if cur.canPick(col) {
					legal = append(legal, col)
				}
			}
			cur.pick(p(cur, legal, rng))
		}
		if cur.outcome() == won {
			wins++
		}
	}
	return float64(wins) / float64(n)
}
