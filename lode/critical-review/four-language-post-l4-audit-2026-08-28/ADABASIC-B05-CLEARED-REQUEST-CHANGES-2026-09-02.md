# AdaBasic B05 — cleared GPT-5.6-sol xhigh review

VERDICT: REQUEST CHANGES

Base: `504370356ec33af49b12fdfc7c3de79270f61538`
Intermediate GREEN: `8a6df9caf090af46ebde1d4f5bed64e8f08f9167`
Candidate: `baddeda2f930241a9ed4b921800237ec3c808ce2`

Commits:

- `c3e9d49bf820cebe686366b38e04bb63fcce2366` — RED
- `8a6df9caf090af46ebde1d4f5bed64e8f08f9167` — implementation
- `baddeda2f930241a9ed4b921800237ec3c808ce2` — attempted API containment

Findings

1. Blocking: `Basic_cps_spans` remains public.

`src/adabasic/dune:9-14` adds `basic_cps_spans` to the wrapped library. Dune generates `module Basic_cps_spans = Cabol_adabasic__Basic_cps_spans`.

The installed-client probe unexpectedly succeeds:

```text
module Leaked = Cabol_adabasic.Basic_cps_spans
exit 0
```

The installed directory also contains `basic_cps_spans.ml`. Tests at `test/adabasic/test_adabasic_installed_api.ml:206-224,268-273` reject only `Basic_ir.Cps_spans`; they miss `Cabol_adabasic.Basic_cps_spans`.

Required repair: keep the helper out of the wrapped public module inventory, or otherwise prove that this exact import fails. Add that exact negative client.

2. Blocking: installed `Basic_ir` CMI is not byte-identical to base.

SHA-256:

```text
base      4f19ef25bb65b7b8f022b3e9817f0db6671b37c011940c1797350a87e449357f
candidate 5a48a7674e2b105fa20af57e9222aba7847352859087d6f4c228d29eb872a71e
```

`ocamlobjinfo` shows changed imported CRCs for `Cabol_adabasic`, `Basic_types`, and `Residual`. Adding the wrapped compilation unit changes the library alias and propagates into `Basic_ir.cmi`.

The source-level `compile_program` signature is restored: installed tests reject `~source_files`, `~name_locs`, and `~program_loc`. That does not satisfy the separate byte-identical CMI gate.

Required repair: implement the helper without adding a new wrapped alias, then compare the exact installed CMI against the exact base artifact.

3. Blocking: the GREEN commit weakens the same-name repeated-use test and the implementation cannot preserve such ordering.

The RED fixture used the same name `x` at two locations. The GREEN commit changed it to distinct names `first` and `second`, already wrapped with locations at `test/adabasic/test_ox_b05_cps_spans.ml:126-151`.

The implementation uses a first-wins name table at `src/adabasic/basic_cps_spans.ml:50-62`. For:

```ocaml
[ ("x", bind_loc); ("x", use_loc) ]
```

all `x` occurrences resolve to `bind_loc`; no ordered occurrence state exists. The candidate therefore cannot carry two ordered spans for one repeated name.

The O1/O2/O3 assertions are also vacuous: maps may be empty at `test/adabasic/test_ox_b05_cps_spans.ml:321-347`; nonempty mappings are required only for O0.

The route inventory at `test/adabasic/test_ox_b05_cps_spans.ml:440-456` covers only smoke, hand residual, and raw `Basic_ir`. It does not inventory FC03, FC05, `residual_sc_surface`, canonical signer, vesting, or signer runtime as required.

Required repair: retain a same-name repeated-use fixture, consume spans in occurrence order, assert exact ordered mappings at every optimization level where mappings must survive, and complete the required route inventory.

TDD history

- RED `c3e9d49bf`: independently reproduced 9 tests, 1 error and 2 failures.
- Intermediate GREEN `8a6df9caf`: 9/9 pass.
- Candidate focused seam: 9/9 pass.
- The seam is non-vacuous—the RED failures prove it detects stubbed derive/merge/attach—but GREEN changed the central repeated-name case.

ACL and hygiene

- Changed files: 15, all under `src/adabasic` or `test/adabasic`.
- ACL: pass.
- `git diff --check`: pass.
- Attribution/trailer scan: pass; none found.
- Final status: clean, `## family/adabasic-cps-spans-r1`.
- No edits, commits, or pushes made during review.

Verification

- Ambient `timeout 1200 dune ...`: exit 127 because `dune` was absent.
- `nix develop -c timeout 1200 dune build @test/adabasic/runtest --force`: exit 0.
- `nix develop -c timeout 1800 make test-adabasic`: exit 0; 671/671 tests across 39 OUnit executables, plus 3 examples.
- `nix develop -c timeout 1800 make examples-adabasic`: exit 0; 3/3.
- Installed API test: exit 0, 9/9, but misses the public alias above.
- Direct public-alias client: exit 0 unexpectedly.
- `make test-golden-sourcemaps`: exit 2 during whole-workspace build.
- `make test-example-sourcemaps`: exit 2 during whole-workspace build.
- Candidate `dune build`: exit 1 on pre-existing Karda/PasCard `TLocated` exhaustiveness failures.
- Exact-base focused Karda/PasCard build independently reproduces the same failures. The candidate changes no Karda/PasCard files, so these two map-gate failures are baseline integration issues, not new candidate regressions.

Map differential

A direct exact-base versus candidate FC01 vesting compile used the same absolute input path.

```text
pretty UPLC SHA-256:
a10cfccc020021d30f262664f4d053bd34651e8994c7a0f7f823514d434a2900

compact UPLC SHA-256:
e97541e56daa224e6c146ef1fca98b13b2e61e1a0b02d0aa9ca6195af1cda71b

map SHA-256:
1168657a774d3fa3b526b733855bfdbb51010d6df83c642a611ce6df00bb7dbc
```

All three are byte-identical. This verifies FC01 only; the weakened inventory does not establish the remaining required routes.
