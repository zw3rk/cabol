**REVISE — three blocking findings.** The five original R1 reproductions are fixed, but X1 and X4 remain incomplete.

Here, `R` is the worktree and `P` is the specified r2 probe directory. Findings 1–3 reproduce with:

```sh
direnv exec "$R" python3 "$P/decisive.py"
```

Each reproduces at `-O 0`, `-O 1`, and default.

1. **BLOCKING: SEARCH preserves a false kind proof.** [transform_expr.ml:3802](/Users/angerman/Projects/zw3rk/cabol-typecheck2/src/cps/transform_expr.ml:3802)

   With `WS-X PIC X(4)` and `T PIC 9(4) OCCURS 2 TIMES`:

   ```cobol
   MOVE FUNCTION APPEND-BYTESTRING("a", "b") TO WS-X.
   SEARCH T VARYING WS-X
       AT END CONTINUE
       WHEN TRUE CONTINUE
   END-SEARCH.
   GOBACK RETURNING FUNCTION ADD-INTEGER(WS-X, 1).
   ```

   BASE evaluates to `(con integer 2)`. HEAD reports `WS-X: Bytes` and refuses at **23:50**:

   ```text
   [CBL-74] ADD-INTEGER expects an integer; WS-X is alphanumeric (PIC X(4))
   ```

   A return-only twin evaluates to integer `1` on HEAD, proving the classifier is wrong. The collector walks SEARCH bodies but misses the index binding that survives through sequencing. Replacing `WS-X` with `CURRENT-SPENDING-UTXO` also yields BASE integer `2` versus HEAD’s false Utxo-based refusal. L38R3 has both defects.

2. **BLOCKING: PERFORM deferral includes later top-level statements.** [transform.ml:6739](/Users/angerman/Projects/zw3rk/cabol-typecheck2/src/cps/transform.ml:6739)

   Under SPENDING, with `WS-N PIC 9(4)`:

   ```cobol
   PERFORM VARYING WS-M FROM FUNCTION LENGTH-BYTESTRING(WS-N)
       BY 1 UNTIL WS-M > 2 CONTINUE END-PERFORM.
   COMPUTE WS-M = FUNCTION LENGTH-BYTESTRING(CURRENT-POLICY-ID).
   ```

   HEAD reports the **later** Minting-purpose error at **19:12**, suppressing the earlier CBL-74. Removing the second statement produces the expected CBL-74 at **17:65**. L38R3 reports that earlier refusal even with the second statement present.

   The wrapper encloses `transform_perform_stmt_with_rest`, including `rest_stmts`. This violates X4’s explicit top-level statement boundary.

3. **BLOCKING: deferred refusals are not raised in source order.** [transform_utils.ml:103](/Users/angerman/Projects/zw3rk/cabol-typecheck2/src/cps/transform_utils.ml:103)

   ```cobol
   COMPUTE WS-M = FUNCTION LENGTH-BYTESTRING(WS-N)
                + FUNCTION LENGTH-BYTESTRING(WS-M).
   ```

   In the single-line probe, HEAD reports the **right** argument at **17:89**, naming `WS-M`; X4 requires the first source mismatch, `WS-N` at **17:54**. The queue selects the first lowered refusal, and this binary constructor lowers the right side first. L38R3 also reports the right side.

**NONBLOCKING: X2’s runtime evidence claim is incorrect.** [reg_CBL38_r4_blockers.ml:255](/Users/angerman/Projects/zw3rk/cabol-typecheck2/test/reg_CBL38_r4_blockers.ml:255)

```cobol
MOVE 1 TO CURRENT-POLICY-ID.
IF CURRENT-POLICY-ID = 1 ACCEPT ELSE REJECT END-IF.
```

`direnv exec "$R" python3 "$P/policy.py"` shows HEAD, L37F, and MAIN all exit **6** in fixed pluc: `Type mismatch: Expected data constant`, at all three settings. BASE refuses CBL-67. The explicit X2 acceptance decision remains the review baseline, but the claimed successful L37F evaluation needs correction.

Validation completed:

- Explicit HEAD build passed; MD5 matches HEADL.
- All requested suites passed: **3,863 tests, zero failures/skips**. Register tests: **34 passed**.
- All 14 R4 cells fail on L38R3.
- P1–P6 messages/spans match at all three settings; **39 valid near-miss comparisons** have identical UPLC and pluc outcomes.
- Additional LSP probes confirm nested, qualified, and subscript-index argument ranges.
- Independent W1 Bytes-preservation mutation caused one expected suite failure; scratch source restored exactly.
- **120 tracked files × two settings: zero differences.** Requested Midnight/examples diffs are empty.
- Repository unchanged; `git diff -- src` is empty.