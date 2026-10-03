# WORK ORDER — Lane M-C (cabol arithmetic operators (mul/div/mod))

Stage W2 (P2). Worktree `/Users/angerman/Projects/zw3rk/cabol-mc-gap01`,
branch `family/mc-gap01`; branch point: the controller HEAD at W2 dispatch (the controller records it in the dispatch notice).
Common laws: `work-orders/COMMON-LAWS.md` (binding — read it first).

## Mission

Close the cabol half of the **arithmetic beyond +/-** gap class (gap-closure census: 77 hits): fee/price/bond math collapses without mul/div/mod.

## Design constraints (controller-set)

1. **Style**: extend COMPUTE (CBL/GRAMMAR §5): `COMPUTE X = a * b`, `COMPUTE X = a / b`, `COMPUTE X = a MOD b` (word operators, COBOL style — no `/` glyph if the grammar prefers words; follow GRAMMAR).
2. **Minimum surface** (semantics fixed): integer `*`, division, and modulo
   (and floor semantics where the language's expression grammar makes it
   natural — document exactly which: UPLC `divideInteger` truncates toward
   zero; `quotientInteger`/`remainderInteger` vs `divideInteger`/
   `modInteger` differ on signs — pick, document, and test the sign
   behavior explicitly).
3. **Division-by-zero law** (house precedent: midnight DIVIDE, commit
   ce87ef3ea "refuse loudly instead of emitting unparseable output"): a
   division or modulo by zero at runtime REJECTS the script with a located
   diagnostic — never returns a default, never emits a partial program.
   Static zero divisors (literal 0) should be caught at check time with a
   located diagnostic when detectable.
4. **Scope guard**: arithmetic on integers only (no floats — CBL-25 family
   law); no exponentiation; do not widen comparisons beyond what the
   language already sanctions (cabol: the COBOL word relationals).
5. **Additive-only** per COMMON-LAWS.

## ACL (write only)

- `src/cps/` and `src/parser/` (substrate)
- `test/test_call_cps.ml`, `test/test_call_statement.ml`, `test/test_features.ml`
  (extend; never weaken)
- `lode/language-family/gap-closure-2026-10-03/lanes/MC-REPORT.md`

## Exemplars to study first

- `grep -rn "COMPUTE" src/cabol/*.ml | head -20` — the existing machinery
  nearest your surface; follow its parse/check/lower structure.
- `test/cabol/` tests for the forms your lane extends.
- `lode/language-family/corpus-translation-2026-09-17/sections/cabol.md` —
  the register you are flipping (and its style rules).

## Definition of done

Per COMMON-LAWS plus: each new operator has (a) positive semantic tests incl. sign behavior, (b) a divide-by-zero fail-closed runtime test + a check-time literal-zero test where detectable, (c) a located diagnostic test. REGISTER PROPOSAL amends CBL-25/CBL-26 with the new sanctioned spellings. Do NOT edit
register files yourself.
