**REVISE**

The original LINKAGE ambiguity and unique-88 reproducers are fixed. The original shortest-message example and CBL57 twins are also fixed. These gaps remain:

- **BLOCKING — qualified reads still select the wrong declaration.** [transform_expr.ml:8070](/Users/angerman/Projects/zw3rk/cabol-ambig/src/cps/transform_expr.ml:8070) reduces the resolved chain to `top_q_leaf`. With `G.A.N=1` and `G.B.N=2`, HEAD ACCEPTs both `IF N OF A = 2` and `IF N OF A OF G = 2`. A mixed numeric/bytestring variant prints hook `N OF A: Int` but evaluates with `Type mismatch: Expected integer constant`. Qualified group-REDEFINES leaves also regress: BASE2 reads extracted value `1`; HEAD reads `0` and ACCEPTs the opposite comparison. Evidence: [expanded.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/ambig-probes/r2/expanded.json), [final_probes.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/ambig-probes/r2/final_probes.json).

- **BLOCKING — C2 still loses 88-parent identity.** [transform_expr.ml:10113](/Users/angerman/Projects/zw3rk/cabol-ambig/src/cps/transform_expr.ml:10113) uses the same colliding binding. Add unique `FIRST-READY VALUE 1` under `G.A.N`: `IF FIRST-READY` incorrectly REJECTs. NOT/AND/OR/EVALUATE/UNTIL reproduce it; SET also changes the other parent through [transform.ml:4462](/Users/angerman/Projects/zw3rk/cabol-ambig/src/cps/transform.ml:4462). Duplicate top-level parents still produce CBL-77 on a generated read at [line 10109](/Users/angerman/Projects/zw3rk/cabol-ambig/src/cps/transform_expr.ml:10109), despite the unique source condition name.

- **BLOCKING — qualified MOVE still dispatches from another declaration’s PIC.** [transform.ml:2105](/Users/angerman/Projects/zw3rk/cabol-ambig/src/cps/transform.ml:2105) calls bare `find_pic`. With LINKAGE `H.N PIC X(3)` followed by `G.N PIC S9(3)`, `MOVE N OF G TO M` compiles but evaluates to `unBData((I -5)) failed`. The hook correctly reports `N OF G: Int`. Evidence: [edge_more.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/ambig-probes/r2/edge_more.json).

- **BLOCKING — a scoped selector is falsely ambiguous.** [transform_expr.ml:3229](/Users/angerman/Projects/zw3rk/cabol-ambig/src/cps/transform_expr.ml:3229) treats `REPLACING`’s field selector as a global bare read. With `G.N` and `H.N`, `ASSERT OUTPUT 0 HAS-DATUM FROM G REPLACING N BY 7` has one possible target. BASE2 ACCEPTs the matching output datum; HEAD reports CBL-77. Recorded in `edge_more.json`.

- **NONBLOCKING — suggested candidates can remain ambiguous.** [transform_expr.ml:692](/Users/angerman/Projects/zw3rk/cabol-ambig/src/cps/transform_expr.ml:692) judges uniqueness only within the narrowed matches. With `G.A.N`, `G.B.N`, `H.A.N`, `N OF G` suggests `N OF A`, which itself produces CBL-77. Recorded in `expanded.json`.

- **NONBLOCKING — test coverage remains weakened.** [string_digits_length.ml:2092](/Users/angerman/Projects/zw3rk/cabol-ambig/test/reg_CBL37_string_digits_length.ml:2092) and its UNSTRING/delimiter and parity counterparts lack `N OF MID` twins; my twins preserve the old `"A,B"`, `"A"`, and `"X"` results. Also, `cc499b5bd` empties three qualified `chook` fields, including [unknown_is_main.ml:1511](/Users/angerman/Projects/zw3rk/cabol-ambig/test/reg_CBL37_unknown_is_main.ml:1511), bypassing existing kind assertions.

Reproduction commands use the supplied `WT` and scratch `S`, with `TMPDIR="$S"`:

```sh
direnv exec "$WT" python3 "$S/critical.py"
direnv exec "$WT" python3 "$S/expanded.py"
direnv exec "$WT" python3 "$S/edge_more.py"
direnv exec "$WT" python3 "$S/final_probes.py"
```

Verification: explicitly rebuilt HEAD CLI, MD5 `2d5803ba2a598a6ac2c8f6d3d42eb752`. All 31 requested suites passed after correcting scratch fixture paths: **4,311 tests**, including matrix **3,244**, table-field **70**, and CBL77 **75**, with no skips. Register checks passed. Fifteen sampled programs were byte-identical to BASE2 at both levels. The qualified-ambiguity mutation caused four failures and was restored exactly.

The later CBL-77 masking an earlier unknown-CALL error follows the ordered pre-pass policy. Protected-path diffs, `git diff -- src`, and checkout status are empty.