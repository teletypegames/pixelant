package main

import (
	"errors"
	"fmt"
	"os"
)

// The level pictures are WarpEngine Paint packed hires pictures (gfx/lvlNN.bin):
// the number of distinct 8x8 cells (0 for 256), their bitmaps, then one
// run-length packed stream of every cell's dictionary index and colour pair
// (40x25 cells each). A picture is the top-left 16x12 cells, every cell one
// solid colour: the high nibble of its pair, 0 for an empty cell.

const (
	screenCols  = 40
	screenCells = 40 * 25
)

var errNotSolid = errors.New("a picture cell is not one solid colour")

func readPicture(path string) ([heapCells]byte, error) {
	var picture [heapCells]byte
	data, err := os.ReadFile(path)
	if err != nil {
		return picture, fmt.Errorf("reading the picture: %w", err)
	}
	count := int(data[0])
	if count == 0 {
		count = 256
	}
	dict := data[1 : 1+8*count]
	tables, err := unpack(data[1+8*count:], 2*screenCells)
	if err != nil {
		return picture, fmt.Errorf("%s: %w", path, err)
	}
	for row := range heapH {
		for col := range heapW {
			cell := row*screenCols + col
			bitmap := dict[8*int(tables[cell]) : 8*int(tables[cell])+8]
			for _, b := range bitmap {
				if b != 0xff {
					return picture, fmt.Errorf("%s cell %d,%d: %w", path, col, row, errNotSolid)
				}
			}
			picture[row*heapW+col] = tables[screenCells+cell] >> 4
		}
	}
	return picture, nil
}

func unpack(data []byte, size int) ([]byte, error) {
	out := make([]byte, 0, size)
	for i := 0; i < len(data) && len(out) < size; {
		b := int(data[i])
		if b < 0x80 {
			if i+1+b+1 > len(data) {
				return nil, errors.New("the packed stream ends inside a literal run")
			}
			out = append(out, data[i+1:i+2+b]...)
			i += 2 + b
			continue
		}
		if i+1 >= len(data) {
			return nil, errors.New("the packed stream ends inside a repeat")
		}
		for range b - 0x7d {
			out = append(out, data[i+1])
		}
		i += 2
	}
	if len(out) < size {
		return nil, fmt.Errorf("the packed stream holds %d of %d bytes", len(out), size)
	}
	return out[:size], nil
}
