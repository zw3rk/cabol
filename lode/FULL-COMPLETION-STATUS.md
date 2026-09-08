# Full-completion status

Live cross-programme ledger for the completion goal started on 2026-08-09.
Historical evidence remains in `STATE.md`, `GAPS.md`, `ROADMAP.md`, the Blaster
evidence dossiers, and the language-family readiness documents.  A row is not
closed merely because an earlier bounded gate passed.
This file is the live cross-programme authority; the older
`language-family/FOUR-COMPLETE-STATUS.md` is a frozen milestone snapshot.

Controller baseline: `9d4bd6bfb3a8ca832bff0973f842c7a6d80c08b8` on
`audit/2026-06-17-findings`; pre-A-prime controller checkpoint is `84f3ec86`
after integrating the reviewed S-02A/S-01 substrate sequence, PasCard L-P1,
PasCard L-P2, AdaBasic L-A1a/L-A1b, Karda K1a, both missing S-01 provenance
portfolio ports, CardaLog L-C2/L-C1/L-C4, AdaBasic L-A2, Karda K1b/K1c,
the reviewed PasCard v2 FC05 evidence slice, Karda's additive typed
compatibility metadata API, the bounded B-T0-R3 closeout dossier, and its
reviewed 86-entry manifest repair. At the census,
tracked files were clean; existing
untracked evidence and registered worktrees were preserved.  Shell-only
Blaster status and structural-integrity gates passed at 24/24.  Compiler tests
require `nix develop` because ambient `dune` is unavailable.

## Current four-language remediation — 2026-09-08

The detailed current controller handoff is
[`CURRENT-STATE-2026-09-08.md`](critical-review/four-language-post-l4-audit-2026-08-28/CURRENT-STATE-2026-09-08.md).
The older ledger below retains historical evidence and does not supersede
this post-L4 boundary. The generated census remains 40 L0 implementations;
no current qualification is promoted by these source repairs.

| Work | Verified current state | Remaining gate |
|---|---|---|
| Provider and decisions | Astra-only. All scoped decisions are recorded under user delegation, including the exact RP01 route-test and S01 fixture-test adaptations. | Isolation, paired tests, independent review and serialized heavy gates continue. No final artifact acceptance is inferred. |
| Shared composition | All four reviewed lanes are integrated at `d7394446f`; validated source is `f7c6e047e`. All 167 CMIs and 106 installed MLIs match reviewed lane candidates. Backend/CPS/kernel/spawn, corpus/generated properties, O3 (52), and O1/O3 differential (686 each) pass. | Constant-origin repair613428689 is independently approved and integrated at16ead07a2. Fresh169-program A/B UPLC invariance passes. Final installed/combined gates must bind the repaired composition; conservative distinct-producer folding limits remain. |
| PasCard | Reviewed source and approved tests are integrated. Full 868/868, seven examples, alias/rollback and PC03 gates pass. | Final combined evidence and map qualification. No publication refresh is approved. |
| AdaBasic | Reviewed completion is integrated: 707/707, three examples, retained/API gates and root AB07 31/31. Final source/interface equality verified. | Final combined qualification. |
| Karda | Reviewed source and exact approved artifacts tests are integrated. Full 875 visible cases plus wrappers and five examples pass. The exact two-unit compiled-client rebuild boundary is approved and independently cleared. | Final combined qualification; no old-object reuse claim. |
| CardaLog | Reviewed restricted-config repair is integrated. Full 726 registered cases, 142 retained observations and five examples pass. Installed B05 and H11 clients pass in byte/native modes. | Final combined qualification. |
| Actual D123 | Earlier composed run at `f7c6e047e` passed all 32 suite cases: 40 routes, 80 cases and 568 vectors per generation, zero mismatches. Exact logs and receipts retained. | Re-export from live accepted handles after final producer/source composition. Hash-only roots do not qualify L4. Historical R4 process failure remains distinct; no invented cause. |
| Packaging | Common findlib, D1/D2/D3, installed receipt boundary, frozen data, public compile and native identity pass. Approved route-test adaptation passes 13/13 and is independently reviewed/integrated at `126e8c260`. | Exact D3 golden and S01 fixture/Unit adaptations are approved, independently reviewed, package GREEN and integrated through16ead07a2. Final repaired-composition package checks remain. |
| Qualification producer | Private producer, source sidecar, preview and checker are integrated at34815d326 after layered independent reviews through cfb/ee/360. All reported private source findings are closed. Confirmed/Uncertain remains explicit. Exact scratch run-driver r2 SHA a56f48cdc80358b3dd1a600109aa03d21b291f0e7ba2228dbbcfaa4b415c9953 is independently cleared and supervisor-cleared after 75 distinct passing controls; old-f7 controls remain implementation-only. | After needed compiler repair/review, execute the real archive-owned complete34-case D123/full40 sequence with53 observations and frozen22-file preview. Validate both unaccepted candidates, obtain all40 current-root reviews and exact delegated acceptance. Old-f7 native controls do not qualify the final closure. |
| Publication maps | Fresh A/B338 pairs and169 executable identities pass after integrated613 repair. Full independent review rejects the new251-file a4bb9a5 proposal:14 wrong owners expose two upstream paths, scalar CPS substitution and RangeCond desugaring. Separate checker is approved for proposal consistency only. | M2 construction repair is supported. M1 candidates677 and6cd remain withheld: native paired probes reproduced appended-continuation errors, and6cd loses actual same-statement MOVE/ASSERT uses. Authored-use construction candidate c57 is rejected by completed independent review: six controller CLI calls confirm three wrong nested/terminal loop initializer owners, despite unchanged UPLC and passing original control. An isolated operand-construction successor is assigned. The7486 O3 tuples across13 producer/consumer classes remain unadjudicated. Then fresh169 A/B proposal and source-aware artifact review. Both old20ae95 and a4bb9a5 remain unaccepted; no normalization or map refresh. |
| C03 | Both final shells pass at `25ffc2272`; independent final review passed and source is integrated. | Preserve exact evidence; no product qualification is implied. |



