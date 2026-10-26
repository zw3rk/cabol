**REVISE — two BLOCKING findings remain.**

1. **The seven-argument `chooseData` exception is too broad.** [optimize.ml:374](/Users/angerman/Projects/zw3rk/cabol-o3-beta2/src/uplc/optimize.ml:374), mirrored at [cse.ml:237](/Users/angerman/Projects/zw3rk/cabol-o3-beta2/src/uplc/cse.ml:237).

   It checks argument count, without requiring the six constant-returning lambdas described in its comment. Concrete input: [late_choose7.raw.uplc](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/beta2-probes/r2/late_choose7.raw.uplc). Its five branches are partially applied `divideInteger 1`; the seventh argument is zero. Every builtin argument is correctly typed. Applying the selected branch divides by zero.

   The compiler’s actual constant-lambda emission is safe under the documented assumption. This implementation accepts additional, unsafe shapes.

2. **Case totality overlooks implicit branch applications and invalid selection.** [optimize.ml:339](/Users/angerman/Projects/zw3rk/cabol-o3-beta2/src/uplc/optimize.ml:339), mirrored at [cse.ml:207](/Users/angerman/Projects/zw3rk/cabol-o3-beta2/src/uplc/cse.ml:207).

   Concrete, well-typed input: [late_case_list.raw.uplc](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/beta2-probes/r2/late_case_list.raw.uplc). A nonempty-list Case applies its variable branch to head and tail. That branch divides by the zero head. `is_total` checks only the variable value and misses this call; beta2 moves the failing Case into an unselected branch.

   Case on Data/String, invalid indices, and insufficient branches also incorrectly return `is_total=true`.

With `R` the worktree and `P` the designated `beta2-probes/r2` directory, reproduction commands are:

```sh
direnv exec "$R" env TMPDIR="$P" "$P/shapes.exe" "$P"
direnv exec "$R" env TMPDIR="$P" python3 "$P/pluc_probe.py"
```

Both evaluators give:

| Probe | O1 | O3, beta2 off | O3, beta2 on |
|---|---|---|---|
| `late_choose7` | division by zero | division by zero | `9` |
| `late_case_list` | division by zero | division by zero | `10` |
| `late_case_data` | invalid Case | invalid Case | `9` |

Fixed pluc exits **6 → 0**. All raw/O1/off/on witness ASTs pass structural validation with **zero errors**.

Other requested checks:

- **Round-1 division and Force witnesses are repaired:** both evaluators preserve the original failures with beta2 on/off; pluc exits **6/6**.
- Located/nested heads, excess applications, incorrect force counts, Delay heads, and fixpoint heads are conservatively classified. A redex-bound total helper is **not tracked** by `is_total`; later beta substitution can expose its lambda.
- The AST has no term-level `Constr`. Data constructor fields and `ConstrData` probes preserve field-evaluation failures.
- Optimize/CSE totality definitions are identical after helper renaming and comment removal. They agree, including on both defects. Sharing one definition would prevent drift.
- `fixture_compile.exe "$R" "$P"` reproduced all three old/new golden files byte for byte: each printed `old_exact=true new_exact=true`. `fixture_compare.py` found **zero result/failure-kind differences across 11/15/30 inputs**, respectively. Fixed pluc evaluated all 56; the reference evaluator reported unsupported signature verification on 12 paths.
- Existing regressions: **18/18**. Source-map coverage: **5/5**. Locked CABOL fixture: **115 → 52 names**, **10 → 10 spans**, **zero dead spans**; round-1/current enabled maps also retain identical span sets.

Repository remains clean. No project rebuilds or repository writes.