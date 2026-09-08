# CardaLog R2 occurrence repair — ready for independent rereview

Candidate tip: `8638ba043bf22c2f48de33bede0ec01b97c9214f`.
Base: `3acfec7727f6ba821c959d8e251d206cc88b24f3`.
Worktree: `/Users/angerman/Projects/zw3rk/cabol-cardalog-astra-completion-20260908`.
Branch: `family/cardalog-astra-completion-20260908`.

The bounded repair is committed and the worktree is clean. The exact public review counterexamples now retain tx coordinates `(4,51)` and `(3,89)`; the original layout retains `(1,11), (3,7), (5,3)`. This is an implementation checkpoint, not independent approval or programme completion.

## Repair

The already parsed `Syntax.program` now passes privately from both mapped entry points (`Surface.compile` and public tooling) into the existing domain-local output context. A private record retains the actual first-argument span for the declaration, script, transaction and redeemer syntax roles. It does not search source text or classify CPS variables by their names or enclosing lines.

Narrowing passes these spans to the fragment constructors that project the corresponding root. Script decoding and datum walks use the parsed script argument; membership and validity walks use the transaction argument; redeemer projection uses its own argument. Existing implicit mint/authority operations retain their script root. Inner fragments keep their own sites when outer fragments wrap them. Stable fragment names and all operation/bounds arguments remain unchanged.

The whole-program `narrowing_origins` retrofit is removed. There is no occurrence queue or post-construction use reassignment. The separate existing FC03 helper is unchanged and is no longer called by narrowing. Declaration fallback remains in `loc_map`; backend use tables stay empty so generated uses take their locations from nodes. Raw program callers retain the old line-only, unmapped path.

No public signatures, `.mli`, production/test module inventory, frozen assertion, published map, golden, profile, example or shared/controller source changed. All four original origin test bodies are byte-identical to the base. No old dirty partial was accessed or modified. No provider dispatch, reviewer spawn, push, Wave 6 or PREP_CEK work occurred.

## Paired commits and tests

- RED `4e4b4b00a2b183a16897480a0b5ae952b85f8a0d` — adds paired original/same-line public and O0–O3 origin tests plus raw compatibility. Seven cases run: exactly the two new map cases fail on missing transaction ownership; the original four and new raw case pass.
- GREEN `8638ba043bf22c2f48de33bede0ec01b97c9214f` — privately retains parsed spans and assigns them during projection construction. All seven cases pass.

The new map tests retain the complete ordered sequence of emitted Ctx mappings, including repeated reads. Moving the tx occurrence must preserve UPLC bytes and every sibling's ownership at each optimization level. They also validate generated-map positions against the exact pretty text, exact source/output identity and repeat artifact equality. Raw parse/compile and source-free Surface.compile must agree and omit the map for all three layouts.

A separate small CLI replay uses the three original review source files read-only and writes new evidence under `astra-cardalog-r2-probes/`. All three compile and repeat with exit 0. Each map contains eight Ctx mappings with the required coordinates. Pretty and compact UPLC are byte-identical to the corresponding pre-repair review artifacts. All five output artifacts (pretty, compact, map, fingerprint, blueprint) are byte-identical across each repeated compilation. This is byte/occurrence evidence, not refreshed publication evidence.

## Exact commands and exits

All commands ran in the candidate worktree using inherited Nix tools. No Nix/environment changes were made. `timeout` resolves to `/nix/store/d72z8b7fvvcin2p84x7h5s0abkggplzc-coreutils-9.7/bin/timeout`; `dune` resolves to `/nix/store/yvyyzsqcbf74aw1bmrmbq4ls1nhsdhg3-dune-3.18.2/bin/dune`.