Wave 6 remains frozen, PREP_CEK remains unqualified, and nothing is pushed.
Existing Nix-store OCaml/Dune are available in this session; fresh
`nix develop` initialization stalled and was stopped by its owner.

## Live implementation ledger

| ID | Owner | State | Current evidence and dependency | Completion seam |
|---|---|---|---|---|
| L-P1 | PasCard lane | implemented, reviewed, integrated | `8d0493a9` completes the located typed v2 FC05 Claim/Cancel backend. Integrated `6324d344` + `16fdcc02` pin one explicit `Canonical_v2.compile_source` artifact across reference evaluation, maps, serialization attempts, PluC cost, and four-domain determinism. The artifact is 60,437 pretty chars / 38,953 compact chars / 22,807 map chars with fingerprint `8f0b4c7d7a8e8d40523e4cace335d205`; Claim measures 18,316,994 CPU / 73,318 memory and Cancel 11,166,251 / 44,067. Claim reject, Cancel reject, and unknown action are exact exit-1 `Uncosted`. PluC 0.2.0 emits a 761-byte candidate but rejects it on documented Flat parse-only input (`Extra data after program`), so validated Flat and derived double-CBOR are honestly `Unavailable`; default-v1 measurements are not borrowed. Fresh Sol xhigh passed the repaired seven-file range. Controller `89e0067c` serializes this process-heavy lane gate without weakening deadlines/assertions; the exact Make target then passed twice and examples passed. v1/default/ABI/classifier policy is unchanged. | Closed. Keep the serialized full lane, focused 15/15 + v2 FC05 22/22, examples, real accepting costs, reject `Uncosted`, and Flat-validation failure in the final matrix. |
| L-P2 | PasCard lane | implemented, reviewed, integrated | `15df3501` adds a non-flagship Pascal arithmetic contract plus 16 generated Wirth specimens, format/parser properties, alpha-equivalent structural and same-identifier lexical metamorphisms, stable invalid-form diagnostics, host/backend +/- parity, v1 compatibility, and explicit v2 boundary checks. Focused 5/5, full PasCard, examples, and fresh review pass. A low-only coverage opportunity remains because generated IF specimens accept and CASE specimens reject, while the named example supplies an independent +/- control. | Closed; optionally balance per-shape outcome parity as a low-priority corpus strengthening. |
| L-A1 | AdaBasic lane | implemented, reviewed, integrated | `ba7063dd`, `774d7006`, `a259863b`, and `401c6476` retain the explicit canonical compile/check/eval path. Integrated `de01e69d` + `a29ca722` add `contract format` and selected-validator `contract explain`, full span-erased checked-Core round-trip/idempotence, failure-before-stdout discipline, and deterministic retained-source digest evidence. Integrated `7db5f4b5` + `372bf95e` add `contract cost` on that same prepared checked route with deterministic artifact, policy, source, map, size, residual-mode, runtime, and honest cost/`Uncosted` evidence; an exclusive temporary-directory helper makes the focused suite safe under parallel execution. Focused 4/4 and four concurrent focused suites (24/24), full AdaBasic, examples, real PluC, and fresh final review pass. Legacy/default selection, optional `END IF`, and fixed ceilings are unchanged. | Closed. Keep canonical command, retained-artifact, parallel-safety, full lane, examples, and measured cost gates in the final matrix. |
| L-A2 | AdaBasic lane | implemented, reviewed, integrated | `261ce948` adds a checked-in non-flagship structured BASIC programme and a six-test end-to-end property corpus. It covers 32 byte-distinct canonical case variants with per-occurrence case polarity, protected strings/comments, equal checked Core and evaluator results; independent apostrophe/REM insertion/removal; nested IF/SELECT/FOR EACH and continuation token spans; terminal flow; exact located diagnostics; decoded nonempty maps; host-fold legacy-vs-canonical route separation; and a supported legacy `FUNCTION` → `fUnCtIoN` case-only artifact equality seam without pretending that the partially case-sensitive legacy grammar is globally folded. The first two bounded candidates were rejected for vacuous generators/assertions; the fresh A2c range passed one final Sol xhigh review. Focused 6/6, full AdaBasic, examples, ACL/diff/trailer, and controller reruns pass. | Closed. Keep the property suite, legacy partial-case boundary, full lane, and examples in the final matrix. |
| L-C1 | CardaLog lane | implemented, reviewed, integrated | `a10325a8` fixes actual-input source-map provenance for FC01/FC03/FC05 without changing UPLC. `64ce38d1` adds an opaque immutable bounded-auth prepared object retaining exact source/name, candidate, the same compiled artifact/metrics/map, canonical format, and deterministic checked/planner/reference manifest. Direct check/format/plan/explain/eval/cost/map operations share it; evaluation uses the retained UPLC and live ScriptContext, while rejecting costs are explicitly `Uncosted`. `1ef195ea` exposes strict additive `--native bounded-auth` CLI adapters with seven CLI/direct equivalence seams, exact exit policy (eval Reject 2; successful Uncosted cost 0; Accept 0; Unsupported 3), strict parser negatives, stdout/stderr/no-write sentinels, serial/parallel determinism, and legacy/default/flagship/native byte and diagnostic stability. Focused tooling 33/33, full CardaLog, examples, ACL/diff/trailer, controller reruns, and final Sol xhigh review pass. | Closed. Preserve the explicit native selector and no-flag/default policy pending D-C approval. |
| L-C2 | CardaLog lane | implemented, reviewed, integrated | `1827f21e` adds the bounded native authorization route. Coarse one-rule/four-declaration admission rejects aggregate/comparison shapes before `Planner.schedule_single_rule` delegates the existing generic scheduler; unsafe unbound negation therefore retains exact `CLOG-E2301` behavior without reordering the complete planner. Focused bounded-auth 11/11 and tooling CLI 19/19 pass with exact spans/messages, direct generic-seam coverage, and FC01/FC03/FC05 anti-template controls. Full CardaLog, examples, ACL/diff/trailer checks, and fresh Sol xhigh review pass. | Closed. Keep focused bounded-auth/tooling, full lane, examples, and anti-template gates in the final matrix. |
| L-C3 | CardaLog lane | active residual; L-C3D rejected after two Luna attempts | The 2026-08-11 L-C3D candidate used the exact one-file ACL and passed focused 12/12, full CardaLog 470/470, all eight examples, family portfolio 13/13, native identity 4/4, and diff checks. Fresh Sol xhigh still returned FAIL: its `is_unit_success` observation collapsed actual Failure, Unsupported, and non-unit Success into one reject value, and its mutant gate joined reference and retained sensitivity with `||`. The candidate is uncommitted and unintegrated. Earlier L-C3b/L-C3c candidates remain rejected as previously recorded. | After S-02B.1 supplies an accepted canonical-Spending base, retry under the same one-file ACL and migrate retained-UPLC contexts. Require a strict outcome classifier (true only unit success; false only actual failure; reject Unsupported/non-unit Success), per-witness reference/retained agreement, and separate reference and retained mutant sensitivity before the same full gates and fresh review. See `lode/language-family/m6/DECISION-FOUR-LANGUAGE-FINAL-CLOSE-2026-08-11.md`. |
| L-C4 | CardaLog lane | implemented, reviewed, integrated | `d84ebe5a` fixes the audit-discovered legacy `compile --source-map` partial-write bug: unsupported legacy maps now fail before UPLC/map writes or stdout success while preserving the exact diagnostic. TDD reproduced the base failure, focused tooling is 34/34, full CardaLog and all eight examples pass, and fresh Sol accepted. `a1150fa9` corrects the live README and source comments, verifies the cited legacy/native/flagship commands, and leaves frozen package evidence untouched. | Closed. Preserve the legacy no-write sentinel test and honest route documentation. |
| L-K1 | Karda lane | active; K1a/K1b/K1c integrated | `cb2ebe60` adds the grammar-derived serializer core after Luna repair and fresh review; `72612707` ports S-01 provenance retirement. `2fbf6cfc`, `2ca28392`, and `37fa00a0` replace positional whole-program flagship dispatch with unique checked-semantic role recognition, accept acyclic forward references, preserve public original names/AST/spans while normalizing only internal lowering, and fail closed on near-misses. Integrated `d6024df0` + `70944a44` make one retained tooling artifact drive pretty/compact/map/provenance/fingerprint plus a bounded Flat serialization attempt, with timeout/output caps, kill/reap, stderr separation, partial-FD/temp cleanup, exact actual-filename map coherence, deterministic failures, and honest `Uncosted`. PluC 0.2.0 emits candidate Flat bytes but rejects the same bytes under its documented parse-only input with `Extra data after program`; Flat and double-CBOR therefore report `Unavailable`, and observed 473/609/1210-byte candidates are explicitly unvalidated. The authoritative clean-rebuild FC05 tuple is 117,568 pretty / 74,996 compact / 38,223 map with fingerprint `0f13721b73a735befab2941afa8157d2`; the older ledger tuple came from an intermediate review packet and is contradicted by the original K1c work order, final Sol full-suite output, and byte-identical same-path rebuilds at K1c base and K3 tip. No safe Karda-only optimizer reduction was found. Full Karda/examples and final Sol xhigh pass. | K1a/K1b/K1c coherence is closed. Active residuals: K2 live eval/cost, PluC Flat tool compatibility, and evidence-backed FC05 optimization or a measured no-win decision. |
| L-K2 | Karda lane | active residual; K2C rejected after two Luna attempts | The 2026-08-11 K2C candidate reached real public retained-artifact eval/cost, strict fixture-first validation, bounded shell-free process handling, status-dominant cost, cleanup fault injection, and concurrency coverage. Its second Luna attempt was dispatched after the L-C3D Sol FAIL was available, which breached the goal's fail-fast rule; the result is forensic only. Focused tooling 19/19, FC05 live 9/9, all ten examples, family portfolio 13/13, native identity 4/4, and exact canonical FC05 bytes passed. The full Karda gate still failed once in the new strict-boundary tooling test after 242/242 core tests; two immediate focused reruns passed, so the candidate is nondeterministic rather than green. Fresh Sol rejected its public command-variant widening across D-K, stale `Constr 0 []` fixtures after S-02B.1 failed, unbounded recursive parser, `--fixture` legacy filename regression, changed plan/audit diagnostics, and missing boundary controls. It produced neither an accepted FC05 optimization nor an accepted measured no-win decision. The four-file uncommitted diff SHA-256 is `592238ae5e5f5c78d009c32d7e873c798f904e3707896cb006e87553ee433a53`; no candidate is integrated. | Redesign from a fresh base without widening the public command variant or changing legacy one-argument/plan/audit behavior. Bound JSON/Data depth and nodes with stable diagnostics, add the missing integer/status/Data/fingerprint controls, and rerun all positive fixtures on a future accepted canonical-Spending S-02B.1 base. Preserve exact no-fixture bytes, close the FC05 optimization/no-win deliverable, and require a deterministic full Karda gate plus fresh review. |
| L-K3 | Karda lane | implemented, reviewed, integrated | `3356b4c5` removes the module-global Array-core naming counter and makes the 12 public builders construction-local. Integrated `071bfb8f` adds an opaque immutable `Karda.Compatibility` package inventory with typed axes, shapes, bounds, key/default policies, deterministic text/JSON renderings, lookups, guards, and diagnostic adapters including exact `KARD-E2112`. It is additive and metadata-only: no lowering/eval/optimizer/Flat/CLI/default/ceiling/example behavior changed, all direct wrapped modules remain public, and exact `KARD-E2213` remains. The seven-file ACL, focused 14/14, full Karda (242 core tests), all ten examples, family portfolio/native-identity gates, and fresh Sol xhigh pass. Same-path clean rebuilds at the pre-K3 base and K3 tip prove byte-identical FC05 pretty/compact/map/fingerprint output with authoritative tuple 117,568 / 74,996 / 38,223 / `0f13721b73a735befab2941afa8157d2`. | Closed. Preserve the additive package inventory, deterministic render/lookup/guard suite, public direct modules, and exact diagnostic adapters; any future default, removal, or CLI exposure remains under D-K approval. |
| S-01 | controller substrate | implemented, reviewed, integrated | Integrated sequence `1d341591`, `12cf4509`, `a9fcb0b6`, `0a8d6455`, `57a09f3f` enforces exact-two validity fields on the real `Residual_sc_pred` FE route, preserves standalone signer construction, shares one ScriptContext/TxInfo decode in vesting claim, and pins exact public/private provenance inventories. Pre-fix real PluC accepted malformed one- and three-field ranges; the new matrix rejects empty/one/three and meters exact-two. Fresh Sol xhigh accepted capture, route, evidence, and fixed 12,500-byte envelope. Missing Karda and CardaLog provenance portfolio ports are integrated as `72612707` and `f7a0c7d2`; both prove the three retired value roles absent while retaining `_k` continuations. | Closed. Keep `make test-validity-arity-pluc` and all four FE/backend/family gates in the final matrix. |
| S-02 | controller substrate | active; S-02A integrated, S-02B.1 bounded prototype rejected | Integrated `bd598140`, `e2d05250`, `1b4eee01` remain unchanged. The final-close goal explicitly authorized canonical Spending tag 1/arity 2. A fresh lane reproduced the fail-open baseline (`Success(unit)` on invalid tag 0), then two Luna attempts produced a semantically ordered guard that rejects wrong tags, arities 0/1/3, and non-constructors across all three decoder paths. Neither passed the fixed gates: compact M8 was 51,571 then 51,438 bytes versus strict `< 50,000`; final pretty M8 was 125,572 versus 120,000; the final focused suite was 15 pass / 10 fail. Fresh Sol also found private-binder reuse/shadowing outside the freshness allocator. No commit is accepted. | Start a fresh design; do not reuse the rejected source. Measure one closed private canonical-ScriptInfo validator binding per final fragment, called after field-2 extraction and before business logic, with unique private binders and a fused field-head/unConstr chain. Preserve strict `< 50,000`, all structural gates, and the full backend/FE/example/family/PluC matrix. The reviewed size estimate is only a hypothesis. Broader richer-field/schema work remains separate. |
| S-03 | controller + FE lanes | active; R1-A0 typed empty-authority boundary accepted | The fresh R1-A0 R2 sequence `6ee403e1` through `4df3e1ed` installs one strict typed receipt package with opaque nominal identities, bounded strict JSON parsing, canonical identity transcripts, defensive byte copies, and a literal-empty production authority. Test-only repairs made every nominal swap, poison package, installed-prefix, allocation-cap, and equality control discriminating. Fresh Sol xhigh returned PASS; the controller reran receipt 16/16 (1,136 positive, 187 negative, 28 nominal swaps), installed API, findlib byte/native link, SHA, `@install`, backend, and parity-honesty gates. Review/evidence commit `aaf96eee` preserves the incomplete, FAIL, and final PASS reviews with hashes and compressed raw events. This accepts no route or receipt, does not close S-03, and leaves parity exactly `0 example / 16 test-only / 0 absent`. | Use the accepted R1-A0 nominal/API boundary for the separately reviewed D1 typed binding API and empty production registry. Then implement and review the remaining route/profile authority, atomic publication, receipt integration, and R2–R5/D2–D3 slices in dependency order. Do not import the rejected R1-A v2 authority or treat empty authority as public acceptance. |
| S-04 | controller harness | active; clean-room D1 waits for typed profile binding API | HEAD still has the rejected shared-`/tmp` driver boundary. A fresh Sol xhigh architecture review accepted a clean-room D1 manifest/discovery/path slice and corrected its dependency to accepted R1 types/API, not R2–R5 or registry population. The integrated R1-A0 boundary supplies nominal IDs, strict receipt parsing, and an empty authority lookup, but its public API does **not** yet expose typed command templates, slot/input/output roles, capabilities, or complete-template instantiation. D1 therefore remains undispatchable. D2 supervision and D3 receipt integration are unstarted. | Design, implement, and independently accept the narrow additive R1-A1 typed profile/template binding API while production authority remains empty. Then dispatch the frozen D1 work order with sealed test-only authority. Only after D1 review may D2 start; D3 waits for R2–R5 plus D2. Do not repair or copy rejected S-04 or R1-A v2/v3 source. |
| B-R0 | Blaster orchestration | architecture-decision required | Two bounded Luna attempts remain unmerged. Fresh Sol architecture review confirms a Darwin snapshot/PID/PGID wrapper cannot simultaneously contain an unobserved `setsid` descendant after reparenting and avoid signalling unrelated processes; polling cannot create the missing inherited containment relationship. Atomic audit-token signalling would fix only PID reuse, while Endpoint Security can drop events and requires a restricted entitlement. | User approves a Linux cgroup-v2 containment environment (local VM, remote builder, or delegated host), including whether cgroup memory replaces or only contains aggregate RSS; then implement birth-in-cgroup, `cgroup.kill`, and recursive `populated=0` evidence before H1. |
| B-T0 | Blaster extraction | deferred-measurement at S1 recovery preflight; evidence integrated | Wave-11C proved the exact bank-09 root suspends at `cabolRunDataListOpResidual`. R3's architecture passed independent review, but Luna attempt 1 consumed two S1 slots with exit 127 because the frozen PATH lacked `lake`; no Lean process launched, the initial red was skipped, and the candidate failed source review. An independently accepted recovery preserved that breach and the original cap, then failed closed before Luna attempt 2 because the exact Nix preflight saw the flake shell-hook banner on stdout and dirty-tree warning on stderr. No S2–S5, compiled fixture, prefix artifact, replay, accepted code, or product implementation exists. `5f21048e` records that exact boundary; `ab9fa897` repairs `DIGESTS.txt` to the independently reviewed 86 payload entries, excluding the digest list itself and post-list final review. All 86 digests verify; the digest-list SHA-256 is `4262444797647c80f917f2c20f67ad505f9b813db43a11d4115aa83b34b5c192`. The separate 14-entry recovery manifest remains distinct. | Preserve the exclusive failure receipt and forensic source. Do not land or repair the rejected R3 source. T0 is not complete and supplies no proof premise. A future authorized retry must start from this ledger; otherwise full completion requires explicit user acceptance of the measured limitation. |
| B-T1 | Blaster formal | A-prime deferred at A0; evidence integrated | T0 stayed outside the proof trust base. A fresh Sol-xhigh architecture review conditionally accepted the bounded A-prime ladder and corrected A3 toward an expected not-applicable state-equality shortcut. The Codex Luna adapter returned exit 0, but the candidate reconstructed a failed post-launch `a0-setup` receipt after its exclusive slot was consumed. The sole A0 build exited 1 on two missing namespace qualifications before any new A-prime `ObservationEquations` theorem elaborated. The build did replay the pre-existing observation witness. Luna added the likely namespace fix only after the charged build; it is unverified. No A1–A4, mutation, axiom, or exact 3x2 theorem command ran, and no implementation commit is accepted. | Preserve the Wave-12 dossier and forensic source. Do not repair or retry it under the exhausted A0 ledger. A future authorized A-prime retry must start from a clean then-current base with an immutable setup failure receipt and a red-first namespace/import smoke. |
| B-H1 | Blaster formal | blocked on containment and semantic prerequisites | Symbolic CEK/H1 remains deferred, not falsified. B-R0 has no accepted resource containment on Darwin, and B-T1/B-C1 have not supplied the exact checked semantic interface. | Obtain D-R0 approval and an accepted Linux cgroup-v2 wrapper, then complete the exact A-prime/Lane-C semantic prerequisites before any bounded H1 run. |
| B-C1 | Blaster formal | blocked on B-T1 | Wave-9 congruence/H1 and Lane C were correctly deferred. | A/B/C interface acceptance plus semantic congruence over the exact committed root; no private-worker or state-head shortcut. |
| B-U1 | Blaster formal | architecture-locked | UniversalLift is 6/7; bank-09 final closure hangs around the last obligation under multiple bounded runs. | Materially different cutpoint yields a clean bounded rebuild and receipt, or user approves a permanent limitation from a concrete no-go packet. |
| B-F1 | Blaster formal | architecture-locked | bank-09 free-leaf Halt is hard-deferred-by-proof; unchanged O5 retries are forbidden. | Materially smaller honest cutpoint proves residual Halt without pin Success, or user approves a permanent exclusion. |
| B-10 | Blaster formal | active | bank-10 remains reverse-only-by-proof. | Forward direction with non-vacuous exact-root evidence, or an approved directional limitation. |
| V-FINAL | controller | not started | Accepted component gates exist, but S-02, S-03, S-04, L-C3, L-K1/L-K2, and formal/approval rows remain open. No clean-checkout full matrix or cleared-context final review can yet establish closure. | After every non-closed row—active, deferred, approval-gated, or architecture-locked—is implemented, superseded, or explicitly accepted by the user as required, run the bounded backend, four FE, examples, family, harness, Blaster, and formal gates in a clean checkout, then obtain one cleared-context integrated-tree review. |

