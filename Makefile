# -----------------------------------------
# Makefile – C64 project builder (ACME + VICE)
# -----------------------------------------

PROJECT = pixelant

ASM    = acme
EMU    = x64sc
SRC    = main.asm
SRCS   = $(wildcard *.asm) $(wildcard gfx/*.asm) $(wildcard gfx/*.bin) $(wildcard levels/*.asm)
LEVELGEN = cd tools/levelgen && go run . -root ../..
TARGET ?= $(PROJECT).prg

include lib/acmelib/acmelib.mk

METADATA = $(firstword $(wildcard we.metadata.json metadata.json) we.metadata.json)

UNAME_S := $(shell uname -s)

# CI/CD variables
VERSION_FILE = .version

all: build

deps:
ifdef WARPENGINE_DEVCONTAINER
	@echo "In the dev container: ACME and cc65 are installed already."
else ifeq ($(UNAME_S),Darwin)
	@command -v brew >/dev/null 2>&1 || { echo "Homebrew kell ehhez. Telepitsd: https://brew.sh"; exit 1; }
	brew install acme vice
else
	@echo "A 'deps' target csak macOS-en (Darwin) automatikus. Detektalt OS: $(UNAME_S)"
	@echo "Telepitsd kezzel: acme assembler + VICE emulator (x64sc)."
	@exit 1
endif

build: $(TARGET)

$(TARGET): $(SRCS) $(ACMELIB_SRCS)
	$(ASM) -f cbm -o $(TARGET) $(SRC)

run: build
	$(EMU) $(TARGET)

check: build
	cd tools/levelgen && go test ./...
	$(LEVELGEN) check

# levels/levels.asm and levels/solutions.asm from levels/levels.json and the pictures (commit the result)
levels:
	$(LEVELGEN) generate

# plays every level's solution in the emulator without ants; the last screen is selftest.png
selftest:
	$(ASM) -f cbm -DAUTOPLAY=1 -o $(PROJECT)-selftest.prg $(SRC)
	$(EMU) -console -warp -autostartprgmode 1 -limitcycles 400000000 -exitscreenshot selftest.png $(PROJECT)-selftest.prg >/dev/null 2>&1 || true

clean:
	rm -f $(TARGET) selftest.png $(PROJECT)-*.prg $(PROJECT)-*.metadata.json $(VERSION_FILE)

rebuild: clean build

rebuildrun: clean build run

.PHONY: all deps build run check levels selftest clean rebuild rebuildrun
