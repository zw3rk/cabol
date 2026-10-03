# WORK ORDER — Lane V-P (pascard value/token predicates)

Stage W1 (P0). Worktree `/Users/angerman/Projects/zw3rk/cabol-vp-gap01`,
branch `family/vp-gap01`, branch point `15406823b` (diff base for pre-existing breakage: `28895d532`).
Common laws: `work-orders/COMMON-LAWS.md` (binding).

## Mission

Close the pascard half of the **value/multi-asset access** gap class
(gap-closure census `../census-stage0.json`: pascard 74 limitation-bullet hits; PAS-15(12) register
row "Value operations — does not exist"). Give the locked pascard surface
sanctioned token-membership and value-read predicates, in the language's
own idiom, so W4/W7-class AMM/lending rows can compare fees, reserves and
balances.

## Design constraints (controller-set)

1. **Style**: extend the evidenced predicate family — `require
   Context.<Name>(<args>);` / `ValuePaidToAtLeast`-shaped spellings
   (see `lode/language-family/corpus-translation-2026-09-17/sections/pascard.md`
   PAS-08..PAS-13 for the sanctioned shapes and the four shells PAS-17).
   PascalCase predicate names, arguments as evidenced datum-field reads
   (`Datum.x`) or `Integer` literals. No new statement kinds, no
   expressions, no operators (PAS-15(11) stays closed — that is lane M-*,
   not you).
2. **Minimum predicate set** (name to fit the register; semantics fixed):
   - token-membership/presence: some output paid to a given party carries
     at least N of asset (cs, tn);
   - per-asset quantity read into a comparison: amount of (cs, tn) paid to
     a pubkey/script across tx outputs `>=` a datum bound (the `>=`-only
     comparison law stands — PAS-15(11); do not add other operators);
   - lovelace-only variants of the above;
   - mint-side: asset (cs,tn) minted in this tx with quantity `>=` bound
     (spending-context view of the mint field);
   - input-side: asset (cs,tn) spent across tx inputs `>=` bound.
3. **Route reality**: pascard's route parses 152/154 corpus artifacts
   today (pre-lock surface). Your forms are locked-surface additions: they
   must parse via `dune exec pascard -- parse` (additive grammar work in
   src/pascard) and survive `check`/lowering as far as the current
   pascard pipeline goes — mirror how the existing
   `ValuePaidToAtLeast`/`MintsExactlyOne` predicates are implemented
   (grep `src/pascard` for them; lexer/parser/lower/check path).
4. **Fail-closed**: malformed value structure rejects; absent asset counts
   as 0 quantity (document which predicates treat absent-as-0 vs
   reject-on-malformed — the distinction is policy-visible and must be in
   the report semantics table).

## ACL (write only)

- `src/pascard/`
- `test/pascard/`
- `lode/language-family/gap-closure-2026-10-03/lanes/VP-REPORT.md`

## Exemplars to study first

- `grep -rn "ValuePaidToAtLeast\|MintsExactlyOne\|SignedBy" src/pascard/ | head`
  then read the modules that define and lower them.
- `test/pascard/` existing parse/lower tests for predicate forms.
- `lode/language-family/corpus-translation-2026-09-17/sections/pascard.md`
  PAS-15 register + PAS-17 shells (read in the controller repo copy or your
  worktree — identical at base).

## Definition of done

Per COMMON-LAWS plus: each new predicate has (a) a parse-positive test on
a minimal four-shell file (PAS-17 shape), (b) a lowering/semantic test
asserting the emitted CPS/UPLC structure on a concrete case, (c) a located
diagnostic test for malformed arity/types. REGISTER PROPOSAL flips
PAS-15(12) from "does not exist" to the sanctioned predicate list with DO
examples. Do NOT edit the register files yourself.