Rejecting evaluator paths remain explicitly `Uncosted` unless the selected
tool returns honest failure-path execution units.  ISO/general-purpose Pascal,
a general on-chain Prolog/Datalog engine, generic K/q/SQL, and per-language
LSP completeness are explicit non-goals of this programme.

## Operational worker boundary

`gpt-5.6-luna` implemented the accepted S-01/S-02A repairs and preserved
CardaLog/Karda candidates in isolated worktrees; fresh Sol reviewers remained
read-only and independent. The quota has reset. The model-fleet Codex Luna
route ran the A-prime worker to completion and returned exit 0 on 2026-08-11;
the implementation was rejected. The preferred Copilot
adapter separately returned a monthly-usage-limit message, which is an adapter
result and not evidence that Luna is unavailable. No alternate implementation
model has been substituted. Keep prepared work orders and rejected candidates
isolated, and use the working Luna route with the normal independent review.
Some Copilot/linked-worktree sandboxes could not write Git metadata, so managers,
not workers, created commits only after host-side gates and ACL review. Normal
GLM failures and every Luna fallback/repair are recorded in lane logs. Frontend
correction remains forbidden in the controller cwd.

## B-R0 architecture decision packet

The preserved Wave-10R fatal reproduction returned supervision failure while
reporting an empty survivor set even though the exact root, `setsid` child, and
escaped grandchild were still alive. Two subsequent candidates remained
unmerged. Their final review identified the same irreducible boundary:

