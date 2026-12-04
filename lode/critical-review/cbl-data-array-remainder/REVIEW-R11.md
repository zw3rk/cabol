**ACCEPT — 51746b908.** No BLOCKING or NONBLOCKING findings.

- [test/reg_CBL62_operand_matrix.ml:218](/Users/angerman/Projects/zw3rk/cabol-data-array2/test/reg_CBL62_operand_matrix.ml:218): every evaluation uses guarded `eval_uplc`. It is the sole caller of `eval_uplc_raw`; `eval_inv` delegates. No other `pluc` evaluation call exists.
- Copied `guard_checks.py` rerun: parity control exits **0**; malformed parity and invariant cases exit **1**, both reporting `pluc setup failure (status 2)`; all **10 focused cells pass**.
- Fresh HEAD snapshot build succeeded. Full sequential matrix with HEAD-built executables, the supplied baseline, and fixed `pluc`: **3,243 tests, OK**, 96.14 seconds. No existing cell relied on an accepted setup failure.

Repository unchanged.