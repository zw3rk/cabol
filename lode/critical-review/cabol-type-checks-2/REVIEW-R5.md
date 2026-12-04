**REVISE — one blocking regression.** R4’s ADD/SUBTRACT defect and documentation finding are fixed.

**BLOCKING: a later write makes an earlier valid bare COMPUTE refuse.** [transform.ml:2552](/Users/angerman/Projects/zw3rk/cabol-typecheck2/src/cps/transform.ml:2552), using [transform_expr.ml:5833](/Users/angerman/Projects/zw3rk/cabol-typecheck2/src/cps/transform_expr.ml:5833).

Under MINTING, with `WS-M PIC 9(4) VALUE 0`:

```cobol
COMPUTE WS-M = CURRENT-POLICY-ID.
MOVE 1 TO CURRENT-POLICY-ID.
GOBACK RETURNING WS-M.
```

At `-O 0`, `-O 1`, and default, BASE and L38R6 compile; fixed pluc exits **0**:

```text
(program 1.1.0 (con bytestring #00))
```

HEAD exits **1**; the supplied probe reports:

```text
17:27: error: [CBL-75] arithmetic operand is a bytestring (CURRENT-POLICY-ID); COMPUTE needs numbers
```

`lane38_builtin_dropped` records writes across the whole program. It does not establish that a write reaches this read. The same regression occurs with a false conditional write or a write in an unused paragraph. The bare-copy gate therefore violates the successful-BASE invariant. Preserve these valid copies; a global dropped-proof flag cannot justify this refusal.

Evidence, with `R` the worktree and `P` the supplied **r5** scratch directory:

```sh
direnv exec "$R" python3 "$P/regression_r5.py"
```

All nine counterexample assertions reproduce. Its six ADD/SUBTRACT controls confirm BASE-identical HEAD UPLC and integer results `1`/`-1`.

Validation completed:

- Explicit HEAD build passed; MD5 matches HEADL. `direnv exec "$R" python3 "$P/run_suites.py"`: **3,914 tests passed, zero failures/skips**; register checks: **34 passed**.
- P1–P6: **18 exact message/span assertions**. Near misses: **42 identical UPLC/pluc comparisons**.
- Original R1–R3 probes remain fixed under current decisions. **144 fresh precedence checks**, **48 arithmetic-context checks**, **21 source-order assertions**, and **four LSP argument-range checks** passed.
- **138 write/value comparisons** found no additional W1 defect. Scratch W1 mutation caused five expected failures; exact restoration passed all 15 cells. R7 passes all 16 cells; L38R6 fails the reported seven.
- **120 tracked small files × two settings: zero differences**. Requested Midnight/examples diffs are empty.

Repository unchanged; `git diff -- src` is empty.