# Durable goal: 5-pane tmux controller + four FE zcode TUIs

**Status:** Goal recorded. **Gate 2 done** (wire-kernel). **Gate 3 advanced**
(PasCard host hand AST → `Lower.to_cps` → `compile_from_cps` green). **Gate 4
packages exist** (`cabol.pascard` / `adabasic` / `karda` / `cardalog` smokes).
Full 5-pane product layout still blocked on Gate 3 “boring” bar + Gate 5 role
policy. Four-pane script is **experimental** (smoke prototypes only).  
**Authority:** `PROGRAMME-PLAN.md` §M3; substrate after M1+M2a.  
**Last updated:** 2026-08-06  

**Gate 3 advanced:** `cabol.pascard` has minimal host IR (`Ast`: Accept /
Reject / If; expr Unit/Bool/Int), `Lower.to_cps` via `Cps_builder` only (no
`TSelect`), `compile_program`, and `make test-pascard` (smoke +
accept/reject/if/determinism). **Seq / Require not in code yet** (specified in
`PASCARD-HAND-AST.md`; next IR steps). Full Gate 3 bar (smoke boring enough
to free four equal FE panes) still open — do **not** run four product-equal
FE panes yet. Prefer controller+B; four-FE script is smoke-only.

## Target layout

```text
┌─────────────────────────────────────────────┐
│ controller — Grok (orchestrator)            │
├──────────┬──────────┬──────────┬────────────┤
│ A basic  │ B PasCard│ C Karda  │ D CardaLog │
│ zcode TUI│ zcode TUI│ zcode TUI│ zcode TUI  │
│ glm-5.2  │ glm-5.2  │ glm-5.2  │ glm-5.2    │
└──────────┴──────────┴──────────┴────────────┘
```

| Pane | Language | Programme role | Work content |
|------|----------|----------------|--------------|
| controller | — | Grok: plan, ACL, verify, merge, kill thrash | gates, substrate, `make test-frontends` |
| A | AdaBasic | **prototype** (teaches) | **`PARALLEL-FE-TRACKS.md`** §AdaBasic |
| B | **PasCard** | **product track** (priority) | `PASCARD-C01-ROADMAP.md` / hand AST |
| C | Karda | **prototype** (balances) | **`PARALLEL-FE-TRACKS.md`** §Karda |
| D | CardaLog | **prototype** (infers) | **`PARALLEL-FE-TRACKS.md`** §CardaLog |

Controller drives, monitors, and supervises A–D. GLM is high/max offload for in-package work; Grok owns cross-cutting `kernel`/`backend` and merges.

**Autonomous drive goal:** pasteable `/goal` prompt in
`GOAL-DRIVE-FOUR-FE.md` (monitor + instruct + steer GLM via zcode panes
until A3/C3/D3 + PasCard post-surface bars are green).

**Historical session (2026-08-06; shared cwd now retired):** window `0:13`
named `ctrl+ABCD` — controller `%23`, A `%30`, B `%31`, C `%32`, D `%33`.
Grok **supervises only**; FE code is always GLM via `zrun` in those panes.
Controller-side FE implementation is a process bug, not a fallback.

**A/C/D work content is `PARALLEL-FE-TRACKS.md`** — distinct mental-model
spikes (BasicIR / table+Value / facts+det query), not product-equal full
frontends. Do not assign A/C/D “clone PasCard IR” or backend rewrites.

## Gates before full 5-pane (all required)

1. **Shared rails** — package isolation, write ACLs, frozen briefs  
2. **Wire kernel → backend** — Wave 4 (purpose typed, `cabol.kernel` dep)  
3. **PasCard vertical smoke** — package + Cps_builder → `compile_from_cps` green  
   - **Advanced:** host hand AST → `Lower.to_cps` → `compile_program`; C00
     `compile_smoke` kept; `make test-pascard` (8 tests). Seq/Require still
     design-only (`PASCARD-HAND-AST.md`).  
4. **Package isolation** — `cabol.pascard` / `adabasic` / `karda` / `cardalog`  
   - **Packages exist** as smoke libraries + `make test-*` targets; dedicated
     worktrees for A/C/D optional (default cwd = main repo).  
5. **Role policy** — B product priority; A/C/D prototype scope only  

Until Gate 3 is fully clear: use **controller + optional B only**, not four
equal product FEs. Experimental four-pane is for **smoke prototypes** only.

