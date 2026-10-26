verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Reviewed `6f058c6cb..971212205`; output baseline: round-1 `1d2a7b4ca` artifacts/compiler. All four original blocking probes are fixed. ONE RESOLUTION still fails for other programs.

Reproduce the findings through the real CLI:

```sh
W=/Users/angerman/Projects/zw3rk/cabol-linkage-ro
P=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/linkage-probes/r2
direnv exec "$W" python3 "$P/new_probes.py"
direnv exec "$W" python3 "$P/map_data_test.py"
```

Exact programs are linked below; [new-probes.log](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/linkage-probes/r2/new-probes.log) and [map-data-results.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/linkage-probes/r2/map-data-results.json) contain commands and complete outputs.

- **BLOCKING — INSPECT refuses WS writes.** [validator.ml:1195](/Users/angerman/Projects/zw3rk/cabol-linkage-ro/src/validation/validator.ml:1195) uses `check_name`, but [transform_validate.ml:1390](/Users/angerman/Projects/zw3rk/cabol-linkage-ro/src/cps/transform_validate.ml:1390) and [transform_validate.ml:1802](/Users/angerman/Projects/zw3rk/cabol-linkage-ro/src/cps/transform_validate.ml:1802) resolve the written counter/target through WS-only `lookup_var`. Exact probes: [inspect_ws_shadow.cabol](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/linkage-probes/r2/inspect_ws_shadow.cabol) and [inspect_replace_ws_shadow.cabol](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/linkage-probes/r2/inspect_replace_ws_shadow.cabol). The latter declares WS and LINKAGE `S`, then `INSPECT S REPLACING ALL "a" BY "b"`. Both compile at base and evaluate to unit. HEAD exits 1:

  ```text
  /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/linkage-probes/r2/inspect_replace_ws_shadow.cabol:20:12: error: [CBL-57] S is a LINKAGE item (read-only transaction input); MOVE it into a WORKING-STORAGE item and write that.
  ```

  TALLYING likewise falsely refuses WS `N` at 21:26.

- **BLOCKING — flow-local resolution is ignored.** [validator.ml:1102](/Users/angerman/Projects/zw3rk/cabol-linkage-ro/src/validation/validator.ml:1102) ignores overrides; [validator.ml:1115](/Users/angerman/Projects/zw3rk/cabol-linkage-ro/src/validation/validator.ml:1115) incorrectly requires a WS declaration for SEARCH/MAP binders. SEARCH installs an identity override at [transform.ml:2591](/Users/angerman/Projects/zw3rk/cabol-linkage-ro/src/cps/transform.ml:2591); MAP does so at [transform_perform.ml:825](/Users/angerman/Projects/zw3rk/cabol-linkage-ro/src/cps/transform_perform.ml:825), independently of WS. Exact [search_local_write.cabol](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/linkage-probes/r2/search_local_write.cabol) declares WS/LINKAGE `N`, then `SEARCH WS-ROW VARYING N WHEN N = 1 MOVE 7 TO N IF N = 7 ACCEPT ELSE REJECT END-IF END-SEARCH`. Base compiles and evaluates to unit, observing the local write. HEAD exits 1:

  ```text
  /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/linkage-probes/r2/search_local_write.cabol:22:28: error: [CBL-57] N is a LINKAGE item (read-only transaction input); MOVE it into a WORKING-STORAGE item and write that.
  ```

  [search_local.cabol](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/linkage-probes/r2/search_local.cabol) and [map_local_data.cabol](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/linkage-probes/r2/map_local_data.cabol) also falsely refuse the binders themselves. The MAP probe consumes a real LINKAGE Data map and evaluates successfully at base. [map_local_write_data.cabol](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/linkage-probes/r2/map_local_write_data.cabol) reproduces the body-write false refusal.

