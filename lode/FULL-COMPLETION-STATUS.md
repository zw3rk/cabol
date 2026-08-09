# Full-completion status

Live cross-programme ledger for the completion goal started on 2026-08-09.
Historical evidence remains in `STATE.md`, `GAPS.md`, `ROADMAP.md`, the Blaster
evidence dossiers, and the language-family readiness documents.  A row is not
closed merely because an earlier bounded gate passed.

Controller baseline: `9d4bd6bfb3a8ca832bff0973f842c7a6d80c08b8` on
`audit/2026-06-17-findings`; current integrated checkpoint is `d3ceab6f9c8d`
after reverting an S-01 candidate that real PluC rejected. At the census,
tracked files were clean; existing
untracked evidence and registered worktrees were preserved.  Shell-only
Blaster status and structural-integrity gates passed at 24/24.  Compiler tests
require `nix develop` because ambient `dune` is unavailable.

## Live implementation ledger

| ID | Owner | State | Current evidence and dependency | Completion seam |
|---|---|---|---|---|
| L-P1 | PasCard lane | active | `54fc447b` integrates the located typed v2 FC05 action/case frontend seam. The backend candidate remains rejected: its repair still accepts mixed-case names in resolution and then rejects them during exact-case admission. | Complete exact, nominal Claim/Cancel backend lowering; same-artifact +/- evaluation, schema negatives, real map, determinism, and measured envelopes. |
| L-P2 | PasCard lane | active | v2 lacks the requested non-flagship native/property corpus. | A native Pascal-shaped contract and metamorphic/parser tests that cannot pass by exact-template recognition. |
| L-A1 | AdaBasic lane | active | `ba7063dd` adds explicit `contract compile` and `program compile` routes with artifact parity and wrong-surface tests. A retained-artifact `contract check/eval` slice is under repair/review; format/explain/cost/map coherence remains. | One explicit, coherent compile/check/format/explain/eval/cost/map artifact contract with characterized legacy selection and same-artifact tests. |
| L-A2 | AdaBasic lane | active | Flagship evidence is strong; non-flagship grammar/property depth is still narrow. | Native structured BASIC example plus case/block/terminal-flow/nesting/diagnostic properties. |
| L-C1 | CardaLog lane | active | `a10325a8` fixes actual-input source-map provenance for FC01/FC03/FC05 without changing UPLC. The rest of the public command/artifact coherence slice remains. | Coherent compile/check/explain/eval/cost/map contract, sentinel tests, and retained-artifact +/- evidence. |
| L-C2 | CardaLog lane | active | Gate 4 proves finite flagship specialization, not a generic Datalog engine. A bounded native Horn-relation slice is currently dispatched in the isolated lane. | Non-flagship native bounded relation and rule-order/alpha-renaming/NAF-safety properties without expanding into general on-chain Datalog. |
| L-K1 | Karda lane | active | Gate 5 proves typed Array-IR flagship specialization. Serializer hardening passes its first local gates but is in repair for precedence/public-AST and non-circular identity defects found by fresh review. | Canonical serializer/round-trip plus source-located negative cases and stable artifact output. |
| L-K2 | Karda lane | active | CLI eval/cost is not yet an honest retained-artifact live-context route. | Same retained artifact drives +/- evaluation and honest cost/`Uncosted` results with provenance. |
| L-K3 | Karda lane | active | `3356b4c5` removes the module-global Array-core naming counter and makes the 12 public builders construction-local; package/API compatibility cleanup remains. | Preserve compilation-local determinism and add the bounded public compatibility layer. |
| S-01 | controller substrate | integration-deferred | `0fe233d6` passed backend/Class-A/size review but emitted underscore binders rejected by real PluC, and was reverted by `d3ceab6f`. Its replacement passes 106 backend tests and representative Ada/Pas/portfolio PluC at compact size 49,473, but one PasCard characterization still asserts three now-private generated roles. The earlier “six manifests” seam was not backed by an enumerated six-fixture inventory and is withdrawn. | Update the PasCard ACL-owned characterization without losing public provenance evidence; then review and integrate exact short/long arity failure plus representative real-PluC and full cross-language gates. |
| S-02 | controller substrate | audit | Outer V3 ScriptContext/TxInfo tag and exact shape checks exist; the declared richer-field, multi-input, and all-purpose portfolio needs a coverage-to-decoder audit. | A finite declared schema matrix with branch-local typed decode, malformed tag/arity/type negatives, and source-located errors for every claimed field/purpose. |
| S-03 | controller + FE lanes | active | Languages expose different command and artifact policies despite common backend bundles. | UPLC/text/compact/flat/CBOR/map/manifest/provenance/cost fields all identify the same retained artifact and compile deterministically. |
| B-R0 | Blaster orchestration | deferred-failed | Two bounded Luna attempts remain unmerged. Fresh review still found races around reparent/new-PGID discovery, unreadable identity state, final rediscovery, macOS identity-bound signalling, and incomplete survivor receipts. No probe processes survived the bounded runs. | Replace the snapshot/signalling design with one that can prove complete containment and fail closed; only then repeat independent review and enable H1. |
| B-T0 | Blaster extraction | active, paused on S-01 | Wave-11C proved the exact bank-09 root suspends at `cabolRunDataListOpResidual`; specialized patch `.done` is helper suspension, not CEK terminal. The prefix-emitter lane made no tracked changes before pausing for the shared-substrate regression. | Origin-bound worklist-prefix evidence terminates honestly at typed helper suspension and never labels it Halt/Error. |
| B-T1 | Blaster formal | blocked on B-T0 | The helper body is not reified as symbolic CEK transitions. | Proof-carrying helper refinement or genuinely reified symbolic residual semantics, with typed Option errors and negative evidence. |
| B-C1 | Blaster formal | blocked on B-T1 | Wave-9 congruence/H1 and Lane C were correctly deferred. | A/B/C interface acceptance plus semantic congruence over the exact committed root; no private-worker or state-head shortcut. |
| B-U1 | Blaster formal | architecture-locked | UniversalLift is 6/7; bank-09 final closure hangs around the last obligation under multiple bounded runs. | Materially different cutpoint yields a clean bounded rebuild and receipt, or user approves a permanent limitation from a concrete no-go packet. |
| B-F1 | Blaster formal | architecture-locked | bank-09 free-leaf Halt is hard-deferred-by-proof; unchanged O5 retries are forbidden. | Materially smaller honest cutpoint proves residual Halt without pin Success, or user approves a permanent exclusion. |
| B-10 | Blaster formal | active | bank-10 remains reverse-only-by-proof. | Forward direction with non-vacuous exact-root evidence, or an approved directional limitation. |

Rejecting evaluator paths remain explicitly `Uncosted` unless the selected
tool returns honest failure-path execution units.  ISO/general-purpose Pascal,
a general on-chain Prolog/Datalog engine, generic K/q/SQL, and per-language
LSP completeness are explicit non-goals of this programme.

## Approval ledger

No decision below may be applied implicitly.

| ID | Decision | Evidence required before asking |
|---|---|---|
| D-P | Make PasCard v2 the default and/or retire v1. | Compatibility matrix, migration path, size/cost deltas, and v1 characterization. |
| D-A | Make AdaBasic canonical contracts the default and/or require `END IF`. | Legacy corpus impact, diagnostics, transition flag, and migration recommendation. |
| D-C | Select a CardaLog no-flag default and map filename policy. | Ambiguity analysis, provenance behavior, sentinel safety, and compatibility matrix. |
| D-K | Change Karda legacy/default CLI or public package API. | Reentrant implementation, compatibility shim, artifact/cost comparison, and migration plan. |
| D-B | Accept any permanent bank-09 or bank-10 proof limitation. | Reproducible bounded no-go evidence, trust-boundary impact, alternatives, and reviewer verdict. |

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
