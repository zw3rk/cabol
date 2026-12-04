# WORK ORDER — Lane T-A (adabasic validity upper bound + strict fences)

Stage W2 (P2). Worktree `/Users/angerman/Projects/zw3rk/cabol-ta-gap01`,
branch `family/ta-gap01`; branch point: the controller HEAD at W2 dispatch (the controller records it in the dispatch notice).
Common laws: `work-orders/COMMON-LAWS.md` (binding — read it first).

## Mission

Close the adabasic half of the **validity upper bound / strict fences / infinite-bound** gap class (gap-closure census: validity-upper-bound 122 + strict/infinite-fences 108 hits): kills the one-tick corner classes the campaign recorded (CU-112 interval corner et al.).

## Design constraints (controller-set)

1. **Style**: a `Ctx.ValidityEnd`-shaped projection plus `<=`/`<` comparisons on PosixTime in REQUIRE (ABA-14 extension; ABA-20 'full validity interval' row).
2. **Minimum surface** (semantics fixed):
   - the validity-interval UPPER bound as a readable value (finite case);
   - strict and non-strict upper-bound fences against a datum/literal bound;
   - the infinite-upper-bound corner: a fence demanding a finite upper bound
     (strict or non-strict before-t) is FALSE when the interval's upper bound
     is infinite — fail-closed, never wall-clock, never a sentinel;
   - helper mapping law (CBL-27/ABA-21/PAS-16 family): mirror-image fences
     keep the helper's pinned strictness — vodka `valid_before(t)` is strict
     `< t` on the effective upper bound; opshin `contains` stays inclusive
     on the lower bound.
3. **Semantics**: bounds are POSIX ms; closed bound `t` means "valid through
   t"; reject-on-malformed (no defaults) per the existing validity views.
4. **Additive-only** per COMMON-LAWS.

## ACL (write only)

- `src/adabasic/`
- `test/adabasic/`
- `lode/language-family/gap-closure-2026-10-03/lanes/TA-REPORT.md`

## Exemplars to study first

- `grep -rn "validity" src/adabasic/*.ml | head -20` — the existing machinery
  nearest your surface; follow its parse/check/lower structure.
- `test/adabasic/` tests for the forms your lane extends.
- `lode/language-family/corpus-translation-2026-09-17/sections/adabasic.md` —
  the register you are flipping (and its style rules).

## Definition of done

Per COMMON-LAWS plus: each new fence form has (a) a positive semantic test, (b) boundary-tick tests (t-1, t, t+1 — strict vs non-strict discriminated), (c) an infinite-upper-bound fail-closed test, (d) a located diagnostic test. REGISTER PROPOSAL amends the ABA-20 register rows you close. Do NOT edit
register files yourself.
