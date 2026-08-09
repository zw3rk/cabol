# Full-completion status

Live cross-programme ledger for the completion goal started on 2026-08-09.
Historical evidence remains in `STATE.md`, `GAPS.md`, `ROADMAP.md`, the Blaster
evidence dossiers, and the language-family readiness documents.  A row is not
closed merely because an earlier bounded gate passed.

Controller baseline: `9d4bd6bfb3a8ca832bff0973f842c7a6d80c08b8` on
`audit/2026-06-17-findings`; current integrated checkpoint is `401c6476`
after integrating the reviewed AdaBasic contract check/eval slice. At the census,
tracked files were clean; existing
untracked evidence and registered worktrees were preserved.  Shell-only
Blaster status and structural-integrity gates passed at 24/24.  Compiler tests
require `nix develop` because ambient `dune` is unavailable.

## Live implementation ledger

| ID | Owner | State | Current evidence and dependency | Completion seam |
|---|---|---|---|---|
| L-P1 | PasCard lane | active | `54fc447b` integrates the located typed v2 FC05 action/case frontend seam. The backend candidate remains rejected: its repair still accepts mixed-case names in resolution and then rejects them during exact-case admission. | Complete exact, nominal Claim/Cancel backend lowering; same-artifact +/- evaluation, schema negatives, real map, determinism, and measured envelopes. |
| L-P2 | PasCard lane | active | v2 lacks the requested non-flagship native/property corpus. | A native Pascal-shaped contract and metamorphic/parser tests that cannot pass by exact-template recognition. |
| L-A1 | AdaBasic lane | active | `ba7063dd` adds explicit `contract compile` and `program compile`. `774d7006`, `a259863b`, and `401c6476` integrate reviewed retained-artifact `contract check/eval`, exact live-input bounds, isolated negatives, provenance, no-write sentinels, and parallel determinism. Format/explain/cost coherence remains. | Complete format/explain/cost/map on the same explicit contract route without changing the legacy/default selection. |
| L-A2 | AdaBasic lane | active | Flagship evidence is strong; non-flagship grammar/property depth is still narrow. | Native structured BASIC example plus case/block/terminal-flow/nesting/diagnostic properties. |
| L-C1 | CardaLog lane | active | `a10325a8` fixes actual-input source-map provenance for FC01/FC03/FC05 without changing UPLC. The rest of the public command/artifact coherence slice remains. | Coherent compile/check/explain/eval/cost/map contract, sentinel tests, and retained-artifact +/- evidence. |
| L-C2 | CardaLog lane | active, candidate rejected | Gate 4 proves finite flagship specialization, not a generic Datalog engine. The first bounded native Horn candidate remained uncommitted after two Luna repairs: its final focused build still had two OCaml type errors, so no review or integration followed. | Restart from a smaller compile-green native-relation seam; then require rule-order/alpha-renaming/NAF-safety properties without expanding into general on-chain Datalog. |
| L-K1 | Karda lane | active, candidate rejected | Candidate `6c34d334` passed focused 8/8, full Karda, examples, ACL, and diff checks, but fresh Sol review found a parser-produced single-array generic-each round-trip ambiguity, incomplete public-AST validation, and unchanged exact-structural flagship template dispatch. It is preserved but unintegrated. | Correct the grammar-derived serializer and public-AST rejection boundary, then prove specialization independently of exact templates and strengthen map/timeout evidence. |
| L-K2 | Karda lane | active | CLI eval/cost is not yet an honest retained-artifact live-context route. | Same retained artifact drives +/- evaluation and honest cost/`Uncosted` results with provenance. |
| L-K3 | Karda lane | active | `3356b4c5` removes the module-global Array-core naming counter and makes the 12 public builders construction-local; package/API compatibility cleanup remains. | Preserve compilation-local determinism and add the bounded public compatibility layer. |
| S-01 | controller substrate | integration-deferred | `0fe233d6` passed backend/Class-A/size review but emitted identifiers rejected by real PluC, and was reverted by `d3ceab6f`. Replacement `20d8dca8` (transplanted as `3e81f8a5` on the Pas integration branch) passes 106 backend tests and representative Ada/Pas/portfolio PluC at compact size 49,473. The first Luna Pas test edit correctly removed three now-private roles but added an overbroad negative against low-level V3 binder mappings; the bounded correction dispatch was quota-blocked. The earlier “six manifests” seam was not backed by an enumerated six-fixture inventory and is withdrawn. | Finish the PasCard ACL-owned distinction between public stable evidence and low-level executable-binder mappings; then review and integrate exact short/long arity failure plus representative real-PluC and full cross-language gates. |
| S-02 | controller substrate | audit | Outer V3 ScriptContext/TxInfo tag and exact shape checks exist; the declared richer-field, multi-input, and all-purpose portfolio needs a coverage-to-decoder audit. | A finite declared schema matrix with branch-local typed decode, malformed tag/arity/type negatives, and source-located errors for every claimed field/purpose. |
| S-03 | controller + FE lanes | active | Languages expose different command and artifact policies despite common backend bundles. | UPLC/text/compact/flat/CBOR/map/manifest/provenance/cost fields all identify the same retained artifact and compile deterministically. |
| B-R0 | Blaster orchestration | architecture-decision required | Two bounded Luna attempts remain unmerged. Fresh Sol architecture review confirms a Darwin snapshot/PID/PGID wrapper cannot simultaneously contain an unobserved `setsid` descendant after reparenting and avoid signalling unrelated processes; polling cannot create the missing inherited containment relationship. Atomic audit-token signalling would fix only PID reuse, while Endpoint Security can drop events and requires a restricted entitlement. | User approves a Linux cgroup-v2 containment environment (local VM, remote builder, or delegated host), including whether cgroup memory replaces or only contains aggregate RSS; then implement birth-in-cgroup, `cgroup.kill`, and recursive `populated=0` evidence before H1. |
| B-T0 | Blaster extraction | active, worker-blocked | Wave-11C proved the exact bank-09 root suspends at `cabolRunDataListOpResidual`; specialized patch `.done` is helper suspension, not CEK terminal. The prefix-emitter worktree is current and tracked-clean, but the bounded Luna implementation dispatch exited before edits on quota exhaustion. | Origin-bound worklist-prefix evidence terminates honestly at typed helper suspension and never labels it Halt/Error. |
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

