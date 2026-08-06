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
- **Seq / Require / RequireLovelaceLeq** — **live** in `src/pascard` (17 tests); see `PASCARD-HAND-AST.md`.
- **C01 spending validator** — next IR shape, not shipped.
- Dedicated A/C/D worktrees — optional; smokes run on main checkout.

## Next focus (recommended)

1. **C01-shaped IR under controller+B** — next: Spending metadata, Int Eq, multi-asset leq, param binding (see `PASCARD-C01-ROADMAP.md`).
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

**Update:** C01 roadmap steps **1–3 shipped** (`3060be0a`): Spending stamp, Eq/Lt/Le host-fold, multi-asset `RequireValueLeq`. PasCard tests **33**. Next: step 4 param binding / step 5 surface syntax.

**Update:** C01 steps **1–5 shipped** (`753bf18b`): Var/Let params + line-oriented `.pascard` surface. PasCard tests **44**.
