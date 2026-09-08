# CardaLog Astra completion — final staged implementation handoff

## Status and ownership

**Implementation complete; independent review and controller integration pending.** The repository-wide alias/install dependency is blocked by an AdaBasic UP-01 walker outside this ACL. No CardaLog test failure remains in the completed final checks.

- Worktree: `/Users/angerman/Projects/zw3rk/cabol-cardalog-astra-completion-20260908`
- Branch: `family/cardalog-astra-completion-20260908`
- Exact base: `d5eb11e31c3c7e07d36e70b0f43202ac23e52605`
- Candidate head: `3acfec7727f6ba821c959d8e251d206cc88b24f3`
- Final worktree is clean; `git diff --check` exits 0.
- All tracked changes are within `src/cardalog` and `test/cardalog`. No `.mli`, published map, golden, qualification record, shared source or example source changed.
- Astra-only model work. No GLM, ZCode, zrun, Sol or push. No Wave 6 or PREP_CEK work. This implementer does not supply its own independent approval.

## Preservation

Old worktree `/Users/angerman/Projects/zw3rk/cabol-cardalog-cps-spans-r1` remains at `4a16249e8faebebd7338001fd68accc71359e7cb` and was never edited. Its tracked dirty diff was preserved before reading/reuse at:

`/private/tmp/cabol-completion-20260908/astra-cardalog-preserved/dirty.patch`

SHA-256: `8a926717c03b8c1e9518d0b21591ab2c5e6b893eaccb141a98f2c4bdf7c90f81`. A final comparison confirms identical bytes. `head.txt` and `status.txt` accompany the patch. The old manager handoffs and approval packet were read. No old Span_merge copies, occurrence queues, temporary probe, or leaking inferred helper were imported.

Final review patch: `/private/tmp/cabol-completion-20260908/astra-cardalog-final.patch`

SHA-256: `5a9e65e3e30f41472fe1e3c8edd4bb4bc9b4f5c70f0b26d586ef3d3f2ca2640a`.

## Changes

- Preserve fragment evidence metadata and explicit declaration fallback. Backend compile inputs take variable-use locations from CPS/UPLC nodes, leaving legacy name-ordered use tables out of map generation.
- Keep the shared helper in the existing private `Cardalog_public_private` module. No new installed module, CMI, public helper, or interface-guard relaxation.
- Parsed narrowing distinguishes exact Ctx tokens in declaration, script and tx. Datum/redeemer projections belong to the script occurrence; ledger-field projections belong to tx. Source filenames, output_file, repeated compile determinism, and no-map compatibility are covered.
- The existing Surface.compile map/config arguments now reach narrowing compilation; exact parsed origins pass through O0/O1/O2/O3.
- FC03 live ctx reads now retain the actual signatory-goal source span.
- All ten enrolled routes consume strict shared constructors for walked collections: S8, O8, I64, P64. Signer membership/count, Claim output sums, authority inputs and outer mint policies preflight their complete collections. Cancel does not inspect outputs.
- H12 canonical Value code, D123 semantics and FC04 source-purpose honesty remain intact.

## Immutable increments

```text
ab5afd94420cd61478517d4bb0e3ba04c4f80191 test(cardalog): expose collapsed narrowing source origins
1189a3e2767519d000563cf469f09c21e68ff8c8 fix(cardalog): preserve source-owned context uses through lowering
aacf77c9efa9cf50d9838d80cdce279b4d5214ec test(cardalog): retain installed RB01 bounds and purpose regressions
55f84e471d49d88e46c78511ccf5f2dfc163d70d fix(cardalog): adopt sealed bounds for every enrolled ledger walk
c222bd371900d1e0b307375b6121ddf7eb74961f test(cardalog): require mapped narrowing origins at each optimization level
f1d6d9c23acfb90776f3ab6864f3de69205f52aa fix(cardalog): honor mapped narrowing compilation configuration
496c40c900a3d23bb8e6464719ac74bbfe7050c6 test(cardalog): require FC03 context use at the signatory goal
aaec99ab01c03366f7e6da61a6f57a435cc6e466 fix(cardalog): anchor FC03 context reads at the signatory goal
3acfec7727f6ba821c959d8e251d206cc88b24f3 test(cardalog): verify canonical purposes and source-owned route changes
```

