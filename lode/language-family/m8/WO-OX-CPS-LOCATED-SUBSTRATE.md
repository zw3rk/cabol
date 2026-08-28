# WORK ORDER — controller / add inert located CPS substrate

**Owner:** controller
**Planning base:** `527b1047`; re-pin before implementation
**ACL (write only):** `src/cps`, `src/backend`, `src/uplc`,
`src/batch_compile.ml`, controller-owned CABOL integration and source-map
tests/scripts, approved generated example/map artifacts, the installed-package
boundary test, and the root Makefile only when a focused target is required
**Dispatch state:** blocked on the installed-API decision below

## Required compatibility decision

Adding `TLocated` to the installed public `Cps_ast.term` variant is additive at
runtime but requires source changes in external exhaustive matches. Obtain
explicit approval for that installed-API change before implementation. Keep
the public `Cps_builder.span = Diagnostic.loc` and
`Backend_input.source_map_locs` types unchanged.

## Phase A goal

Add a semantically transparent location wrapper to CPS and make every
controller-owned CPS walker preserve or ignore it correctly. This first slice
must not wrap existing builder output, alter generated UPLC, derive source-map
tables, or change published map bytes.

## Acceptance

1. Start with red representation tests for exact location round-trip, nested
   nearest-location selection, raw unlocated terms, recursive semantic
   equality, and location-insensitive normal CPS printing.
2. Add `TLocated of Cabol_common.Ast.loc * term` plus small public helpers for
   construction, nearest location, stripping, and recursive semantic equality.
   A physical-term side table is forbidden.
3. Update every controller-owned validator, field analysis/resolution,
   purpose gate, printer, optimizer, substitution/inlining pass, backend
   walker, and UPLC lowering path. Handcrafted raw and located programs must
   produce the same semantic result and byte-identical O0/O1/O2/O3 UPLC.
4. Optimizer tests pin termination when only locations differ. Rebuilt nodes
   preserve the nearest enclosing location. Constant folding, array lowering,
   substitution, and continuation inlining preserve the required origin and
   use-site locations.
5. Add an external installed client compiled with exhaustive-match warnings as
   errors. It must match `TLocated`, call the installed helpers, and prove raw
   and located semantic equality. Record the external source-update boundary.
6. Keep every existing `Cps_builder` constructor on `ignore_span` in this
   commit. Keep all source-map outputs and empty/disabled map states byte-for-
   byte unchanged. Do not edit a frontend package.
7. Commit when the bounded gates pass.

```sh
timeout 1200 dune build @install
timeout 1200 dune build @test/cps/runtest --force
timeout 1200 dune build @test/backend/runtest --force
timeout 600 bash scripts/test/family/test_common_findlib_link.sh
timeout 1800 make test-golden-sourcemaps
timeout 1800 make test-example-sourcemaps
timeout 1800 make test-property
timeout 3600 make test-o3-correctness
timeout 3600 make test-opt-differential
git diff --check
```

## Phase B — coordinated integration branch

Do not merge Phase B to `master` alone. Prepare it on a controller-owned
integration branch after Phase A. Re-pin all four frontend worktrees to that
exact Phase B tip. Merge Phase B and the four reviewed lane patches in one
integration window, because a located builder can otherwise reach an
unmigrated frontend CPS walker.

1. Start with exact red tests for `Diagnostic.loc` to `Ast.loc` conversion.
   Flip normal `Cps_builder` constructors from `ignore_span` to `TLocated`.
2. Make BE-E010 use the nearest enclosing location as its primary span. Raw
   CPS keeps `primary=None`.
3. Derive the compatibility name/location snapshot from optimized located CPS,
   not the original input term. Preserve the public snapshot type.
4. Merge explicit and derived facts with the approved policy: explicit tables
   win per name; derived entries fill missing names only; never concatenate
   duplicate `use_locs` queues. `output_file` remains authoritative.
5. A derived entry qualifies only when its filename exactly matches a nonempty
   input `source_files.path`. `source_map_locs=None` with no qualifying source
   retains the empty skeleton. `emit_source_map=false` remains `None`.
6. Make the CABOL AST-to-CPS transform emit `TLocated` from real statement and
   expression locations before replacing `Transform_utils.fresh_var_locs`.
   Migrate that compatibility path to a snapshot derived from located CPS.
   Cover the public compiler, batch compiler, CLI, blueprint, and LSP compile
   helpers without changing their public types.
7. Add a repeated-name case where optimization removes an earlier occurrence.
   The retained occurrence must map to its own later source location at
   O0/O1/O2/O3. If occurrence ordering does not survive UPLC optimization,
   stop and extend provenance through UPLC; do not add another name-order
   heuristic.
8. Generate candidate map changes only after all four lanes pass. Stop for a
   separate exact map-byte review. Refresh tracked examples and goldens only
   after explicit approval of that reviewed diff.

Lane commits must not refresh published maps. Their example-map gate is
required green only when bytes remain unchanged. A failure caused solely by a
retained, reviewed candidate map change is reported to the controller with the
exact diff; it is not “fixed” in-lane. After all four code patches are reviewed,
the controller generates the combined candidates, obtains explicit approval,
refreshes the artifacts, and makes the final example-map gate green.

## Final integration gate

```sh
timeout 1200 dune build @install
timeout 1200 dune build @test/cps/runtest --force
timeout 1200 dune build @test/backend/runtest --force
timeout 600 bash scripts/test/family/test_common_findlib_link.sh
timeout 1800 make test-frontends
timeout 1800 make test-golden-sourcemaps
timeout 1800 make test-example-sourcemaps
timeout 1800 make compile-examples
timeout 1800 make test-property
timeout 3600 make test-o3-correctness
timeout 3600 make test-opt-differential
git diff --check
```

## Non-goals

- Wrapping normal builder output in Phase A
- Automatic source-map derivation or golden refresh in Phase A
- Frontend changes
- Public record/type replacement beyond the approved additive constructor
- Co-authored-by or generated attribution trailers