- **BLOCKING — no-op CORRESPONDING is refused.** [validator.ml:1151](/Users/angerman/Projects/zw3rk/cabol-linkage-ro/src/validation/validator.ml:1151) reports the destination group before checking matching leaves. [transform.ml:5058](/Users/angerman/Projects/zw3rk/cabol-linkage-ro/src/cps/transform.ml:5058) emits unit when no leaves match. Exact [corresponding_no_match.cabol](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/linkage-probes/r2/corresponding_no_match.cabol) moves WS group containing only `OTHER-N` to LINKAGE `INPUT-DATA`, containing only `N` and `S`. Base compiles and evaluates to unit; HEAD exits 1:

  ```text
  /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/linkage-probes/r2/corresponding_no_match.cabol:21:36: error: [CBL-57] INPUT-DATA is a LINKAGE item (read-only transaction input); MOVE it into a WORKING-STORAGE item and write that.
  ```

- **BLOCKING — explicit Midnight file exclusion fails.** [midnight_ir.ml:755](/Users/angerman/Projects/zw3rk/cabol-linkage-ro/src/midnight/midnight_ir.ml:755) and [midnight_ir.mli:774](/Users/angerman/Projects/zw3rk/cabol-linkage-ro/src/midnight/midnight_ir.mli:774) changed; the latter changes exported parameter types. Command `git diff --stat 1d2a7b4ca..HEAD -- src/midnight` reports:

  ```text
   src/midnight/midnight_ir.ml  | 292 ++++++++++++++++++++++++-------------------
   src/midnight/midnight_ir.mli |  20 +--
   2 files changed, 175 insertions(+), 137 deletions(-)
  ```

  The adaptations appear mechanical, and validation parity passes, but this does not satisfy the explicit no-Midnight-files requirement.

Checked independently:

- `direnv exec "$W" python3 "$P/run_review.py"`: reran all r1 sources. `false_shadow` and `false_corresponding` are byte-identical to base at `-O 1` and default, and all four outputs evaluate to unit. `missing_alias` refuses PART→N at 21:14; `missing_match` refuses M at 19:23. Location errors are 19:8, 20:12, 21:8. The rebuilt LSP helper gives distinct ranges `(18,8)–(18,9)`, `(19,12)–(19,13)`, `(20,8)–(20,9)`. Eighteen accepted r1 output comparisons match base.
- Inspected MOVE, arithmetic, COMPUTE, SET/88 parents, STRING/UNSTRING/INSPECT, CORRESPONDING, VARYING, SEARCH, MAP, CALL RETURNING and CONSTR binding paths, including qualification, case-sensitive REDEFINES chains, and flow overrides. The moved field resolver/REDEFINES algorithms are unchanged; sharing those helpers alone does not unify write resolution.
- Bounded `DUNE_CACHE=disabled dune build -j 1` passed. `direnv exec "$W" python3 "$P/run_checks.py"` passed: CBL-57 regressions 32+14, roundtrip 356, sharing 2, `make test-golden-uplc` 97/0 (18 skipped), `make test-example-sourcemaps` 83 pairs, `scripts/test_golden_sourcemaps.sh` 86/0. F7 selection: 5 passed. Existing location consumers retain statement spans; no source-map drift observed.
- `direnv exec "$W" python3 "$P/survey.py"`: 797 sources, CBL-57 only in the three own refusal fixtures; no example/corpus/family/docs hit. Thirteen independently selected examples at both optimization settings give 26 byte-identical UPLC and normalized-map comparisons to base. The example sweep gave 246 passes, six Midnight failures and one CU-132 timeout at 120 seconds. `direnv exec "$W" python3 "$P/retry_cu132.py"` passed at the Make target's 300-second bound: combined verdicts 247 passes / six Midnight failures.
- **NONBLOCKING — inventory correction:** the r1 list omitted two Midnight sources. All **27** tracked MIDNIGHT-ZKIR-V1 sources validate identically at base and HEAD, all Valid; see [inventory](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/linkage-probes/r2/midnight_sources_all.txt) and [HEAD verdicts](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/linkage-probes/r2/head-midnight-all.log). This establishes validation parity, not Midnight backend qualification.

No code edits, commits, stash/reset/checkout, complete Dune test, lake or Lean. Only this requested report was written in the repository.

