verdict: REVISE
# Independent review of the older-route list-limit removal

reviewer: gpt-6.1-sol (codex CLI, fresh context; assigned by the user on 2026-10-13); author: grok-4.7

Review date: 2026-10-14. The four profile-limit removals work in the exercised public routes. Acceptance is blocked by incomplete positive-cap admission, stale census/evidence records, and the requested check of the remaining compiler-forced withdrawal cap. The register proposal also describes a nonexistent Karda compile option.

## Scope

Reviewed exactly `git diff 037cd6f64..1949679b96e16957cc1fbb84ddff39011173ceb3` on `family/limits`: 14 commits, 85 changed files. The initial worktree was clean. The commits are `d154f78a7`, `0557f83fa`, `c6f5de3d5`, `9299e26b3`, `088a5669f`, `8db0b99df`, `cf66b0f93`, `786772427`, `613486b70`, `71d96e050`, `423309602`, `c9a038c92`, `2a8ddd83d`, and `1949679b9`.

Read both work orders, both author report endings, the site inventory, probe scripts/rows, pin reports, guard/suite/sweep evidence, and register proposal in the supplied takeover scratch directory. Applied the user's restated rulings 14, 21, 22, and 23. This is a bounded independent assurance review, not a whole-tree qualification. Same-session read-only review agents assisted with shared/Karda/CardaLog source tracing and test/pin inspection; the primary reviewer ran the probes and gates and wrote this dossier.

Reviewer probe root, abbreviated **P** below:

`/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/limits-probes/`

Author evidence root, abbreviated **A** below, is the corresponding `scratchpad/takeover/grok/limits/` directory. Base executables are the supplied `scratchpad/takeover/bin-merged/`; new executables are `_build/install/default/bin/` in this worktree.

**Every reviewer external evaluation and cost result in this dossier used** `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`, which reports `pluc version 0.2.0`. Compiler errors have no evaluator verdict. The separately identified Karda library tests use `Eval_reference`, not pluc.

`P/tools.json` records executable real paths, SHA256 hashes, mtimes, and the newest language/backend source mtime. None of the four executables is older than those sources. Their behavior matches the new optional-cap routes. This supports using the supplied binaries; it is not a reproducible-build attestation. No build was attempted.

## Shared

`src/backend/enrolled_sc_fragment.ml:28` onward removes the signer cardinality preflight and passes `None` for the count/output/input/policy maxima. The underlying `residual_sc_fragment.ml:127` maps omission to `Walk_unbounded` and an explicit maximum to `Walk_at_most`. At `:494`, the unbounded arm tests null and advances; only the capped arm emits the remaining-counter overflow rejection. `Some n` still rejects element `n+1`.

The strict count path still validates every visited signer as bytes before counting, preserves the control dependency on validation, and counts each authorized key once (`residual_sc_fragment.ml:4056`). The shared decoder, purpose rules, validity closure rule, malformed-element checks, and backend lowering are unchanged. The value controls and 8,866-row comparison below corroborate this within the tested inputs. Membership and presence predicates retain their existing early success; removing a length cap does not mean a membership predicate must visit a suffix after finding its match.

The record `{8,8,64,64}` remains, but production `src` has no reads of its four fields. The enrolled constructors ignore their `~bounds` label, and the interface now calls the constants historical. It looks like an operative limit API and should eventually be removed with the ignored labels, or renamed `historical_bounds` if compatibility requires keeping it. **This is a nonblocking cleanup recommendation, not a finding:** it cannot still limit a walk. Some old comments also still describe sealed/bounded routes.

## Per language

### PasCard

The AST/Core use `Z.t option`, the parser accepts omission, formatting preserves it, and lowering passes the author maximum to the underlying fragment (`surface_bridge.ml:994`, `canonical_v2.ml:1821`). The FC03 family port and the two specified PasCard examples drop their formerly forced `bounded 8`. Sources that explicitly retain `bounded 8` retain that author cap.

