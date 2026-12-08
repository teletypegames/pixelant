package main

import (
	"encoding/json"
	"errors"
	"fmt"
	"math"
	"math/rand"
	"os"
	"path/filepath"
	"sort"
)

// levelConfig is one level of levels/levels.json.
type levelConfig struct {
	Picture string `json:"picture"`
	Name    string `json:"name"`
	Columns int    `json:"columns"`
	Box     int    `json:"box"`
	Seed    int64  `json:"seed"`
	// Mix is how evenly the colours are spread in the heap, from 0 (one
	// layer a colour) to 1 (fully shuffled); empty: by the level number.
	Mix *float64 `json:"mix,omitempty"`
}

type config struct {
	Levels []levelConfig `json:"levels"`
}

// level is a generated level.
type level struct {
	cfg      levelConfig
	seed     int64
	start    *state
	rate     float64
	solution []int
}

const (
	playouts = 200
	tries    = 150
)

var errTooManyBoxes = errors.New("the boxes do not fit in the tower")

func readConfig(path string) (config, error) {
	var cfg config
	data, err := os.ReadFile(path)
	if err != nil {
		return cfg, fmt.Errorf("reading the level list: %w", err)
	}
	if err := json.Unmarshal(data, &cfg); err != nil {
		return cfg, fmt.Errorf("%s: %w", path, err)
	}
	return cfg, nil
}

// target is the band of random-play win rates a level aims at, by its number
// (1-based): the first levels can be played in any order, the last ones
// rarely by chance.
func target(number int) (lo, hi float64) {
	switch {
	case number <= 5:
		return 0.9, 1
	case number <= 10:
		return 0.6, 1
	case number <= 20:
		return 0.25, 0.8
	case number <= 30:
		return 0.08, 0.5
	default:
		return 0.01, 0.25
	}
}

func generate(root string, cfg config) ([]level, error) {
	levels := make([]level, 0, len(cfg.Levels))
	for i, lc := range cfg.Levels {
		picture, err := readPicture(filepath.Join(root, "gfx", lc.Picture+".bin"))
		if err != nil {
			return nil, err
		}
		lv, err := generateLevel(i+1, lc, picture)
		if err != nil {
			return nil, fmt.Errorf("level %d (%s): %w", i+1, lc.Name, err)
		}
		levels = append(levels, lv)
	}
	return levels, nil
}

// mix is how evenly a level's heap spreads the colours, by its number.
func mix(number int, lc levelConfig) float64 {
	if lc.Mix != nil {
		return *lc.Mix
	}
	switch {
	case number <= 10:
		return 1
	case number <= 20:
		return 0.5
	case number <= 30:
		return 0.3
	default:
		return 0.15
	}
}

func generateLevel(number int, lc levelConfig, picture [heapCells]byte) (level, error) {
	lo, hi := target(number)
	best := level{rate: -1}
	bestDistance := math.Inf(1)
	for seed := lc.Seed; seed < lc.Seed+tries; seed++ {
		start, err := build(lc, picture, seed, mix(number, lc))
		if errors.Is(err, errTooManyBoxes) {
			return level{}, err
		}
		if err != nil {
			continue
		}
		solution := solve(start)
		if solution == nil {
			continue
		}
		rate := winRate(start, playouts, rand.New(rand.NewSource(seed)))
		distance := 0.0
		if rate < lo {
			distance = lo - rate
		} else if rate > hi {
			distance = rate - hi
		}
		if distance < bestDistance {
			best = level{cfg: lc, seed: seed, start: start, rate: rate, solution: solution}
			bestDistance = distance
		}
		if distance == 0 {
			break
		}
	}
	if best.start == nil {
		return level{}, errors.New("no solvable layout found")
	}
	return best, nil
}

// build lays out a level from a seed: the heap filled from the bottom row up
// with the picture's blocks shuffled, the blocks of every colour split into
// boxes, an order of the boxes that wins, and the boxes dealt into the
// columns so that this order can be picked.
func build(lc levelConfig, picture [heapCells]byte, seed int64, mix float64) (*state, error) {
	rng := rand.New(rand.NewSource(seed))
	s := &state{picture: picture}
	var blocks []byte
	counts := map[byte]int{}
	for _, c := range picture {
		if c != 0 {
			blocks = append(blocks, c)
			counts[c]++
		}
	}
	rng.Shuffle(len(blocks), func(i, j int) { blocks[i], blocks[j] = blocks[j], blocks[i] })
	layer(blocks, mix, rng)
	fillHeap(s, blocks, rng)
	s.blocks = len(blocks)

	boxes := splitBoxes(counts, lc.Box)
	if len(boxes) > lc.Columns*maxHeight {
		return nil, fmt.Errorf("%d boxes, %d places: %w", len(boxes), lc.Columns*maxHeight, errTooManyBoxes)
	}
	order, ok := winningOrder(s, boxes, rng)
	if !ok {
		return nil, errors.New("no winning order")
	}
	s.cols = deal(order, lc.Columns, rng)
	return s, nil
}