- a child can fork, enter a new session/process group, and be reparented before
  the next process-table snapshot;
- after that loss of ancestry it is indistinguishable from an unrelated
  same-user process, so killing it violates unrelated-process safety and not
  killing it violates containment;
- checking process start identity and then calling `kill(pid)` is not an atomic
  identity-bound signal, while unreadable unobserved processes cannot safely be
  classified as either owned or unrelated;
- more polling, private PGIDs, or evidence-schema changes do not create the
  missing kernel-maintained inherited membership.

Darwin Endpoint Security can report forks but requires an Apple-granted
restricted entitlement/system extension and exposes sequence gaps when events
are dropped. It therefore does not provide a smaller fail-closed project-local
wrapper. The reviewed replacement is a Linux cgroup-v2 leaf in which the root
is born before it can fork, the workload cannot migrate out, cleanup uses
`cgroup.kill`, and completion requires recursive `cgroup.events` `populated 0`.
See the kernel's [cgroup v2 documentation](https://docs.kernel.org/admin-guide/cgroup-v2.html)
and Apple's [Endpoint Security setup](https://developer.apple.com/documentation/endpointsecurity/monitoring-system-events-with-endpoint-security).

Recommendation: retain recursively sampled process RSS inside the stable
cgroup as the primary historical metric, and record cgroup `memory.peak` as a
secondary containment/accounting metric. This avoids silently changing the
approved RSS definition, because cgroup memory includes charges that are not
identical to summed resident sets. A local Linux VM, remote Linux builder, or
trusted delegated Linux host is required; the current machine has a Docker CLI
but no running Docker daemon. H1 remains deferred, not falsified, until this
gate is implemented and independently accepted.

