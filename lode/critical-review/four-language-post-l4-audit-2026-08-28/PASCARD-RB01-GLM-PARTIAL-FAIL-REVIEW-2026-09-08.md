# PasCard RB-01 current-route repair R1 review — 2026-09-08

## Verdict

**FAIL / INCOMPLETE CHECKPOINT / DO NOT MERGE.**

The bounded GLM turn reached its 1,200 second wall and exited 124. It produced
a compiling, genuine RED test candidate but no production bounds migration.
The controller authorized committing the exact GLM-produced partial only as an
incomplete checkpoint. No manager FE edits were made. Do not replay this range
as completed RB-01 work and do not start a blind retry.

- Worktree: `/Users/angerman/Projects/zw3rk/cabol-pascard-rb01-r1`
- Branch: `family/pascard-rb01-r1`
- Exact base: `3df505f05e73e1947c3edc990a201f41c7381ebe`
- Exact checkpoint head: `9e40e55e0344f03eba365ae2f75fd582113eb5b0`
- Tree: `d9d2ad8be876b853b97b366ea0a08c488cfb1fd3`
- Checkpoint-only range: `3df505f05e73e1947c3edc990a201f41c7381ebe..9e40e55e0344f03eba365ae2f75fd582113eb5b0`
- Commit: `test(pascard): checkpoint partial RB01 RED (incomplete)`
- Commit body: `Partial/incomplete checkpoint only. No bounds implementation.`
- Worktree after checkpoint: clean.
- Pushes: none.

## Dispatch evidence

The manager used the repository `glm-bounded-sync.sh` in the same shell, with
an absolute work order read into `--prompt`, the isolated task cwd, and the
approved shell-local 100 ms delay before the real `ps` PGID sample. No shared
launcher was modified.

- Work order: `/private/tmp/WO-PASCARD-RB01-CURRENT-ROUTES-PHASE-B-2026-09-08.md`
- Work-order SHA-256: `3af57b420b4cd57f4e9ddbc0a1377373853cf11779f6101ec720fb901220d171`
- Inventory: `/private/tmp/PASCARD-RB01-CURRENT-ROUTE-INVENTORY-2026-09-08.md`
- Inventory SHA-256: `5d90f4cc5b009b957d5a24b4a482d7e825fd36312a111e4120dca25f58035368`
- Log directory: `/private/tmp/glm-pascard-rb01-r1-20260908`
- Dispatch metadata: `pascard-rb01-r1.meta.env`, 199 bytes; dispatched at
  `2026-09-07T22:52Z`.
- Verified timeout child PID/PGID: `39995/39995`.
- Verified wrapper PGID: `39982`, distinct from the child group.
- Verified GLM children before exit: zcode-cli PID `40007`, node PID `40846`,
  both in PGID `39995`.
- Exit: `start_exit=0 dispatch_exit=124` at the fixed 1,200 second wall.
- GLM log: 75 bytes, exact text:
  `Error: Turn was cancelled. (traceId: b4f29342-e409-45dd-8b58-05d5abc75ba7)`
- Wrapper log: 0 bytes.
- All listed child PIDs were absent after the bounded wrapper returned. The
  manager did not signal the wrapper or invent process evidence.

## Exact checkpoint delta

The checkpoint contains only GLM-produced test work:

- `test/pascard/dune`: 28 inserted lines.
- `test/pascard/test_rb01_enrolled_route_bounds.ml`: new, 721 lines.
- Total: 749 insertions in two files.
- Production paths changed: none.
- Protected goldens, maps, coverage, controller tests, bounds, and examples:
  unchanged.
- Public PasCard interfaces and installed CMI definitions: unchanged.
- Attribution trailers: none.
- `git diff --check BASE..HEAD`: PASS.

Hashes:

- Test Dune SHA-256:
  `7b47c44f1e3d150f0fadaea3c2534129a8c0add15af65dea9505139ada16e6c0`
- RED source SHA-256:
  `62c3fbb7dba2580ee40ed592f6f7c11404d568324034bee8fabb796c1618288b`
- Preserved GLM partial patch:
  `/private/tmp/glm-pascard-rb01-r1-20260908/pascard-rb01-r1-partial.patch`
- Exact checkpoint diff:
  `/private/tmp/glm-pascard-rb01-r1-20260908/pascard-rb01-r1-checkpoint.diff`
- Both patch files SHA-256:
  `cf57e2eba4a8fd62e206c4f8c88433cbae2e6a6ed21125d3db1580c63c81060d`

## Focused RED result

Command:

```sh
nix develop -c timeout 600 dune exec \
  ./test/pascard/test_rb01_enrolled_route_bounds.exe -- -runner sequential
```

Result: **exit 1, 12 tried, 7 failures, 5 passes, 0 errors, 0 skips, 0
timeouts.** The suite compiled. The seven failures are the intended current
production gaps:

1. FC01-claim accepts a required signer last at 9 (unbounded S path).
2. FC05 Claim accepts a required payment last at 9 (unbounded O path).
3. FC04 accepts its authority last at 65 inputs (unbounded I path).
4. FC04 accepts its current policy last at 65 policies (unbounded P path).
5. FC06 Claim accepts its buyer last at 9 signatories.
6. FC05 Claim accepts its beneficiary last at 9 signatories.
7. FC03 accepts source `bounded 9` and emits an artifact.

The five passing cases are the ten-route ledger freeze, FC03 retained S=8
threshold cases, FC00 no-dummy-walk controls, ten source-purpose mutations,
and ten in-process public-route/direct-lowerer identity checks.

Focused log:
`/private/tmp/glm-pascard-rb01-r1-20260908/focused-red.log`, SHA-256
`35b5da7ca1ff539dda8922c4ac27f7ef38111cf36feeef73f48f0b9fb8df6c3e`.

The candidate encodes 43 retained-UPLC bound assertions before test-case
short-circuiting: S 12, O 5, I 4, P 5, FC03 S 3, FC06 S 6, FC05/FC07 S 6,
and FC00 controls 2. The existing route-consolidation 10 by 5 wrong-purpose
matrix remains unchanged and is not duplicated. Full lane and integration
gates were not run because this checkpoint is intentionally RED and contains
no production implementation.

## Four test-design gaps that block GREEN review

1. **The installed identity claim is false.** `test_installed_direct_identity`
   calls in-process `P.compile_file`; it never uses the injected
   `PASCARD_PUBLIC_CLI`. It proves shipped facade/direct-lowerer identity, but
   it does not prove installed CLI artifacts. A continuation must compile the
   same ten sources through the installed/shipped CLI artifact profile and
   compare the emitted pretty UPLC, compact UPLC, source map, and fingerprint
   with the direct lowerer output. Keep existing installed positive/native and
   negative private/retired clients.

2. **One retained artifact per route is not yet true across the matrix.** The
   candidate recompiles FC04 for I and P cases, FC05 for O and S cases, and all
   routes again for identity. `with_retained` compares an immutable fingerprint
   field with itself inside one batch. A continuation must cache one shipped
   artifact per route and use that exact value for every applicable bound and
   identity assertion. It must reuse the existing purpose matrix rather than
   creating a second 50-case matrix.

3. **FC07 coverage is redundant.** Existing
   `test_fc07_datum_arity.ml` already proves S=8 with beneficiary first and
   S=9 with beneficiary first and last. The checkpoint correctly adds the
   missing beneficiary-last-at-8 positive, but also repeats the existing
   beneficiary-last-at-9 negative. Remove only that duplicate while retaining
   at least 40 nonredundant dynamic retained-UPLC assertions.

4. **Sealed-profile selection is not observed.** The route ledger test freezes
   ID/source/purpose only. It does not prove that the enrolled lowering receives
   `Cabol_backend.Enrolled_sc_fragment.bounds`, especially for FC00 where there
   is no variable walk. The production continuation must pass the sealed
   private `bounds` value as real route configuration through the common
   teaching build seam, including FC00, and use that same argument for strict
   constructors. Add private/test evidence without changing the public
   `Pascard` API or the exact 21-public/11-private installed CMI inventory.

## Required continuation obligations

A future, newly authorized GLM repair must start from this exact checkpoint or
recreate its reviewed RED deliberately. It must not start from assumptions or
repeat the transport attempt unchanged.

- Commit a corrected RED before production changes. Preserve the genuine
  12/7 baseline evidence above.
- Migrate only enrolled production owners:
  `v2_teaching_core.ml`, the FC03 admitted path in `canonical_v2.ml`,
  `family_fc_residual.ml`, and `script_record.ml`.
- Use the exact strict `Cabol_backend.Enrolled_sc_fragment` constructors with
  `bounds`; do not copy numeric limits or expose a new PasCard API.
- Pass the sealed bound as an actual common build argument so FC00 selects the
  profile while retaining no dummy ledger walk.
- Refuse FC03 source bounds that differ from sealed S=8 with an owned located
  diagnostic and no artifact; do not use source syntax to select a profile.
- Under the explicit RB-01 test authorization, change Recovery-vault retained
  expectations for Claim with nine outputs, Claim with nine signers, and
  Cancel with nine signers from accept to reject. Preserve Cancel with nine
  outputs as accept.
- Preserve route IDs, grammar ownership, purpose guards, diagnostics, source
  maps, public API, 21/11 CMI inventories, protected artifacts, and all
  compatibility/source-free optional helpers.
- Run the focused GREEN counts, `@install`, full `test-pascard`, examples,
  portfolio, native identity, and L4 public compile gates with Nix wall limits.

## Merge status

There is **no approved merge range**. The immutable checkpoint range is for
preservation and a changed-evidence continuation only:

`3df505f05e73e1947c3edc990a201f41c7381ebe..9e40e55e0344f03eba365ae2f75fd582113eb5b0`
