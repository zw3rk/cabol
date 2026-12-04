# CardaLog B05 manager handoff — 2026-09-08

## Verdict

**FAIL / preserved partial, not mergeable.** Do not commit or cherry-pick this worktree. No GLM retry remains authorized.

- Worktree: `/Users/angerman/Projects/zw3rk/cabol-cardalog-cps-spans-r1`
- Branch: `family/cardalog-cps-spans-r1`
- HEAD: `4a16249e8faebebd7338001fd68accc71359e7cb` (unchanged; no repair commit)
- ACL status: all dirty paths are inside `src/cardalog` or `test/cardalog`.

## Preserved states

The original ten-source-file patch is exact and excludes later GLM work:

- `/private/tmp/cabol-completion-20260908/cardalog/pre-dispatch/working.diff`
- SHA-256: `4eac0443f23afac1126a56a98879d94144b2f1fd97de51ca3d7eaca7d22369e4`

The final tracked patch includes the original source patch, R2's partial source delta, and R1's five Dune lines:

- `/private/tmp/cabol-completion-20260908/cardalog/final-state/working-tracked.diff`
- SHA-256: `8a926717c03b8c1e9518d0b21591ab2c5e6b893eaccb141a98f2c4bdf7c90f81`

The untracked temporary probe is preserved separately:

- `/private/tmp/cabol-completion-20260908/cardalog/final-state/probe_tmp.ml`
- SHA-256: `2b2fc7093aa3f0451dee2ccec8c270699d4e8efee8f2334d8f4354c8815c0a00`

R2's late source-only delta relative to the original dirty source state is reconstructed at:

- `/private/tmp/cabol-completion-20260908/cardalog/final-state/r2-late-source.delta` (610 lines; the same edit is repeated in ten files)

Status and all hashes are in `/private/tmp/cabol-completion-20260908/cardalog/final-state/`.

## Dispatch evidence

- R1 reached ZCode but the outer process lifecycle sent SIGTERM after about 20 minutes: exit `143`. The GLM log is zero bytes. It left only `test/cardalog/probe_tmp.ml` and five `test/cardalog/dune` lines.
- R2 used the required isolated cwd and a `900s` process-group bound. It ended at the limit with exit `124`; the GLM log is zero bytes. It made no commit.
- R2 wrote a late partial edit to all ten source copies at 06:48:43. It removed unconditional parameter-to-`primary` selection and replaced last-occurrence reuse with destructive queue pop. Preserve it for review, but it is incomplete.

Work orders and logs:

- `WO-CARDALOG-CPS-SPANS-REPAIR-R1.md`
- `WO-CARDALOG-CPS-SPANS-REPAIR-R2.md`
- `glm-r1-attempt2/cardalog-cps-spans-repair-r1.log`
- `glm-r2/cardalog-cps-spans-repair-r2.log`

## Review findings

1. The occurrence algorithm remains wrong. In every copy, `use_loc` calls `next_occurrence name` before it checks whether `current` already supplies a qualified `TLocated` context. A nested located node therefore consumes an unused parsed occurrence and records the enclosing coordinate. Queue state and CPS traversal are no longer aligned.
2. All ten `module Span_merge = struct` copies remain. No single source-sealed helper or preprocessing injection exists.
3. `residual_sc_narrowing.ml` still exports the local helper through its inferred interface. Both exact H11 API checks fail its interface digest.
4. `test/cardalog/probe_tmp.ml` explicitly says it is temporary. It was not converted into a non-vacuous regression and must not ship.
5. `assert_occurrence_queues` in `test_cps_spans.ml` derives `expected` from the already-rewritten final program, then compares final source-map locations to it. It does not preserve or test the original parsed occurrence queue.
6. `assert_repeated_use_maps` constructs the expected list by repeating one `expected_coord`. It approves coordinate collapse instead of requiring distinct source occurrences.
7. The parsed narrowing test requires valid source points but is not exhaustive: it accepts two or more points and checks only that `script` is present. The approved repair must require the exact distinct declaration, `script(Ctx, ...)`, and `tx(Ctx, Tx)` points through O0–O3.
8. The FC03 exact live-site set is incomplete after the partial repair: `fc03_live.clog:8:46-8:66` is missing.