Located probes for `0`, `-1`, a decimal, and a noninteger name reject with `PASC-P5-E010`; `bounded 1` compiles and `bounded 12` works at value level. **The unrestricted-positive-integer requirement is not met:** `bounded 4611686018427387904` and a much larger positive integer are rejected as outside the backend integer range. This comes from `Z.fits_int` in `surface_resolve.ml:1862` and `canonical_v2.ml:1770`, followed by `Z.to_int` lowering. See F3.

### AdaBasic

The hand-written profile countdowns are removed from the Boolean/signature, datum continuation, value, validity-end, and minting walks. Existing projection, constructor, threshold, duplicate-policy, and purpose checks stay. The `residual_sc_legs.ml` count route passes `None`.

`FOR EACH Name IN TRANSACTION OUTPUTS [UP TO n]` is implemented in the parser, AST, checked Core, interpreter, explain/format paths, specialized FC05 lowering, and parameterized structural lowering. Omission becomes `None`; the private list type uses a negative sentinel that is not an author capacity. Both AdaBasic example sources omit the forced 8. The counting `FOR i = lo TO hi UP TO n` parser and behavior are unchanged.

The old malformed-clause diagnostics remain, including missing `TO`, missing bound, zero, negative, noninteger, and extra-token errors. Independent compiler probes confirm located zero/negative/noninteger errors. A decimal is diagnosed at its trailing token. `UP TO 12` accepts 12 and rejects 13 outputs even when the payment is early. The existing host-range check still rejects `UP TO 4611686018427387904` as `ABAS-A4G-BOUND-TOO-LARGE` (`syntax_for_parser.ml:71`); this is relevant to ruling 23's “same way” cap domain, see F3.

`TYPE Signers AS LIST OF PaymentKeyHash MAX n` is a source-written author capacity. `basic_fc01_residual.ml:221` reads the declaration and `:395` passes that capacity to the walk. It is not a hidden profile constant. Keeping it is consistent with the author-cap exception.

In contrast, `basic_rewarding_residual.ml:89` injects `max_withdrawals = 8`; both withdrawal predicates receive it at `:528`/`:542`. The source writes no collection cap. This is pre-existing and outside the four enumerated collections, but the user explicitly requested a finding if the withdrawal cap is compiler-forced. See F4. The normal rewarding Make gate checks a key predicate and does not exercise this withdrawal limit.

### Karda

`fc03_live_core.ml:235` passes `Option.map Z.to_int plan.maximum`; `None` is unbounded and `Some n` remains a cap. The public FC03 source routing stops injecting 8 (`surface.ml:2411`, `:2474`, `:2534`). FC01/FC05 optional output/signature maxima and array author maxima remain. Negative maxima retain their existing diagnostics.

Two selected existing library tests passed: `fc03 live:2:malformed and overflow order` and `fc03 live:5:author maximum 9` (8 enumerated cases, 2 selected, 6 skipped). They compile through `Fc03_live` and evaluate through the library's `Eval_reference`. They retain the explicit-eight overflow check and prove the explicit-nine case.

The proposal's `karda compile --maximum N` claim is false. Both the base and new installed CLIs return exit 1, `karda compile: unknown flag "--maximum"`. `--maximum` belongs to `plan`/`audit-normalize` catalog configuration in `karda_tooling.ml:137`, whereas the actual compile grammar has no FC03 maximum option. The library author maximum is retained correctly. See F5; adding a new CLI contract is not necessary to fix this documentation error.

The replacement command was exercised on the installed new binary: `karda plan examples/family/contracts/FC03-multisig-threshold/karda/port.karda --flagship fc03 --guard-id limits-review --maximum 8`, exit 0; the corresponding `audit-normalize` invocation also exits 0. Both record maximum 8 in their configuration (`P/karda-planning-cap.json`). These are planning/normalization observations, not fixed-pluc transaction verdicts.

### CardaLog

On-chain live walks call the unbounded enrolled constructors; LC2 signer count passes `None` directly (`bounded_auth_cps.ml:72`). `residual_sc_outputs_sum_cps.ml:125` skips cardinality preflight for omission, while explicit maxima keep their preflight and overflow rejection. The surface/Core now accept an omitted outputs-sum maximum.

