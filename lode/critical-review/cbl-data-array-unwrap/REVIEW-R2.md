verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Independent review round 2 of family/cbl-data-array-unwrap-20261024 (e70645811..62882e903); author: muse. Probes: scratchpad/takeover/codex/eq/data-array-probes/r2/ (extra.py, reject-fault.py) and r1/ (special.py, last.py).

**REVISE.** No regression in a base-working program was found.

Commands below use `R` for the supplied worktree and `P` for the supplied r2 probe directory.

- **BLOCKING — [transform_expr.ml:1392](/Users/angerman/Projects/zw3rk/cabol-data-array/src/cps/transform_expr.ml:1392): missing PIC does not follow `prepare_native_args`.** `None -> raw` also catches valid arrays declared `USAGE INTEGER`. For example:

  ```cobol
  01 WS-TAG USAGE INTEGER OCCURS 2 TIMES VALUE 3.
  ```

  `CONSTR-DATA(WS-TAG(1), LK-FIELDS)` with empty fields still exits **6**, `Type mismatch: Expected integer constant`, at O1 and default. An analogous `USAGE INTEGER` flag array fails in `COUNT-SIGNATURES-IN`. Yet `EQ-INTEGER(WS-TAG(1), 3)` exits **0**, because `prepare_native_args` applies its integer fallback. PIC-less LINKAGE Data arrays show the same inconsistency.

  Evidence: `direnv exec "$R" python3 "$P/extra.py"`. Separate array detection from PIC lookup and preserve the existing integer fallback. This is also an unrecorded exception to the register/DEBT closure.

- **NONBLOCKING — [reg_CBL_data_array_builtin_args.ml:199](/Users/angerman/Projects/zw3rk/cabol-data-array/test/reg_CBL_data_array_builtin_args.ml:199): rejection checks still accept other builtin faults.** Real `divideInteger(1, 0)` returns **6**, `Evaluation error: Division by zero`, and satisfies both assertions.

  Evidence: `direnv exec "$R" python3 "$P/reject-fault.py"` prints `check_reject would pass: True`. Require the positive `Encountered error term` marker.

The remaining checks passed:

- `special.py` and `last.py` confirm the original fixes and corrected manual-unwrap example at both levels. All five added scenarios fail with the reused round-1 compiler and succeed after the fix.
- Asset-key/minimum probes passed **68/68** new-side evaluations. Raw Data handles PIC X, PIC 9, LINKAGE, qualified and group elements correctly; passing scalar/literal controls remain byte-identical.
- The inventory omits fused FUNCTION/MOVE lowering in `transform.ml:1578`; that path uses the existing Data lift and passed unchanged.
- The bounded external build succeeded; the sequential focused suite passed **14/14**.
- The saved **768-program** survey has exactly four changed programs. Fresh O1/default compilations match both saved rounds. CU-132 freshly succeeds on both sides with identical output. The full survey was inspected, not rerun.

Repository status remains clean.