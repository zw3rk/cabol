# Full-completion status

Live cross-programme ledger for the completion goal started on 2026-08-09.
Historical evidence remains in `STATE.md`, `GAPS.md`, `ROADMAP.md`, the Blaster
evidence dossiers, and the language-family readiness documents.  A row is not
closed merely because an earlier bounded gate passed.

Controller baseline: `9d4bd6bfb3a8ca832bff0973f842c7a6d80c08b8` on
`audit/2026-06-17-findings`.  At the census, tracked files were clean; existing
untracked evidence and registered worktrees were preserved.  Shell-only
Blaster status and structural-integrity gates passed at 24/24.  Compiler tests
require `nix develop` because ambient `dune` is unavailable.

## Live implementation ledger

| ID | Owner | State | Current evidence and dependency | Completion seam |
|---|---|---|---|---|
| L-P1 | PasCard lane | active | v2 owns canonical FC01/FC03; FC05 is still v1 with an integer teaching redeemer ABI. | Located Pascal v2 FC05 with typed Claim/Cancel data, same-artifact +/- evaluation, schema negatives, real map, determinism, and measured envelopes. |
| L-P2 | PasCard lane | active | v2 lacks the requested non-flagship native/property corpus. | A native Pascal-shaped contract and metamorphic/parser tests that cannot pass by exact-template recognition. |
| L-A1 | AdaBasic lane | active | `compile-contract` is canonical while ordinary command names still select legacy `PROGRAM`. | One explicit, coherent compile/check/format/explain/eval/cost/map artifact contract with characterized legacy selection and same-artifact tests. |
| L-A2 | AdaBasic lane | active | Flagship evidence is strong; non-flagship grammar/property depth is still narrow. | Native structured BASIC example plus case/block/terminal-flow/nesting/diagnostic properties. |
| L-C1 | CardaLog lane | queued | Canonical flagships require explicit `--flagship`; actual-input map provenance and filename policy remain follow-ons. | Coherent compile/check/explain/eval/cost/map contract, actual-input provenance, sentinel tests, and retained-artifact +/- evidence. |
| L-C2 | CardaLog lane | queued | Gate 4 proves finite flagship specialization, not a generic Datalog engine. | Non-flagship native bounded relation and rule-order/alpha-renaming/NAF-safety properties without expanding into general on-chain Datalog. |
| L-K1 | Karda lane | active | Gate 5 proves typed Array-IR flagship specialization; serializer and package API remain follow-ons. | Canonical serializer/round-trip plus source-located negative cases and stable artifact output. |
| L-K2 | Karda lane | active | CLI eval/cost is not yet an honest retained-artifact live-context route. | Same retained artifact drives +/- evaluation and honest cost/`Uncosted` results with provenance. |
| L-K3 | Karda lane | active | Package naming/global state and public API cleanup remain recorded follow-ons. | Compilation-local deterministic naming, parallel/reentrant tests, and a bounded compatibility layer. |
| S-01 | controller substrate | active | Validity constructor tag is checked, but inner `[lower; upper]` arity is not exact. The reverted direct guard grew compact A4g-S1 from 49,860 to 51,111 over the fixed 50,000 ceiling. | Valid, short, and long range tests fail closed; compact remains at most 50,000; six legacy manifests remain byte-identical. |
| S-02 | controller substrate | audit | Outer V3 ScriptContext/TxInfo tag and exact shape checks exist; the declared richer-field, multi-input, and all-purpose portfolio needs a coverage-to-decoder audit. | A finite declared schema matrix with branch-local typed decode, malformed tag/arity/type negatives, and source-located errors for every claimed field/purpose. |
| S-03 | controller + FE lanes | active | Languages expose different command and artifact policies despite common backend bundles. | UPLC/text/compact/flat/CBOR/map/manifest/provenance/cost fields all identify the same retained artifact and compile deterministically. |
| B-R0 | Blaster orchestration | active prerequisite | Wave-10R leaked the exact root, a setsid child, and an escaped grandchild before first observation while reporting no survivors. | Red/green wrapper tests remove empty identity wildcard, rediscover descendants in every TERM/KILL/verify phase, fail closed on unverifiable liveness, and cover escaped PGID plus exception paths. |
| B-T0 | Blaster extraction | active | Wave-11C proved the exact bank-09 root suspends at `cabolRunDataListOpResidual`; specialized patch `.done` is helper suspension, not CEK terminal. | Origin-bound worklist-prefix evidence terminates honestly at typed helper suspension and never labels it Halt/Error. |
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
- `nix develop -c make test-backend` — PASS: 36 decoder + 46 legacy + 20
  residual-SC tests (102 total); A4g-S1 compact 49,860.
- `nix develop -c make test-family-portfolio test-family-native-identity` —
  rerun serially after a harmless parallel Dune-lock collision.
- Each FE commit must pass its isolated lane suite, ACL/diff review, and a fresh
  skeptical review before integration.
- Final closure additionally requires clean-checkout reproducibility, the full
  family/backend/harness matrix, bounded formal gates, and a cleared-context
  integrated-tree review.
