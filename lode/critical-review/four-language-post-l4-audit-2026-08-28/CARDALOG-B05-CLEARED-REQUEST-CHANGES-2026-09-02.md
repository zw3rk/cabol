Verdict: REQUEST CHANGES

Reviewed range:

- Base: `504370356ec33af49b12fdfc7c3de79270f61538`
- Head: `de3d4e07d026b4ef0c213acd535ec23e952da070`

## Findings

### HIGH — Repeated uses do not retain their exact occurrence spans

[bounded_auth_cps.ml:38](/Users/angerman/Projects/zw3rk/cabol-cardalog-cps-spans-r1/src/cardalog/bounded_auth_cps.ml:38) reduces locations to one entry per name. Program parameters receive one `primary` location at [line 51](/Users/angerman/Projects/zw3rk/cabol-cardalog-cps-spans-r1/src/cardalog/bounded_auth_cps.ml:51), and every `TVar` occurrence receives that same location at [line 75](/Users/angerman/Projects/zw3rk/cabol-cardalog-cps-spans-r1/src/cardalog/bounded_auth_cps.ml:75).

Additional live-site locations are nested around the entire program at [lines 96–100](/Users/angerman/Projects/zw3rk/cabol-cardalog-cps-spans-r1/src/cardalog/bounded_auth_cps.ml:96), after map derivation at [lines 185–198](/Users/angerman/Projects/zw3rk/cabol-cardalog-cps-spans-r1/src/cardalog/bounded_auth_cps.ml:185). They are not attached to the CPS term for the corresponding source occurrence.

The duplicated helper has the same behavior in all nine changed source units. FC05 dispatch makes the problem clearer: it assigns the dispatch location as primary at [fc05_dispatch_cps.ml:360](/Users/angerman/Projects/zw3rk/cabol-cardalog-cps-spans-r1/src/cardalog/fc05_dispatch_cps.ml:360), although its CPS body combines dispatch, claim, and cancel sources.

The test encodes this wrong result. [test_cps_spans.ml:271](/Users/angerman/Projects/zw3rk/cabol-cardalog-cps-spans-r1/test/cardalog/test_cps_spans.ml:271) expects one coordinate repeated for every later use at [lines 315–322](/Users/angerman/Projects/zw3rk/cabol-cardalog-cps-spans-r1/test/cardalog/test_cps_spans.ml:315). FC01, FC03, and FC05 each select one primary coordinate rather than the exact coordinates of individual uses. The FC05 dispatch test only checks that mappings use any allowed filename.

The GREEN commit also rewrote these exact-coordinate expectations after the RED commit. Therefore, the required exact repeated-use RED was not frozen before implementation.

This fails the central acceptance point: locations are present, but they do not represent exact live-site occurrences.

### HIGH — The parsed residual-narrowing route was omitted from migration and inventory

The public narrowing route with an output context still builds raw CPS directly from `Fragment.term` at [residual_sc_narrowing.ml:1733](/Users/angerman/Projects/zw3rk/cabol-cardalog-cps-spans-r1/src/cardalog/residual_sc_narrowing.ml:1733). It creates explicit locations at [line 1737](/Users/angerman/Projects/zw3rk/cabol-cardalog-cps-spans-r1/src/cardalog/residual_sc_narrowing.ml:1737) and enables the source map at [line 1764](/Users/angerman/Projects/zw3rk/cabol-cardalog-cps-spans-r1/src/cardalog/residual_sc_narrowing.ml:1764), but it never places those locations into CPS.

The route-inventory test covers only `Surface.compile` without an output context at [test_cps_spans.ml:702](/Users/angerman/Projects/zw3rk/cabol-cardalog-cps-spans-r1/test/cardalog/test_cps_spans.ml:702). That correctly verifies the source-free disabled case, but it does not exercise the parsed, output-context route.

This fails the required complete residual surface/narrowing inventory.

## Fixed handoff packet

- **ACL diff:** PASS. Fifteen files changed, all under `src/cardalog` or `test/cardalog`. No examples, goldens, controller files, or files outside the permitted ACL changed.
- **Public API:** PASS. The 26 installed `.mli` files have identical inventories and byte content between exact base and exact head.
- **Exact CMI comparison:** PASS. Both revisions install 43 CMIs. Inventories match and all 43 compare byte-for-byte equal.
- **Sealed helper boundary:** PASS. The helper is duplicated inside nine existing `.mli`-sealed units. No new wrapped unit, alias, installed source, helper CMI, library stanza, or public/private alias was added.
- **Focused span gate:** 9/9 passed. Its repeated-use oracle is invalid for the reason above.
- **O0/O1/O2/O3 and UPLC:** Pretty and compact UPLC remain byte-identical after stripping `TLocated`; all four optimization levels produce nonempty maps. The asserted repeated-use order is not the required per-occurrence order.
- **Output provenance:** Single-source provenance and declared-path checks pass. FC05 dispatch checks only membership in the three allowed paths, not exact occurrence provenance.
- **No fabricated `ctx` declaration:** PASS. `ctx` appears as a use-site name and not in `loc_map`.
- **Explicit/derived merge gate:** PASS for the tested isolated case: explicit entries win per name, derived entries fill missing names, and derived filename qualification is enforced.
- **RelCore/Facts walkers:** Existing frontend-owned walkers inspected in the changed units handle `TLocated` transparently. Sampled RelCore/Facts routes remain unlocated and map-disabled.
- **Bounded full CardaLog lane:** `make test-cardalog` passed in the candidate worktree; `make examples-cardalog` compiled all five CardaLog examples. A fresh-clone rerun reached the suite but encountered a `pluc` `posix_spawn` failure, so it did not provide a second stable all-green result.
- **Focused legacy gates:** FC01 7/7, FC05 claim 5/5, FC05 dispatch 6/6.
- **Golden maps:** With inherited exhaustive-match warnings demoted, exact base and head both passed 86/86. No golden files changed.
- **Example maps:** With the same warning demotion, exact base and head both passed all 83 tracked UPLC/map pairs.
- **Installed-client gates:** H11 head 3/3; H12 installed client 3/3; H12 real-value walk 7/7.
- **Portfolio gate:** Exact base and head both ran 27 cases with the same nine inherited failures. No candidate differential was found there.
- **Baseline comparison:** Normal fresh builds at both revisions are blocked by pre-existing non-exhaustive `TLocated` matches in other language lanes. Warning-demoted golden, example-map, install, and portfolio results match between base and head.
- **`dune build @install`:** PASS with inherited warning 8 demoted. The candidate cached worktree also passed the normal install build.
- **Commit hygiene:** Two commits, no attribution trailers.
- **`git diff --check`:** PASS.
- **Clean state:** PASS. HEAD is the exact requested candidate and `git status --porcelain` is empty.
- **Remaining blockers:** Implement genuine occurrence-level `TLocated` placement for repeated uses and live sites; add the parsed output-context residual-narrowing route to the migration and route inventory; freeze correct RED expectations before the replacement implementation.

This verdict applies only to `de3d4e07d026b4ef0c213acd535ec23e952da070`.