## Test evidence on the final partial state

- `git diff --check`: exit `0`.
- `nix develop -c bash -lc 'timeout 600 dune exec test/cardalog/test_cps_spans.exe'`: exit `1`; 10 tried, 2 failures:
  - FC03 expected six source sites but got five; missing `fc03_live.clog:8:46-8:66`.
  - parsed narrowing emitted an invalid `Ctx` point at source-map coordinate `7:0`.
- `nix develop -c bash -lc 'timeout 900 dune build @test/cardalog/runtest --force'`: exit `1`; eight assertions failed across six executables:
  - `test_ox_h11_installed_client`: two inferred-interface/API digest failures for `residual_sc_narrowing.ml`.
  - `test_cps_spans`: the two failures above.
  - `test_fc01_live`: one use-site-name/source-map assertion.
  - `test_fc05_claim_live`: one use-site-name/source-map assertion.
  - `test_fc05_dispatch_live`: one frozen Claim use-site-name assertion.
  - `test_tooling_cli`: frozen FC01 map counts expected `108`, observed `140`.
- The exact API gate ran as part of the full alias and failed. Examples and install were not run after the confirmed full/API failures.

Logs:

- `/private/tmp/cabol-completion-20260908/cardalog/final-review/test-cps-spans.log`
- `/private/tmp/cabol-completion-20260908/cardalog/final-review/test-cardalog-runtest.log`
- `/private/tmp/cabol-completion-20260908/cardalog/final-review/glm-review-prep.md`

The post-R2 diagnostic probe exits `0` as a diagnostic and still proves incorrect coordinates:

- bounded-auth `ctx`: both final use entries remain at `13.23`; all decoded entries remain at `12:23`.
- FC05 dispatch `ctx`: final uses are now distinct (`2.0`, `10.0`), but decoded mappings remain ordered as `9:0`, `1:0`, `9:0`.
- narrowing `Ctx`: eight decoded entries include wrong or repeated points `7:0`, `6:0`, and `4:0`; they do not equal the explicit declaration/script/tx occurrence set.

Evidence: `/private/tmp/cabol-completion-20260908/cardalog/final-review/probe-post-r2-summary.log`.

## Remaining bounded obligations

1. Preserve original parsed `Fragment.to_source_map_locs.use_locs` before any rewrite and compare it with exhaustive final `TLocated` uses and decoded O0/O1/O2/O3 mappings.
2. Consume an occurrence only when assigning it to the matching unlocated variable use. Never consume it merely because a parent node supplies `current`. Never reuse the final entry after exhaustion.
3. Keep binder/declaration coordinates separate from use occurrences. Require exact distinct `Ctx` locations for declaration, `script`, and `tx` in parsed narrowing.
4. Replace all ten copies with one source-sealed injected helper. Add no installed source, public/private CMI, library alias, or inferred API delta.
5. Remove or convert the temporary probe; keep positive and negative regression assertions through shipped routes.
6. Resolve old frozen expectations without guessing. In particular, `test_tooling_cli.ml:373` fixes map counts at `108` while exact occurrences currently produce `140`; FC01/FC05 assertions at lines 639, 756, and 851 also reject the current occurrence-expanded tables. Report the precise semantic conflict before changing any expectation.
7. Re-run focused spans, full CardaLog, examples, install, exact API/CMI, and source-map gates before any commit.

## Merge boundary

There is no B05 merge range. Controller must not copy this partial work into integration.

The earlier approved canonical ranges and duplicate avoidance remain in `/private/tmp/cardalog-lane-reconciliation-2026-09-08.md`. Do not cherry-pick `e008bc516`; it contains patch-identical duplicate H12/D123 commits. The source prerequisite chain is `736d8ea29 -> 0cf1078c4 -> a524f1492 -> c18be8143`; the controller has already reconciled it independently.