The remaining 8s do not impose transaction-list limits on chain:

- `bounded_auth_plan.ml:586` rejects more than eight eligible **source-derived keys** at compile time with `CLOG-E2615`; its reference witness is built from those source keys. This does not reject a runtime transaction containing nine signers.
- `cardano_relations.ml:1740` and `reference_runtime.ml:1325` bound off-chain fixture/reference execution. They can report `CLOG-E2511`/`CLOG-E2615` without establishing an on-chain rejection.
- FC03, FC01, and FC05 planners seed fixed witnesses (respectively four signers, three outputs, and two signers/three outputs). Their CPS constructors do not consume `plan.max_*` as emitted collection caps.
- `traversal_bound(tx_signer/2, signatories_of(1))` specifies a structural argument index. `max_datum_fields = 8` limits a datum shape. Neither is a transaction-list length cap.

`test_bounded_auth.ml` explicitly pairs a ninth-runtime-signer UPLC success with the retained off-chain finite-bound error. Independent fixed-pluc FC03 probes accept 9 and 40 signers with the authorized pair last. The remaining planner bounds therefore do **not** violate rulings 14/21.

The FC04 family port cannot compile. Both supplied base and new binaries report `CLOG-E2001` at `port.clog:3:1-3:16`, predicate `authority_spent` not declared. This is pre-existing, not a list rejection or capability established by this diff.

## Values

Executed `python3 -B P/probe.py` and `python3 -B P/probe-r23.py` after reviewing and copying the author's probe code into P. Compilation is fresh from source, each subprocess is bounded at 120 seconds, and evaluation passes the fixed pluc path explicitly. Results are in `P/probe-rows.tsv`, `P/probe-r23-rows.tsv`, and their `-identified.json` versions, which identify the evaluator for each executed value row. The first run has 31 accepts, 16 check rejects, and one compile error; the second has five accepts and three check rejects. All expected cases agree with the reports.

Each table cell below is `CPU / memory`; all are fixed-pluc accepts. “Last” means the checked pair/payment is at the tail.

| Language | FC03: 9 signers, pair last | FC03: 40 signers, pair last | FC05: 9 outputs, paid last |
| --- | ---: | ---: | ---: |
| PasCard | 66765472 / 287457 | 240432556 / 1047701 | 215161393 / 535239 |
| AdaBasic | 42869687 / 180224 | 135655229 / 597546 | 265993262 / 719594 |
| Karda | 67697326 / 290917 | 241364410 / 1051161 | 229336060 / 586699 |
| CardaLog | 66813472 / 287757 | 240480556 / 1048001 | 215449393 / 537039 |

All four also accept two authorized signers and the 9/40 cases with the pair first. Every one-authorized-signer control rejects by check. Every nine-output unpaid control rejects by check.

For PasCard, AdaBasic, and Karda FC04, 65 inputs with the authority last accept at `177453262 / 717176`; 65 policies with the current policy last accept at `124873102 / 521336`. The corresponding absent-authority/absent-current-policy controls reject by check. CardaLog FC04 has only the independently confirmed pre-existing compilation failure, not input/policy evaluation evidence.

PasCard `bounded 12`: nine signers accept at `72547318 / 311193`; thirteen signers and one authorized signer reject by check.

| Ruling 23 program/case | Fixed-pluc result |
| --- | --- |
| AdaBasic claim: 3 outputs, paid #2 | accept, 58013737 / 203801 |
| AdaBasic claim: 9 outputs, paid #9 | accept, 82372714 / 260986 |
| AdaBasic claim: 9 outputs, unpaid | reject/check |
| AdaBasic claim copy `UP TO 12`: 12 outputs, paid #12 | accept, 104080249 / 323926 |
| Same copy: 13 outputs, paid #2 | reject/check |
| PasCard canonical example: 9 signers, two authorized last | accept, 66757597 / 287457 |
| Same example: 9 signers, one authorized last | reject/check |
| PasCard shared-signer example: 9 signers, two authorized last | accept, 66757597 / 287457 |

