**REVISE — five blocking findings remain.** The original R1/R2 reproducers are fixed; the restored twins, hook assertions, and isolated group-leaf value re-pins check out.

- **BLOCKING — group-REDEFINES leaves still borrow another declaration’s mapping.** [transform_expr.ml:4420](/Users/angerman/Projects/zw3rk/cabol-ambig/src/cps/transform_expr.ml:4420) looks up the leaf by name. With `G.N` overlaying `RAW-G=12` and `H.N` overlaying `RAW-H=34`, `GOBACK RETURNING N OF H` returns **1**, expected **3**. Worse, `SET H-SET TO TRUE` changes **RAW-G from 12 to 72**. BASE2/L39R4 return 0 and leave RAW-G unchanged. Inputs: `alias-wrong-value.cabol`, `alias-wrong-set-value.cabol`.

- **BLOCKING — MOVE CORRESPONDING writes the old binding.** [transform.ml:7206](/Users/angerman/Projects/zw3rk/cabol-ambig/src/cps/transform.ml:7206). For `G.A.N=1`, `H.B.N=2`, executing `MOVE CORRESPONDING G TO H` then returning `N OF B OF H` yields **2 on HEAD**, **1 on L39R4** (BASE2: 2). The write targets `H_q_N`; the new read uses `H_q_B_q_N`. Input: `corr-deep-value.cabol`.

- **BLOCKING — loop accumulators lose SET writes to duplicated parents.** [transform_expr.ml:9897](/Users/angerman/Projects/zw3rk/cabol-ambig/src/cps/transform_expr.ml:9897) writes the declaration binding, while [transform_perform.ml:420](/Users/angerman/Projects/zw3rk/cabol-ambig/src/cps/transform_perform.ml:420) threads the bare parent name. With `G.A.N=0`, unique `FIRST-READY VALUE 1`, and `G.B.N=2`, a finite loop containing `SET FIRST-READY TO TRUE` leaves `N OF A` at **0**. BASE2 returns 1; L39R4 returns 2. Both UNTIL and VARYING reproduce it; direct SET works. Inputs: `loop-parent-value-{until,varying}.cabol`.

- **BLOCKING — classifier storage keys still collide.** [transform_expr.ml:4034](/Users/angerman/Projects/zw3rk/cabol-ambig/src/cps/transform_expr.ml:4034) keys by immediate parent/name. With `G.A.N PIC 9(3) VALUE 42` and `H.A.N PIC X(3) VALUE "ABC"`, STRING of `N OF A OF G` reports hook **Unknown** and faults: **`Type mismatch: Expected bytestring constant`**. Renaming H’s A to B produces hook **Int** and the correct `"042"` output. Inputs: `key-collision-True.cabol`, `key-control.cabol`.

- **BLOCKING — E2 misses multi-level LINKAGE conversions.** [transform.ml:2093](/Users/angerman/Projects/zw3rk/cabol-ambig/src/cps/transform.ml:2093) and [transform.ml:4590](/Users/angerman/Projects/zw3rk/cabol-ambig/src/cps/transform.ml:4590) exclude `OpQualifiedMulti` before the new dispatch runs. With LINKAGE `H.N X(3)` and `G.N S9(3)=-5`, MOVE from `N OF G OF INPUT-DATA` faults **`Expected integer constant`**. The SHA256 CALL counterpart faults **`Expected bytestring constant`**. Single-qualifier twins succeed. These faults also exist on BASE2/L39R4; the required E2 coverage remains incomplete.

Evidence is in the specified r3 scratch directory (`S`); `WT` is the review worktree:

```sh
TMPDIR="$S" direnv exec "$WT" python3 "$S/qual_regressions.py"
```

All findings reproduce at **`-O 1` and default**, using the fixed pluc.

Verification: explicit HEAD CLI build passed, MD5 `95ac967bc8e94403fc6722847d41b454`. All **31 requested suites passed: 4,346 tests, zero skips**, after correcting scratch fixture paths. Register checks passed. Seventeen sampled programs were byte-identical to BASE2 at both levels. CLI/LSP message and range probes passed. The scratch mutation caused five failures and was restored exactly. Protected-path diffs, `git diff -- src`, and checkout status are empty.