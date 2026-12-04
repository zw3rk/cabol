# AdaBasic bounds addendum — independent mechanical review

**APPROVE** the exact test-only range `19575109699a4b837e3371974f6cefc59be49a54..969d5ef5acd98749e6a06bb28bb5a7566dd8fe94`. No blocking finding. **APPROVE the reviewed mechanical composition** of the previously approved AdaBasic source with the separately approved shared paid-phase repair, plus this test reconciliation, within the limits below.

Review date: 2026-09-08. Latest evidence checked at 02:22:59 UTC (11:22:59 KST). This is an independent cleared mechanical review with no nested agent. No build, test execution, compiler invocation, FE edit, merge, commit, provider dispatch or push was performed. Root CLAUDE's Astra-only and resource rules were read. No applicable CONTEXT.md was found in repository ancestors or the test path. The requested deliverables are outside the repository.

## Authority and exact scope

Root `lode/critical-review/four-language-post-l4-audit-2026-08-28/APPROVAL-PACKET.md` RB-01 records the third user decision: I64 authority inputs and P64 outer mint policies, full collection bounds before success, exact current-policy inner singleton preserved. The application subsection introduced by `7e28b3c62043ec094f4e9da6a9b9aa2d465150ca` expressly applies that existing decision to the old FC04 MAX8 assertions. It is not a new user selection or a wider approval.

Git confirms the candidate has sole parent `19575109699a4b837e3371974f6cefc59be49a54`. The entire delta is `test/adabasic/test_d123_public_routes.ml`: 25 insertions, four deletions. `git diff --check 195751096 969d5ef5a` exits 0. Tracked worktree status is clean. The reviewed test's worktree bytes and `_build/default` source copy both match the immutable candidate blob. The complete `src` tree is identical between parent and candidate. No interface, installed API fixture, artifact, golden, map, census or unrelated test is changed.

## Boundary assessment

The function is correctly named `test_fc04_minting_authority_public_route`; its suite label remains `FC04 MINTING authority and exact-one-mint`. Neither implies an eight-item cap. All four obsolete FC04 MAX8 labels are removed. Remaining FC07 MAX8 labels refer to the unchanged approved S8 signatory boundary.

Both input and policy walks now have these explicit controls:

| Collection size and position | Expected result |
|---|---|
| Eight, required item first | Success(unit), original positive retained |
| Nine, required item first | Success(unit), within approved 64 bound |
| 64, required item last | Success(unit) |
| 65, required item last | Validator failure |
| 65, required item first and unrelated tail | Validator failure |

The constructors actually create these counts: 63 fillers plus one required item, or 64 fillers plus one required item. Fillers have canonical 32-byte input IDs and 28-byte policies. Input indexes are nonzero and distinct from authority index zero; filler policies are distinct and do not match the current policy. Character values used by the largest fixture remain in range. Both negative families test over-bound collection rejection, including an early match that must not skip the tail.

The existing exact unit-success and validator-failure predicates are untouched. FC04 still executes its frozen vectors before the added controls. Its singleton token value remains `[(current_policy, [("nft", 1)])]`. The frozen semantic file, all singleton/purpose vectors, and other route assertions are unchanged. The separate retained-route test is byte-unchanged and still checks exact installed/direct pretty and compact equality, all five wrong purposes per route, source-purpose rejection without artifacts, and unchanged retained bytes after execution. Its negatives require CEK error-term rejection and exit 1; setup errors or timeout cannot pass. This addendum does not weaken those stronger retained checks.

## Mechanical shared composition

`195751096` has parents `904d392e91a5c322cb1d5a8434ccf0182821c418` and `07d8facbb73b959a09b677b0acd079a2432bd8e5`.

The prior source verdict in `ADABASIC-COMPLETION-ASTRA-CLEARED-REVIEW.md` independently approves `09991767c..904d392e9`. `paid-phase-spans/independent-astra-review.md` independently approves `07d8facbb`, supported by its separate 25/25 execution and documented preservation checks. These are prior independent decisions, not new executions by this reviewer.

`git diff --name-status 904d392e9 195751096` contains exactly `src/backend/residual_sc_fragment.ml`, `test/backend/dune`, and `test/backend/test_paid_phase_spans.ml`. Comparing those three files between `07d8facbb` and `195751096` yields no diff. AdaBasic source and tests are unchanged by the merge. The candidate then changes only the reviewed FC04 test; AdaBasic production source is byte-identical to `904d392e9`. Thus the merge introduces no unreviewed shared-file reconciliation or FE production delta. This is a mechanical composition assessment, not a fresh architecture review of those already approved repairs.

