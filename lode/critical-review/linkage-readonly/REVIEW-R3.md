verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Independent review round 3 of family/linkage-readonly-20261024 (971212205..63d4acb60, incl. the staging merge 594b2c694); author: muse. Probes: scratchpad/takeover/codex/eq/linkage-probes/r3/ (resolution.py, ws_observe.py, locations.py, followup.py, option_controls.py).

User decisions after this review (2026-10-25, Q/A tool): finding 1 -> a name declared in both WORKING-STORAGE and LINKAGE is a located compile error (new rule CBL-61); finding 2 -> STRING/UNSTRING POINTER and UNSTRING TALLYING IN targets are writes, refused on a LINKAGE item (DEBT: the lowering ignores these clauses).

**REVISE — five blocking findings.** Reviewed HEAD `63d4acb60`; reused the controller’s prior results.

Reproduce the new probes:

```sh
W=/Users/angerman/Projects/zw3rk/cabol-linkage-ro
P=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/linkage-probes/r3
export TMPDIR="$P"
for s in resolution ws_observe locations followup option_controls; do
  direnv exec "$W" python3 "$P/$s.py"
done
```

1. **BLOCKING — observable WS writes are falsely refused.** [transform_expr.ml:2649](/Users/angerman/Projects/zw3rk/cabol-linkage-ro/src/cps/transform_expr.ml:2649) ignores the live local resolution and rejects every LINKAGE-denoting spelling.

   Concrete input: `ws_direct_move_7.cabal` declares WS/LINKAGE `N`, executes `MOVE FUNCTION I-DATA(7) TO N`, then reads the **WS binding** through `INSPECT WS-ROW TALLYING WS-I FOR ALL N`. The array contains three sevens. `ws_observe.py`: base accepts with unit; changing the written value to six rejects with evaluator exit 6. Head refuses at `24:31: error: [CBL-57] N...`. COMPUTE reproduces this at `24:12`. `resolution.py` additionally demonstrates observable MOVE/ADD/COMPUTE writes through loop locals: base accepts all three; no-write controls reject; head refuses all three. The “shadowed write is invisible” claim is false.

2. **BLOCKING — operands that lowering never writes are refused.** [transform.ml:2426](/Users/angerman/Projects/zw3rk/cabol-linkage-ro/src/cps/transform.ml:2426) and [transform.ml:2466](/Users/angerman/Projects/zw3rk/cabol-linkage-ro/src/cps/transform.ml:2466) check ignored STRING/UNSTRING POINTER and UNSTRING TALLYING operands.

   Input: `STRING WS-S DELIMITED BY SIZE INTO WS-T WITH POINTER N END-STRING`. `resolution.py`: base compiles and evaluates to unit; head exits 1 with CBL-57 at `24:57`. Both UNSTRING variants reproduce it. `option_controls.py` confirms removing these options produces **byte-identical UPLC** at base, and that head accepts those identical programs. This violates “exactly the writes the lowering performs.”

3. **BLOCKING — binder exemption permits LINKAGE writes.** [transform_expr.ml:2538](/Users/angerman/Projects/zw3rk/cabol-linkage-ro/src/cps/transform_expr.ml:2538) folds case, while the lowering’s override lookup at [transform_expr.ml:457](/Users/angerman/Projects/zw3rk/cabol-linkage-ro/src/cps/transform_expr.ml:457) uses exact spelling.

   `followup.py`, `search_case_observe.cabol`: `SEARCH WS-ROW VARYING n WHEN n = 1 MOVE 7 TO N ...`. There is no WS `N`. Head compiles successfully; evaluation accepts when the subsequent read still finds LINKAGE `N = 6`. The same `MOVE 7 TO N` outside SEARCH correctly gets CBL-57. Lowercase binder `n` incorrectly exempts uppercase LINKAGE target `N`.

4. **BLOCKING — VARYING diagnostics can be unlocated.** [transform.ml:4864](/Users/angerman/Projects/zw3rk/cabol-linkage-ro/src/cps/transform.ml:4864) bypasses `transform_stmt` and its location scope.

   `vary_followed.cabol`: a LINKAGE `PERFORM VARYING N ... END-PERFORM` followed by `ACCEPT`. `followup.py`: compile/run/blueprint/batch all print `:0:0: error: [CBL-57] N...`. The rebuilt LSP helper emits range line **−1**. Removing the following statement restores `23:20`; nesting it in IF instead reports the enclosing IF span.

5. **BLOCKING — COPY/REPLACING produces colliding span keys.** [transform_expr.ml:2581](/Users/angerman/Projects/zw3rk/cabol-linkage-ro/src/cps/transform_expr.ml:2581) selects the first structurally equal statement location.

   `write.cpy` contains `COMPUTE TARGETS = 7.` Include it first replacing TARGETS with `WS-I`, then with `WS-I N`. `locations.py`: the second inclusion reports `write.cpy:1:4`; including that second expansion alone correctly reports `1:17`. The carrier probe confirms identical statement keys but different operand lists.

**NONBLOCKING:** [cabol.md:2093](/Users/angerman/Projects/zw3rk/cabol-linkage-ro/lode/language-family/corpus-translation-2026-09-17/sections/cabol.md:2093) still claims SEARCH/MAP binders are refused, contrary to the implementation.

Other checks passed: all **21 artifacts match** regenerated output after source-map `file` normalization; both carriers reset across failed parses; physical-identity function lookup remains intact; case 114 passes with unwrap count 2 for the WS-copy pattern. Midnight diff is empty and activation explicitly requires Cardano. Error order is consistent across CLI routes and LSP.

Repository remains clean. Used the fixed pluc; no complete Dune test, lake, or Lean.