## Suggested progression

```text
Wave 4: wire kernel + src/pascard skeleton
  → tmux: [controller][B]
PasCard smoke boring (+ Seq/Require / C01-shaped IR)
  → add A (AdaBasic) prototype
  → add C/D as narrow prototype spikes
```

## Per-pane write ACL (when live)

| Actor | May write | Must not write |
|-------|-----------|----------------|
| A/B/C/D zcode | `src/<lang>/`, `test/<lang>/`, own `lode/...` notes | `src/backend/`, `src/kernel/`, goldens, Blaster, Midnight |
| Controller | anywhere after review | blind force-push |

See also `PROTOTYPE-FE-ACL.md`.

## Scripts (`m3/scripts/`)

| Script | When |
|--------|------|
| `tmux-controller-pascard.sh` | **Preferred** — controller top + B PasCard |
| `zcode-pascard-tui.sh` | B only |
| `zcode-adabasic-tui.sh` / `zcode-karda-tui.sh` / `zcode-cardalog-tui.sh` | A / C / D TUI (export `CABOL_FE_PANE`) |
| `tmux-controller-four-fe.sh` | **EXPERIMENTAL** — smoke prototypes only; prints gate warning |

## How to start controller+B (preferred)

```bash
# PasCard task worktree
base=$(git rev-parse HEAD)
bash lode/language-family/m3/scripts/setup-fe-worktrees.sh \
  --lane pascard --task '<task>' \
  --path /Users/angerman/Projects/zw3rk/cabol-pascard-'<task>' \
  --branch family/pascard-'<task>' --base "$base"
# Export the five values printed by setup before starting tmux.

./lode/language-family/m3/scripts/tmux-controller-pascard.sh

# Or only PasCard TUI
./lode/language-family/m3/scripts/zcode-pascard-tui.sh
```

## How to start four FE panes (EXPERIMENTAL)

```bash
# Gate warning printed at start. Not full product layout.
./lode/language-family/m3/scripts/tmux-controller-four-fe.sh
```

A/B/C/D require explicit task-qualified root, task, branch, and base values.
The launcher rejects the controller checkout and retired shared lane paths.

## How to run test-frontends

No tmux required — package smokes on the main checkout:

```bash
make test-frontends
# equivalent:
make test-pascard test-adabasic test-karda test-cardalog

# individuals:
make test-pascard    # product track (Gate 3)
make test-adabasic   # Gate 4 prototype
make test-karda
make test-cardalog
```

Write ACL: `lode/language-family/m3/PROTOTYPE-FE-ACL.md`.  
A/C/D track milestones: `lode/language-family/m3/PARALLEL-FE-TRACKS.md`.

## Related

- `lode/language-family/m3/PARALLEL-FE-TRACKS.md` — **A/C/D parallel prototype tracks**  
- `lode/language-family/m2/M2-ORCHESTRATION.md` — Grok drives GLM slices  
- `lode/language-family/m2/GLM-QUEUE.md` — job queue  
- `lode/language-family/m2/FE-HOWTO-compile_from_cps.md`  
- `lode/language-family/m2/glm-wave3/WIRE-KERNEL-PLAN.md` — Wave 4 input  
- `lode/language-family/m3/CONTINUE.md` — short handoff  

## Gate checklist (live)

| Gate | Status |
|------|--------|
| 1 Shared rails | partial (briefs/ACL in this doc + PROTOTYPE-FE-ACL) |
| 2 Wire kernel → backend | **done** (`2f567141`, typed purpose) |
| 3 PasCard vertical smoke | **advanced** — hand AST (Accept/Reject/If) + lower + 8 tests; Seq/Require not yet; controller+B scripts |
| 4 Package isolation for A/C/D | **packages exist** — `cabol.adabasic` / `karda` / `cardalog` smokes + `make test-frontends` |
| 5 Role policy in controller | documented; not operational |

## Next (not full 5-pane product yet)

Deepen PasCard toward **C01-shaped IR** (Seq, Require, spending-shaped
fixtures) under controller+B. A/C/D run **parallel prototype tracks** from
`PARALLEL-FE-TRACKS.md` (BasicIR / table+Value / facts) without competing
with B; still not product-equal panes until Gate 3 is boring and Gate 5 is
live. See `CONTINUE.md`.
