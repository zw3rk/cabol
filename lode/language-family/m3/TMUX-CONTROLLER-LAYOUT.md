# Durable goal: 5-pane tmux controller + four FE zcode TUIs

**Status:** Goal recorded. **Gate 2 done** (wire-kernel). **Gate 3 deepened**
(PasCard host AST → `Lower.to_cps` → `compile_from_cps` green). Full 5-pane
still blocked on Gates 4–5 + treating Gate 3 as fully “boring”.  
**Authority:** `PROGRAMME-PLAN.md` §M3; substrate after M1+M2a.  
**Last updated:** 2026-08-06  

**Gate 3 deepened:** `cabol.pascard` has minimal host IR (`Ast`),
`Lower.to_cps` via `Cps_builder` only (no `TSelect`), `compile_program`,
and `make test-pascard` (smoke + accept/reject/if/determinism). Full Gate 3
bar (smoke boring enough to free four FE panes) still open — do **not**
launch four equal FE panes yet. See `WAVE4-PROGRESS.md`.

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

| Pane | Language | Programme role |
|------|----------|----------------|
| controller | — | Grok: plan, ACL, verify, merge, kill thrash |
| A | AdaBasic | **prototype** |
| B | **PasCard** | **product track** (priority) |
| C | Karda | **prototype** |
| D | CardaLog | **prototype** |

Controller drives, monitors, and supervises A–D. GLM is high/max offload for in-package work; Grok owns cross-cutting `kernel`/`backend` and merges.

## Gates before full 5-pane (all required)

1. **Shared rails** — package isolation, write ACLs, frozen briefs  
2. **Wire kernel → backend** — Wave 4 (purpose typed, `cabol.kernel` dep)  
3. **PasCard vertical smoke** — package + Cps_builder → `compile_from_cps` green  
   - **Deepened:** host `Ast` → `Lower.to_cps` → `compile_program`; C00 `compile_smoke` kept; `make test-pascard` (8 tests)  
4. **Package isolation** — `cabol.pascard` / `adabasic` / `karda` / `cardalog` (or worktrees)  
5. **Role policy** — B product priority; A/C/D prototype scope only  

Until Gate 3 is fully clear: use **controller + optional B only**, not four equal FEs.

## Suggested progression

```text
Wave 4: wire kernel + src/pascard skeleton
  → tmux: [controller][B]
PasCard smoke boring
  → add A (AdaBasic) prototype
  → add C/D as narrow prototype spikes
```

## Per-pane write ACL (when live)

| Actor | May write | Must not write |
|-------|-----------|----------------|
| A/B/C/D zcode | `src/<lang>/`, `test/<lang>/`, own `lode/...` notes | `src/backend/`, `src/kernel/`, goldens, Blaster, Midnight |
| Controller | anywhere after review | blind force-push |

## Start sketch (do not use full 5 until gates clear)

```bash
# After Gate 3 — example only
tmux new-session -s family -n ctrl
# split into controller top, four bottom panes…
# B:  zcode tui  (or: node …/zcode.cjs tui) with --cwd worktree pascard
```

Exact scripts: add under `lode/language-family/m3/scripts/` when Gate 3 lands.

## Related

- `lode/language-family/m2/M2-ORCHESTRATION.md` — Grok drives GLM slices  
- `lode/language-family/m2/GLM-QUEUE.md` — job queue  
- `lode/language-family/m2/FE-HOWTO-compile_from_cps.md`  
- `lode/language-family/m2/glm-wave3/WIRE-KERNEL-PLAN.md` — Wave 4 input  

## Gate checklist (live)

| Gate | Status |
|------|--------|
| 1 Shared rails | partial (briefs/ACL in this doc) |
| 2 Wire kernel → backend | **done** (`2f567141`, typed purpose) |
| 3 PasCard vertical smoke | **advanced** — hand AST + lower + 8 tests; scripts for controller+B |
| 4 Package isolation for A/C/D | **started** — cabol.adabasic/karda/cardalog smoke packages |
| 5 Role policy in controller | documented; not operational |

## How to start controller+B (experimental)

```bash
# PasCard worktree (once)
git worktree add /Users/angerman/Projects/zw3rk/cabol-pascard family/pascard-dev
# keep in sync with audit:
#   cd cabol-pascard && git merge audit/2026-06-17-findings

# Two-pane tmux
./lode/language-family/m3/scripts/tmux-controller-pascard.sh

# Or only PasCard TUI
./lode/language-family/m3/scripts/zcode-pascard-tui.sh
```

Write ACL: `lode/language-family/m3/PROTOTYPE-FE-ACL.md`.
