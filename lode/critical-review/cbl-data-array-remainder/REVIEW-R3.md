**REVISE — seven blocking findings.** The original round-2 examples now pass their intended checks, but broader probes expose remaining gaps.

Below, `W` is the supplied worktree and `P` the supplied probe directory ending in `/r3`. Evidence scripts ran with:

```sh
TMPDIR="$P" direnv exec "$W" python3 "$P/<script>.py"
```

All evaluations used the specified absolute `pluc`.

1. **BLOCKING — ambiguous WS qualification still classifies a different declaration from the read.** [transform_expr.ml:406](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform_expr.ml:406) selects the first direct subordinate, while the generated qualified binding can be shadowed by a later nested declaration.

   ```cobol
   01 G.
   05 X PIC 9 VALUE 8.
   05 T OCCURS 3 TIMES.
   10 X PIC 9 VALUE 7.
   ...
   IF X OF G = 7 ACCEPT ELSE REJECT END-IF.
   ```

   `edges.py`, `qualified-ambiguous-missed`: both compile; base evaluates **0**, HEAD **6**, `Type mismatch: Expected integer constant`. The reverse arrangement, `qualified-ambiguous-false-positive`, wrongly refuses the scalar binding with CBL-62.

2. **BLOCKING — bare-name classification ignores REDEFINES precedence.** [transform_expr.ml:353](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform_expr.ml:353) does not mirror `transform_identifier`, which consults `ctx.redefines` first.

   ```cobol
   01 BASE-N PIC 9 VALUE 8.
   01 X REDEFINES BASE-N PIC 9.
   01 G OCCURS 3 TIMES.
   05 X PIC 9 VALUE 7.
   ...
   IF X = 8 ACCEPT ELSE REJECT END-IF.
   ```

   `edges.py`, `redefines-read-scalar`: base compile/evaluation **0/0**; HEAD compile **1**, incorrectly reporting `X ... (G OCCURS 3)`.

3. **BLOCKING — exploded LINKAGE roots lose their enclosing OCCURS classification.** [transform_expr.ml:462](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform_expr.ml:462) walks only the exploded root’s children.

   With `10 INPUT-DATA OCCURS 3 TIMES.` containing scalar `15 X PIC 9 VALUE 7.`, both `MOVE X TO N` and `MOVE X OF INPUT-DATA TO N` escape CBL-62.

   `linkage_root.py`: both versions compile and evaluate **6**, `unConstrData ... expected Constr, got non-tagged data`. Fully qualifying through `SCRIPT-INFO OF SCRIPT-CONTEXT` produces CBL-62 at HEAD. Equivalent references receive inconsistent checks.

4. **BLOCKING — KData does not mean whole-list parameter.** [type_checker.ml:593](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/validation/type_checker.ml:593) correctly extracts KData positions from the builtin table, but [transform_expr.ml:1729](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform_expr.ml:1729) exempts all of them.

   For LINKAGE `D USAGE DATA OCCURS 3 TIMES`:

   ```cobol
   COMPUTE N = FUNCTION UN-I-DATA(D).
   ```

   `edges.py`, `data-element-un-i`: HEAD compiles, then evaluates **6**:

   ```text
   unIData((List [I 7, I 7, I 7])) failed: expected I (integer)
   ```

   `UN-I-DATA(D(1))` evaluates **0**; whole-list `NULL-LIST(D)` also remains valid. Moreover, `FUNCTION VALUE-OF-MINT-ASSET(D, "")` accepts while equivalent `CALL ... USING D ""` reports CBL-62. The FUNCTION exemption is too broad; this asymmetry violates the element-reference decision.

5. **BLOCKING — the statement audit misses VALIDATE element reads.** [transform_validate.ml:375](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform_validate.ml:375), also signature reads at line 187, calls `transform_identifier` without checking.

   Using `G OCCURS 3` containing `X VALUE 7`:

   ```cobol
   VALIDATE TIME-RANGE IS AFTER X.
   ACCEPT.
   ```

   `missed_real.py`, `validate-time-after-real`, with a valid closed transaction interval `[100,200]`: both compile; base evaluates **0**, HEAD **6**, `Expected integer constant`. BEFORE and SIGNATURE probes likewise change **0 → 6**. ASSERT paths through `lift_identifier_to_data` at line 776 also compile unchecked table operands.

6. **BLOCKING — dynamic CALL swallows CBL-62 or bypasses it.** [transform.ml:4793](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform.ml:4793) catches transform errors and substitutes runtime error terms; its target read at line 4788 is unchecked.

   With scalar `F VALUE "sha256"` and table subordinate bytestring `X`:

   ```cobol
   CALL F USING X RETURNING B.
   ACCEPT.
   ```

   `missed.py`, `dynamic-call-using`: both compile; base evaluates **0**, HEAD **6**, `Encountered error term`. Placing `F` itself under OCCURS and calling `F USING "AB"` also compiles and changes **0 → 6**, `Expected bytestring constant`.

7. **BLOCKING — reference locations remain incomplete.** Five audited rows—FUNCTION arguments, CALL USING, DISPLAY, GOBACK and INSPECT needle—retain statement locations. See [transform_expr.ml:1729](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform_expr.ml:1729), [transform.ml:2444](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform.ml:2444), and [transform_validate.ml:1412](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform_validate.ml:1412).

   `edges.py`, for example:

   ```cobol
   COMPUTE N = FUNCTION ADD-INTEGER(
       X, 1).
   ```

   X is at **25:11**, but all five continuation probes report **24:7**. `lsp_edges.py` confirms ranges start at zero-based **23:7**, rather than **24:11**. CONTAINS, MATCHING and CORRESPONDING also fail. Ordinary EVALUATE points at the WHEN literal: **26:12**, while X is **25:11**, due to [transform_evaluate.ml:80](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform_evaluate.ml:80).

The reused `review.py`, `extra.py`, `lists.py`, `last.py`, `lsp.py` and `finish2.py` confirm the original accumulator, qualification, whole-list FUNCTION, SET/88/VARYING and multiline-IF examples are fixed. Whole-list positives retain identical UPLC. The wording fix is complete.

`suites.py`: **50/50 CBL-62, 10/10 remainder, 3/3 LSP parity**. Rule-order probes produce exactly one CBL-57 or CBL-61 as appropriate; Midnight retains its existing refusal without CBL-62.

I checked the saved **1,616-row** survey manifests, rather than rerunning the full survey. They match the report. Fresh Fortuna compilations are byte-identical at both settings; fresh CU-229 hashes reproduce `884537c5… → 63a166c2…`. Its seven-column probe still improves evaluation **6 → 0**.

Repository remains clean at `654933b50`. No rebuild, complete dune test, Lake or Lean run.