## Approval ledger

Decisions D-P, D-A, D-C, and D-K were **approved 2026-08-27** to retire legacy
surfaces completely. Authoritative policy:
[`language-family/SURFACE-RETIREMENT-POLICY.md`](language-family/SURFACE-RETIREMENT-POLICY.md).
Execution WOs: `language-family/m9/WO-SURFACE-RETIREMENT-*.md`. Until those WOs
close, the codebase may still contain legacy parsers — treat them as **migration
debt**, not supported product.

| ID | Decision | Status |
|---|---|---|
| D-P | PasCard v2 only; retire v1 line DSL, Wirth teaching path, and implicit v1 default. | **APPROVED 2026-08-27** — implement in `WO-SURFACE-RETIREMENT-PASCARD.md`. |
| D-A | AdaBasic canonical `CONTRACT` only; mandatory `END IF`; retire legacy `PROGRAM`. | **APPROVED 2026-08-27** — implement in `WO-SURFACE-RETIREMENT-ADABASIC.md`. |
| D-C | CardaLog typed Datalog default (native bounded-auth + flagship canonical for FC); retire legacy line `.clog`. | **APPROVED 2026-08-27** — implement in `WO-SURFACE-RETIREMENT-CARDALOG.md`. |
| D-K | Karda canonical array + narrowed public API; retire legacy CLI/eval semantics. | **APPROVED 2026-08-27** — implement in `WO-SURFACE-RETIREMENT-KARDA.md`. |
| D-R5 | Receipt R5 reproducibility contract: compare two complete same-route runs, one accepted R4 fact per retained R3 vector, compare all facts except across-run generation, return opaque `Reproducible.t`; no publication or cross-language byte equality in R5. | **APPROVED 2026-08-27** — implement in `src/family_evidence/` (OX-A07). |
| D-DIAG | Family invalid-route machine diagnostic protocol: empty stdout; stderr is exactly one bounded `cabol.family.diagnostic/v1` JSON record plus LF (closed code + full span schema). | **APPROVED 2026-08-27** — bind to accepted route profiles and D3 R2 invalid-source comparison (OX-A07). |
| D-S02 | Tighten the shared residual ScriptInfo ABI to canonical Spending tag 1/arity 2. | **Approved by the 2026-08-11 final-close goal.** Two bounded implementations were rejected on fixed size and structure, not on policy. The authorization remains the fail-closed correction with canonical positives, prior-accepted malformed negatives, strict `< 50,000`, and the full backend plus four-FE/family/PluC gates; it does not authorize a cap increase or reuse of the rejected source. |
| D-B | Accept any permanent Blaster diagnostic, process, or proof limitation, including B-T0, bank-09, or bank-10. | Reproducible bounded no-go evidence, trust-boundary impact, alternatives, and reviewer verdict. |
| D-R0 | Authorize Linux cgroup-v2 infrastructure for the Blaster resource gate and select its memory-accounting role. | Snapshot-wrapper fatal reproduction, two rejected candidates, fresh architecture no-go, environment/dependency plan, and RSS-vs-cgroup metric recommendation. |