`P/base-controls.py` additionally compiles the original PasCard FC03 source from `git show 037cd6f64:...` and the other unchanged FC03 ports with the base binaries. All four accept the two-signer control and reject the 9/40 pair-last cases under the fixed evaluator (`P/base-controls-rows.json`). Thus the long-list results discriminate against the base; they are not reconstructed artifact observations.

`P/extra-rows.json` records located large-positive-cap admission failures and both CardaLog FC04 compile diagnostics. `P/withdrawals-pointer-rows.json` records the compiler-accepted withdrawal-shape probes: matching entry last accepts with eight rows and rejects with nine for both withdrawal predicates. With the match first, PRESENT accepts nine, while AT_LEAST still rejects nine because it completes its fold. These inputs use the rewarding implementation's supported pointer-key skip shape for nonmatching rows. They demonstrate its emitted counter; they are not ledger admission tests. Initial distinct nonmatching base-credential probes also rejected at eight, so those observations are **not** used to attribute failure to the length cap.

## Never-looser

Ran `python3 -B P/guard-review.py`. It executes, sequentially, the following real harness commands with the fixed evaluator, using the supplied base and installed new binaries:

```
python3 -B scripts/cost/guard.py matrix --bindir BASE --out P/matrix-base.json --work P/matrix-base.work --pluc /nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc
python3 -B scripts/cost/guard.py matrix --bindir _build/install/default/bin --out P/matrix-new.json --work P/matrix-new.work --pluc /nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc
python3 -B scripts/cost/guard.py compare P/matrix-base-shared.json P/matrix-new-shared.json --out P/guard-compare.json
```

The 71 manifest cases have exactly one separated case, `fc03-pascard-port`: the base cannot compile the edited omitted-bound source (`PASC-P5-E010`), while the new compiler measures 97 rows, 72 accept/25 reject. It is not counted as a base rejection. Source/context/evaluator/parameter identities match in the shared subset. **70 shared cases, including five exclusions: 65 measured cases, 8,866 rows, 5,595 accept and 3,271 reject on each side, zero flips or rejection-kind changes.** Compare exits 0 and `P/guard-compare.json` is `[]`. Base matrix exits 1 for the separated compile error; new matrix exits 0. The excluded AdaBasic claim source is covered separately by ruling-23 value probes, not by the shared guard.

Independently ran both exact Make targets with the fixed evaluator directory first on PATH and temporary work under P:

- `make test-cost-fixture-matrix`: exit 0. Five locked fixtures, 118 rows each, 48 accept/70 reject, zero differences from locked PasCard.
- `make test-cost-rewarding-accept`: exit 0. All five cases satisfy their declared accept/reject controls.

`P/cost-make.log` records the commands and evaluator path. No source/map/strictness assertion was loosened to obtain these results.

## Pins and census

The changed ML test assertions concern only removed profile overflows, optional-bound AST/Core shapes, disappearing counter binder sites, source/ABI identities, or associated measured sizes/costs/hashes. Malformed data, absent matches, wrong purpose, exact singleton/token quantity, lazy cancel behavior, and written-author-cap overflow rejections remain. New absent-match controls are added. Tight caps are measurements (`<=`) or measurement plus one (`<`); existing headroom is retained. No changed ceiling adds unrelated room.

Principal numerical pins, checked against the diff and A's measurement logs:

| Area | Old → new |
| --- | --- |
| PasCard vault pretty / map / flat | 266970 → 231802; 46462 → 40965; 2176 → 1920 |
| PasCard vault Claim CPU / memory | 36191685 → 33324937; 144947 → 132209 |
| PasCard FC01 measured pretty / compact / map / flat / double | 226981 / 103323 / 39372 / 1782 / 1788; strict caps are each +1 |
| AdaBasic FC03 exact CPU / memory | 36609055 → 35286867; 151371 → 145863 |
| AdaBasic FC05 authored-cap test Claim pretty / flat / double | 287391 → 271878; 2207 → 2132; 2213 → 2138 |
| AdaBasic FC05 Cancel pretty / compact / flat / double | 43110 → 35060; 22328 → 18516; 641 → 567; 647 → 573 |
| CardaLog map sites: mapped / retained | FC01 113/108 → 110/106; FC03 84/79 → 81/77; FC05 152/140 → 131/128 |

