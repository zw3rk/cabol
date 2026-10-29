**REVISE — two BLOCKING findings.**

1. **Pattern bindings inside loops retain an outer table kind.**  
   [transform_expr.ml:1428](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform_expr.ml:1428), installed at [transform_perform.ml:628](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform_perform.ml:628).

   Add `MOVE 9 TO X` inside the existing `pattern-in-loop` CONSTR arm. Mutation collection creates an accumulator `(X, K_table)`. The inner pattern binds integer `X`, but `R_override` still returns the accumulator’s table kind. Both the read and destination checks falsely refuse.

   [Concrete input](</private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/data-array2-probes/r6/r4/pattern-read-in-loop.cabol>):

   ```text
   base: compile 0, pluc 0 (ACCEPT)
   head: compile 1
   :25:10: error: [CBL-62] X is a table field (G OCCURS 3); use X(n)
   ```

   The twin and seam agree here; **both return the wrong kind for the actual lexical binding**.

2. **MOVE still independently classifies declarations after the seam succeeds.**  
   [transform_expr.ml:1102](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform_expr.ml:1102), called at [transform.ml:2167](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform.ml:2167).

   ```cobol
   01 BASE-N PIC 9 VALUE 8.
   01 REC REDEFINES BASE-N.
   05 X PIC 9.
   01 X PIC 9 OCCURS 3 TIMES VALUE 7.
   01 N PIC 9.
   ```

   `IF X = 8` compiles and ACCEPTs on both compilers: resolution selects the scalar REDEFINES binding. However, `MOVE X TO N` consults the unrelated table declaration through `refuse_group_operand`.

   [Concrete input](</private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/data-array2-probes/r6/r4/flat-alias-move-source.cabol>):

   ```text
   base: compile 0, pluc 0 (ACCEPT)
   head: compile 1
   :24:12: error: [CBL-62] X is a table field (X OCCURS 3); use X(n)
   ```

   `MOVE 9 TO X` also falsely refuses. Thus the “one derivation” claim remains false.

Both reproductions run through [shadow.py](</private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/data-array2-probes/r6/shadow.py>), using the requested staging compiler and fixed pluc:

```sh
TMPDIR="$R6" direnv exec "$WT" python3 "$R6/shadow.py"
```

Other requested checks passed:

- Round-5 SELECT shadow: byte-identical, ACCEPT on both. Full-width aliases now produce located CBL-62; whole positions retain baseline behavior.
- Round-3/4 scripts rerun; only the reported intended changes appeared.
- Matrix: **2,874 tests, zero failures/errors**. Staging expectation changes are justified; the REDEFINES pin implements the decided refusal.
- `search_test`, `inspect_all_test`, and LINKAGE OCCURS DYNAMIC ACCEPT on both compilers.
- `group-redefines-scalar` returns 8; `pattern-scalar-write` returns 9 on both. Their byte differences are generated-name changes consistent with earlier G1 initialization work (`a519e1ffe`).

Repository unchanged.