The bounded Karda artifact proposal is ready for independent supervisor review. The evidence supports the exact three-file protected patch beside this report. It remains UNAPPLIED. No semantic defect was found in the frozen cases examined. The public FC01 byte change implements the reviewed S8 signer bound; the FC05 renderer change measures corrected source provenance. Neither is a reason to normalize away evidence.

This is an artifact/proof checkpoint, not Karda or programme completion. No repository file was edited, no commit was needed, and no push, nested agent, model-provider dispatch, full build, install or full gate was run. The candidate remains clean at `d87afcd8a93f3bd2fa491f4552bb9830818d5b9a`. Integration and approval belong to the supervisor/controller.

Identity and preserved evidence

- Candidate: `/Users/angerman/Projects/zw3rk/cabol-karda-astra-completion-20260908`, exact HEAD `d87afcd8a93f3bd2fa491f4552bb9830818d5b9a`.
- Baseline: `/Users/angerman/Projects/zw3rk/cabol-karda-api-baseline-20260908`, exact HEAD `969d5ef5acd98749e6a06bb28bb5a7566dd8fe94`, with original `d5eb11e31` Karda source. Its backend/cps/uplc/common/kernel source equals the candidate. Both source trees were clean when linked clients were compiled.
- Evidence root: `/private/tmp/cabol-completion-20260908/karda-final-artifacts/`. Every path below is relative to that directory unless stated otherwise. `baseline/` and `candidate/` retain copied native CLIs, separately linked native clients, identical client source, actual output files and attestations. `source-hashes.json` records all Karda and substrate source files on each side. Relevant full source/config files are frozen under each side's `source/`; `source.diff` is the complete frontend delta.
- Read root CLAUDE, the preserved `KARDA-R2-INDEPENDENT-ASTRA-REVIEW.md`, current root `lode/critical-review/four-language-post-l4-audit-2026-08-28/CURRENT-STATE-2026-09-08.md`, and `karda-final-gates-results.json`. No applicable CONTEXT.md was present. The staged review's bounds findings were also consulted. The two preserved Karda reviews and compact gate manifest are copied into the evidence root.
- The R2 review approves exactly `1178aa2af383ec39a82115a4317599da072ffb29..50c3ccbade77ab0761757920645e27247c276ad7`, closing K1. It does not approve this protected patch. The staged review found no further bounds/purpose defect, but requested K1 repair and valid original-base API proof. These scopes remain distinct.
- Prior full installs passed. The prior candidate `make test-karda` exited 2. That manifest remains historical evidence; this task did not rerun or relabel the full gate.

Exact proposed protected changes

Patch: `/private/tmp/cabol-completion-20260908/KARDA-FINAL-ARTIFACT-PROPOSAL.patch`.

| File / field | Protected before | Proposed after |
| --- | --- | --- |
| `test/karda/public_compile_profile_suite.ml:897`, canonical FC01 fingerprint | `44ca78bfd268c821ccefc94bb54d33a2` | `94e5e4e27c1001c096142070db3049f7` |
| Same file `:900`, source-mutant FC01 fingerprint | `7bef4f938c98bfefce0b12ff36f5f3e6` | `9ba2af46adf01bbb20cc83434e9ff0d6` |
| `test/karda/audit_fc05.json.golden`, `/source_map/status/byte_size` | 8767 | 8795 |
| Same JSON, `/ceiling_checks/4/status/actual` | 8767 | 8795 |
| `test/karda/audit_fc05.text.golden`, `source_map` object's `byte_size` | 8767 | 8795 |
| Same text, `ceiling metric="source-map" ... actual` | 8767 | 8795 |

The mutant pin is a second assertion hidden behind the failing canonical pin. The text assertions likewise follow the JSON assertion at `test_audit_plan.ml:217`. All four exact values were obtained from independently captured candidate artifacts; neither failure was fixed by making the test less strict. This is three files, two pin replacements and two field replacements per renderer. No API pin, published map, example, compiler source, normalization helper, runtime assertion or ceiling changes are proposed. The original lack of final newline in the JSON golden is preserved in the patch.