Artifact fingerprints and pretty/compact hashes move with removed counters. Ruling-23 claim identities move again after omission of the written cap. The final source-coordinate pins, Karda baseline/mutant fingerprints, and two AdaBasic interface MD5 pins have corresponding explanations; the interface hashes independently match the current files (`e2f28aa6fc327e3960a5ce6a5b15576f`, `8d89a6b4f66e31d05abdde106f806818`). Exact old/new hashes are retained in A's `pins.md`, `pins-followup.md`, and the final ruling-23 report. Not every numerical pin was independently remeasured during this no-build review.

The four requested census rows `source-003`, `source-071`, `source-108`, `source-152` match the current bytes/SHA256. The parity `exact_source` records for recovery-vault AdaBasic and canonical-threshold PasCard match; the other two sources have no such parity record. However, the earlier edited FC03 PasCard port was missed: `source-063` still pins its old bytes/hash. The base census had no mismatching source rows. `P/census-evidence-audit.json` records all five current rows and the affected cell evidence.

Requested checks:

| Command | Result |
| --- | --- |
| `python3 -B scripts/test/family/check_family_contract_coverage.py --audit` | exit 2, `AUDIT-ERROR: SOURCE-DIGEST` |
| `python3 -B scripts/test/family/check_family_contract_coverage.py --check-generated` | exit 2, same error |
| `python3 -B scripts/test/family/check_language_sample_parity.py --check-generated` | exit 0 |
| Parity `--audit`, guarded against build-tool execution | exit 2 when it requests its unconditional `dune build` |

The parity audit flag is `--audit` (`check_language_sample_parity.py:1564`). Its implementation unconditionally builds public CLIs at `:983`; the user forbade dune/build. `P/no-build-run.py` therefore refused that subprocess before any build-tool execution. A separately labelled supplemental audit (`P/parity-installed.py`) skipped the build and remapped `dune exec --no-build` invocations to the supplied binaries. It exits 2 at the first `pascard-human-source` compile stderr snapshot mismatch with **both** base and new binaries. This supports the author's pre-existing parity-staleness report; it does not claim a successful full parity audit. Logs are `P/parity-installed.log` and `P/parity-installed-base.log`.

A diagnostic-only in-memory correction of `source-063` exposed the next failure: `EVIDENCE-STALE:examples/family/contracts/FC03-multisig-threshold/pascard/port.pascard`. No tracked record was changed. See F1/F2.

## Suites

No full suite was rerun because the review forbids dune/build. Inspected A's full `suites-2.log`, final fixed-pluc `suites-r23b.log`, focused logs, and the historical base failure record. The final affected-suite capture explicitly records the fixed pluc path and reports AdaBasic exit 1 (20 installed-API diagnostic cases), PasCard exit 1 (flagship envelope and threshold envelope), family exit 0. The wider capture retains the recorded provenance/CPS seams, LSP helper, and theorem-keyword signatures. This is reviewed author evidence, not a claim that the complete suite is green.

`threshold-v2:17` is precisely the base `threshold-v2:15` “v2 size and cost envelopes” test: HEAD inserts two cases at indices 5/6. Its explicit `bounded 8` FC03 source and `<60400` pretty assertion are unchanged. Both the historical base capture and the final author capture measure **61139**, with the same compact/map/flat/double values `38215 / 20421 / 649 / 655`. This is the same failing envelope, not a new threshold regression. The cap was not raised to conceal it.