Paired evidence:

| Slice | RED | GREEN | Observation |
|---|---|---|---|
| Narrowing origins | `ab5afd944` | `1189a3e27` | 1/2 fails on wrong Ctx points; 2/2 pass after repair. |
| Installed bounds | `aacf77c9e` | `55f84e471` | 5/10 routes fail on accepted over-bound inputs; 10/10 pass with strict profile. |
| O0–O3 narrowing | `c222bd371` | `f1d6d9c23` | 1/3 fails because config/map is ignored; 3/3 pass. |
| FC03 live span | `496c40c90` | `aaec99ab0` | 1/4 fails on missing actual signatory coordinate; 4/4 pass. |
| Canonical purpose and source authority strengthening | — | `3acfec772` | 142 retained-UPLC executions pass. |

## Exact commands and outcomes

Commands used the inherited tools directly; Nix reevaluation was not attempted:

- Dune: `/nix/store/yvyyzsqcbf74aw1bmrmbq4ls1nhsdhg3-dune-3.18.2/bin/dune`
- OCaml: `/nix/store/g33vax2gr1mai9vlrg2zigd17xzvz4h7-ocaml-5.3.0/bin/ocamlc`
- timeout: `/nix/store/d72z8b7fvvcin2p84x7h5s0abkggplzc-coreutils-9.7/bin/timeout`

Every heavyweight build/test had a wall-clock bound. Build runs were serialized. One attempted dune exec was rejected by Dune's existing build lock; no second build ran. The successful retry is separately logged.

1. `timeout 600 dune build src/cardalog/cardalog_main.exe` — exit 0 at base. Log `astra-cardalog-baseline-build.log`.
2. `timeout 600 dune exec test/cardalog/test_b05_origins.exe` — RED exit 1, GREEN exit 0. Later paired runs used `OUNIT_RUNNER=sequential timeout 600 dune exec test/cardalog/test_b05_origins.exe`. Final focused result: 4/4 pass. Logs `astra-cardalog-b05-{red,green,levels-red,levels-green,fc03-red,fc03-green}.log`.
3. `timeout 600 dune build _build/install/default/bin/cardalog test/cardalog/test_rb01_installed.exe` — exit 0. RED/GREEN executions used `CARDALOG_RB01_EVIDENCE=<red-or-green-artifacts> OUNIT_RUNNER=sequential timeout 600 dune exec test/cardalog/test_rb01_installed.exe`; RED exit 1 (5 route failures), GREEN exit 0 (10/10). Logs `astra-cardalog-rb01-red.log` and `astra-cardalog-rb01-green.log`.
4. `timeout 1200 make test-cardalog` — interrupted; tool exit 143, Dune reported interruption/130. It had 671 passing completed OUnit cases and encountered the AdaBasic error below. It also exposed a test-only name-shadowing error in the newly strengthened purpose fixture; that error was corrected and the corrected test was validated by the final focused run. Log `astra-cardalog-full.log`.
5. `timeout 600 dune build -j 2 _build/install/default/bin/cardalog test/cardalog/test_rb01_installed.exe test/cardalog/test_l4_public_compile.exe test/cardalog/test_public_compile_atomic.exe` — exit 0. Log `astra-cardalog-focused-build.log`.
6. `CARDALOG_RB01_EVIDENCE=/private/tmp/cabol-completion-20260908/astra-cardalog-rb01-final-artifacts OUNIT_RUNNER=sequential timeout 600 _build/default/test/cardalog/test_rb01_installed.exe` — exit 0; 10/10 routes, 142 explicit retained-UPLC executions. Log `astra-cardalog-rb01-final.log`.
7. `timeout 600 make examples-cardalog` — exit 0; all five examples compile. Log `astra-cardalog-examples.log`.
8. `timeout 900 dune build -j 2 @test/cardalog/runtest --force` — exit 1 solely on the AdaBasic compile error below. All 680 completed CardaLog OUnit cases pass. The three installed-profile test actions depend on the complete package and were executed directly in commands 6, 9 and 10 instead. Log `astra-cardalog-full-retry.log`.
9. `OUNIT_RUNNER=sequential timeout 600 _build/default/test/cardalog/test_l4_public_compile.exe` — exit 0; 10/10. Log `astra-cardalog-test_l4_public_compile.log`.
10. `OUNIT_RUNNER=sequential timeout 600 _build/default/test/cardalog/test_public_compile_atomic.exe` — exit 0; 15/15. Log `astra-cardalog-test_public_compile_atomic.log`.
11. `timeout 300 dune build -j 2 @install` — exit 1 solely on the same AdaBasic error. Log `astra-cardalog-install.log`.
12. `git diff --check` and `git status --short` — exit 0; clean. Exact ACL and absence of `.mli`/published-artifact changes verified against the base.

