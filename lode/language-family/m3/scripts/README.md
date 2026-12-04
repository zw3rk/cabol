# Language-family tmux / zcode scripts

| Script | Purpose |
|--------|---------|
| `setup-fe-worktrees.sh` | Create or verify one exact task worktree |
| `fe-task-guard.sh` | Validate task identity and hold its one-writer lock |
| `zcode-pascard-tui.sh` | Pane B: guarded PasCard task TUI |
| `zcode-adabasic-tui.sh` | Pane A: guarded AdaBasic task TUI |
| `zcode-karda-tui.sh` | Pane C: guarded Karda task TUI |
| `zcode-cardalog-tui.sh` | Pane D: guarded CardaLog task TUI |
| `tmux-controller-pascard.sh` | **Preferred:** top controller + bottom PasCard TUI |
| `tmux-controller-four-fe.sh` | **EXPERIMENTAL:** controller + A B C D (smoke prototypes only) |

Full 5-pane layout gates: see `../TMUX-CONTROLLER-LAYOUT.md`.

Each FE script exports `CABOL_FE_PANE` (`adabasic` / `pascard` / `karda` / `cardalog`).

## Create one task worktree

```bash
base=$(git rev-parse HEAD)
bash lode/language-family/m3/scripts/setup-fe-worktrees.sh \
  --lane pascard \
  --task fc07-arity-r1 \
  --path /Users/angerman/Projects/zw3rk/cabol-pascard-fc07-arity-r1 \
  --branch family/pascard-fc07-arity-r1 \
  --base "$base"
```

The command prints the five exports needed by launchers. The task, branch,
and path must use the exact `LANE-TASK` naming shown above. The base must be a
lowercase 40-hex commit and must remain an ancestor of the task branch.

Default `cabol-{pascard,adabasic,karda,cardalog}` paths and `family/*-dev`
branches are not dispatch targets. Launchers do not fall back to the controller
checkout. They reject dirty, detached, foreign-repository, wrong-branch, and
stale-base worktrees before starting ZCode.

## Start a guarded writer

```bash
export CABOL_CTRL_ROOT=/Users/angerman/Projects/zw3rk/cabol
export CABOL_PASCARD_ROOT=/Users/angerman/Projects/zw3rk/cabol-pascard-fc07-arity-r1
export CABOL_PASCARD_TASK=fc07-arity-r1
export CABOL_PASCARD_BRANCH=family/pascard-fc07-arity-r1
export CABOL_PASCARD_BASE="$base"

./lode/language-family/m3/scripts/tmux-controller-pascard.sh
# Or only PasCard TUI:
./lode/language-family/m3/scripts/zcode-pascard-tui.sh
```

The guard stores its lock in the linked worktree's Git administrative area,
not in the tracked tree. Format 3 binds `owner.env`, the parent-published
direct-child PID, `child.env`, the launch gate, command status, and drain gate
to one random 128-bit generation token. The unreaped direct child stays as the
isolated process-group leader until its ordinary descendants exit. Before a
group signal, the guard stops and rechecks that leader; this pins the PGID
generation and prevents a numeric-PGID reuse from targeting an unrelated
process. A live identity rejects a second writer. A complete dead lock also
rejects by default. After you verify that all recorded identities are dead,
set `CABOL_FE_RECOVER_STALE_LOCK=1` for one explicit recovery attempt. Legacy
format-2 locks remain readable only for conservative recovery.

Timeout, HUP, INT, TERM, and EXIT handling always terminates and reaps a known
`$!` child before it retires the lock. The child checks the generation token
before it publishes metadata or crosses the launch gate, so a delayed child
cannot enter a replacement lock. The script and its regression suite run on
both macOS Bash 3.2 and current Bash.

An incomplete lock can mean the guard died while it acquired the lock. The
automatic recovery flag does not remove it because an unrecorded child can
still be starting. A controller must inspect `owner.env`, `child.env`, the
recorded PIDs/PGID, and `ps -ax -o pid=,ppid=,pgid=,stat=,command=`. Stop and
reap every verified writer process first. Then resolve the exact lock path with
`git -C <task-root> rev-parse --git-path cabol-fe-writer.lock` and move that one
directory to a controller-owned quarantine for later inspection. Never use a
broad recursive remove. Never recover an incomplete lock while process
ownership is uncertain.

The process-group claim covers the writer and ordinary descendants that stay
in the initial private group. Deliberate `setpgid`, `setpgrp`, `setsid`,
daemonization, or an equivalent escape is outside this guard's containment
claim. The one-writer lock remains fail-closed while its generation
anchor is live. On normal synchronous return the guard terminates ordinary
descendants in that group, reaps the supervisor, and retires the lock before
the parent returns. Timeout, HUP, INT, and TERM handling do the same. An
untrappable owner death (SIGKILL) still leaves a complete dead lock that
requires explicit recovery after every recorded identity has exited.
Stale recovery retires only the claimed generation, so a delayed recoverer
cannot move a successor lock.

## Experimental four-FE layout

```bash
# Prints gate warning; for smoke prototypes only — not product peers.
./lode/language-family/m3/scripts/tmux-controller-four-fe.sh
```

Optional env overrides:

| Variable | Default |
|----------|---------|
| `FAMILY_TMUX_SESSION` | `cabol-family` |
| `CABOL_CTRL_ROOT` | Explicit controller checkout |
| `CABOL_<LANE>_ROOT` | Exact `cabol-<lane>-<task>` linked worktree |
| `CABOL_<LANE>_TASK` | Task suffix used by path and branch |
| `CABOL_<LANE>_BRANCH` | Exact `family/<lane>-<task>` branch |
| `CABOL_<LANE>_BASE` | Exact 40-hex controller base |
| `CABOL_FE_CONTROLLER_ROOT` | FE repository root for m4 dispatchers; defaults to `CABOL_CTRL_ROOT` |
| `CABOL_FE_RECOVER_STALE_LOCK` | Set to `1` only for reviewed stale-lock recovery |
| `CABOL_FE_SIGNAL_KILL_POLLS` | 50 ms polls before an isolated writer group escalates to KILL (default 100) |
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
