// Command levelgen makes PixelAnt's levels from levels/levels.json and the
// level pictures WarpEngine Paint exports (gfx/pic_*.bin), and checks them.
//
//	levelgen generate   write levels/levels.asm and levels/solutions.asm
//	levelgen check      fail when a level cannot be won or the files differ
//	levelgen report     print every level's boxes and random-play win rate
//	levelgen play N     play level N in the terminal
//
// -root names the game's folder (default: the current one).
package main

import (
	"bufio"
	"errors"
	"flag"
	"fmt"
	"os"
	"path/filepath"
	"strconv"
	"strings"
)

var errStale = errors.New("the generated levels are out of date: run make levels")

func main() {
	root := flag.String("root", ".", "the game's folder")
	flag.Parse()
	if err := run(*root, flag.Args()); err != nil {
		fmt.Fprintln(os.Stderr, "levelgen:", err)
		os.Exit(1)
	}
}

func run(root string, args []string) error {
	if len(args) == 0 {
		return errors.New("usage: levelgen [-root dir] generate|check|report|play N")
	}
	cfg, err := readConfig(filepath.Join(root, "levels", "levels.json"))
	if err != nil {
		return err
	}
	levels, err := generate(root, cfg)
	if err != nil {
		return err
	}
	files := map[string]string{
		filepath.Join(root, "levels", "levels.asm"):    levelsAsm(levels),
		filepath.Join(root, "levels", "solutions.asm"): solutionsAsm(levels),
	}
	switch args[0] {
	case "generate":
		for path, text := range files {
			if err := os.WriteFile(path, []byte(text), 0o644); err != nil {
				return fmt.Errorf("writing %s: %w", path, err)
			}
		}
		return report(levels)
	case "check":
		for path, text := range files {
			old, err := os.ReadFile(path)
			if err != nil || string(old) != text {
				return fmt.Errorf("%s: %w", path, errStale)
			}
		}
		fmt.Printf("%d levels, every one can be won\n", len(levels))
		return nil
	case "report":
		return report(levels)
	case "play":
		if len(args) < 2 {
			return errors.New("play needs a level number")
		}
		n, err := strconv.Atoi(args[1])
		if err != nil || n < 1 || n > len(levels) {
			return fmt.Errorf("no level %q", args[1])
		}
		return play(levels[n-1].start.clone(), bufio.NewScanner(os.Stdin))
	}
	return fmt.Errorf("unknown command %q", args[0])
}

func report(levels []level) error {
	for i, lv := range levels {
		boxes := 0
		for _, col := range lv.start.cols {
			boxes += len(col)
		}
		lo, hi, cap := target(i + 1)
		extras := fmt.Sprintf("slots %d", lv.start.nslots)
		if lv.feat.hidden {
			extras += " hidden"
		}
		if lv.feat.stones > 0 {
			extras += fmt.Sprintf(" stones %d", lv.feat.stones)
		}
		if lv.start.lockCol != none {
			extras += " lock"
		}
		fmt.Printf("%2d %-12s blocks %3d boxes %2d cols %d seed %5d greedy %3.0f%% (aim %2.0f-%3.0f%%) random %3.0f%% (max %2.0f%%) solution %2d picks, %s\n",
			i+1, lv.cfg.Name, lv.start.blocks, boxes, len(lv.start.cols), lv.seed, lv.greedy*100, lo*100, hi*100, lv.rate*100, cap*100, len(lv.solution), extras)
	}
	return nil
}

func play(s *state, in *bufio.Scanner) error {
	for s.outcome() == playing {
		fmt.Print(render(s))
		fmt.Print("column? ")
		if !in.Scan() {
			return nil
		}
		col, err := strconv.Atoi(strings.TrimSpace(in.Text()))
		if err != nil || !s.canPick(col-1) {
			fmt.Println("not a column you can pick")
			continue
		}
		s.pick(col - 1)
	}
	fmt.Print(render(s))
	if s.outcome() == won {
		fmt.Println("the picture is complete")
	} else {
		fmt.Println("the colony stopped")
	}
	return nil
}

func render(s *state) string {
	const digits = ".123456789abcdef"
	var b strings.Builder
	for r := range heapH {
		for c := range heapW {
			b.WriteByte(digits[s.heap[r*heapW+c]])
		}
		b.WriteString("   ")
		for c := range heapW {
			b.WriteByte(digits[s.nest[r*heapW+c]])
		}
		b.WriteByte('\n')
	}
	b.WriteString("slots:")
	for _, sl := range s.slots {
		if sl.ants == 0 {
			b.WriteString(" [  ]")
		} else {
			fmt.Fprintf(&b, " [%c%d]", digits[sl.colour], sl.ants)
		}
	}
	b.WriteByte('\n')
	for h := maxHeight - 1; h >= 0; h-- {
		for _, col := range s.cols {
			if h < len(col) {
				fmt.Fprintf(&b, " %c%d", digits[col[h].colour], col[h].ants)
			} else {
				b.WriteString("   ")
			}
		}
		b.WriteByte('\n')
	}
	for i := range s.cols {
		fmt.Fprintf(&b, "  %d", i+1)
	}
	b.WriteByte('\n')
	return b.String()
}