Commands 8, 6, 9 and 10 together execute all **715 CardaLog OUnit cases successfully**, while the aggregate alias/install result remains blocked. Do not report the aggregate gate as passing.

Exact H11 installed public CMI inventory, installed interface inventories/digests, inferred interfaces and source-client guard all pass (2/2 suite). H12 installed interface/client guard passes (3/3). Their raw logs and canonical ABI/dispatch-honesty logs are preserved under `astra-cardalog-api/`. Existing test expectations and guards were not edited.

## Retained installed artifacts

`/private/tmp/cabol-completion-20260908/astra-cardalog-rb01-final-artifacts/manifest.json`

Contains ten route names and hashes/byte counts for exactly 50 main artifact files: pretty, compact, map, fingerprint and blueprint per route. Each original installed artifact is byte-identical to the direct public lowerer result before execution. The test-only reader requires exact compact printer round-trip before evaluating retained UPLC.

The 142 executions comprise 12 accepted baseline actions, 50 canonical wrong-purpose rejections, 40 dynamic bound/noninterference assertions, 20 missing/necessary-signer controls, and 20 valid changed-source purpose controls. Ten conflicting source-purpose mutations also refuse compilation. For the positive source-authority twins, keeping the original basename but compiling valid source of the opposite purpose changes the emitted gate; those changed-source outputs are retained in each route's `changed-purpose/` directory.

No tracked map/golden, publication record or qualification status was refreshed. Artifact hashes are implementation evidence only, not promotion authority.

## Specific outside-ACL blocker and next action

`src/adabasic/basic_ir.ml:1086-1113`, function `replace_success_halt`, has an exhaustive CPS match missing `Cps_ast.TLocated`. OCaml rejects it with warning 8 promoted to an error:

```text
Error (warning 8 [partial-match]): this pattern-matching is not exhaustive.
Here is an example of a case that is not matched:
TLocated (_, _)
```

No CardaLog exhaustive-walker build error remains. No other frontend error was observed in these final gates. Root/the AdaBasic owner must supply its approved mechanical UP-01 adaptation, then rerun `make test-cardalog` and `dune build @install` on the composed reviewed head. This lane did not edit outside its ACL to bypass that dependency.

Independent Astra review of the exact range above is still required. Controller owns integration and any later exact map/golden delta review; no push is authorized.

## Exact tracked ACL diff

```text
src/cardalog/bounded_auth_cps.ml
src/cardalog/cardalog_public_private.ml
src/cardalog/family_ports.ml
src/cardalog/fc01_live_cps.ml
src/cardalog/fc03_live_cps.ml
src/cardalog/fc05_cancel_cps.ml
src/cardalog/fc05_claim_cps.ml
src/cardalog/fc05_dispatch_cps.ml
src/cardalog/fc05_dispatch_family.ml
src/cardalog/fc06_dispatch_family.ml
src/cardalog/residual_sc_narrowing.ml
src/cardalog/surface.ml
test/cardalog/dune
test/cardalog/retained_uplc.ml
test/cardalog/test_b05_origins.ml
test/cardalog/test_rb01_installed.ml
```
