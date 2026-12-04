# WORK ORDER — Lane M-A (adabasic arithmetic operators (mul/div/mod))

Stage W2 (P2). Worktree `/Users/angerman/Projects/zw3rk/cabol-ma-gap01`,
branch `family/ma-gap01`; branch point: the controller HEAD at W2 dispatch (the controller records it in the dispatch notice).
Common laws: `work-orders/COMMON-LAWS.md` (binding — read it first).

## Mission

Close the adabasic half of the **arithmetic beyond +/-** gap class (gap-closure census: 77 hits): fee/price/bond math collapses without mul/div/mod.

## Design constraints (controller-set)

1. **Style**: ABA-20 'no arithmetic' row: a COMPUTE-shaped typed statement consistent with ABA's linear statement style (no expressions-in-conditionals beyond what EXISTS today).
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
   language already sanctions (adabasic: comparisons exactly as evidenced).
5. **Additive-only** per COMMON-LAWS.

## ACL (write only)

- `src/adabasic/`
- `test/adabasic/`
- `lode/language-family/gap-closure-2026-10-03/lanes/MA-REPORT.md`

## Exemplars to study first

- `grep -rn ">= " src/adabasic/*.ml | head -20` — the existing machinery
  nearest your surface; follow its parse/check/lower structure.
- `test/adabasic/` tests for the forms your lane extends.
- `lode/language-family/corpus-translation-2026-09-17/sections/adabasic.md` —
  the register you are flipping (and its style rules).

## Definition of done

Per COMMON-LAWS plus: each new operator has (a) positive semantic tests incl. sign behavior, (b) a divide-by-zero fail-closed runtime test + a check-time literal-zero test where detectable, (c) a located diagnostic test. REGISTER PROPOSAL amends the ABA-20 register rows you close. Do NOT edit
register files yourself.
