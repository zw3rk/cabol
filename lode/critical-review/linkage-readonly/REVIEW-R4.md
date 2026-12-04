verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Independent review round 4 (narrow) of family/linkage-readonly-20261024 (author round 5: 0efcf9b5d..ecc27d488, incl. the merge 88701ddf5 of 0b5a6ea7d); author: muse. Probes: scratchpad/takeover/codex/eq/linkage-probes/r4/ (probes.py, desugar.py, lsp.py, binders.py). Controller spot-check before this review: search_case_observe 24:28, vary_* and loop_order located, copy_collision variants 1:17 / 1:12.

Decision A (2026-10-25) says one diagnostic per clashing name; finding 3 below applies it to a program with two clashing names.

**REVISE — three BLOCKING findings at `ecc27d488`.**

1. **CBL-61 selects the wrong declaration across COPY files.** [transform_expr.ml:2798](/Users/angerman/Projects/zw3rk/cabol-linkage-ro/src/cps/transform_expr.ml:2798) compares physical line numbers from different files.

   Input `r4/copy_later.cabol` declares WS `N` at `9:3`, then includes LINKAGE `N` from `later.cpy:1:6`. `probes.py` reports:
   ```text
   copy_later.cabol:9:3: error: [CBL-61] N ...
   ```
   The later declaration is `later.cpy:1:6`. Both positions in the message are correct; the primary location is wrong. `copy_earlier.cabol` confirms the converse failure with a padded WS copybook. The “LINKAGE-first” regression incorrectly treats cross-file line numbers as declaration order.

2. **Desugaring still breaks identity-keyed write spans.** [desugar.ml:88](/Users/angerman/Projects/zw3rk/cabol-linkage-ro/src/cps/desugar.ml:88) rebuilds changed statements without transferring their span entry. [transform_expr.ml:2627](/Users/angerman/Projects/zw3rk/cabol-linkage-ro/src/cps/transform_expr.ml:2627) then falls back to the colliding location key.

   `r4/copy_vary_not.cabol` includes a VARYING copybook twice: first replacing `VARYING TARGET` with `VARYING WS-I`, then replacing `TARGET` with LINKAGE `N`. Its `UNTIL NOT (WS-I > 1)` triggers rebuilding. `desugar.py` produces:
   ```text
   copy_vary_not:    vary.cpy:1:21: error: [CBL-57] N ...
   single_vary_not:  vary.cpy:1:20: error: [CBL-57] N ...
   ```
   Removing the negation rewrite makes both report the correct `1:20`. Finding 5 therefore remains open.

3. **CBL-61 diagnoses only the first clashing name.** [transform_expr.ml:2804](/Users/angerman/Projects/zw3rk/cabol-linkage-ro/src/cps/transform_expr.ml:2804) raises immediately, contrary to decision A’s one diagnostic per clashing name.

   `r4/two_clashes.cabol` declares both `N` and `M` in both sections. `probes.py` reports only `N`; `lsp.py` returns one CBL-61 diagnostic for `N`, with none for `M`.

Reproduce using `W=/Users/angerman/Projects/zw3rk/cabol-linkage-ro` and `P` set to the supplied `linkage-probes/r4` directory:

```sh
direnv exec "$W" env TMPDIR="$P" PYTHONDONTWRITEBYTECODE=1 python3 "$P/probes.py"
direnv exec "$W" env TMPDIR="$P" PYTHONDONTWRITEBYTECODE=1 python3 "$P/desugar.py"
direnv exec "$W" env TMPDIR="$P" PYTHONDONTWRITEBYTECODE=1 python3 "$P/lsp.py"
```

Other targeted checks passed: nested groups/OCCURS/REDEFINES/case comparisons; FILLER and 88 exclusions; CBL-61 CLI/LSP parity; VARYING LSP ranges; reparsing without leakage; SEARCH/MAP binder writes with identical base/head UPLC and successful fixed-pluc evaluation. Level 66/RENAMES and LOCAL-STORAGE remain unsupported at both versions. The isolated Midnight gate passed, and the requested Midnight diff is empty. Decision B’s register/DEBT text matches the implementation. `make test-register-numbers` passed all 34 tests and found no duplicates.

Repository remains clean. No build, complete Dune test, lake, or Lean was run.