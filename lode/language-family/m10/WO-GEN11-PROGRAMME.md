# GEN-11 — bounded Horn unfolding; matcher fallbacks stay fail-closed

**Law (same as GEN-1–GEN-10):** general languages, SC-scoped.

GEN-4/5 unfold a **finite acyclic DAG** of Horn helpers into one query,
then reuse enrolled ports. Recursion, negation, unused extra Horn, and
aggregate-as-helper still fail-close. That is not full SLD, and it
should not become full SLD in one slice.

## Slice 11

1. **Bounded extra Horn that is still enrolled.** After DAG unfold,
   admit **one** extra enrolled conjunct that today’s generic ports
   drop, if and only if it is an enrolled primitive (signer, validity,
   paid, sha256, mint, authority) in source order. Example: user-named
   signer+sha256+validity if the residual can compose those legs.
   If the backend cannot compose them, fail closed with a **shape**
   code, not an FC06 name.

2. **Negation.** Do **not** add general NAF. A negated enrolled atom
   (`not tx_signatory(X)` as the whole policy) fail-closes located.
   Tests pin that it does **not** become always-accept.

3. **Named matchers.** `try_fc05_claim_exact` / `try_fc06_*` /
   `Fc05_dispatch_family` may remain as **fallbacks**. GEN-11 adds
   characterization tests:
   - a user-named program that matches a generic port must not be
     stolen by a named matcher into a **different** residual;
   - a program with an extra unexplained predicate still has **no**
     artifacts (GEN-1 extra-ghost law).

4. **PasCard / AdaBasic / Karda.** No Horn. GEN-11 for them is the
   same honesty: IF + helper + hashlock (or mint) in one program
   either composes enrolled legs or fail-closes without a vault
   factory name. Karda `x: 1; require x >= 1` stays KARD-E2213
   (not an SC primitive).

5. Not this slice: Prolog-complete SLD, recursive Horn, deleting
   named matchers, deleting `--flagship` tokens (GEN-9).

## Lanes

| Lane | WO | Owns |
|------|----|------|
| PasCard | `WO-GEN11-PASCARD.md` | Helper + Sha256 (or mint) in one program; fail-closed extras |
| AdaBasic | `WO-GEN11-ADABASIC.md` | FUNCTION + SHA2 or mint in one CONTRACT; fail-closed extras |
| Karda | `WO-GEN11-KARDA.md` | Named helper DAG + sha256 **or** honest E2216; tautology E2213 |
| CardaLog | `WO-GEN11-CARDALOG.md` | One more enrolled conjunct after unfold; negation fail-close; matcher non-steal tests |

ACL per lane. TDD −/+. No push. No Co-authored-by.

## Slice 11 landed (2026-09-12)

Integrated on `integration/four-language-completion-20260908`.

| Lane | What landed |
|------|-------------|
| PasCard | Helper + Sha256 in one program (GEN-4 unfold already composed). Extra ghost / recursion fail-close. |
| AdaBasic | FUNCTION `Lock` returning `SHA2_256_EQ` compiles. ByteString string literals allowed as FUNCTION args. Extra `REQUIRE 1 >= 1` fail-closes. |
| Karda | Named DAG around sha256-only compiles. `sha256' + validity` stays KARD-E2216. Tautology stays KARD-E2213. |
| CardaLog | After DAG unfold, one extra enrolled sha256 conjunct (signer+lock) compiles. `not tx_signatory` fail-closes CLOG-LC2-E-SHAPE, not always-accept. Matcher non-steal + extra-ghost hold. |

Focused suites: `test_gen11_bounded_horn` on all four lanes.

Not done: Prolog-complete SLD, recursive Horn, deleting named matchers.
