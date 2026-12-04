**REVISE — one blocking correctness finding.** The four original R3 reproductions are fixed under R1/R2. The r6 suite passes on HEAD and has the reported six failures on L38R5.

1. **BLOCKING: CBL-75 uses the wrong read site for direct ADD/SUBTRACT operands.** [transform_expr.ml:5842](/Users/angerman/Projects/zw3rk/cabol-typecheck2/src/cps/transform_expr.ml:5842), called from [transform.ml:2397](/Users/angerman/Projects/zw3rk/cabol-typecheck2/src/cps/transform.ml:2397) and [transform.ml:2475](/Users/angerman/Projects/zw3rk/cabol-typecheck2/src/cps/transform.ml:2475).

   Under MINTING, with `WS-M PIC 9(4) VALUE 0`:

   ```cobol
   MOVE 1 TO CURRENT-POLICY-ID.
   ADD CURRENT-POLICY-ID TO WS-M.
   GOBACK RETURNING WS-M.
   ```

   At `-O 0`, `-O 1`, and default, BASE compiles and fixed pluc returns:

   ```text
   (program 1.1.0 (con integer 1))
   ```

   HEAD exits 1:

   ```text
   18:16: error: [CBL-75] arithmetic operand is a bytestring (CURRENT-POLICY-ID); ADD needs numbers
   ```

   Replacing ADD with `SUBTRACT CURRENT-POLICY-ID FROM WS-M` returns integer `-1` on BASE; HEAD refuses at **18:21**.

   These lowering paths read the written integer through `transform_operand`. The check unconditionally requests `Arith`, whose classifier answer assumes the write is ignored. The hook now agrees with the check, but both incorrectly report `Bytes`. This violates the successful-BASE invariant and definite-mismatch rule.

   Distinguish these raw operand reads from `AEBinary` reads when selecting the classifier site. Preserve the existing `COMPUTE … + …` behavior: that BASE control still faults with `Expected data constant`.

   Evidence: with `R` the worktree and `P` the supplied r4 scratch directory:

   ```sh
   direnv exec "$R" python3 "$P/site_regression.py"
   ```

   All six ADD/SUBTRACT assertions reproduce the results above.

2. **NONBLOCKING: CBL-74 documentation still describes call-level locations.** [USAGE.md:582](/Users/angerman/Projects/zw3rk/cabol-typecheck2/USAGE.md:582) says arguments lack spans and diagnostics use the call span. X5 now correctly uses argument spans; update that paragraph and its example column.

Validation completed:

- Explicit HEAD build passed; MD5 matches HEADL.
- `direnv exec "$R" python3 "$P/run_suites.py"`: **3,898 tests passed, zero failures/skips**; register checks: **34 passed**. Requested baseline environments were supplied.
- P1–P6: **18 exact message/span assertions** passed. Near misses: **42 identical UPLC/pluc comparisons**.
- Original R3 probes: **30 HEAD errors identical to BASE**. Fresh R1 precedence probes: **144 identical errors**.
- **138 write/value comparisons** found no additional successful-BASE refusal. Four additional LSP span probes passed.
- Scratch mutation of the arithmetic classifier site caused one expected r6 failure; exact restoration passed all ten cells.
- **120 tracked files × two settings: zero differences**. This sample used files ≤6 KB; the initial larger-file sample stopped on a 30-second BASE timeout for the forestry example.
- Requested Midnight/examples diffs are empty. Repository unchanged; `git diff -- src` is empty.

Backend-phase errors remain outside this review’s R1 scope.