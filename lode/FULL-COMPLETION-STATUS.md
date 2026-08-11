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

## Live implementation ledger

| ID | Owner | State | Current evidence and dependency | Completion seam |
|---|---|---|---|---|
| L-P1 | PasCard lane | implemented, reviewed, integrated | `8d0493a9` completes the located typed v2 FC05 Claim/Cancel backend. Integrated `6324d344` + `16fdcc02` pin one explicit `Canonical_v2.compile_source` artifact across reference evaluation, maps, serialization attempts, PluC cost, and four-domain determinism. The artifact is 60,437 pretty chars / 38,953 compact chars / 22,807 map chars with fingerprint `8f0b4c7d7a8e8d40523e4cace335d205`; Claim measures 18,316,994 CPU / 73,318 memory and Cancel 11,166,251 / 44,067. Claim reject, Cancel reject, and unknown action are exact exit-1 `Uncosted`. PluC 0.2.0 emits a 761-byte candidate but rejects it on documented Flat parse-only input (`Extra data after program`), so validated Flat and derived double-CBOR are honestly `Unavailable`; default-v1 measurements are not borrowed. Fresh Sol xhigh passed the repaired seven-file range. Controller `89e0067c` serializes this process-heavy lane gate without weakening deadlines/assertions; the exact Make target then passed twice and examples passed. v1/default/ABI/classifier policy is unchanged. | Closed. Keep the serialized full lane, focused 15/15 + v2 FC05 22/22, examples, real accepting costs, reject `Uncosted`, and Flat-validation failure in the final matrix. |
| L-P2 | PasCard lane | implemented, reviewed, integrated | `15df3501` adds a non-flagship Pascal arithmetic contract plus 16 generated Wirth specimens, format/parser properties, alpha-equivalent structural and same-identifier lexical metamorphisms, stable invalid-form diagnostics, host/backend +/- parity, v1 compatibility, and explicit v2 boundary checks. Focused 5/5, full PasCard, examples, and fresh review pass. A low-only coverage opportunity remains because generated IF specimens accept and CASE specimens reject, while the named example supplies an independent +/- control. | Closed; optionally balance per-shape outcome parity as a low-priority corpus strengthening. |
| L-A1 | AdaBasic lane | implemented, reviewed, integrated | `ba7063dd`, `774d7006`, `a259863b`, and `401c6476` retain the explicit canonical compile/check/eval path. Integrated `de01e69d` + `a29ca722` add `contract format` and selected-validator `contract explain`, full span-erased checked-Core round-trip/idempotence, failure-before-stdout discipline, and deterministic retained-source digest evidence. Integrated `7db5f4b5` + `372bf95e` add `contract cost` on that same prepared checked route with deterministic artifact, policy, source, map, size, residual-mode, runtime, and honest cost/`Uncosted` evidence; an exclusive temporary-directory helper makes the focused suite safe under parallel execution. Focused 4/4 and four concurrent focused suites (24/24), full AdaBasic, examples, real PluC, and fresh final review pass. Legacy/default selection, optional `END IF`, and fixed ceilings are unchanged. | Closed. Keep canonical command, retained-artifact, parallel-safety, full lane, examples, and measured cost gates in the final matrix. |
| L-A2 | AdaBasic lane | implemented, reviewed, integrated | `261ce948` adds a checked-in non-flagship structured BASIC programme and a six-test end-to-end property corpus. It covers 32 byte-distinct canonical case variants with per-occurrence case polarity, protected strings/comments, equal checked Core and evaluator results; independent apostrophe/REM insertion/removal; nested IF/SELECT/FOR EACH and continuation token spans; terminal flow; exact located diagnostics; decoded nonempty maps; host-fold legacy-vs-canonical route separation; and a supported legacy `FUNCTION` → `fUnCtIoN` case-only artifact equality seam without pretending that the partially case-sensitive legacy grammar is globally folded. The first two bounded candidates were rejected for vacuous generators/assertions; the fresh A2c range passed one final Sol xhigh review. Focused 6/6, full AdaBasic, examples, ACL/diff/trailer, and controller reruns pass. | Closed. Keep the property suite, legacy partial-case boundary, full lane, and examples in the final matrix. |
| L-C1 | CardaLog lane | implemented, reviewed, integrated | `a10325a8` fixes actual-input source-map provenance for FC01/FC03/FC05 without changing UPLC. `64ce38d1` adds an opaque immutable bounded-auth prepared object retaining exact source/name, candidate, the same compiled artifact/metrics/map, canonical format, and deterministic checked/planner/reference manifest. Direct check/format/plan/explain/eval/cost/map operations share it; evaluation uses the retained UPLC and live ScriptContext, while rejecting costs are explicitly `Uncosted`. `1ef195ea` exposes strict additive `--native bounded-auth` CLI adapters with seven CLI/direct equivalence seams, exact exit policy (eval Reject 2; successful Uncosted cost 0; Accept 0; Unsupported 3), strict parser negatives, stdout/stderr/no-write sentinels, serial/parallel determinism, and legacy/default/flagship/native byte and diagnostic stability. Focused tooling 33/33, full CardaLog, examples, ACL/diff/trailer, controller reruns, and final Sol xhigh review pass. | Closed. Preserve the explicit native selector and no-flag/default policy pending D-C approval. |
| L-C2 | CardaLog lane | implemented, reviewed, integrated | `1827f21e` adds the bounded native authorization route. Coarse one-rule/four-declaration admission rejects aggregate/comparison shapes before `Planner.schedule_single_rule` delegates the existing generic scheduler; unsafe unbound negation therefore retains exact `CLOG-E2301` behavior without reordering the complete planner. Focused bounded-auth 11/11 and tooling CLI 19/19 pass with exact spans/messages, direct generic-seam coverage, and FC01/FC03/FC05 anti-template controls. Full CardaLog, examples, ACL/diff/trailer checks, and fresh Sol xhigh review pass. | Closed. Keep focused bounded-auth/tooling, full lane, examples, and anti-template gates in the final matrix. |
| L-C3 | CardaLog lane | active residual; three property candidates rejected | L-C3b's focused 15 tests passed, but the properties did not establish genuine original-vs-renamed alpha equivalence or sufficient semantic witnesses. L-C3c stopped before tests at `test/cardalog/test_bounded_auth.ml:214` because a local iterator value lacked a `B.candidate` annotation before `candidate.scheduled_goals`; that is a test-only record-field ambiguity, not a proved product defect. Two rejected candidates are committed only on isolated branches (`66e157de`, `f21d25b0`); L-C3c is uncommitted; none is integrated. A later read-only audit found that production permits zero deny facts while one diagnostic describes allow and deny bounds as 1..8; a test must characterize that boundary rather than silently choose policy. | L-C3D is only a prepared Luna work order at `lode/language-family/m6/WO-CARDALOG-LC3D-PROPERTY-CLOSURE-LUNA.md`, not a started implementation. It is limited to `test/cardalog/test_bounded_auth.ml` and must prove alpha equivalence with reference and UPLC witnesses, a semantic mutant, valid reordering, unsafe negation, duplicate/bound policy, exact identical-source determinism, and parallel semantic outcomes before full lane/examples and fresh review. |
| L-C4 | CardaLog lane | implemented, reviewed, integrated | `d84ebe5a` fixes the audit-discovered legacy `compile --source-map` partial-write bug: unsupported legacy maps now fail before UPLC/map writes or stdout success while preserving the exact diagnostic. TDD reproduced the base failure, focused tooling is 34/34, full CardaLog and all eight examples pass, and fresh Sol accepted. `a1150fa9` corrects the live README and source comments, verifies the cited legacy/native/flagship commands, and leaves frozen package evidence untouched. | Closed. Preserve the legacy no-write sentinel test and honest route documentation. |
| L-K1 | Karda lane | active; K1a/K1b/K1c integrated | `cb2ebe60` adds the grammar-derived serializer core after Luna repair and fresh review; `72612707` ports S-01 provenance retirement. `2fbf6cfc`, `2ca28392`, and `37fa00a0` replace positional whole-program flagship dispatch with unique checked-semantic role recognition, accept acyclic forward references, preserve public original names/AST/spans while normalizing only internal lowering, and fail closed on near-misses. Integrated `d6024df0` + `70944a44` make one retained tooling artifact drive pretty/compact/map/provenance/fingerprint plus a bounded Flat serialization attempt, with timeout/output caps, kill/reap, stderr separation, partial-FD/temp cleanup, exact actual-filename map coherence, deterministic failures, and honest `Uncosted`. PluC 0.2.0 emits candidate Flat bytes but rejects the same bytes under its documented parse-only input with `Extra data after program`; Flat and double-CBOR therefore report `Unavailable`, and observed 473/609/1210-byte candidates are explicitly unvalidated. The authoritative clean-rebuild FC05 tuple is 117,568 pretty / 74,996 compact / 38,223 map with fingerprint `0f13721b73a735befab2941afa8157d2`; the older ledger tuple came from an intermediate review packet and is contradicted by the original K1c work order, final Sol full-suite output, and byte-identical same-path rebuilds at K1c base and K3 tip. No safe Karda-only optimizer reduction was found. Full Karda/examples and final Sol xhigh pass. | K1a/K1b/K1c coherence is closed. Active residuals: K2 live eval/cost, PluC Flat tool compatibility, and evidence-backed FC05 optimization or a measured no-win decision. |
| L-K2 | Karda lane | active residual; three candidates rejected | The retained-artifact candidate `f727d191` passed manager gates but accepted Yojson extensions and left temporary allocation outside protected failure handling. K2b `4fc70f8e` passed focused 17/17, full Karda/examples, and real FC03 accept cost (27,172,012 CPU / 115,202 memory), but fresh Sol rejected its JSON, prevalidation, cost-status, and cleanup boundaries. A third uncommitted candidate passed focused tooling 20/20, full Karda/examples/family gates, and measured the same FC03 accept cost, but exposed fixtures only through `plan`/`audit-normalize`; it did not satisfy the required actual `karda eval` and `karda cost` public routes. Its isolated diff is preserved with SHA-256 `2e8f17e31dae92ea26bea3aa4e3f51edf213ed9d780c98b9af69891fc87aa8f1`. No candidate is integrated. | The clean K2C worktree and durable Luna work order `lode/language-family/m6/WO-KARDA-K2C-LIVE-EVAL-COST-LUNA.md` require `eval`/`cost --fixture` on explicit live inputs while preserving byte-compatible no-fixture behavior. The implementation must validate fixtures before compilation/serialization/PluC, use a strict JSON boundary, make process status dominate parsed output, report setup/close/cleanup failures honestly, and retain same-artifact +/-/provenance evidence. Dispatch is paused only because both Luna routes are quota-limited. |
| L-K3 | Karda lane | implemented, reviewed, integrated | `3356b4c5` removes the module-global Array-core naming counter and makes the 12 public builders construction-local. Integrated `071bfb8f` adds an opaque immutable `Karda.Compatibility` package inventory with typed axes, shapes, bounds, key/default policies, deterministic text/JSON renderings, lookups, guards, and diagnostic adapters including exact `KARD-E2112`. It is additive and metadata-only: no lowering/eval/optimizer/Flat/CLI/default/ceiling/example behavior changed, all direct wrapped modules remain public, and exact `KARD-E2213` remains. The seven-file ACL, focused 14/14, full Karda (242 core tests), all ten examples, family portfolio/native-identity gates, and fresh Sol xhigh pass. Same-path clean rebuilds at the pre-K3 base and K3 tip prove byte-identical FC05 pretty/compact/map/fingerprint output with authoritative tuple 117,568 / 74,996 / 38,223 / `0f13721b73a735befab2941afa8157d2`. | Closed. Preserve the additive package inventory, deterministic render/lookup/guard suite, public direct modules, and exact diagnostic adapters; any future default, removal, or CLI exposure remains under D-K approval. |
| S-01 | controller substrate | implemented, reviewed, integrated | Integrated sequence `1d341591`, `12cf4509`, `a9fcb0b6`, `0a8d6455`, `57a09f3f` enforces exact-two validity fields on the real `Residual_sc_pred` FE route, preserves standalone signer construction, shares one ScriptContext/TxInfo decode in vesting claim, and pins exact public/private provenance inventories. Pre-fix real PluC accepted malformed one- and three-field ranges; the new matrix rejects empty/one/three and meters exact-two. Fresh Sol xhigh accepted capture, route, evidence, and fixed 12,500-byte envelope. Missing Karda and CardaLog provenance portfolio ports are integrated as `72612707` and `f7a0c7d2`; both prove the three retired value roles absent while retaining `_k` continuations. | Closed. Keep `make test-validity-arity-pluc` and all four FE/backend/family gates in the final matrix. |
| S-02 | controller substrate | active; S-02A integrated, S-02B.1 approval-gated | Integrated `bd598140`, `e2d05250`, `1b4eee01`: exact outer ScriptContext/TxInfo and all six ScriptInfo tag/arity guards, branch-local Mint/Cert/Proposal primitive validation retained through optimization, and a consuming cache/reference contract proving exactly one raw TxInfo decode beneath the exact-16 guard. Fresh Sol returned PASS; six deterministic compact artifacts remain below 50 KiB. The follow-up decoder audit found that the shared residual fragment validates outer ScriptContext tag/3 and TxInfo tag/16 but does not validate the nested ScriptInfo payload. Backend positive fixtures currently use `Constr 0 []`, although canonical Spending is tag 1/arity 2, so all four residual artifacts fail open on the wrong purpose. Tightening this shared ABI would reject previously accepted malformed inputs and therefore requires explicit user approval. The composed M8 compact artifact is 49,473 bytes, leaving only 527 bytes under the fixed 50,000 ceiling. Broader teaching/live V3 Address, Value, Interval, multi-input, and source-located nested-field coverage remains open. | Await D-S02 approval before TDD for canonical Spending tag 1/arity 2 while preserving the 50 KiB ceiling and all language gates. Independently complete the finite declared richer-field/schema matrix; do not relabel S-02A as the whole S-02 programme. |
| S-03 | controller + FE lanes | active; two uncommitted harness candidates rejected | S-03A still does not compile: its retained build log ends on artifact-input/identity and record-field type ambiguities. A manager-run S-03B focused suite reported 9/9, but no run log is retained in that worktree and review rejected the design: nominal slots are swappable, PasCard v2 and AdaBasic FC05 version labels are wrong, CardaLog rendering is checkout-path dependent, custom-output map limits and Karda/CardaLog cost states are misstated, exact retained strings are not compared across rebuilds, and runtime/cost/Flat/validated-Flat/double-CBOR identity is only free-form text. Neither candidate is integrated. | Repair S-03B through Luna. Bind each nominal slot, use exact route/version labels, canonical path-independent provenance, exact retained-string plus digest equality, and typed runtime-input/outcome, cost-status/units, raw/validated Flat, and double-CBOR evidence. Then run focused, backend, all four FE/examples, family, clean-checkout, and fresh-review gates. Luna dispatch is paused while quota is unavailable. |
| S-04 | controller harness | active; compile-examples candidate rejected | HEAD still compiles every source through one shared `/tmp/_cabol_example.uplc`. The isolated four-file candidate uses a checked NUL manifest and private unique outputs, fixes FC00 grammar, and the real corpus reported 93 pass / 0 fail, but it remains uncommitted. Bare `CABOL_BIN=cabol` is incorrectly resolved under the repository instead of once through `PATH`. Its first two signal traces return HUP=129 then INT=143 rather than 130; the final foreground self-signal attempt passes HUP but lets INT interrupt the parent test before verdict. The test's legacy snapshot also uses unchecked process-substitution discovery. | Repair the preserved candidate through Luna: resolve bare executable names once through `PATH`, keep explicit relative/absolute path rules, make snapshot discovery fail closed, and supervise bounded HUP/INT/TERM without signalling the parent. Require `bash -n`, focused driver PASS, real 93-source corpus PASS, backend/native-identity gates, ACL/diff review, and fresh review. Luna dispatch is paused while quota is unavailable. |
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