The 20 installed-API failures (indices 2–7, 10–11, 22–33) are unchanged assertions that expect quoted, contiguous compiler diagnostics (`test_adabasic_installed_api.ml:288`). The logged compiler correctly rejects the private imports but prints unquoted module names with ANSI formatting. Earlier `eq/closure-rest.log` records the same 20 failures. This diff changes only the two relevant interface digest pins in that file; package declarations, private-module policy, and assertion helpers are unchanged. The failures therefore do not depend on these compiler changes. The author's description as an “install layout failure” is too strong: the demonstrated test failure is the expected-diagnostic string mismatch, while rejection itself still works.

A's final route sweep has 775 rows, HOLD 775, IMPROVE 0, REGRESS 0, exit 0; each language has 155 HOLD. The JSONL and summary agree. I inspected this evidence and did not rerun the whole sweep.

## Register text

Reviewed all four proposed entries and reran their worked value examples (tables above). Their reported CPU/memory and check-rejection outcomes match the fixed evaluator. CardaLog's source-key/planner/reference distinction is substantiated and its FC04 compilation gap is honestly recorded. AdaBasic counting-loop and source-written LIST MAX statements are correct. Numbers PAS-32/ABA-43/KRD-38/CLG-37 may be changed by the controller.

The proposal cannot be adopted unchanged:

- PAS-32's “any integer ... that fits the backend integer” and expanded `PASC-P5-E010` rule describe the implementation but narrow the user-approved cap domain. Correct the implementation and then the wording (F3).
- ABA-43 accurately says the forced withdrawal 8 remains, but that confirms a compiler cap rather than an author cap (F4). Its positive-integer wording also omits the implemented host-range restriction.
- KRD-38's “passed ... by `karda compile --maximum N`” is false for both installed versions (F5). Describe the library maximum and the separate planning option accurately.
- The opening whole-list law should stay scoped to the four enumerated collections and the applicable count/fold walks; existing membership early success and off-chain limits are documented distinctions.

The claim evidence source-root update is not a valid new artifact pin merely because the proposal or report says the artifact digest was left recorded (F2).

## Findings and exact required changes

### F1 — P1: the edited FC03 port breaks the live census audit

At `test/family/family_contract_coverage.json:2130`, `source-063` remains 415 bytes / `80ff71031341a3f6dcf305b3c31c406efe47a7666b5e5727335b0fbd7443d780`. HEAD is 405 bytes / `dc8bc39350c84f35fde0e942ece6c2f0b49e1fc67ef8c9907b871d5fcde4b584`. Both requested coverage checks exit 2. The other four requested rows are correct.

**Change:** update this source identity to the actual edited bytes/hash and rerun both coverage commands; refresh the generated view if its checker requires it. Do not weaken digest checks or change independent semantic expectations.

### F2 — P1: live cell evidence is stale, and the claim record retags old observations

`test/family/cell_evidence.json:1`, `implementations[20]`, still has the FC03 PasCard old source root `db047f6512e10cf288f66baca8f78ea7b1090a5de228d033c6f78500c911bc81`; current source root is `9abd72fbd12f03a7e21924d82531a6b4a62a1afa5f1fbbb8b7a45effe96cd9e2`. Correcting F1 alone therefore still fails the audit.

More seriously, commit `2a8ddd83d` updates only the AdaBasic claim record's `source_bytes`/`source_root` (`implementations[32]`) while leaving all artifact and evaluation fields identical to the base. It attributes the old 247630-byte artifact `f157f43943b75cfa76c66a577bdca7a7505d5e3b623ac3a477d63182b64284e2` to the edited source. The public generic compile route now emits 230715 bytes, with artifact-domain digest `a9ad0b52b2f3df27e80693ec9e8a9456edcb4bcba2ef0da5fd9ff61598554540`, deterministic across two compiles. The emitter uses the same canonical compiler route, with domain separator `\x1f` (`emit_cell_evidence.ml:56`, `:77`, `:537`). This is not the CLI-specialized 3-parameter value-probe artifact.

Compiling identical claim bytes from a different file path gives the same 230715-byte UPLC and digest (`P/claim-generic-identity.json`), so the measured difference is not caused by the source filename.

