# Full-completion status

Live cross-programme ledger for the completion goal started on 2026-08-09.
Historical evidence remains in `STATE.md`, `GAPS.md`, `ROADMAP.md`, the Blaster
evidence dossiers, and the language-family readiness documents.  A row is not
closed merely because an earlier bounded gate passed.

Controller baseline: `9d4bd6bfb3a8ca832bff0973f842c7a6d80c08b8` on
`audit/2026-06-17-findings`; current integrated checkpoint is `1ef195ea`
after integrating the reviewed S-02A/S-01 substrate sequence, PasCard L-P1,
PasCard L-P2, AdaBasic L-A1a/L-A1b, Karda K1a, both missing S-01 provenance
portfolio ports, CardaLog L-C2/L-C1, AdaBasic L-A2, and Karda K1b/K1c. At the census,
tracked files were clean; existing
untracked evidence and registered worktrees were preserved.  Shell-only
Blaster status and structural-integrity gates passed at 24/24.  Compiler tests
require `nix develop` because ambient `dune` is unavailable.

## Live implementation ledger

| ID | Owner | State | Current evidence and dependency | Completion seam |
|---|---|---|---|---|
| L-P1 | PasCard lane | active; typed v2 FC05 integrated, measured envelope missing | `8d0493a9` completes the located typed v2 FC05 Claim/Cancel backend on the existing `54fc447b` action seam, with exact owner/constructor/arm/tag/order/span identity and unchanged v1/default policy. Focused 20/20, full serial PasCard, examples, reference-evaluator +/- and real maps pass. A 2026-08-10 D-P audit found that the previously recorded 74,423 pretty / 52,939 compact / 28,780 map / 761 flat / 767 double-CBOR and Claim/Cancel PluC costs are the **default-v1** FC05 artifact, not v2. Fresh v2 CLI evidence is 60,437 pretty / 38,953 compact / path-sensitive map 22,829, fingerprint `8f0b4c…`, with test-observed 1,267 Flat / 1,273 double-CBOR; those figures lack a retained-artifact real-PluC Claim/Cancel envelope gate and must not borrow v1 costs. | Add and independently review a true v2 FC05 retained-artifact size/serialization/Claim+Cancel PluC envelope with honest rejecting `Uncosted`; keep v1/default bytes and ceilings unchanged. |
| L-P2 | PasCard lane | implemented, reviewed, integrated | `15df3501` adds a non-flagship Pascal arithmetic contract plus 16 generated Wirth specimens, format/parser properties, alpha-equivalent structural and same-identifier lexical metamorphisms, stable invalid-form diagnostics, host/backend +/- parity, v1 compatibility, and explicit v2 boundary checks. Focused 5/5, full PasCard, examples, and fresh review pass. A low-only coverage opportunity remains because generated IF specimens accept and CASE specimens reject, while the named example supplies an independent +/- control. | Closed; optionally balance per-shape outcome parity as a low-priority corpus strengthening. |
| L-A1 | AdaBasic lane | implemented, reviewed, integrated | `ba7063dd`, `774d7006`, `a259863b`, and `401c6476` retain the explicit canonical compile/check/eval path. Integrated `de01e69d` + `a29ca722` add `contract format` and selected-validator `contract explain`, full span-erased checked-Core round-trip/idempotence, failure-before-stdout discipline, and deterministic retained-source digest evidence. Integrated `7db5f4b5` + `372bf95e` add `contract cost` on that same prepared checked route with deterministic artifact, policy, source, map, size, residual-mode, runtime, and honest cost/`Uncosted` evidence; an exclusive temporary-directory helper makes the focused suite safe under parallel execution. Focused 4/4 and four concurrent focused suites (24/24), full AdaBasic, examples, real PluC, and fresh final review pass. Legacy/default selection, optional `END IF`, and fixed ceilings are unchanged. | Closed. Keep canonical command, retained-artifact, parallel-safety, full lane, examples, and measured cost gates in the final matrix. |
| L-A2 | AdaBasic lane | implemented, reviewed, integrated | `261ce948` adds a checked-in non-flagship structured BASIC programme and a six-test end-to-end property corpus. It covers 32 byte-distinct canonical case variants with per-occurrence case polarity, protected strings/comments, equal checked Core and evaluator results; independent apostrophe/REM insertion/removal; nested IF/SELECT/FOR EACH and continuation token spans; terminal flow; exact located diagnostics; decoded nonempty maps; host-fold legacy-vs-canonical route separation; and a supported legacy `FUNCTION` → `fUnCtIoN` case-only artifact equality seam without pretending that the partially case-sensitive legacy grammar is globally folded. The first two bounded candidates were rejected for vacuous generators/assertions; the fresh A2c range passed one final Sol xhigh review. Focused 6/6, full AdaBasic, examples, ACL/diff/trailer, and controller reruns pass. | Closed. Keep the property suite, legacy partial-case boundary, full lane, and examples in the final matrix. |
| L-C1 | CardaLog lane | implemented, reviewed, integrated | `a10325a8` fixes actual-input source-map provenance for FC01/FC03/FC05 without changing UPLC. `64ce38d1` adds an opaque immutable bounded-auth prepared object retaining exact source/name, candidate, the same compiled artifact/metrics/map, canonical format, and deterministic checked/planner/reference manifest. Direct check/format/plan/explain/eval/cost/map operations share it; evaluation uses the retained UPLC and live ScriptContext, while rejecting costs are explicitly `Uncosted`. `1ef195ea` exposes strict additive `--native bounded-auth` CLI adapters with seven CLI/direct equivalence seams, exact exit policy (eval Reject 2; successful Uncosted cost 0; Accept 0; Unsupported 3), strict parser negatives, stdout/stderr/no-write sentinels, serial/parallel determinism, and legacy/default/flagship/native byte and diagnostic stability. Focused tooling 33/33, full CardaLog, examples, ACL/diff/trailer, controller reruns, and final Sol xhigh review pass. | Closed. Preserve the explicit native selector and no-flag/default policy pending D-C approval. |
| L-C2 | CardaLog lane | implemented, reviewed, integrated | `1827f21e` adds the bounded native authorization route. Coarse one-rule/four-declaration admission rejects aggregate/comparison shapes before `Planner.schedule_single_rule` delegates the existing generic scheduler; unsafe unbound negation therefore retains exact `CLOG-E2301` behavior without reordering the complete planner. Focused bounded-auth 11/11 and tooling CLI 19/19 pass with exact spans/messages, direct generic-seam coverage, and FC01/FC03/FC05 anti-template controls. Full CardaLog, examples, ACL/diff/trailer checks, and fresh Sol xhigh review pass. | Closed. Keep focused bounded-auth/tooling, full lane, examples, and anti-template gates in the final matrix. |
| L-K1 | Karda lane | active; K1a/K1b/K1c integrated | `cb2ebe60` adds the grammar-derived serializer core after Luna repair and fresh review; `72612707` ports S-01 provenance retirement. `2fbf6cfc`, `2ca28392`, and `37fa00a0` replace positional whole-program flagship dispatch with unique checked-semantic role recognition, accept acyclic forward references, preserve public original names/AST/spans while normalizing only internal lowering, and fail closed on near-misses. Integrated `d6024df0` + `70944a44` make one retained tooling artifact drive pretty/compact/map/provenance/fingerprint plus a bounded Flat serialization attempt, with timeout/output caps, kill/reap, stderr separation, partial-FD/temp cleanup, exact actual-filename map coherence, deterministic failures, and honest `Uncosted`. PluC 0.2.0 emits candidate Flat bytes but rejects the same bytes under its documented parse-only input with `Extra data after program`; Flat and double-CBOR therefore report `Unavailable`, and observed 473/609/1210-byte candidates are explicitly unvalidated. FC05 remains 117,532 pretty / 74,960 compact / 38,209 map with fingerprint `a051774ec3355e1d59de15a2816c3ca8`; no safe Karda-only optimizer reduction was found. Full Karda/examples and final Sol xhigh pass. | K1a/K1b/K1c coherence is closed. Active residuals: K2 live eval/cost, K3 compatibility API, PluC Flat tool compatibility, and evidence-backed FC05 optimization or a measured no-win decision. |
| L-K2 | Karda lane | active | CLI eval/cost is not yet an honest retained-artifact live-context route. | Same retained artifact drives +/- evaluation and honest cost/`Uncosted` results with provenance. |
| L-K3 | Karda lane | active | `3356b4c5` removes the module-global Array-core naming counter and makes the 12 public builders construction-local; package/API compatibility cleanup remains. | Preserve compilation-local determinism and add the bounded public compatibility layer. |
| S-01 | controller substrate | implemented, reviewed, integrated | Integrated sequence `1d341591`, `12cf4509`, `a9fcb0b6`, `0a8d6455`, `57a09f3f` enforces exact-two validity fields on the real `Residual_sc_pred` FE route, preserves standalone signer construction, shares one ScriptContext/TxInfo decode in vesting claim, and pins exact public/private provenance inventories. Pre-fix real PluC accepted malformed one- and three-field ranges; the new matrix rejects empty/one/three and meters exact-two. Fresh Sol xhigh accepted capture, route, evidence, and fixed 12,500-byte envelope. Missing Karda and CardaLog provenance portfolio ports are integrated as `72612707` and `f7a0c7d2`; both prove the three retired value roles absent while retaining `_k` continuations. | Closed. Keep `make test-validity-arity-pluc` and all four FE/backend/family gates in the final matrix. |
| S-02 | controller substrate | active; S-02A integrated | Integrated `bd598140`, `e2d05250`, `1b4eee01`: exact outer ScriptContext/TxInfo and all six ScriptInfo tag/arity guards, branch-local Mint/Cert/Proposal primitive validation retained through optimization, and a consuming cache/reference contract proving exactly one raw TxInfo decode beneath the exact-16 guard. Fresh Sol returned PASS; six deterministic compact artifacts remain below 50 KiB. The broader declared richer-field and multi-input coverage-to-decoder audit is still open. | Complete the finite declared field/schema matrix with malformed type negatives and source-located errors for every additional field the product claims; do not relabel S-02A as the whole S-02 programme. |
| S-03 | controller + FE lanes | active | Languages expose different command and artifact policies despite common backend bundles. | UPLC/text/compact/flat/CBOR/map/manifest/provenance/cost fields all identify the same retained artifact and compile deterministically. |
| B-R0 | Blaster orchestration | architecture-decision required | Two bounded Luna attempts remain unmerged. Fresh Sol architecture review confirms a Darwin snapshot/PID/PGID wrapper cannot simultaneously contain an unobserved `setsid` descendant after reparenting and avoid signalling unrelated processes; polling cannot create the missing inherited containment relationship. Atomic audit-token signalling would fix only PID reuse, while Endpoint Security can drop events and requires a restricted entitlement. | User approves a Linux cgroup-v2 containment environment (local VM, remote builder, or delegated host), including whether cgroup memory replaces or only contains aggregate RSS; then implement birth-in-cgroup, `cgroup.kill`, and recursive `populated=0` evidence before H1. |
| B-T0 | Blaster extraction | active, candidate in progress | Wave-11C proved the exact bank-09 root suspends at `cabolRunDataListOpResidual`; specialized patch `.done` is helper suspension, not CEK terminal. A bounded Luna candidate is now preserved uncommitted in the isolated `cabol-bank09-prefix-trace-r2` worktree across the Makefile, manifest runner, prefix overlay/runner/test, and validator paths. It has not yet passed manager gates or review. | Origin-bound worklist-prefix evidence terminates honestly at typed helper suspension and never labels it Halt/Error; accept only after the frozen B-T0 gates and fresh review. |
| B-T1 | Blaster formal | blocked on B-T0 | The helper body is not reified as symbolic CEK transitions. | Proof-carrying helper refinement or genuinely reified symbolic residual semantics, with typed Option errors and negative evidence. |
| B-C1 | Blaster formal | blocked on B-T1 | Wave-9 congruence/H1 and Lane C were correctly deferred. | A/B/C interface acceptance plus semantic congruence over the exact committed root; no private-worker or state-head shortcut. |
| B-U1 | Blaster formal | architecture-locked | UniversalLift is 6/7; bank-09 final closure hangs around the last obligation under multiple bounded runs. | Materially different cutpoint yields a clean bounded rebuild and receipt, or user approves a permanent limitation from a concrete no-go packet. |
| B-F1 | Blaster formal | architecture-locked | bank-09 free-leaf Halt is hard-deferred-by-proof; unchanged O5 retries are forbidden. | Materially smaller honest cutpoint proves residual Halt without pin Success, or user approves a permanent exclusion. |
| B-10 | Blaster formal | active | bank-10 remains reverse-only-by-proof. | Forward direction with non-vacuous exact-root evidence, or an approved directional limitation. |