The complete baseline FC01/FC03/FC05 JSON AND text captures match all six existing protected goldens exactly. Candidate FC01 and FC03 JSON/text remain byte-identical. Candidate FC05 raw JSON, before applying the test's existing optional-field normalization, also differs in exactly the same two fields. Thus there is no extra cost/version/tool variation being concealed by the renderer helper.

Public FC01 source and semantic evidence

Frozen original source: `examples/family/contracts/FC01-vesting/karda/claim.karda`, preserved under both `source/` trees and as `public_fc01.source.karda`. The only semantic source mutation replaces `unlocked: tx\`validity\`from >= datum\`deadline` with `unlocked: tx\`validity\`from >= 0`, preserving the existing suite's exact case. Copies are `public_fc01_mutant.source.karda`. Public API captures use `/frozen/public_fc01.karda` and `/frozen/public_fc01_mutant.karda`; the CLI consumes the exact source copies in each evidence directory and writes under `public_fc01-cli/` and `public_fc01_mutant-cli/`. Full source/output paths are preserved in maps and argv records.

Source investigation precedes the proposal: `src/karda/surface.ml:1389` changes `Fragment.signer_present_bound` to `Enrolled.signer_present_bound ~bounds:Enrolled.bounds`, with a distinct overflow site and diagnostic. Shared `src/backend/enrolled_sc_fragment.ml:12` fixes S=8. Its bound facade calls `signer_present_bound_with_max`. The unchanged substrate implementation at `residual_sc_fragment.ml:986` constructs the cardinality walk first and membership second. `signer_cardinality_guard` at `:864` traverses the entire list before allowing membership. Thus even an early matching signer cannot bypass an overlong tail. Other surface branches make corresponding reviewed enrolled-bound substitutions; no substrate source differs between these two builds.

For each version, one copied CLI compile per source produced five frozen outputs. The separately linked installed API client's pretty UPLC equals the corresponding CLI pretty bytes exactly; both fingerprint files equal the pinned values above. Fingerprints were independently recomputed from actual pretty bytes using the backend's existing MD5 content-fingerprint convention (`src/backend/compile.ml:254`), and blueprint `buildFingerprint` agrees. Original pretty size changes 113197 → 124142 bytes; mutant changes 91823 → 102437. Full UPLC and exact diffs are retained, including generated-name changes. This is a real executable bound change, not merely location or hash noise.

Both public calls use identical config: Plutus V3, O1, pretty=true, source maps=true, semantic validation=false, blueprint/manifest backend flags=false, language `karda` version `0.0.0`, compiler `dev`, empty seed, residual mode `residual`. The full config is `public_fc01.config.json`. CLI blueprints are produced separately through the public CLI profile.

The SAME frozen CLI UPLC file is executed repeatedly with changed ScriptContext arguments; it is not recompiled per context. Every runtime decision below comes from real pluc reading that file. Argument strings and binary/UPLC hashes are retained. The mature context has deadline=5000, validity lower=5000, beneficiary=`ben`; the early control changes validity lower to 1000. Signer controls use repeated `ben` values, ensuring the nine-item case already matches at the first position and tests the overlong tail. Wrong purpose replaces Spending ScriptInfo with a valid Minting shape.

| Context | Original baseline/candidate | Mutant baseline/candidate |
| --- | --- | --- |
| Early, one matching signer | reject / reject | accept / accept |
| Mature, one matching signer | accept / accept | accept / accept |
| Mature, zero signers | reject / reject | reject / reject |
| Mature, 1 / 7 / 8 matching signers | accept / accept for each | accept / accept for each |
| Mature, 9 matching signers | accept / reject | accept / reject |
| Wrong-purpose Minting | reject / reject | reject / reject |

These 32 pluc executions establish the expected reviewed S8 behavior change while retaining source-mutation sensitivity, within-bound acceptance, absent-signer rejection, deadline behavior and purpose rejection. Rejections require an `Evaluation error`, not merely a nonzero process exit. Accepts require exit 0 and unit output. Frozen pretty hashes are checked before/after the full context matrix.

FC05 source, term and provenance evidence