New `gpt-5.6-luna` implementation and review dispatches currently fail before
work with a usage-limit reset of 2026-08-16 03:32. This blocks the bounded
PasCard S-01 evidence correction and B-T0, and prevents new Luna repair work
for the rejected CardaLog/Karda candidates. Existing worktrees, diffs, commits,
and logs are preserved. No frontend correction will be made by the controller;
resuming earlier requires explicit authorization for an alternate implementation
worker (for example the normal isolated GLM lane), while Sol remains suitable
only for independent read-only review.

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
| D-P | Make PasCard v2 the default and/or retire v1. | Compatibility matrix, migration path, size/cost deltas, and v1 characterization. |
| D-A | Make AdaBasic canonical contracts the default and/or require `END IF`. | Legacy corpus impact, diagnostics, transition flag, and migration recommendation. |
| D-C | Select a CardaLog no-flag default and map filename policy. | Ambiguity analysis, provenance behavior, sentinel safety, and compatibility matrix. |
| D-K | Change Karda legacy/default CLI or public package API. | Reentrant implementation, compatibility shim, artifact/cost comparison, and migration plan. |
| D-B | Accept any permanent bank-09 or bank-10 proof limitation. | Reproducible bounded no-go evidence, trust-boundary impact, alternatives, and reviewer verdict. |
| D-R0 | Authorize Linux cgroup-v2 infrastructure for the Blaster resource gate and select its memory-accounting role. | Snapshot-wrapper fatal reproduction, two rejected candidates, fresh architecture no-go, environment/dependency plan, and RSS-vs-cgroup metric recommendation. |

## Baseline and final gates

- `make test-blaster-status` — PASS, 24/24, no registry drift.
- `make test-blaster-product-integrity-structural` — PASS.
- Controller after `d3ceab6f`: `nix develop -c make test-backend` — PASS at
  the 102-test baseline; AdaBasic full suite also PASS after the revert.
- Isolated S-01 replacement: backend PASS 36 + 46 + 24 = 106; A4g-S1
  104,011 pretty / 49,473 compact / 30,799 map; representative retained Ada,
  Pas, and portfolio artifacts parse/evaluate under real PluC. Integration is
  still forbidden until the PasCard characterization dependency is reviewed.
- `nix develop -c make test-family-portfolio test-family-native-identity` —
  rerun serially after a harmless parallel Dune-lock collision.
- Each FE commit must pass its isolated lane suite, ACL/diff review, and a fresh
  skeptical review before integration.
- Final closure additionally requires clean-checkout reproducibility, the full
  family/backend/harness matrix, bounded formal gates, and a cleared-context
  integrated-tree review.
