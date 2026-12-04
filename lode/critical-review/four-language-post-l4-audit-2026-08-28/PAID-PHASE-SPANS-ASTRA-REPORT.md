# Paid-output phase source origins

Status: **complete and independently approved** at `07d8facbb73b959a09b677b0acd079a2432bd8e5`; clean worktree, ready for controller-owned composition.

## Scope and composition notice

Base: `d5eb11e31c3c7e07d36e70b0f43202ac23e52605` (reviewed UP01 shared base).
Branch: `controller/paid-phase-spans-astra-20260908`.
Worktree: `/Users/angerman/Projects/zw3rk/cabol-paid-phase-spans-astra-20260908`.
RED commit: `1aa1bc007`.
GREEN tip: `07d8facbb73b959a09b677b0acd079a2432bd8e5` (clean worktree).

Controller/AdaBasic notice: all four public paid constructors now forward their existing six phase sites to the private core. Beneficiary byte literals and bound-variable occurrences are constructed at `filter_site`; minimum literals/variables and the nonnegative guard stay at `threshold_site`. The lane's private per-occurrence operands should preserve these origins. No declaration lookup, name relocation, FIFO queue, or all-use override is part of this fix.

Only `src/backend/residual_sc_fragment.ml`, `test/backend/test_paid_phase_spans.ml`, and `test/backend/dune` change. Public signatures and generated name/evidence allocation remain exactly unchanged. No FE paths, maps/goldens, package installation, qualification artifacts, Wave 6/PREP_CEK state, or upstream push changed.

## Construction ownership

- Loop: null/tail, recursive calls/function operands, fold initialization, counter initialization/decrement, standalone context/output-tail traversal.
- Projection: raw outputs Data-to-list conversion, standalone raw output head extraction, per-output head, TxOut/Address/Credential/hash decoding, malformed TxOut/Address checks and errors.
- Filter: credential variant checks/errors, beneficiary comparison and operands, unmatched/script skips, distinct-output walk and seen-list insertion.
- Sum: identities, both nested ledger Value walks, asset comparisons/quantity decoding, additions and accumulator joins.
- Threshold: final comparison/decision/error, end-of-list accumulator transfer, minimum and nonnegative guard.
- Overflow: remaining-counter comparison/decision/error. The private list-null helper accepts an optional overflow span; its default preserves every other caller's old behavior.

Raw pseudo-lambda chains are retained because CPS passes and the existing ordering guard recognize that form structurally. The enclosing fix application supplies the phase origin. Ordinary recursive applications are located directly, and their raw function variables inherit that exact application origin. Primitive operands retain explicit origins. No runtime ordering, strict bound, dedup or Value-walk logic changes.

## Paired proof and baseline identity

New focused suite RED: 25 tests, 16 failures, 9 positive controls passed. Exact log: `paid-phase-spans/red-tests.log`. RED records incorrect threshold origins for loop/filter and map witnesses across all four entrypoints. An initial test syntax error is separately preserved in `red.log`; it is not counted as semantic RED.

Final focused suite GREEN: 25/25, `paid-phase-spans/final-test_paid_phase_spans.log`. It checks full CPS spans for primitive operations, their operands and semantic conditions; distinct and same-phase controls; O0–O3 exact retained map phase sets; raw/no-source behavior; unknown phase filenames; same-name siblings with explicit declaration-only location and an unused early occurrence removed at O1–O3.

Map harness refinement: O2/O3 remove temporary condition result names. The final tests assert surviving recursive operands with exact phase sets instead. A sibling probe identified the public parameter declaration as an extra named segment; the final test pins that declaration to line75 independently, the unused early use to line99, and live filter uses to lines12/112. This preserves exact count assertions and tests that declaration locations do not replace node origins.

Baseline and repaired signatures match in all 40 records: eight stripped CPS trees (four entrypoints, bounded/unbounded), and 32 O0–O3 UPLC records containing stripped UPLC AST plus pretty and compact byte digests. The focused suite also compares actual CPS trees/UPLC trees and emitted strings directly for collapsed versus distinct sites. Files: `baseline-signatures.txt`, `green-signatures.txt`, `identity-and-preservation.json`, all under `paid-phase-spans/`. Baseline executable retained as `paid-phase-red.exe`. No golden was rewritten.

## Unknown-phase investigation and limits

A read-only Astra high investigation of the exact Karda handoff, preserved candidate test and existing logs found no additional named unknown-phase semantic failure: only the two preserved paid-filter failures. Unknown-action rejection rows are successful runtime tests, not source-origin failures. The new suite separately verifies exact unknown-file CPS operation/operand/condition origins and that unlisted phase filenames do not enter decoded named mappings. Empty/invalid site coordinates are rejected by the existing public validation contract.

This repair does not claim every output token with an unlisted source stays unmapped: later source qualification and map structural/declaration fallback are unchanged. Source Map v3 checks cover source/start coordinates, while CPS checks cover complete spans. No broad provenance fallback change was guessed or introduced.

## Preserved Karda evidence and remaining integration

