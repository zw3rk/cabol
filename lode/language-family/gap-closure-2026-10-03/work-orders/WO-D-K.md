# WORK ORDER — Lane D-K (karda output-datum / continuation reads)

Stage W2 (P1). Worktree `/Users/angerman/Projects/zw3rk/cabol-dk-gap01`,
branch `family/dk-gap01`; branch point: the controller HEAD at W2 dispatch (the controller records it in the dispatch notice).
Common laws: `work-orders/COMMON-LAWS.md` (binding — read it first).

## Mission

Close the karda half of the **output-datum/continuation reads** gap class (gap-closure census: 375 hits across the family; GAP-ANALYSIS §1 class 4): state-machine contracts cannot verify their own next state, so advancing arms key fail-closed after their expressible prefix.

## Design constraints (controller-set)

1. **Style**: checked `tx[...]` views (KRD-15(5) row; datum-at-script views).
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

- `src/karda/`
- `test/karda/`
- `lode/language-family/gap-closure-2026-10-03/lanes/DK-REPORT.md`

## Exemplars to study first

- `grep -rn "datum" src/karda/*.ml | head -20` — the existing machinery
  nearest your surface; follow its parse/check/lower structure.
- `test/karda/` tests for the forms your lane extends.
- `lode/language-family/corpus-translation-2026-09-17/sections/karda.md` —
  the register you are flipping (and its style rules).

## Definition of done

Per COMMON-LAWS plus: each new datum-read form has (a) a positive semantic test on a concrete continuation case, (b) fail-closed tests (missing datum, wrong tag), (c) a located diagnostic test. REGISTER PROPOSAL amends the KRD-15 register rows you close. Do NOT edit
register files yourself.
