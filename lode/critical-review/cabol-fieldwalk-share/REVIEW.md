**REVISE — two blocking findings.**

1. **BLOCKING — grouping can change success into failure.**  
   [optimize.ml:2588](/Users/angerman/Projects/zw3rk/cabol-fieldwalk/src/uplc/optimize.ml:2588) represents free-variable slots using ordinary names, which can collide with literal prelude names. The collision-safety claim at line 2550 is false.

   Concrete input: name the forced `headList` prelude binding `Name("factor_free",0)`. With `p=headList`, `x=[7]`, `y=λh.1000`, evaluate:
   ```
   H(p x) + H(y p)
   H(z) = (z+1)*(z-2) + (z+3)*(z-4)
   ```
   Both occurrences normalize to the same key with one slot. Rewriting the second as the first makes `headList` receive a function.

   Reference evaluator: raw/factorfree `Success(1998056)`; factoring `Failure("headList: non-list arg")`. Fixed pluc: raw/factorfree exit **0**, integer **1998056**; factoring exit **6**, `Type mismatch: Expected list constant`.

   Use distinct key representations for parameter slots and literal prelude names; add this regression.

2. **BLOCKING — protected O1 fixtures were overwritten.**  
   [evaluate_range_test.uplc:1](/Users/angerman/Projects/zw3rk/cabol-fieldwalk/test/golden/sourcemaps/evaluate_range_test/evaluate_range_test.uplc:1) and [its map:6](/Users/angerman/Projects/zw3rk/cabol-fieldwalk/test/golden/sourcemaps/evaluate_range_test/evaluate_range_test.uplc.map:6) changed in `f209e2fab`, contrary to the explicit instruction and author report.

   Compiling their source with the existing head at `-O 1 --compact --source-map` gives:
   ```
   range .uplc old==O1 True head==O1 False
   old/head bytes 13191 4790
   range .uplc.map old==O1 True head==O1 False
   ```
   Restore both protected artifacts.

**NONBLOCKING — fee improvement is bounded by the approved loop policy.**  
[optimize.ml:2496](/Users/angerman/Projects/zw3rk/cabol-fieldwalk/src/uplc/optimize.ml:2496) prices 33 contacts per loop level. A new-group probe with 100 iterations returns the same integer in both evaluators but changes:

| Metric | Factorfree → factored |
|---|---:|
| Witness bytes | 249 → 165 |
| CPU | 499,540,282 → 509,188,282 |
| Memory | 1,338,902 → 1,399,202 |
| Fee | 124,227.4997 → 124,706.4305 |

That is **+478.9308 (+0.38553%)**. At 32 iterations, fee falls. Measured overhead is exactly `6*n+3` CEK steps: pricing is correct; the iteration bound is policy. The reported corpus gains do not establish universal non-rise.

The “self-recursive helper” passes the original recursion parameter explicitly; its binding is not recursively tied. Each call repeats the original walk. I found no separate semantic defect in the two analysis fixes, but they remain active under factorfree, so that gate does not guarantee globally identical base output.

Other checks passed: 84 factoring tests; differential 200 seeds, zero divergences; focused variable-sharing, shadowing, lazy-failure and Case probes; call locations 11/22 preserved; two corpus maps lost zero source lines; four other-language factorfree outputs matched actual base binaries; three sampled re-pins matched old bytes under factorfree.

Reproduction commands, with `R` the worktree and `P` the designated probe directory:
```sh
direnv exec "$R" python3 "$P/check_semantics.py"
direnv exec "$R" python3 "$P/pins_maps/check.py"
direnv exec "$R" python3 "$P/cost/measure12.py"
```

Limitation: no new-group CardaLog source witness was found among 109 accepted programs; the requested five-language witness coverage is incomplete. Repository remained unchanged; no builds or Lean runs.