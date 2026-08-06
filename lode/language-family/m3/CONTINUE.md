# M3 handoff — continue here

**Date:** 2026-08-06  
**Branch context:** `audit/2026-06-17-findings` (+ family FE work)

## What works

| Piece | Status |
|-------|--------|
| Gate 2 wire-kernel | Done — typed purpose, `cabol.kernel` → backend |
| Gate 3 PasCard smoke | **Advanced** — host hand AST (`Accept` / `Reject` / `If`) → `Lower.to_cps` → `compile_from_cps`; `make test-pascard` |
| Gate 4 FE packages | **Exist** — `src/{pascard,adabasic,karda,cardalog}/` smokes; `make test-frontends` |
| Controller + B tmux | `scripts/tmux-controller-pascard.sh` + `zcode-pascard-tui.sh` |
| Four FE zcode wrappers | `zcode-{adabasic,karda,cardalog}-tui.sh` (cwd = main repo; `CABOL_FE_PANE`) |
| Four-pane tmux | **Experimental only** — `tmux-controller-four-fe.sh` (gate warning; smoke prototypes) |

## What is not ready

- **Full 5-pane product layout** — Gate 3 not fully “boring”; Gate 5 role policy not operational. Do not treat A/C/D as product peers of B.
- **Seq / Require** in PasCard AST — specified in `PASCARD-HAND-AST.md`, not in `src/pascard/ast.ml` yet.
- **C01 spending validator** — next IR shape, not shipped.
- Dedicated A/C/D worktrees — optional; smokes run on main checkout.

## Next focus (recommended)

1. **C01-shaped IR under controller+B** — grow hand AST (Seq, Require, minimal spending-shaped fixtures) and tests; stay on product track B. See `glm-wave6/PROMPT-c01-roadmap.md` / any `PASCARD-C01-ROADMAP.md` output.
2. Keep A/C/D at smoke / narrow prototype spikes only.
3. Prefer `tmux-controller-pascard.sh` over four-FE until Gate 3 is boring-green.

## Verify

```bash
make test-pascard
make test-frontends
```

## Authority

- Gates & layout: `TMUX-CONTROLLER-LAYOUT.md`
- Scripts: `scripts/README.md`
- Write ACL: `PROTOTYPE-FE-ACL.md`

**Update 2026-08-06:** PasCard IR now includes Seq/Require/RequireLovelaceLeq (17 tests). See PASCARD-C01-ROADMAP.md.
