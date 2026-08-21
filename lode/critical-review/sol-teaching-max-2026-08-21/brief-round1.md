# Sol re-review: teaching-MAX-8 / membership / shadowing fixes

You are gpt-5.6-sol. Review only. Do not edit the tree. No push.

Repo: `/Users/angerman/Projects/zw3rk/cabol`
Branch: `audit/2026-06-17-findings`

## Goal

Verify the landed fixes for your previous request-changes on the four-language
teaching-bound / membership work. Report remaining HIGH/MEDIUM/LOW with file:line
and a concrete fix. Say “no remaining HIGH” if true.

## Constraints

- Residual ScriptContext walks: omit remaining-counter unless the author wrote MAX n.
  Unbounded walk = until list/map is null (execution units stop it).
- Membership is first-match (matching head may ignore malformed tail).
  Count-all (threshold, paid, mint) still inspects the whole list.
- Karda `credential'` / vector membership must type-check on Unbounded schemas.
- Do not inject teaching 8 on compile_auto / mint / no-bound live routes.

## What landed (oldest → newest)

Prior stack (already reviewed once):
- `6e68e60e` PasCard SignedBy boolean
- `54d65a21` unbounded residual list walks
- `e1bd4364` PasCard stop injecting paid MAX 8
- `7ecf00d5` AdaBasic membership expr + lift MAX 8
- `cda75620` CardaLog member/2 + lift bound 8
- `e09d666b` Karda live refuse n>8 lifted
- `a427e595` Karda backtick lexer (H1)

This round (your request-changes):
- `32f3c5e0` Stop injecting teaching MAX 8 on minting residual walks (H3)
- `851eba70` CardaLog ninth-cell labels accept not reject (L1)
- `9f044b4d` PasCard Cardano-let shadowing + mint omit 8 (H6)
- `528e3474` AdaBasic LET/IF IN residual SIGNER_PRESENT (H4)
- `6b719788` Karda Unbounded no-MAX walks + FC05 first-match signer_present (H2, H5, M1)

## Checklist you asked for, and status

| ID | Finding | Status |
|----|---------|--------|
| H1 | Karda backtick lexer vs committed tests | Done (`a427e595`) |
| H2 | Karda no-bound source must omit MAX; Unbounded schema must typecheck credential'/membership | Done: projections with Unbounded bound are Shaped_array; mask_where allows Unbounded+Unbounded; compile_auto omits remaining-counter |
| H3 | mint max_policies/max_inputs default 8 | Done (`32f3c5e0`) |
| H4 | AdaBasic HAS_SIGNER/LET/IN residual compile; IN rhs not dropped | Done for `PaymentKeyHash IN LIST OF PaymentKeyHash` via desugar then A4c. HAS_SIGNER(ScriptContext) still routes elsewhere |
| H5 | Karda FC05 membership first-match signer_present | Done |
| H6 | PasCard Cardano-let lexical shadowing | Done |
| M1 | Karda MAX-9 tests must compile (no swallowed errors) | Done |
| L1 | CardaLog labels | Done |

## Tests run (green)

- `make test-backend`
- `make test-pascard`
- `make test-adabasic`
- `make test-karda`
- `make test-cardalog`

## How to inspect

```
git log --oneline a427e595^..HEAD
git diff a427e595^..HEAD -- src/backend src/pascard src/adabasic src/karda src/cardalog test/backend test/pascard test/adabasic test/karda test/cardalog
```

Focus files:
- `src/karda/typed.ml` (Unbounded as Shaped_array; credential'; mask_where; membership)
- `src/karda/surface.ml` / `fc0{1,3,5}_live.ml` (optional maximum, omit remaining-counter)
- `src/karda/fc05_live.ml` (`signer_present_in_context`)
- `src/pascard/parse.ml` (remove_assoc on non-Cardano let)
- `src/adabasic/basic_signer_residual.ml` (desugar_membership used at lower time)
- `src/backend/residual_sc_pred.ml` (`?max_policies` no default 8)

## Out of scope

- Unrelated dirty tree: Makefile family-site binding, SCRATCH/, examples/complex maps
- Do not implement; review only

## Return format

1. Verdict: approve / request-changes
2. Remaining findings table: severity, file:line, why, fix
3. Any regression you can name from the diffs
4. One paragraph on whether Unbounded Karda typing + omitted remaining-counter is coherent