## Completed exact-head evidence

`adabasic/astra-final-gates.json` now records full tip `969d5ef5acd98749e6a06bb28bb5a7566dd8fe94`, composition `195751096`, and completed gates. The full gate is **complete, not pending**. The following are saved executions independently inspected here, not reviewer reruns:

| Recorded command | Outcome and evidence |
|---|---|
| `timeout 90 dune build -j1 test/adabasic/test_d123_public_routes.exe` | Exit 0; `astra-rb01-reconcile-build.stdout/.stderr` |
| `timeout 90 _build/default/test/adabasic/test_d123_public_routes.exe -runner sequential` | Exit 0; 8/8; `astra-rb01-reconcile-focused.stdout/.stderr` |
| `ADABASIC_RB01_ARTIFACT_DIR=/private/tmp/cabol-completion-20260908/adabasic/retained-rb01-969d5ef5a timeout 600 _build/default/test/adabasic/test_rb01_enrolled_routes.exe -runner sequential` | Exit 0; identities 10, dynamic bounds 52, wrong purposes 50, source-purpose mutations 10, Cancel9 1; `astra-final-rb01.stdout/.stderr` |
| Full lane command below | Exit 0; 42 suites, 707 cases, zero failures; `astra-final-full-lane.stdout/.stderr` |

```sh
CAML_LD_LIBRARY_PATH="/Users/angerman/Projects/zw3rk/cabol-adabasic-astra-completion-20260908/_build/install/default/lib/stublibs${CAML_LD_LIBRARY_PATH:+:$CAML_LD_LIBRARY_PATH}" timeout 600 make test-adabasic
```

Independent parsing of both full-lane streams counts 42 `Ran:` summaries totaling 707 cases, 42 suite OK lines and one examples OK, with no FAILED summary. Stdout shows successful compilation of `always_accept.abas`, `shared_signer.abas`, and `shared_valid_from.abas`. Stderr contains test output and structural warnings; its nonempty state is not a failed gate.

I independently checked all 50 retained files against the size and SHA-256 entries in `astra-final-retained-manifest.json`. All match. All ten pretty-file MD5 values also match the execution stdout. This binds the inspected matrix evidence to its retained files; it does not qualify them for publication.

## Earlier failure preserved

The original `astra-composed-full-lane.stdout/.stderr` and earlier source review remain unchanged. They record 42 suites and 707 cases with one failing FC04 case: `FC04 rejects MAX8+1 inputs: expected validator-failure, got Success(unit)`, at old lines 521–523. That is the old expectation conflicting with approved I64, not evidence of a new production-code defect. The later policy assertion was not reached in that failing case. The full gate genuinely failed at that time; this review does not rewrite it as a pass. The new exact-head green evidence resolves that specific test-reconciliation/full-gate hold.

Evidence SHA-256 at inspection:

- `astra-final-gates.json`: `81a64facdffc149bbdcf06dd4dfcc81172c751f89d072eb80f3853ac411ca4b8`
- `astra-final-full-lane.stdout`: `25df68b7becab6bc167b0816696d1367846117a3f187b24f48d9f06b5aee0a56`
- `astra-final-full-lane.stderr`: `06fdc0d5342301c0894ec2a97cb44dfe043ca7567044c12c30db4db19411dfb9`
- Original `astra-composed-full-lane.stdout`: `aacdc67a1b23b7f5c964a722957d97c911eff757856673ae9f65c7d9ccefb59e`
- Original `astra-composed-full-lane.stderr`: `a84c28956257bbbec39acba7ab5387725d5220beec7336a911716263af025449`

## Proof limits

No tests were rerun: the user requested static/source/log review under controller resource scheduling, and the exact-head completed evidence is sufficient for this bounded reconciliation. No additional heavyweight gate or selected FC04 rerun is needed for this verdict. Exact-head attribution uses the saved gate/retained manifests plus immutable Git and build-source comparison; it is not an independent rebuild attestation.

APPROVE covers this exact test delta and the checked mechanical composition only. It grants no new API or language surface, binary-compatibility guarantee, formal equivalence proof, artifact/map/golden refresh, whole-repository approval, Wave 6 release, PREP_CEK qualification or push permission. Controller-owned integration and any wider qualification remain separate.