## Baseline and final gates

- `make test-blaster-status` — PASS, 24/24, no registry drift.
- `make test-blaster-product-integrity-structural` — PASS.
- Controller substrate at `1827f21e`: `timeout 600 nix develop -c make test-backend` —
  PASS, 36 + 46 + 24 = 106.
- `timeout 600 nix develop -c make test-validity-arity-pluc` — PASS against
  PluC 0.2.0 for retained AdaBasic FC01/FC05, PasCard FC01/FC05, and the
  checked-in AdaBasic portfolio route; empty/one/three reject and exact-two
  succeeds with positive CPU/memory.
- `timeout 900 nix develop -c make test-pascard`, `make test-adabasic`,
  `make test-karda`, and `make test-cardalog` — PASS on the integrated tree;
  all four corresponding examples targets also pass. PasCard's known
  load-sensitive timeout assertion passed on the unchanged rerun and standalone
  gate; all semantic suites passed in both runs.
- After integrating `1827f21e`, `timeout 900 nix develop -c make
  test-cardalog` and `timeout 600 nix develop -c make examples-cardalog` —
  PASS on the controller tree.
- After integrating `37fa00a0`, `timeout 900 nix develop -c make test-karda`
  and `timeout 600 nix develop -c make examples-karda` — PASS on the
  controller tree.
