# WORK ORDER — Lane D-P (pascard output-datum / continuation reads)

Stage W2 (P1). Worktree `/Users/angerman/Projects/zw3rk/cabol-dp-gap01`,
branch `family/dp-gap01`; branch point: the controller HEAD at W2 dispatch (the controller records it in the dispatch notice).
Common laws: `work-orders/COMMON-LAWS.md` (binding — read it first).

## Mission

Close the pascard half of the **output-datum/continuation reads** gap class (gap-closure census: 375 hits across the family; GAP-ANALYSIS §1 class 4): state-machine contracts cannot verify their own next state, so advancing arms key fail-closed after their expressible prefix.

## Design constraints (controller-set)

1. **Style**: extend the `Context.*` accessor family (PAS-15(3)/(8) are the rows you flip; FindOutput-style partial lookups stay closed — your forms are direct output reads, not searches).
2. **Minimum surface** (semantics fixed):
   - read a tx output's datum (own script's outputs first; pubkey outputs
     where the language's conventions allow) as a checked Data/Constr value;
   - typed field access when the datum module is resolvable through the
     shared datum library (`src/family_datums/`, lane D-S) — if that library
     has not landed at your dispatch time, ship raw Constr field reads with
     inline declared field types and record the dependency as a finding
     (never block on it);
   - next-state/continuation checks: compare a continuation output's datum
     field against a policy bound (the escrow-ladder vesting pattern).
3. **Semantics**: missing datum on a read that requires one rejects
   fail-closed (a Nothing datum is a policy failure at the read, never a
   silent default); wrong tag/arity rejects with a located diagnostic.
4. **Additive-only** per COMMON-LAWS.

## ACL (write only)

- `src/pascard/`
- `test/pascard/`
- `lode/language-family/gap-closure-2026-10-03/lanes/DP-REPORT.md`

## Exemplars to study first

- `grep -rn "datum" src/pascard/*.ml | head -20` — the existing machinery
  nearest your surface; follow its parse/check/lower structure.
- `test/pascard/` tests for the forms your lane extends.
- `lode/language-family/corpus-translation-2026-09-17/sections/pascard.md` —
  the register you are flipping (and its style rules).

## Definition of done

Per COMMON-LAWS plus: each new datum-read form has (a) a positive semantic test on a concrete continuation case, (b) fail-closed tests (missing datum, wrong tag), (c) a located diagnostic test. REGISTER PROPOSAL amends the PAS-15 register rows you close. Do NOT edit
register files yourself.
