# CardaLog lane reconciliation — 2026-09-08

## Approved merge ranges

Use the exact reviewed lane commits, in this order:

1. H12 canonical Value/output walk: `79de5230df76b049e699f4a0d5d8141f73c76829..e72e47bfca5a35acb43c10563640fef010534938` (4 linear commits).
2. D123/CL04: `ce064c609ffcab72eb949fe325699fc7a475dede..49dba496687b60f2045d2a66247b0d2885e28ebf` (13 linear commits).
3. FC04 purpose honesty: `42a9951d2a28552aa3f29c59f1a879bb3532c06b..25ec652e7089abdeddf81286fca5a71dae1a8436` (3 linear commits).

Do not also cherry-pick or merge `e008bc516`. Its first-parent history contains patch-identical copies of all four H12 commits (`bd5220331..65def5599`) and all thirteen D123/CL04 commits (`85849c566..3d0751446`). Its second parent `59db2c49e` is already the merge base with current `master`. Replaying it would also pull a parallel OX-D03 history after OX-D03 was integrated separately.

Equivalently, if the integration lineage has already been selected, use `bd5220331..65def5599` and `85849c566..3d0751446`, and omit the reviewed original ranges. Do not mix the two lineages. All 17 commit pairs have equal stable patch IDs.

The purpose range is only `ad954d9de`, `f02e81b67`, `25ec652e7`. Do not merge the whole `25ec652e7` ancestry: its base already contains the integration lineage and cross-language/controller work.

## Dirty CPS/spans repair

Worktree: `/Users/angerman/Projects/zw3rk/cabol-cardalog-cps-spans-r1`

- Branch/head: `family/cardalog-cps-spans-r1` at `4a16249e8faebebd7338001fd68accc71359e7cb`.
- Preserved: exactly ten modified source files, 2,120 insertions and 907 deletions. No test file is dirty. `git diff --check` passes.
- Verdict: **FAIL / repair not complete. Do not commit this working tree.**

### Blocking findings

1. The rejected repeated-use defect remains. In each duplicated `Span_merge.locate_named`, `use_loc` consumes the occurrence queue and then forces every program parameter to `primary` before it can use the queued occurrence (`bounded_auth_cps.ml:129-139`; the same code is in all ten dirty files). Repeated `ctx` uses therefore still collapse to one coordinate.
2. The focused oracle accepts that collapse. `test_cps_spans.ml:402-409` explicitly expects one binder coordinate followed by the same `expected_coord` for every later occurrence. `assert_occurrence_queues` at lines 314-330 compares the post-rewrite program to the post-rewrite `use_locs`, so it does not compare either with the original parsed occurrence queue.
3. The parsed output-context narrowing route is now wired, but its test checks only that at least two `Ctx` mappings belong to an allowed set and that the script-context location is present. It does not require the distinct `tx(Ctx, Tx)` occurrence. This does not close the exact-occurrence part of the September 2 rejection.
4. Adding `module Span_merge` to `residual_sc_narrowing.ml` changes its inferred public interface because that unit has no `.mli`. The installed-interface gate detects the leak.
5. The full CardaLog test alias is red. It reports six failed assertions across five executables: FC01 anti-theater/source-map names; FC05 claim names; FC05 dispatch retained-branch names; two H11 installed-interface checks; and tooling CLI source-map count (`expected 108, got 140`). These are candidate regressions, not an accepted oracle update.

### Test evidence

- `nix develop -c bash -lc 'timeout 900 dune exec test/cardalog/test_cps_spans.exe'`: exit 0, 10/10.
- `nix develop -c bash -lc 'timeout 900 dune build @test/cardalog/runtest --force'`: exit 1 with the six failures above; timeout did not fire.
- Worktree status after tests is unchanged: the same ten modified source files only.

### Next bounded GLM repair WO

Preserve the ten-file working diff. Require a real source-occurrence oracle first. Compare each original `Fragment.to_source_map_locs.use_locs` queue with each final `TLocated(TVar ...)` sequence and decoded O0-O3 named mappings. Remove the program-parameter `primary` override, retain exact distinct `ctx` occurrences, make parsed residual narrowing require every expected occurrence, keep the installed interface byte-compatible (no public helper module), and restore the full CardaLog alias without changing existing tests to accept count/name drift.

