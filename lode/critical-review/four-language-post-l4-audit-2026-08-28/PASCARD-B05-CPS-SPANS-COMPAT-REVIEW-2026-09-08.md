# PasCard OX-B05 CPS-spans compatibility review — 2026-09-08

## Verdict

**FAIL / NOT IMPLEMENTED**

Reviewed worktree: `/Users/angerman/Projects/zw3rk/cabol-pascard-cps-spans-r1`  
Exact clean tip: `504370356ec33af49b12fdfc7c3de79270f61538`  
Branch: `family/pascard-cps-spans-r1`

The tip contains the approved Phase-A located-CPS substrate, but it contains no PasCard B05 frontend implementation or PasCard B05 test. It must not be merged as a completed PasCard lane result.

## Exact contents

The two relevant commits are:

```text
89ed8c6ddcb6b90bb8062dba123223a5f9cb45a6 test(cps): pin located CPS Phase A contract
504370356ec33af49b12fdfc7c3de79270f61538 feat(cps): add transparent located term substrate
```

The GREEN `504370356` has the same stable patch ID as controller-side `37a3edbe47aea870638a82acffce218679749fc7`. Apply one form only.

The branch includes unrelated controller/CardaLog history before those commits. Do not merge the whole branch for PasCard B05 or for the Phase-A prerequisite.

## PasCard implementation and repeat-use evidence

There is no lane delta from the shared PasCard base `ce064c609` to this tip:

```text
git diff --exit-code ce064c609..504370356 -- \
  src/pascard test/pascard examples/pascard
# exit 0
```

The exact Git tree identities are unchanged across base and tip:

```text
src/pascard      8ac1d0674f98ddfd81aa202c0b307b2fd031df05
test/pascard     64c8aedbd09c60e273a3acbacc8d5e23a4a1ad48
examples/pascard c37c42ec66826830b07f724b55290cb0df66c082
```

`git grep TLocated 504370356 -- src/pascard test/pascard` returns no result. There is no `test/pascard/*cps*span*` file. The branch therefore provides none of the required PasCard proof for:

- repeated occurrences of one source name retaining distinct ordered use locations;
- exact line/column provenance after O0/O1/O2/O3;
- PasCard public-route output-file and source-file provenance;
- explicit-versus-derived map differentials;
- the public PasCard route inventory required by OX-B05.

Existing PasCard map tests exercise explicit fragment/site tables. They do not prove that PasCard source occurrences enter `TLocated` CPS or that repeated uses retain their individual source coordinates.

## What the Phase-A test proves

The exact command passed:

```text
nix develop -c timeout 600 \
  dune exec --no-print-directory test/cps/test_located_cps.exe -- -runner sequential
PASS: 13/13
```

It proves the substrate contract: `TLocated` representation, stripping and semantic equality, use/origin preservation during substitution, location preservation through folding/array lowering/continuation inlining/fixpoints, and byte/semantic identity at O0/O1/O2/O3. It explicitly proves that `Cps_builder` remains unlocated in Phase A. It is prerequisite evidence, not PasCard B05 closure.

## Source API evidence

All PasCard source, tests, examples, and installed-surface declarations are unchanged because their exact Git trees are unchanged. Thus the branch introduces no PasCard public AST field, constructor, function, module, or compilation-unit change.

The substrate intentionally changes the global CPS source API:

- `Cps_ast.term` adds `TLocated of Cabol_common.Ast.loc * term`;
- `Cps_ast` adds `located`, `nearest_loc`, `strip_locations`, and `semantic_equal`;
- the exhaustive global CPS walkers are updated;
- `Cps_builder` remains source-compatible and explicitly unlocated in Phase A.

Raw downstream CMIs can change because `Cps_ast.term` changed. That dependency CRC change is not evidence of a PasCard source-API change. Any future PasCard B05 result must still compare the installed PasCard interfaces and exact compilation-unit inventory after rebasing onto the final integration line.

## Compatibility with route consolidation and parse repair

The Phase-A commits and the route candidate share base `ce064c609`.

- Phase A changes `src/cps`, `src/backend`, `src/uplc`, and global tests.
- Route consolidation `ce064c609..f5a74b7df` changes only `src/pascard`, `test/pascard`, and `examples/pascard`.
- The active parse repair is also restricted to those PasCard paths.

There is no direct path overlap. The controller integration tip inspected during this review also had no changes from `ce064c609` on the exact Phase-A paths, so the two Phase-A patches are mechanically composable there. The full integrated tests remain mandatory.

The existing PasCard B05 WO is not compatible with the retired product surface. It requires a repeated-use V1 public-map test and inventories `smoke` as a product route. Route consolidation moves V1/`Parse`/`Smoke` and related implementations to a test-only legacy library and replaces `smoke.ml` with `product_compile.ml`. That WO must be rewritten before FE dispatch.

The parse repair may also refactor route selection and CLI-private parse access. A PasCard B05 implementation should therefore start after the reviewed parse repair, so it instruments the final current route owner once.

## Safe prerequisite and conflict plan

1. Replay Phase-A RED `89ed8c6dd` on the controller integration line.
2. Replay either GREEN `504370356` or patch-equivalent `37a3edbe4`, once.
3. Run the Phase-A focused test and the affected backend/CPS tests.
4. Integrate the approved PasCard source prerequisites and PC03, then the exact route-consolidation range.
5. Integrate the reviewed public-parse repair and controller family-census migration.
6. Recreate or rebase the PasCard B05 task worktree from that combined tip. Do not reuse the current branch as a completed lane result.
7. Rewrite B05 acceptance around the supported current syntax families: canonical v2 and Menhir script-record through the shared product route owner. Keep programmatic/source-free routes unlocated or map-disabled.
8. Require real repeated-use source cases with distinct coordinates, exact ordered use queues at O0/O1/O2/O3, byte-stable UPLC, exact input/output provenance, and an exhaustive current-route inventory.
9. Preserve the route-retirement public/private CMI inventory and the final parse/check/compile ownership. Do not touch test-only retired parsers to manufacture product evidence.
10. Compare exact installed/source APIs and run `make test-pascard`, examples, golden maps, and example maps under wall timeouts before review.

## Result block

```text
LANE: PasCard OX-B05
VERDICT: FAIL / NOT IMPLEMENTED
TIP: 504370356ec33af49b12fdfc7c3de79270f61538
PHASE_A_TEST: PASS 13/13
PASCARD_FE_DELTA: NONE
REPEAT_USE_PROVENANCE: ABSENT
PASCARD_SOURCE_API_DELTA: NONE (exact tree identity)
SUBSTRATE_SOURCE_API: additive TLocated contract
PREREQUISITE_RANGE: 89ed8c6dd then 504370356 (or patch-equivalent 37a3edbe4 once)
CONFLICT_PLAN: integrate substrate + route + parse, then recreate/rebase and re-dispatch rewritten current-route B05 WO
PUSHES: NONE
```