1. `timeout --kill-after=5s 300 dune build -j 1 test/cardalog/test_b05_origins.exe` — RED build exit 0; GREEN rebuild exit 0. Logs `astra-cardalog-r2-red-build.log`, `astra-cardalog-r2-green-build.log`.
2. `OUNIT_RUNNER=sequential timeout --kill-after=5s 300 _build/default/test/cardalog/test_b05_origins.exe` — RED exit 1, 7 cases/2 failures; GREEN exit 0, 7/7 (2.32s). Logs `astra-cardalog-r2-red.log`, `astra-cardalog-r2-green.log`.
3. `timeout --kill-after=5s 300 dune build -j 1 test/cardalog/test_ox_h11_installed_client.exe test/cardalog/test_ox_h12_installed_client.exe` — exit 0. Log `astra-cardalog-r2-api-build.log`.
4. `OUNIT_RUNNER=sequential timeout --kill-after=5s 300 _build/default/test/cardalog/test_ox_h11_installed_client.exe` — exit 0, 2/2 (5.10s). Log `astra-cardalog-r2-api-h11.log`. Exact installed CMI/interface inventories, inferred-interface guards and client checks pass.
5. `OUNIT_RUNNER=sequential timeout --kill-after=5s 300 _build/default/test/cardalog/test_ox_h12_installed_client.exe` — exit 0, 3/3 (3.77s). Log `astra-cardalog-r2-api-h12.log`.
6. `timeout --kill-after=5s 300 dune build -j 1 src/cardalog/cardalog_main.exe` — exit 0. Log `astra-cardalog-r2-cli-build.log`.
7. `timeout --kill-after=5s 120 python3 /private/tmp/cabol-completion-20260908/astra-cardalog-r2-probes/probe.py` — exit 0, six successful CLI compilations, each child bounded at 25s. Exact child argv, cwd, ordered original/generated coordinates and artifact hashes are in `astra-cardalog-r2-probes/results.json`; log `astra-cardalog-r2-probes/probe.log`.
8. `git diff --check` — exit 0. `git status --short` — exit 0, empty. A separate read-only Python check verifies the ACL, unchanged original test bodies and absence of `.mli`/inventory edits.

H11/H12 used existing installed symlinks pointing at the rebuilt candidate files. No fresh `@install` or complete CardaLog gate ran. All build/test commands were serialized, used `-j 1` for Dune builds and sequential OUnit, and completed within the bound. No build/test process launched by this lane remains running.

## Remaining controller gates and dependency

The controller test-slot file `/private/tmp/cabol-completion-20260908/cardalog-r2-test-slot` is absent at checkpoint. AdaBasic owns the heavyweight slot. Do not interpret focused/API success as a passing complete install or CardaLog gate.

This candidate still contains the known outside-ACL `src/adabasic/basic_ir.ml:1086–1113` `replace_success_halt` match without `Cps_ast.TLocated`; the source was confirmed read-only. The earlier full-install warning-8 failure is documented in the preserved handoff. R2 deliberately did not rerun that blocked full build or alter AdaBasic. Controller must compose its reviewed adaptation.

Next: controller-scheduled independent rereview of the exact two-commit range, then scheduled full install and complete CardaLog/examples gates on the reviewed composed head. The smallest full-alias command after composition and slot grant is `OUNIT_RUNNER=sequential timeout --kill-after=5s 300 dune build -j 1 @test/cardalog/runtest --force`; install is `timeout --kill-after=5s 300 dune build -j 1 @install`. Controller owns the complete `make test-cardalog`/examples gate scheduling and any later protected artifact review. No map/profile golden refresh or qualification is claimed.

## Checkpoint and diff

Started 2026-09-08 01:56:40 UTC; repair/test checkpoint 02:06:18 UTC, before the 02:26:40 UTC (1800s) hard bound. No implementation diff or build/test session remains pending.

Exact five-file diff:

- `src/cardalog/cardalog_public_private.ml`
- `src/cardalog/cardalog_tooling.ml`
- `src/cardalog/residual_sc_narrowing.ml`
- `src/cardalog/surface.ml`
- `test/cardalog/test_b05_origins.ml`

Saved patch: `astra-cardalog-r2-repair.patch`, SHA-256 `66fadbf63a3f046f61152a5cf6622954e998b92bb31b25c35ad7b206ae83184c`.
Structured state: `astra-cardalog-r2-checkpoint.json`.
Compact progress: `astra-cardalog-r2-progress.md`.
This report is intentionally separate from the short `astra-cardalog-r2-final.md` final response.
