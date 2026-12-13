# acmelib

ACME assembly modules for the Teletype Games C64 and Plus/4 games: IRQ, input, screen text, SID effects, the Ultimate's network target, Go tools for the generators.

A common library of Teletype Games, for TTG's own projects. It may hold TTG-specific
parts (the TTG splash, the house look, TTG services); the WarpEngine platform templates,
the Toolbox and the engine never refer to it.

Issues: [Common Libs](https://pm.teletypegames.org/projects/common-libs) (category acmelib).
Wiki: <https://wiki.teletypegames.org/development/common-libs/acmelib>.

## Using it in a project

```sh
ttg-lib add acmelib vX.Y.Z      # git subtree into lib/acmelib/ (SOURCE/lib/acmelib/ in a DOS program)
ttg-lib update acmelib vX.Y.Z
ttg-lib status
```

`ttg-lib` comes with the ttg Claude Code plugin (tools/ttg-marketplace). Never edit
`lib/acmelib/` in the project: what a project needs differently becomes a switch, a hook or
a replaceable part here, a new tag, then `ttg-lib update`.

### Wiring

ACME has no linker and drops no dead code, so acmelib is a set of small modules and a game
pulls in only what it uses, with `!source` from its own files, at the place in the program
it wants them (ACME resolves the paths from the folder it runs in, the repo root):

```asm
!source "lib/acmelib/core/c64/hw.asm"     ; before defs.asm: the chip names (no bytes)
!source "defs.asm"                        ; the game's zero page, variables, switches
...
!source "lib/acmelib/core/c64/irq.asm"
!source "lib/acmelib/core/c64/input.asm"
```

The Makefile only adds the dependency (`include lib/acmelib/acmelib.mk`, then
`$(ACMELIB_SRCS)` next to the game's sources). CI assembles `main.asm` as before.

A generator in Go uses the helpers through a replace in its `go.mod`:

```
require git.teletypegames.org/libs/acmelib/tools v0.0.0
replace git.teletypegames.org/libs/acmelib/tools => ../../lib/acmelib/tools
```

## Layout

| Folder | What |
|---|---|
| `core/` | the general code |
| `ttg/` | the TTG-specific part; it may use `core/`, `core/` never refers to it (`tools/check-core-ttg.sh`, run by CI) |

TTG-specific symbols carry the `ttg_` / `TTG_` / `Ttg` prefix.

## Contract

Each module's header lists what the game gives before it (labels, zero page, constants),
its switches and its hooks; a missing label is an ACME error. Switches are set before the
module (`ACMELIB_JOY1 = 1`); a hook is a flag and a macro of the same name in lower case:

```asm
ACMELIB_IRQ_BOTTOM_PRE = 1
!macro acmelib_irq_bottom_pre {
        jsr mux_swap
}
!source "lib/acmelib/core/c64/irq.asm"
```

| Module | Gives | The game gives | Switches, hooks |
|---|---|---|---|
| `core/c64/hw.asm` | the VIC-II, CIA, SID and KERNAL names, the colours, `IRQ_EXIT_FULL` / `IRQ_EXIT_SHORT` | – | – |
| `core/c64/irq.asm` | `irq_init`, `irq_bottom`, `wait_frame`, `wait_frames` | `frame_count`, `frame_flag`, `tmp6`, `sound_tick`, `RASTER_BOT`, `IRQ_EXIT` | `ACMELIB_IRQ_FIRST`, `ACMELIB_IRQ_FIRST_LINE`, `ACMELIB_WAIT_TMP`, `ACMELIB_FRAME8`; hooks `ACMELIB_IRQ_HANDLERS`, `ACMELIB_IRQ_BOTTOM_PRE`, `ACMELIB_IRQ_BOTTOM_POST` |
| `core/c64/input.asm` | `read_input`, `wait_release`, `any_press`, `JOY_*`, `KEY_*` | `joy`, `joy_new`, `key`, `tmp1` (`joy1`, `joy1_new`) | `ACMELIB_JOY1`, `TESTKEYS` (keys from `testkeys.asm` via `-I`) |
| `core/c64/sfx.asm` | `sound_init`, `sfx`, `sound_tick`, `music_toggle` (or `music_start` / `music_stop`) | the effect tables `sfx_wave` … `sfx_len`, `tune_lead` / `tune_bass`, the state bytes, `TUNE_STEP`, `TUNE_LENGTH`, `GATE_OFF_AT` | `ACMELIB_SFX_RESET`, `ACMELIB_SFX_PULSE3`, `ACMELIB_MUSIC_PREF` |
| `core/c64/sfx_freq.asm` | `freq_lo`, `freq_hi`: 48 notes | – | – |
| `core/c64/screen/*.asm` | `clear_screen`, `clear_rows`, `set_pos`, `put_char`, `print`, `print_at`, `print_centre`, `print_num2`, `draw_frame`, `set_text`, `num_to_dec`, `print_num`, `print_hex`, `row_lo` / `row_hi` (one routine or two a file) | `ptr1`, `ptr2`, `ptr3`, `sp_col`, `text_col`, `tmp1`–`tmp5`, `SCREEN`, `COLRAM`, `COLOFF`, `CH_SPACE`, `CH_ZERO`, the frame characters `CH_F*` | `ACMELIB_CLEAR_COL` |
| `core/c64/uci.asm` | the C64 Ultimate's network target: `net_here`, `net_open`, `net_close`, `net_put*`, `net_flush`, `net_line`, `line_is`, `line_dec`, `line_hexbyte`, `skip_space` | `NET_PORT`, `NETBUF` (4 pages), `net_host`, `net_env` … `net_env_end`, `w_ready`, `ptr4`; `uci_vars.asm`, `uci_hex.asm`, `screen/dec.asm` | `NET_WAIT`, `NET_CHUNK`, `NET_READMAX` |
| `tools/acmegen` (Go) | `Rows` (!byte tables), `Groups`, `FNV32a`, `FNV32aBytes`, `Letters`, `Unique` (passwords) | – | – |

The routine names are the frame's own (`print`, `sfx`, `read_input`), kept from the games
they came from; the lib's own names start with `ACMELIB_` / `acmelib_`.

The self-test (`cd test && go test ./...`, ACME on the PATH) assembles `test/main.asm`
with every module twice, with the defaults and with every switch and hook on, and calls
the routines on an emulated 6502.

## Releases

Semver tags `vX.Y.Z`, the same as `VERSION`, only on a green pipeline.

## License

MIT, see [LICENSE](LICENSE).
