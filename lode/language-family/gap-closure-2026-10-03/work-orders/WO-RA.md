# WORK ORDER — Lane R-A (adabasic redeemer payload binding)

Stage W1 (P0). Worktree `/Users/angerman/Projects/zw3rk/cabol-ra-gap01`,
branch `family/ra-gap01`, branch point `15406823b` (diff base for pre-existing breakage: `28895d532`).
Common laws: `work-orders/COMMON-LAWS.md` (binding).

## Mission

Close the adabasic half of the **redeemer payload binding** gap (gap-closure census `../census-stage0.json`:
adabasic 74 limitation-bullet hits; ABA-20 row "Redeemer binding beyond
LD-A4's bare REDEEMER in SELECT CASE — unattested"). Extend `SELECT CASE
REDEEMER` so CASE arms bind typed redeemer fields into named locals.

## Design constraints (controller-set)

1. **Style**: stay inside the sanctioned ABA-12 shape:

   ```basic
   SELECT CASE REDEEMER
     CASE Claim (Choice AS Integer)
       ACCEPT
     CASE Cancel (RefundTo AS PaymentKeyHash)
       REJECT "…"
     CASE ELSE
       REJECT "unsupported redeemer"
   END SELECT
   ```

   The parenthesized bind list is the new form: constructor label, then
   `Name AS Type` binds for each payload field positionally (zero-based,
   document it). Binds scope to the CASE arm body, typed as declared;
   usable in REQUIRE operands like any decoded local (ABA-09). `CASE ELSE`
   stays mandatory-when-total (ABA-12); an unlabeled Constr falling into
   CASE ELSE is the sanctioned fallback.
2. **Semantics**: non-Constr redeemer or label mismatch → that arm fails;
   arity mismatch (binds > fields) rejects with a located diagnostic;
   type mismatch rejects; partial binds (fewer binds than fields) are
   allowed and the remaining fields ignored (document). Out-of-declared-
   set labels hit CASE ELSE exactly as before (behavior on the existing
   no-bind form unchanged — additive).
3. **Route**: forms must parse via `dune exec adabasic -- parse`
   additively. Mirror how `SELECT CASE REDEEMER` and `DIM … AS … = …`
   are parsed/checked (src/adabasic syntax modules; grep `SELECT CASE`).

## ACL (write only)

- `src/adabasic/`
- `test/adabasic/`
- `lode/language-family/gap-closure-2026-10-03/lanes/RA-REPORT.md`

## Exemplars to study first

- `grep -rn "SELECT CASE\|REDEEMER" src/adabasic/*.ml | head -20`.
- `test/adabasic/` tests for SELECT CASE and DIM locals.
- `sections/adabasic.md` ABA-12 + ABA-20 register.

## Definition of done

Per COMMON-LAWS plus: (a) parse-positive test per bind shape (Integer,
PaymentKeyHash fields), (b) semantic test asserting decode-and-bind
lowering on a concrete Constr redeemer, (c) located diagnostic tests for
arity and type mismatches, (d) regression test that the no-bind ABA-12
form behaves identically. REGISTER PROPOSAL amends ABA-12/ABA-20 with the
sanctioned bind form. Do NOT edit register files yourself.
