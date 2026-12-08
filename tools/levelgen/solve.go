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

// winRate plays the level n times with random legal picks and returns the
// share of wins.
func winRate(s *state, n int, rng *rand.Rand) float64 {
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
			cur.pick(legal[rng.Intn(len(legal))])
		}
		if cur.outcome() == won {
			wins++
		}
	}
	return float64(wins) / float64(n)
}