Exact 22-test/two-failure Karda log copied from `/private/tmp/cabol-completion-20260908/karda-astra/test_ox_cps_spans.log` to `paid-phase-spans/karda-original-22-two-failures.log`.
Candidate `fefba12d4166259a25b10edf3bd7a38064e64735:test/karda/test_ox_cps_spans.ml` preserved as `paid-phase-spans/karda-fefba12d4-test_ox_cps_spans.ml`. SHA-256 equality checks are in `identity-and-preservation.json`.

The exact failures remain archived: FC01 `matches` used `:6:13-6:42` instead of `:2:9-2:40`; FC05 lacked the exact `matches` CPS origin `:2:9-2:40`. This worktree does not contain or modify the staged FE candidate. Controller/lane must recompose it with the independently reviewed shared tip, then rerun those two cases and their full 22-case suite. No FE completion is claimed here.

## Commands and evidence

All use inherited Nix tools; no new `nix develop`. Dune builds run `-j 1`, OUnit uses `OUNIT_RUNNER=sequential`; each command is bounded by `timeout --kill-after=30s` at 120 or 600 seconds. Exact local logs are retained under `/private/tmp/cabol-completion-20260908/paid-phase-spans/`.

- Initial typecheck: `OUNIT_RUNNER=sequential timeout --kill-after=30s 600s dune build -j 1 test/backend/test_paid_phase_spans.exe` — empty build log, completed executable; launcher exit was not captured. The subsequent RED command compiled and ran successfully.
- RED: `OUNIT_RUNNER=sequential PAID_PHASE_SIGNATURES=.../baseline-signatures.txt timeout --kill-after=30s 600s dune exec -j 1 test/backend/test_paid_phase_spans.exe` — exit1, 25/16 failures.
- GREEN: `OUNIT_RUNNER=sequential PAID_PHASE_SIGNATURES=.../green-signatures.txt timeout --kill-after=30s 120s dune exec -j 1 test/backend/test_paid_phase_spans.exe` — exit0, 25/25.
- `git diff --check` — exit0.
- Baseline/green signature equality, public `.mli` equality against base, and Karda evidence preservation — all verified in `identity-and-preservation.json`.

One intermediate repair located pseudo-lambda heads/binders and was rejected by CPS well-formedness (`green-first.log`). Final code preserves the binding syntax and locates the enclosing application; subsequent complete baseline identity and focused GREEN confirm the correction. Intermediate logs remain unmodified.

## Final serial regression gates

Focused build command (exit0, `regression-build-final.log`):

```sh
OUNIT_RUNNER=sequential timeout --kill-after=30s 600s dune build -j 1 test/backend/test_residual_sc_fragment.exe test/backend/test_enrolled_route_bounds.exe test/backend/test_uplc_provenance.exe test/backend/test_cps_map_snapshot.exe test/backend/test_located_backend.exe test/cps/test_located_cps.exe test/cps/test_ast_origins.exe test/backend/test_paid_phase_spans.exe
```

Every test below ran as `OUNIT_RUNNER=sequential timeout --kill-after=30s 600s _build/default/test/<target>.exe`. All exited0. Exact commands, durations and log SHA-256 hashes are in `paid-phase-spans/final-test-manifest.json`.

| Target | Passed |
|---|---:|
| `backend/test_residual_sc_fragment` | 75 |
| `backend/test_enrolled_route_bounds` | 28 |
| `backend/test_uplc_provenance` | 10 |
| `backend/test_cps_map_snapshot` | 3 |
| `backend/test_located_backend` | 4 |
| `cps/test_located_cps` | 13 |
| `cps/test_ast_origins` | 6 |
| `backend/test_paid_phase_spans` | 25 |

Total: **164/164**, eight suites. Runtime gates include strict output cardinality, null/bound/head ordering, malformed ledger Value/address/credential cases, script-credential skipping, deduplication, and bound/unbounded paid constructors. This is local regression evidence, not a proof for all possible runtime inputs.

The first existing residual run was 74/75: its unchanged shape guard rejected metadata wrappers inside the pseudo-lambda chain. Final construction retains the raw chain and places the exact phase wrapper around its fix application. The unchanged residual suite then passed75/75, and all new origin/map and baseline-identity checks still passed. Exact failed log `gate-test_residual_sc_fragment.log` remains preserved. No pre-existing test was modified.

No all-FE/full-install gate was run: the authorized scope is this shared backend repair. The earlier 239-test UP01 base evidence is not presented as a new run here. The smallest integration check remains the recomposed Karda 22-case span suite, owned by controller/lane after independent approval.

## Independent Astra high decision

**APPROVE** exact tip `07d8facbb73b959a09b677b0acd079a2432bd8e5`, no blocking findings. Exact review: `paid-phase-spans/independent-astra-review.md`. Reviewer independently ran the final focused binary with a 120-second bound: 25/25, exit0, `paid-phase-spans/independent-test_paid_phase_spans.log`. Reviewer also verified interface equality and all40 baseline/final signature records, and read all164 final regression results. The review did not independently rerun the other seven suites. No self-approval, integration, or push occurred.

Final handoff: `/private/tmp/cabol-completion-20260908/astra-paid-phase-spans-final.md`. Controller/AdaBasic composition notice is at the start of this report. The independent recommendation applies only to this shared paid-output repair; controller/lane still own FE recomposition and its evidence.
