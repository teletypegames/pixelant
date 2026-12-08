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
	"sync"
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
	feat     features
	seed     int64
	start    *state
	rate     float64 // random play wins
	greedy   float64 // greedy play wins
	solution []int
}

const (
	playouts = 200
	tries    = 300
)

// The tips the C64 program shows when a level brings something new.
const (
	tipNone = iota
	tipHidden
	tipStones
	tipFourSlots
	tipLock
	tipThreeSlots
)

// features are what a level brings into play, by its number: the elements
// come in one by one, each with a tip where it first appears.
type features struct {
	slots  int
	hidden bool
	stones int
	lock   bool
	tip    int
}

func featuresOf(number int) features {
	f := features{slots: slotCount}
	if number >= 11 {
		f.hidden = true
	}
	switch {
	case number >= 31:
		f.stones = 7
	case number >= 21:
		f.stones = 5
	case number >= 16:
		f.stones = 3
	}
	switch {
	case number >= 31:
		f.slots = 3
	case number >= 21:
		f.slots = 4
	}
	f.lock = number >= 26
	f.tip = map[int]int{11: tipHidden, 16: tipStones, 21: tipFourSlots, 26: tipLock, 31: tipThreeSlots}[number]
	return f
}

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

// target is the band of greedy-play win rates a level aims at, by its number
// (1-based). The greedy player always sends a box that has a free block of
// its colour when there is one, so it plays the obvious move: the first
// levels can be won that way, the last ones only by thinking ahead.
func target(number int) (lo, hi float64) {
	switch {
	case number <= 5:
		return 0.9, 1
	case number <= 10:
		return 0.6, 0.95
	case number <= 20:
		return 0.3, 0.75
	case number <= 30:
		return 0.1, 0.5
	default:
		return 0.02, 0.3
	}
}

func generate(root string, cfg config) ([]level, error) {
	levels := make([]level, len(cfg.Levels))
	errs := make([]error, len(cfg.Levels))
	var wg sync.WaitGroup
	for i, lc := range cfg.Levels {
		picture, err := readPicture(filepath.Join(root, "gfx", lc.Picture+".bin"))
		if err != nil {
			return nil, err
		}
		wg.Add(1)
		go func() {
			defer wg.Done()
			levels[i], errs[i] = generateLevel(i+1, lc, picture)
			if errs[i] != nil {
				errs[i] = fmt.Errorf("level %d (%s): %w", i+1, lc.Name, errs[i])
			}
		}()
	}
	wg.Wait()
	return levels, errors.Join(errs...)
}

// mix is how evenly a level's heap spreads the colours, by its number.
func mix(number int, lc levelConfig) float64 {
	if lc.Mix != nil {
		return *lc.Mix
	}
	switch {
	case number <= 5:
		return 1
	case number <= 10:
		return 0.6
	case number <= 20:
		return 0.4
	case number <= 30:
		return 0.25
	default:
		return 0.15
	}
}

// mixScale layers the heap more strongly the longer no seed hits the band:
// the first third of the tries with the level's mix, then at 60%, then 30%.
func mixScale(try int64) float64 {
	switch {
	case try < tries/3:
		return 1
	case try < 2*tries/3:
		return 0.6
	default:
		return 0.3
	}
}

func generateLevel(number int, lc levelConfig, picture [heapCells]byte) (level, error) {
	lo, hi := target(number)
	feat := featuresOf(number)
	best := level{rate: -1}
	bestDistance := math.Inf(1)
	for seed := lc.Seed; seed < lc.Seed+tries; seed++ {
		start, err := build(lc, picture, seed, mix(number, lc)*mixScale(seed-lc.Seed), feat)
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
		greedy := winRate(start, playouts, rand.New(rand.NewSource(seed)), greedyPick)
		distance := 0.0
		if greedy < lo {
			distance = lo - greedy
		} else if greedy > hi {
			distance = greedy - hi
		}
		if distance < bestDistance {
			rate := winRate(start, playouts, rand.New(rand.NewSource(seed)), randomPick)
			best = level{cfg: lc, feat: feat, seed: seed, start: start, rate: rate, greedy: greedy, solution: solution}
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
// with the picture's blocks shuffled and the stones among them, the blocks of
// every colour split into boxes, an order of the boxes that wins, the boxes
// dealt into the columns so that this order can be picked, and the lock on
// the column picked last first, opened by a block carried before.
func build(lc levelConfig, picture [heapCells]byte, seed int64, mix float64, feat features) (*state, error) {
	rng := rand.New(rand.NewSource(seed))
	s := newState(picture, feat.slots)
	s.hidden = feat.hidden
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
	s.blocks = len(blocks)
	fillHeap(s, withStones(blocks, feat.stones, rng), rng)

	boxes := splitBoxes(counts, lc.Box)
	if len(boxes) > lc.Columns*maxHeight {
		return nil, fmt.Errorf("%d boxes, %d places: %w", len(boxes), lc.Columns*maxHeight, errTooManyBoxes)
	}
	order, ok := winningOrder(s, boxes, rng)
	if !ok {
		return nil, errors.New("no winning order")
	}
	var picks []int
	s.cols, picks = deal(order, lc.Columns, rng)
	if feat.lock {
		if !lock(s, picks, rng) {
			return nil, errors.New("no column to lock")
		}
	}
	return s, nil
}

// withStones puts n stones among the blocks, above the bottom row, as far as
// the heap has room.
func withStones(blocks []byte, n int, rng *rand.Rand) []byte {
	n = min(n, heapCells-len(blocks))
	cells := append([]byte(nil), blocks...)
	for range n {
		at := heapW
		if len(cells) > heapW {
			at += rng.Intn(len(cells) - heapW + 1)
		}
		cells = append(cells[:at], append([]byte{stone}, cells[at:]...)...)
	}
	return cells
}

// lock locks the column whose first box the winning picks take last, and
// makes a block carried in the second half before it the key.
func lock(s *state, picks []int, rng *rand.Rand) bool {
	first := map[int]int{}
	for i, col := range picks {
		if _, ok := first[col]; !ok {
			first[col] = i
		}
	}
	col, at := none, 0
	for c, i := range first {
		if i > at || i == at && c < col {
			col, at = c, i
		}
	}
	if at < 2 {
		return false
	}
	play := s.clone()
	var carried []int
	for i, c := range picks[:at] {
		for _, t := range play.pick(c) {
			if i >= at/2 {
				carried = append(carried, t.from)
			}
		}
	}
	if len(carried) == 0 {
		return false
	}
	s.lockCol = col
	s.keyCell = carried[rng.Intn(len(carried))]
	return true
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
	for range 400 {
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

// deal puts the boxes into the columns so that the order can be picked, and
// returns the columns to pick in that order.
func deal(order []box, columns int, rng *rand.Rand) ([][]box, []int) {
	cols := make([][]box, columns)
	picks := make([]int, len(order))
	for i := len(order) - 1; i >= 0; i-- {
		var open []int
		for c := range cols {
			if len(cols[c]) < maxHeight {
				open = append(open, c)
			}
		}
		c := open[rng.Intn(len(open))]
		cols[c] = append(cols[c], order[i])
		picks[i] = c
	}
	return cols, picks
}