For provenance, the supplied base compiler emits 259838 bytes / artifact-domain digest `8be9e5cc413d4cd0f81d2a81917b40671136f4a53e56ebaaa421bd31eb49e97f` for the original capped claim source (`P/base-generic-claim-identity.json`). The recorded 247630-byte artifact therefore already came from an older capture; its compiler-shape staleness is not newly attributed to this diff. The new defect here is retagging that historical capture with the edited source identity and bypassing the source-change invalidation.

The checker explicitly documents why updating source bytes without rerunning artifact evidence is unsound (`check_family_contract_coverage.py:1700`). Unchanged historical outcomes may still be true, but they have not been newly bound to the edited emitted artifact by this metadata-only edit.

**Change:** regenerate affected live cell records through the genuine production emitter/evaluator seam and record their actual artifact identities and observed vector results, including the FC03 PasCard port and edited AdaBasic claim. Do not repair this by hand-updating source roots while retaining old artifact observations. Preserve historical sealed/review evidence and its provenance; do not promote it to the new source. Rerun coverage audits after the repair.

### F3 — P2: positive author caps are restricted by host integer width

PasCard `surface_resolve.ml:1862` and `canonical_v2.ml:1770` reject the valid integer `4611686018427387904` with `PASC-P5-E010`. It is positive and integral, so it violates the explicit “N >= 1 any value; E010 only N < 1 or not an integer” requirement. AdaBasic retains the analogous `Z.fits_int` admission restriction and downstream narrowing in its optional transaction-output path.

**Change:** admit the user-approved positive integer cap domain and preserve the cap without lossy host-int conversion throughout lowering. PasCard must not classify a positive integer as E010 merely for its magnitude; apply ruling 23's corresponding author-cap law consistently to AdaBasic. Add a located-admission regression using `4611686018427387904` and value checks for a short accepting context, while preserving zero/noninteger/malformed-clause errors and the existing 12/13 rejection law. Do not change the independent counting-FOR construct. Update PAS-32/ABA-43 to the resulting true grammar/domain.

### F4 — P2, pre-existing but explicitly requested: withdrawal 8 is compiler-forced

`src/adabasic/basic_rewarding_residual.ml:89`, `:528`, `:542` inserts a collection bound of 8 that the source never writes. The compiler-accepted-shape fixed-pluc probes distinguish eight from nine rows. This is not an author cap. It was not introduced by the diff and is outside S/O/I/P, but meets the user's explicit check-2 condition for a finding.

**Change:** remove this implicit withdrawal counter/cap under the requested no-forced-limit rule, retaining credential/purpose/payload/quantity checks and absent-match rejection. Add a focused eight/nine matched-tail regression and a missing-match control; update the register proposal's statement that the compiler cap stays. Keep this identified separately from the four successfully removed profile caps.

### F5 — P2: the Karda register proposal gives a nonexistent compile command

KRD-38 says a caller supplies the cap through `karda compile --maximum N`. Both the base and new executables reject it as an unknown flag (`P/karda-cli-cap.json`). `karda_tooling.ml` defines the option for catalog planning; `karda_main.ml`'s compile grammar does not.

**Change:** replace that sentence with the accurate library `plan.maximum` contract and separately name `plan`/`audit-normalize`'s option as planning configuration. Keep the library cap. Run the replacement example. Do not add a new public compile flag as an incidental review fix.

## What I did not check

No dune, lake, build, commit, push, deployment, or compiler-source edit. Only this dossier and P's probe/evidence files were written. No full suite or whole sweep rerun; those results above are inspected author evidence. No full parity build/audit qualification; the restricted and supplemental attempts are labelled separately. No complete remeasurement of every size/hash pin, exhaustive test of every optional bound/route, arbitrary transaction-size resource qualification, ledger admission test, or CABOL feature change. No on-chain CardaLog FC04 inputs/policies claim is made. The dead profile API and stale comments are nonblocking recommendations, not invented acceptance requirements.
