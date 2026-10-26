**REVISE.** The original corruption is caught, but the comparator now loses the distinction between an immediate failure and a successful function result.

Commands below use `R` for the worktree and `P` for the requested `r4` directory. Scratch executables were linked against the current `_build`.

1. **BLOCKING — observation replaces the original success/failure outcome.** [test_o3_optimizer_differential.ml:384](/Users/angerman/Projects/zw3rk/cabol-o3-beta2/test/backend/test_o3_optimizer_differential.ml:384)

   Generated seed **0** is:
   ```text
   (program 1.1.0
     (case (con (pair integer integer) (1, 2))
       (lam a (lam b
         [[(builtin divideInteger) (con integer 1)] (con integer 0)]))))
   ```
   It fails immediately. Replacing its optimized result with `(lam broken (error))` succeeds initially, but applying the probe fails. Both therefore classify as `Failure`.

   A scratch mutant making this replacement for failing O3 outputs **passes the entire default suite**:
   ```sh
   direnv exec "$R" env TMPDIR="$P" OUNIT_RUNNER=sequential timeout 120 "$P/oracle_mut_failure.exe"
   ```
   ```text
   seeds=200 start=0 divergences=0
   Ran: 4 tests
   OK
   CORRUPTED_FAILURES=160
   ```

   The reference evaluator reports initial **Failure versus Success(<closure>)**. Fixed pluc confirms seed 0 changes from **exit 6, Division by zero** to **exit 0, returned lambda**:
   ```sh
   direnv exec "$R" env TMPDIR="$P" timeout 120 python3 "$P/pluc_checks.py"
   ```
   Preserve the initial outcome and append subsequent observations instead of replacing it.

2. **NONBLOCKING — one fixed input leaves systematic value blind spots.** [test_o3_optimizer_differential.ml:379](/Users/angerman/Projects/zw3rk/cabol-o3-beta2/test/backend/test_o3_optimizer_differential.ml:379)

   Seed **63** returns identity. Corrupting its O3 body to constant **5** still passes:
   ```sh
   direnv exec "$R" env TMPDIR="$P" OUNIT_RUNNER=sequential timeout 120 "$P/oracle_mut5.exe"
   ```
   ```text
   seeds=200 start=0 divergences=0
   OK
   CORRUPTED_CLOSURES=1
   ```
   Both observations return 5, but applying **9**, an existing generator atom, returns **9 versus 5** in both evaluators. Varying probe inputs would improve coverage.

The requested positive checks passed:

- **Original `777` corruption:** `oracle_mut777.exe`, with the same invocation pattern, exits **1**: `divergences=1`, `optimizer divergences at seeds: 63`.
- **Additional higher-order corruptions:** the current comparator catches both `λx.λy.y → λx.λy.777` and `delay(λx.x) → delay(λx.777)`. `observations.exe "$P"` reports `equal=false`; fixed pluc confirms **5 versus 777**.
- **Probe consistency:** identical integer-incompatible builtin results fail alike. The forced `HeadList` control produces `Failure` on both sides. I found no spurious divergence in these controls.
- **Depth:** three steps cover current generated successful function results and the nested controls above. Four nested lambdas still compare as `<closure>` despite differing terminal values; this is a coverage limit beyond current generated shapes.
- **Precondition:** [totality.mli:12](/Users/angerman/Projects/zw3rk/cabol-o3-beta2/src/uplc/totality.mli:12) accurately states the existing typing assumption. The wrong-scrutinee probe remains `is_total=true` but fails in both evaluators; its Data-typed counterpart returns 7.

Unmodified default suite: **4 tests, 200 seeds, zero divergences**. Repository remained clean; no repository writes, project rebuild, complete dune test, or lake/Lean execution.