The exact fixture is the existing `build05` in `test/karda/test_audit_plan.ml:147`: one beneficiary output of 5 lovelace, one beneficiary signer, CLAIM, amount=5, deadline=10, validity_from=10; output/signer maxima=8. Source is the exact existing `source_fc05` string, frozen as `audit_fc05.source.karda`, with source path `examples/karda/k5-fc05.karda` and map output path `examples/karda/k5-fc05.karda.uplc`. The fixture, backend input, located CPS, stripped CPS, located UPLC term, stripped term and complete backend artifact are preserved as OCaml Marshal data. Readable CPS, full pretty/compact UPLC, map, fingerprint, raw JSON/text and renderer JSON/text are also retained. The complete native client source defines how each capture is made.

Config is identical: default O1 / Plutus V3, language `karda` version `0.0.0`, compiler and deterministic seed `karda-fc05-residual`, fixture-residual mode, pretty=true, source maps=true; other optional flags false. `audit_fc05.config.json` and `.config.marshal` retain all fields. Recompilation with the explicitly captured config produces the exact same complete artifact as the original implicit-config call.

| Frozen FC05 class | Before / after |
| --- | --- |
| Stripped CPS | byte-identical, 3034 Marshal bytes |
| Stripped UPLC term | byte-identical, 5361 Marshal bytes |
| Pretty UPLC | byte-identical, 20272 bytes |
| Compact UPLC | byte-identical, 11646 bytes |
| Fingerprint | unchanged `8bbc6ea21c9fafc6b89bbc9c75a04714` |
| Map | 8767 → 8795 bytes; only JSON `mappings` changes |
| Map envelope | same version, file, sourceRoot, one source and all 49 names |
| Mapping segments | unchanged 1949 total, including 975 with source positions |
| Audit decisions / semantic plan | unchanged; accept, expected agreement=true |
| Artifact ceilings | unchanged; source-map ceiling remains 11000, status remains within |
| Other audit classes | unchanged operations, spans, pre/post fusion, cardinalities, policies, materialization, symbolic counts, artifact measurements, costs, versions and optional-field statuses |

Source attribution is direct. Old `Fc05_cps.program` uses one synthetic `karda:fc05:karda-fc05-residual:1:0` span. Candidate `fc05_residual.ml:296` calls the private checked builder with `Fc01_cps.span_of_checked`. The R2 construction at `fc01_cps.ml:257` onward assigns projection, filter, sum, beneficiary and custodian operations their own checked RHS span, including operands. `fc05_residual.ml:268` empties the former fabricated `use_locs` and `use_site_names`; declaration facts remain separate. No audit renderer code changes between these versions.

Fresh paired origin checks inspect the actual frozen CPS primitives, not a name-to-source table. Baseline origins are synthetic and do not equal any desired checked origin below; candidate origins equal them exactly. Lines are one-based and columns zero-based:

| Actual primitive continuation | Candidate checked span |
| --- | --- |
| `k_fc05_out_keep16` | 2:9–2:40 (`matches`) |
| `k_fc05_out_added17` | 4:6–4:17 (`paid`) |
| `k_fc05_sig_b_tag42` | 6:20–6:55 (`beneficiary_signed`) |
| `k_fc05_sig_c_tag43` | 7:18–7:51 (`custodian_signed`) |
| `k_fc05_paid_check52` | 8:13–8:42 (`paid_enough`) |
| `k_fc05_unlocked_check53` | 9:10–9:44 (`unlocked`) |

The beneficiary/custodian sibling origins are asserted distinct. Full traces are `audit_fc05.origins.json`. Source Map v3 VLQ segments are decoded into `audit_fc05.map.decoded.json`; this is inspection of retained map bytes. Adding exactly one leading newline to the source preserves pretty UPLC and the stripped UPLC term on BOTH versions and moves all 975 mapped source positions by exactly +1 line, with the same columns; no other mapped-position outcome occurs. This control is not used to claim baseline operation origins were correct: the synthetic-before / checked-after traces establish the actual repair.

