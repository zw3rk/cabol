**REVISE — five blocking findings.** The seven original round-3 reproductions now behave as decided, but the resolution seam still has gaps.

Below, `P` is the supplied probe directory ending in `r4`, and `W` is the worktree. Evidence scripts ran with:

```sh
TMPDIR="$P" direnv exec "$W" python3 "$P/<script>.py"
```

`base` means staging `cda7ce6c5`; evaluations used the specified absolute pluc.

1. **BLOCKING — group REDEFINES still classifies the shadowed table.** [transform_expr.ml:609](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform_expr.ml:609) falls back to ordinary name lookup for a group-REDEFINES subordinate, losing the resolved alias.

   ```cobol
   01 BASE-N PIC 9 VALUE 8.
   01 REC REDEFINES BASE-N.
   05 X PIC 9.
   01 G OCCURS 3 TIMES.
   05 X PIC 9 VALUE 7.
   ...
   IF X = 8 ACCEPT ELSE REJECT END-IF.
   ```

   `extras.py`, `group-redefines-scalar`: base compile/evaluation **0/0**; HEAD compile **1**, wrongly reporting `[CBL-62] X ... (G OCCURS 3)`.

2. **BLOCKING — qualifier-dropping reads classify a different declaration.** [transform_expr.ml:834](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform_expr.ml:834) checks the qualified operand, but [transform.ml:6032](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform.ml:6032) reads the bare name.

   ```cobol
   15 G.
   20 X USAGE DATA OCCURS 3 TIMES.
   15 H.
   20 X USAGE DATA.
   ...
   EVALUATE MATCHING X OF H
   WHEN CONSTR 0 () ACCEPT
   WHEN OTHER REJECT END-EVALUATE.
   ```

   `extras.py`, `qualified-matching-table`: HEAD compiles **0**, then evaluates **6**, `unConstrData((List [I 7, I 7, I 7])) failed`; CBL-62 is bypassed. Reversing the scalar/table declarations falsely refuses a base **0/0** program. Qualified VALIDATE TIME/SIGNATURE probes also demonstrate false refusals. The matrix’s qualified expectations preserve this disagreement.

3. **BLOCKING — pattern-bound scalars are mistaken for declared tables.** [transform.ml:6095](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform.ml:6095) binds the pattern variable without recording that binding in the classification context.

   With WS `G OCCURS 3` containing numeric `X`, and scalar LINKAGE `D` containing `Constr 0 [I 8]`:

   ```cobol
   EVALUATE MATCHING D
   WHEN CONSTR 0 (X)
     IF X = 8 ACCEPT ELSE REJECT END-IF
   WHEN OTHER REJECT END-EVALUATE.
   ```

   `values.py`, `pattern-scalar-shadow`: base **0/0**; HEAD compile **1**, CBL-62. Writing the bound `X` also falsely refuses. The [matrix binder pin](/Users/angerman/Projects/zw3rk/cabol-data-array2/test/reg_CBL62_operand_matrix.ml:3045) never reads `X` and permits matching evaluator failures.

4. **BLOCKING — an exploded OCCURS root bypasses element checking.** [transform_expr.ml:522](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform_expr.ml:522) exempts every empty-path LINKAGE resolution, irrespective of the operand position.

   ```cobol
   10 INPUT-DATA OCCURS 3 TIMES.
   15 X PIC 9 VALUE 7.
   ...
   COMPUTE N = FUNCTION ADD-INTEGER(INPUT-DATA, 1).
   ```

   `root_and_dynamic.py`, `root-compute`: HEAD compile/evaluation **0/6**, `unIData((List ...)) failed: expected I`. The condition and MATCHING variants also escape CBL-62. The genuine whole-list `NULL-LIST(INPUT-DATA)` remains **0/0**.

5. **BLOCKING — OCCURS DYNAMIC is omitted from classification.** [transform_expr.ml:424](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform_expr.ml:424) checks `occurs` but ignores `occurs_dynamic`.

   LINKAGE `D USAGE DATA OCCURS DYNAMIC`, followed by `FUNCTION UN-I-DATA(D)`, compiles and evaluates **6**: `unIData((List [I 7])) failed`. WS `X PIC X OCCURS DYNAMIC` used as a STRING target reports **CBL-63**, bypassing the required CBL-62 precedence. Evidence: `dynamic.py`.

Verification otherwise passed:

- Original five reviewer scripts rerun; eight original LSP ranges cover their operands.
- Matrix **930/930**, CBL-62 **62/62**, remainder **10/10**, lane 31 **47/47**. The matrix misses the cases above.
- Approved static-table Data-any positives retain identical UPLC. Specific-shape and signer refusals have FUNCTION/CALL parity.
- STRING/UNSTRING precedence and 13 LSP probes pass. Numeric/element runtime rejections are byte-identical to staging.
- Inspected both 1,616-row survey manifests. Fresh Fortuna and CU-229 compilations at both settings reproduce unchanged Fortuna bytes and CU-229-only differences; CU-229’s default compilation succeeds beyond the survey timeout. I did not rerun the full survey.

Repository remains clean at `7a453c0b1`. No rebuild, complete dune test, Lake, or Lean run.