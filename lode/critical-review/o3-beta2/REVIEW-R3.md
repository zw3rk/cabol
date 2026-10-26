**REVISE — the optimizer repairs pass, but the new differential test has a blocking value-comparison gap.** I found no additional miscompile on well-typed inputs.

1. **BLOCKING — different function results compare equal.** [test_o3_optimizer_differential.ml:364](/Users/angerman/Projects/zw3rk/cabol-o3-beta2/test/backend/test_o3_optimizer_differential.ml:364) maps every closure to `"<closure>"`, every builtin value to `"<builtin>"`, and every delay to `"<delay>"`.

   Generated **seed 63** is:
   ```text
   [(lam d (force d)) (delay (lam x x))]
   ```
   In a scratch copy, I changed O3’s final closure body to `777`. The entire default suite still passed:
   ```text
   seeds=200 start=0 divergences=0
   Ran: 3 tests
   OK
   CORRUPTED_CLOSURES=1
   ```
   Applying the original and corrupted results to `5` returns **5 versus 777**, in both evaluators. Likewise, the comparator equates `delay 1` with `delay error`.

   Reproduction, with `R` the worktree and `P` the requested `beta2-probes/r3` directory:
   ```sh
   cd "$P"
   direnv exec "$R" env TMPDIR="$P" OUNIT_RUNNER=sequential ./oracle_mut.exe
   direnv exec "$R" env TMPDIR="$P" ./oracle.exe "$P"
   ```
   Require ground results, or apply/force generated higher-order results before comparing them.

2. **NONBLOCKING — totality still requires well-typed builtin arguments.** [totality.ml:170](/Users/angerman/Projects/zw3rk/cabol-o3-beta2/src/uplc/totality.ml:170) accepts seven-argument `chooseData` with an integer scrutinee and five constant-returning lambda branches. Placing this expression in an unused argument gives:
   ```text
   is_total=true
   raw: chooseData: non-Data scrutinee
   O1 / O3-off / O3-on: Success(9)
   ```
   Fixed pluc confirms **exit 6 → 0**. Reproduce with `table.exe "$P"` and its emitted `choose7_wrong_scrut.*.uplc`. This is the documented pre-existing typing assumption; the new interface should state that precondition.

Other requested checks passed:

- Relinked `shapes.exe` and ran `pluc_probe.py`: **late_choose7, late_case_list, late_case_data** retain their original failures on raw/O1/O3-off/O3-on in both evaluators; pluc exits **6 throughout**.
- **416 Case probes**, including all requested kinds, branch counts, index bounds, constant branches, and shorter/longer lambda chains: evaluator success/failure results agree; **all 82 classified total succeed**. Longer lambda chains safely return closures; insufficient chains are rejected conservatively.
- The default differential passes **200 seeds in 1.08 seconds**. It exercises dead branches, unused arguments, and strict controls. With fixed seeds removed, scratch mutations produce **2 divergences** for broad chooseData totality, **69** for old Case totality, and **49** for variable-headed applications. Thus it detects the earlier bug classes independently of fixed witnesses.
- Recompiled **fc01-cabol-ref** and **fc05-adabasic-port** at O3: both outputs are **byte-identical to round 3**.

Repository remained clean. No project rebuild, lake/Lean, or repository writes.