// layer sorts the shuffled blocks into rough colour layers: every colour gets
// a random rank, every block a key of its rank plus noise as wide as mix of
// the ranks; the heap fills bottom-up in key order.
func layer(blocks []byte, mix float64, rng *rand.Rand) {
	if mix >= 1 {
		return
	}
	rank := map[byte]float64{}
	for _, c := range blocks {
		if _, ok := rank[c]; !ok {
			rank[c] = 0
		}
	}
	colours := make([]byte, 0, len(rank))
	for c := byte(1); c < 16; c++ {
		if _, ok := rank[c]; ok {
			colours = append(colours, c)
		}
	}
	for i, p := range rng.Perm(len(colours)) {
		rank[colours[i]] = float64(p) / float64(len(colours))
	}
	keys := make([]float64, len(blocks))
	for i, c := range blocks {
		keys[i] = rank[c] + mix*rng.Float64()
	}
	sort.Sort(byKey{blocks, keys})
}

type byKey struct {
	blocks []byte
	keys   []float64
}

func (b byKey) Len() int           { return len(b.blocks) }
func (b byKey) Less(i, j int) bool { return b.keys[i] < b.keys[j] }
func (b byKey) Swap(i, j int) {
	b.blocks[i], b.blocks[j] = b.blocks[j], b.blocks[i]
	b.keys[i], b.keys[j] = b.keys[j], b.keys[i]
}

func fillHeap(s *state, blocks []byte, rng *rand.Rand) {
	full := len(blocks) / heapW
	k := 0
	for r := 0; r < full; r++ {
		row := heapH - 1 - r
		for _, col := range rng.Perm(heapW) {
			s.heap[row*heapW+col] = blocks[k]
			k++
		}
	}
	if k == len(blocks) {
		return
	}
	row := heapH - 1 - full
	cols := rng.Perm(heapW)[:len(blocks)-k]
	for _, col := range cols {
		s.heap[row*heapW+col] = blocks[k]
		k++
	}
}

func splitBoxes(counts map[byte]int, size int) []box {
	var boxes []box
	for colour := byte(1); colour < 16; colour++ {
		n := counts[colour]
		if n == 0 {
			continue
		}
		k := (n + size - 1) / size
		for i := range k {
			ants := n / k
			if i < n%k {
				ants++
			}
			boxes = append(boxes, box{colour, byte(ants)})
		}
	}
	return boxes
}

func winningOrder(start *state, boxes []box, rng *rand.Rand) ([]box, bool) {
	for range 200 {
		s := start.clone()
		s.cols = make([][]box, len(boxes))
		for i, b := range boxes {
			s.cols[i] = []box{b}
		}
		var order []box
		for s.outcome() == playing {
			pick := choose(s, rng)
			order = append(order, s.cols[pick][0])
			s.pick(pick)
		}
		if s.outcome() == won {
			return order, true
		}
	}
	return nil, false
}

func choose(s *state, rng *rand.Rand) int {
	var useful, legal []int
	for col := range s.cols {
		if !s.canPick(col) {
			continue
		}
		legal = append(legal, col)
		if s.firstFree(s.cols[col][0].colour) >= 0 {
			useful = append(useful, col)
		}
	}
	if len(useful) > 0 && rng.Intn(4) > 0 {
		return useful[rng.Intn(len(useful))]
	}
	return legal[rng.Intn(len(legal))]
}

func deal(order []box, columns int, rng *rand.Rand) [][]box {
	cols := make([][]box, columns)
	for i := len(order) - 1; i >= 0; i-- {
		var open []int
		for c := range cols {
			if len(cols[c]) < maxHeight {
				open = append(open, c)
			}
		}
		c := open[rng.Intn(len(open))]
		cols[c] = append(cols[c], order[i])
	}
	return cols
}
