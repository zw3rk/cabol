# WORK ORDER — Lane CO: cabol `IS [NOT] OMITTED` lowering (CBL-33 boundary (a))

RESIDUAL-CLOSURE 2026-10-05, stage R2. Worktree
`/Users/angerman/Projects/zw3rk/cabol-co-res01`, branch `family/co-res01`;
branch point = the R1-exit HEAD (fork AFTER the R1 merge drain). Common
laws: `work-orders/COMMON-LAWS.md` (binding).

## Mission

The cabol parse route accepts `IF <datum> IS [NOT] OMITTED` (CBL-33 word
forms — the locked surface parses), but the construct is
**compile-gated by design**: the lowering for the omitted-check on an
optional datum field does not exist yet (CBL-33 boundary (a)). Close the
gate:

1. **Ship the lowering** — lower `IS [NOT] OMITTED` on optional datum
   fields to UPLC through the CPS substrate (Constr-tagged optional field
   presence probe per the substrate's datum machinery), fail-closed on
   malformed shapes, sourcemap (uplc.map) alongside; or
2. **Record the boundary** — if the substrate's datum representation
   cannot express the presence probe without a design change, record the
   design question (which representation change it needs) in the report +
   register proposal; the gate closes as recorded-with-design.

## Method constraints

1. Ground truth: the CBL-33 register row and its DO block (the LOCK
   example uses `IF VESTING-DATUM IS NOT OMITTED`); the locked fixture's
   datum shape; the substrate's datum lowering paths (`src/cps/` datum
   machinery).
2. Value-level tests: compile a minimal contract using the form; assert
   the lowered presence probe's semantics on concrete datum shapes
   (present/absent field cases); located diagnostic for the malformed
   uses the parser still refuses.
3. Additive-only: programs parsing today keep their parse trees; the new
   lowering changes no existing semantics; existing tests extended, never
   weakened.
4. The five locked fixtures keep bytes AND route behavior (parse exit 0
   baseline unchanged).
5. Sweep: cabol rows hold-or-improve.

## ACL

`src/parser/`, `src/cps/`, `src/test_move_parse.ml`, root cabol test files
(`test/test_call_cps.ml`, `test/test_call_statement.ml`,
`test/test_features.ml`), your report
`lode/language-family/residual-closure-2026-10-05/lanes/CO-REPORT.md`.
NOTE: this lane's slug in the branch/merge machinery is `co` (lane-merge
slug map), distinct from R1's `c1`/`c2`/`cd`.

## Definition of done

Report per COMMON-LAWS (root cause of the compile gate with file:line,
semantics table, test evidence, fixture pin check, sweep, uncertainties,
REGISTER PROPOSAL updating the CBL-33 row's boundary (a) note).
