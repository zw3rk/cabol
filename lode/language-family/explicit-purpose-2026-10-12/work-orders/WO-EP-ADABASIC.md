# WORK ORDER — EP-ADABASIC (explicit script purpose)

Decision: `../DECISION.md` (binding; read it first, including "Rules for
every lane"). Worktree `/Users/angerman/Projects/zw3rk/cabol-ep-adabasic`,
branch `family/ep-adabasic`.

## Mission

AdaBasic already names its purpose. Add the two forms it lacks.

1. **No purpose (R1).** A validator with no purpose line:

   ```
   VALIDATOR Main
       ACCEPT
   END VALIDATOR
   ```

   Today the parser refuses it: `[ABAS-E2101] VALIDATOR requires a purpose`
   (`src/adabasic/syntax_parser.ml:1479`). Accept it. In such a validator
   every context read is a located error: `Ctx.*`, the `TRANSACTION_*`
   intrinsics, `DATUM`, `REDEEMER`, a payload, a datum-typed `DIM`. The
   compiled script ignores its argument and has no purpose gate.
2. **Any purpose (R2).** A new purpose line, `ANY CONTEXT <name>`
   (`purpose_context_purpose`, `src/adabasic/syntax_parser.ml:1310-1315`).
   The body may read the transaction and the redeemer through the reads the
   check route sanctions. A purpose-specific read (`Ctx.Datum`, a payload,
   own-policy mint legs, reward-credential legs) is a located error. The
   compiled script decodes the context and has no purpose gate.
3. **Named purpose.** Unchanged: `SPENDING CONTEXT Ctx`, `MINTING CONTEXT
   Ctx`, `REWARDING CONTEXT Ctx`, and what wave 2 adds.
4. **No default.** Check whether the spending default at
   `src/adabasic/basic_ir.ml:1298` is reachable from a public route. If it
   is, remove it; if it is dead, say so in the report.

## Notes

- `ABAS-E2402` stays: a named `MINTING` validator with no mint requirement
  is still refused. The R1 form is the way to write always-accept.
- The locked reads `Ctx.Signers` and `Ctx.ValidityStart` are refused by
  `check` today (`ABAS-E2218`, pinned in
  `test/adabasic/test_qr_route_landing.ml`). This order does not change
  that. Write the R2 tests with reads that check accepts today.
- Role branching under R2 does not exist. Do not build it. Propose a form in
  the report; `SELECT CASE` with payload binds (register ABA-12) is the
  nearest existing construct.

## Files to migrate

- `examples/adabasic/always_accept.abas` becomes the R1 form. This is the
  subject of review comment CR-0001.
- No other file changes meaning.

## Tests

- R1: parses, checks, compiles; accepts under all six purposes; each kind of
  context read is refused with its location.
- R2: parses, checks, compiles for a transaction-only body; accepts under all
  six purposes when the condition holds; `Ctx.Datum` is refused.
- Named purposes: the existing wrong-purpose rejections still hold.
- `make examples-adabasic` compiles the migrated sample.

## Write list

`src/adabasic/`, `test/adabasic/`, `examples/adabasic/always_accept.abas`,
`../lanes/EP-ADABASIC-REPORT.md`.

## Done when

The two new forms behave as above, the sample is migrated, and the report
holds the proposal for role branching and the register amendment for ABA-04.