Rejecting evaluator paths remain explicitly `Uncosted` unless the selected
tool returns honest failure-path execution units.  ISO/general-purpose Pascal,
a general on-chain Prolog/Datalog engine, generic K/q/SQL, and per-language
LSP completeness are explicit non-goals of this programme.

## Operational worker boundary

`gpt-5.6-luna` is operational through the bounded model-fleet Codex adapter.
It implemented the accepted S-01/S-02A repairs and the preserved CardaLog/Karda
candidates in isolated worktrees; fresh Sol reviewers remained read-only and
independent. Some Copilot/linked-worktree sandboxes could not write Git metadata,
so managers, not workers, created commits only after host-side gates and ACL
review. Normal GLM failures and every Luna fallback/repair are recorded in lane
logs. Frontend correction remains forbidden in the controller cwd.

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
| D-C | Select a CardaLog no-flag default and map filename policy. | Ambiguity analysis, provenance behavior, sentinel safety, and compatibility matrix. |
| D-K | Change Karda legacy/default CLI or public package API. | Reentrant implementation, compatibility shim, artifact/cost comparison, and migration plan. |
| D-B | Accept any permanent bank-09 or bank-10 proof limitation. | Reproducible bounded no-go evidence, trust-boundary impact, alternatives, and reviewer verdict. |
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
- `timeout 600 nix develop -c make test-family-portfolio` — PASS, 13;
  `timeout 600 nix develop -c make test-family-native-identity` — PASS, 4.
- `timeout 600 nix develop -c dune exec test/test_v3_preamble.exe` — PASS,
  4 tests including all-purpose malformed-shape/type and decode-once evidence.
- Each FE commit must pass its isolated lane suite, ACL/diff review, and a fresh
  skeptical review before integration.
- Final closure additionally requires clean-checkout reproducibility, the full
  family/backend/harness matrix, bounded formal gates, and a cleared-context
  integrated-tree review.
