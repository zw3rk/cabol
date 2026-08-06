# Language-family tmux / zcode scripts

| Script | Purpose |
|--------|---------|
| `zcode-pascard-tui.sh` | Pane B: zcode TUI in PasCard worktree (`CABOL_PASCARD_ROOT`) |
| `zcode-adabasic-tui.sh` | Pane A: AdaBasic prototype TUI (default: main cabol repo) |
| `zcode-karda-tui.sh` | Pane C: Karda prototype TUI (default: main cabol repo) |
| `zcode-cardalog-tui.sh` | Pane D: CardaLog prototype TUI (default: main cabol repo) |
| `tmux-controller-pascard.sh` | **Preferred:** top controller + bottom PasCard TUI |
| `tmux-controller-four-fe.sh` | **EXPERIMENTAL:** controller + A B C D (smoke prototypes only) |

Full 5-pane layout gates: see `../TMUX-CONTROLLER-LAYOUT.md`.

Each FE script exports `CABOL_FE_PANE` (`adabasic` / `pascard` / `karda` / `cardalog`).

## Preferred start (controller + B)

```bash
# PasCard worktree (once)
git worktree add /Users/angerman/Projects/zw3rk/cabol-pascard family/pascard-dev

./lode/language-family/m3/scripts/tmux-controller-pascard.sh
# Or only PasCard TUI:
./lode/language-family/m3/scripts/zcode-pascard-tui.sh
```

## Experimental four-FE layout

```bash
# Prints gate warning; for smoke prototypes only — not product peers.
./lode/language-family/m3/scripts/tmux-controller-four-fe.sh
```

Optional env overrides:

| Variable | Default |
|----------|---------|
| `FAMILY_TMUX_SESSION` | `cabol-family` |
| `CABOL_CTRL_ROOT` | main cabol checkout |
| `CABOL_PASCARD_ROOT` | `…/cabol-pascard` |
| `CABOL_ADABASIC_ROOT` | `$CABOL_CTRL_ROOT` |
| `CABOL_KARDA_ROOT` | `$CABOL_CTRL_ROOT` |
| `CABOL_CARDALOG_ROOT` | `$CABOL_CTRL_ROOT` |
| `ZCODE_BIN` | ZCode app `zcode.cjs` |

## Verify FE smokes (no tmux required)

```bash
make test-frontends   # pascard + adabasic + karda + cardalog
# or individually:
make test-pascard test-adabasic test-karda test-cardalog
```

## Note (2026-08-06)

`zcode tui` fails in the app CLI bundle (`Cannot find package '@zcode/tui'`).
FE panes use **`fe-worker-pane.sh`**: labeled shell + `zrun` (headless `--prompt`).
Controller (Grok) remains the supervisory brain.