- After integrating `64ce38d1`, `timeout 900 nix develop -c make
  test-cardalog` and `timeout 600 nix develop -c make examples-cardalog` —
  PASS on the controller tree with the focused tooling suite at 29/29.
- After integrating `261ce948`, `timeout 1200 nix develop -c make
  test-adabasic` and `timeout 600 nix develop -c make examples-adabasic` —
  PASS on the controller tree with the focused A2 property suite at 6/6.
- After integrating `70944a44`, `timeout 900 nix develop -c make test-karda`
  and `timeout 600 nix develop -c make examples-karda` — PASS on the
  controller tree.
- After integrating `1ef195ea`, `timeout 1200 nix develop -c make
  test-cardalog` and `timeout 600 nix develop -c make examples-cardalog` —
  PASS on the controller tree with the focused tooling suite at 33/33.
- After integrating `d84ebe5a` + `a1150fa9`, `timeout 900 nix develop -c
  make test-cardalog` and `timeout 600 nix develop -c make
  examples-cardalog` — PASS on the controller tree; focused tooling is 34/34,
  all eight examples pass, and the documented native-map/EXPLAIN/version
  commands were independently verified.
- After integrating `6324d344` + `16fdcc02`, the parallel PasCard Make gate
  reproduced host-scheduling false failures in old and new bounded-process
  assertions while focused suites and examples passed. `89e0067c` serializes
  only the cross-executable Dune schedule (`-j 1`) without changing test
  deadlines, assertions, or explicit Domain/process concurrency coverage.
  `timeout 1200 nix develop -c make test-pascard` then passed twice on the
  controller; `timeout 600 nix develop -c make examples-pascard` also passed.
- `timeout 600 nix develop -c make test-family-portfolio` — PASS, 13;
  `timeout 600 nix develop -c make test-family-native-identity` — PASS, 4.
- `timeout 600 nix develop -c dune exec test/test_v3_preamble.exe` — PASS,
  4 tests including all-purpose malformed-shape/type and decode-once evidence.
- Each FE commit must pass its isolated lane suite, ACL/diff review, and a fresh
  skeptical review before integration.
- S-03 is not a passing gate: S-03A does not compile; S-03B is rejected and
  unintegrated.
- `compile-examples` hardening is not a passing gate: the 93/0 corpus run is
  candidate-only, the focused signal regression has no PASS, and HEAD retains
  the shared `/tmp` output.
- Final closure additionally requires clean-checkout reproducibility, the full
  family/backend/harness matrix, bounded formal gates, and a cleared-context
  integrated-tree review.