Fourteen further real-pluc executions cover the same FC05 fixture cases on both versions: original CLAIM and authorized custodian CANCEL accept; insufficient payment, early validity, absent beneficiary signer, unauthorized CANCEL and unknown action reject. These are fixture-residual programs: each fixture change requires its own compilation, and is explicitly not presented as one live ScriptContext artifact. The public FC01 matrix above supplies the same-artifact dynamic controls. The unchanged FC05 pretty/stripped terms supply stronger exact identity for the golden's actual fixture than verdicts alone.

FC01 and FC03 audit maps also change their `mappings` field, while their byte lengths, UPLC and all renderer outputs stay fixed. Their map changes are frozen for review but are not proposed as published-map refreshes. No claim that those map bytes stayed stable is made.

Actual API delta retained

The original-base comparison is copied intact under `api-comparison/`. This task rechecked current files against both snapshots: all 34 public CMI hashes, all 86 substrate CMI hashes and the 29 MLI plus Dune source hashes still match their recorded snapshots. Source hash comparison independently confirms equal substrate source.

Inventory is unchanged at 34 public units. 32 self CRCs remain equal; exactly TWO differ:

| Unit | Original-base self CRC | Candidate self CRC |
| --- | --- | --- |
| `Cabol_karda__Fc05_cps` | `87ee8251e9d7adb97be0d8be5325e0bf` | `641d631b29343921087a0047a2f8c267` |
| `Cabol_karda__Smoke` | `14dc3d1d4c509916909876bfb5a362ea` | `61900a4748c1dd1b64b5caf3d340773a` |

Their complete inferred source interfaces are nevertheless exactly equal (349 and 416 bytes respectively). All 29 explicit public MLI files and Dune inventory remain identical. This is NOT a 34/34 CMI stability claim or binary compatibility approval. The older R2-local 34-self-CRC result has a different baseline and must not replace this actual original-base delta. Invalid older `Unit` placeholders remain retracted. No API oracle patch is included here.

Commands, results and limits

All native clients link only the existing installs, with the corresponding checkout's `_build/install/default/lib` first in OCAMLPATH. All Karda `.ml` source files match Dune's build-source copies on each side. Installed native archive/library and copied CLI hashes are recorded in `attestation.json`; client source/binary hashes and current CMI checks are in `final-verification.json`. OCaml is 5.3.0. The Nix pluc store path is named `pluc-0.1.0`, but the executable reports **pluc version 0.2.0**; its exact path and SHA-256 are retained rather than inferring version from the store basename.

Exact argv/cwd and per-command exit/logs: `runs.json` and `controls-runs.json`. Drivers: `run.py`, `controls.py`. Each external client compile/execution/CLI/pluc invocation is bounded by `timeout --kill-after=5s 180s`; pluc additionally has `--timeout 20`. Four small native client compilations passed, four client runs passed, four copied-CLI publications passed, and all 46 pluc verdict checks passed. No Dune command was necessary.

One initial external controls-client compile failed with an unbound OCaml record label before execution. The diagnostic and failed run manifest are preserved as `setup-failed-*`; adding an explicit `Ast.loc` type in the external probe resolved it. No product/test change resulted. Existing duplicate-Digestif findlib warnings are retained in compile logs.

- `python3 /private/tmp/cabol-completion-20260908/karda-final-artifacts/verify.py` — exit 0. Checks the 46 runtime outcomes, CLI/API/hash identities, six paired origins and sibling separation, source-shift controls, unchanged executable/config classes, exact golden fields, same substrate source, clean HEAD, and patch applicability.
- `git apply --check /private/tmp/cabol-completion-20260908/KARDA-FINAL-ARTIFACT-PROPOSAL.patch` — exit 0. Read-only applicability check; patch not applied.
- `git status --porcelain` — empty; HEAD unchanged.

The prior full lane exit 2 remains the full-gate status. This evidence does not claim all tests pass after an unapproved edit. After independent approval of this exact patch, the smallest useful controller check is the existing FC01 source-mutation case and FC05 audit renderer case, followed by the previously failing public wrappers/full Karda gate when a heavy slot is granted. API approval, later composition, published artifact qualification, PREP_CEK, Wave 6 and programme completion remain outside this checkpoint.

Exact unapplied patch SHA-256: `7abe1c0fa5a89f16b60684ca3d874f5b419ad12fbb237515dfc60ac9e82bc9db`.