No decision below may be applied implicitly.

| ID | Decision | Evidence required before asking |
|---|---|---|
| D-P | Make PasCard v2 the default and/or retire v1. | Evidence complete; recommendation **defer default switch and retain v1 long-term**. Of 38 top-level examples, 35 are v1-only, one both, one v2-only, one fixture-bound; all 13 compilable test fixtures are v1-only. `parse`/`check` cannot select v2; five non-Spending purposes and the broad teaching/Wirth language have no v2 replacement. Same-source FC01 v2 is +25.7% CPU and +24.3% Flat. Require version-complete tooling, receipts, migration/ABI/hash evidence, and a compatibility window before reconsideration. |
| D-A | Make AdaBasic canonical contracts the default and/or require `END IF`. | Evidence complete; recommendation **defer generic canonical-default flip and reject mandatory legacy END IF**. Full explicit `program` operations and `contract parse` are missing; all ten accepted top-level legacy examples fail the canonical parser. Canonical already requires `END IF`; legacy omission/aliases are accepted and shipped, formatter normalizes to `END IF`, and measured terse/terminated legacy artifacts and costs are identical. Stage additive namespaces/route selection first; keep legacy-v1 optional syntax. |
| D-C | Select a CardaLog no-flag default and map filename policy. | Evidence complete; recommendation **defer the default switch**. No flag is legacy for compile/explain, flagship is compile/plan only, and explicit native bounded-auth alone supplies all eight tooling operations; their grammars are incompatible and all eight examples depend on legacy. `d84ebe5a` closes the discovered legacy map partial-write defect and `a1150fa9` corrects live docs. Keep legacy no-flag plus explicit selectors; first add an explicit `--legacy`, classify consumers, and decide top-level map `file` semantics under a versioned artifact-policy gate. |
| D-K | Change Karda legacy/default CLI or public package API. | Evidence complete enough to recommend **defer every default/removal change**. Ten no-flag examples, family callers, direct wrapped modules, exact diagnostics/maps/fingerprints, and audit goldens are compatibility contracts. Stage only the additive opaque Compatibility metadata API now; reconsider an opt-in CLI after checked lookup has an honest lowering and native non-flagship evidence. Any future default change needs old/new receipts, a compatibility window, migration plan, and explicit user approval. |
| D-S02 | Tighten the shared residual ScriptInfo ABI to canonical Spending tag 1/arity 2. | Audit evidence is complete: the current shared residual fragment validates ScriptContext tag/3 and TxInfo tag/16 but accepts the wrong nested ScriptInfo purpose/shape; all four backend positives encode the noncanonical `Constr 0 []`. Recommendation: **approve the fail-closed correction**, add prior-accepted wrong-purpose/malformed negatives plus canonical positives, preserve the fixed 50,000-byte compact ceiling (current composed M8 is 49,473), and rerun backend plus all four FE/family gates. This is intentionally paused because it rejects previously accepted malformed inputs. |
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
