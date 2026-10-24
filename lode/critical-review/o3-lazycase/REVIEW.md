verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Independent review round 1 of family/o3-bool-case-delay-elision (bf9a70981..cc50323ab); author: muse. Probes: scratchpad/takeover/codex/eq/lazycase-probes/r1/ (repins/check_stale_siblings.py, semantics/idempotence.*).

**REVISE.** No semantic counterexample found. One blocking re-pin issue and one nonblocking optimization issue.

1. **BLOCKING — Ten fixture siblings contain changes beyond lazycase.**  
   See [test_copy_suppressing.pretty.uplc:9](/Users/angerman/Projects/zw3rk/cabol-lazycase/test/golden/sourcemaps/test_copy_suppressing/test_copy_suppressing.pretty.uplc:9). Affected non-`.golden` pairs are:
   
   - `test_copy_suppressing`: compact and pretty UPLC/maps.
   - `multisig_simple`: compact and pretty UPLC/maps.
   - `evaluate_range_test`: pretty UPLC/map.

   Compiling the adjacent `.cabol` inputs with lazycase **disabled** still changes tokens, factoring/PV11 structure, and map mappings versus base. For example, copy compact is **6,750 bytes at base → 6,806 disabled → 5,990 enabled/current**. Copy pretty introduces pair/list cases even when disabled. Separate these stale-fixture refreshes from this optimization.

   Reproducer, with `R` the worktree and `P` the supplied probe directory:
   ```sh
   direnv exec "$R" env TMPDIR="$P" python3 "$P/repins/check_stale_siblings.py"
   ```
   All five UPLC candidates report disabled `fresh_equals_base=False`, `same_tokens_as_base=False`, and `map_equals_base=False`; enabled outputs/maps match current.

2. **NONBLOCKING — The standalone pass is not idempotent.**  
   [optimize.ml:1459](/Users/angerman/Projects/zw3rk/cabol-lazycase/src/uplc/optimize.ml:1459) uses an environment inferred from the original beta argument (`x`, line 1278), rather than rewritten `x'`. In [this concrete input](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/lazycase-probes/r1/semantics/idempotence.before.uplc), rewriting the argument exposes Bool information needed by the body. A second call removes another site.
   
   Running `probe.exe` prints `idempotence=false`. Fixed pluc returns integer **1** throughout; first versus second pass costs are **160,100/1,100 → 128,100/900 CPU/memory**.

Validation passed: **28/28** direct probes and **26/26** O3 paired comparisons, including one-branch True’s identical case-out-of-bounds failure, dormant errors/divergence, aliases, shadowing, locations, and non-Bool refusals. Additional factoring/CSE probes preserved values and reduced fees.

Focused suites passed **19/19, 79/79, 41/41, 8/8, 2/2**. Disabling lazycase makes the O3 positive fail at `O3: shape is gone`. Three corpus programs agree across reference tracing, `attribute.py`, `reuse.py`, and fixed pluc: `d_cpu=0 d_mem=0 outcome_match=True`.

O1 range UPLC/map equal base bytes. Other sampled pins passed. Repository unchanged; full corpus judging remains with the controller.