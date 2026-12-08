# PixelAnt

A colour-sorting ant puzzle for the Commodore 64: send ant crews out of their boxes in the right order, carry every block from the heap to the nest and build the hidden pixel-art picture, with only five slots to spare.

A Commodore 64 game, built and published by WarpEngine: every push to the default branch builds it,
a version tag releases it.

## How it plays

- The heap is a pile of coloured blocks; the nest beside it is where the hidden picture is built.
- Ant boxes stand in columns: only the top box of a column can be picked. A box shows its colour and how many ants it holds.
- A picked box moves into one of **five slots** and releases its ants. Each ant carries one *free* block of its colour (one with an empty neighbour, or on the heap's bottom edge) to the nest. When all of a box's ants have delivered, the box is gone and its slot frees up.
- A box whose colour has no free block keeps its slot: the slot is clogged until another colour opens the way. When all five slots are clogged, the colony stops and the level starts again.
- Clear the heap and the picture is complete. No timer, no lives.

## Build

```sh
make build   # acme -f cbm -o pixelant.prg main.asm
make run     # in VICE (x64sc)
```

Or open the folder in the dev container (`.devcontainer/`): it has the same toolchain as the pipeline.

## Licence

MIT, see [LICENSE](LICENSE).
