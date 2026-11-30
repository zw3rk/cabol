<!-- GENERATED FILE: scripts/test/family/check_language_sample_parity.py -->
<!-- Phase 0 inventory only. This is not a completion claim. -->
# Four-language sample-contract parity — Phase 0 inventory

This file is generated from `test/family/language_sample_parity.json`.
It records current public sample reality. Required parity is **not complete**.
`example`: final-strength public coverage with human files, live public positive and negative runtime vectors, a located invalid-source diagnostic, retained evidence, and byte-checked determinism
`test-only`: supporting human or test material exists, but the complete public portfolio is not live-checked
`absent`: no supporting human source or test material is recorded
The completeness gate is intentionally RED while any required cell is not `example`.

## Phase 0 baseline

Captured at `2026-08-11T14:45:34Z` from base `204b14f5db67f9f075e0f4434b79fdc6c2c6539f` with 94 registered worktrees. Controller dirt: unrelated untracked .glm-wo/.scratch/generated evidence was present and preserved. Active processes: ZCode controller processes and an independent bounded gpt-5.6-luna S-02B.1 lane were active; no parity-lane process was reused.

| Tool | Recorded version |
|---|---|
| python | `Python 3.12.10` |
| dune | `3.18.2` |
| git | `git version 2.49.0` |
| pluc | `pluc 0.2.0` |

| Baseline gate | Timeout | Exit | Recorded fact |
|---|---:|---:|---|
| `make test-karda` | 1200s | 0 | 242-test core suite and separate tooling suites passed |
| `make test-language-sample-parity-audit` | 1200s | 0 | live four-language inventory probes passed |
| `make test-language-sample-parity` | 1200s | 2 | expected Make wrapper RED; underlying checker exit 1 listed all 16 cells |

## Source census

| Language | Primary sources | Supplemental family sources | Total sources | Top-level sources | Public example target |
|---|---:|---:|---:|---:|---|
| PasCard | 54 | 12 | 66 | 13 | `make examples-pascard` |
| AdaBasic | 24 | 13 | 37 | 9 | `make examples-adabasic` |
| CardaLog | 17 | 15 | 32 | 6 | `make examples-cardalog` |
| PasCard | 48 | 12 | 60 | 7 | `make examples-pascard` |
| AdaBasic | 18 | 13 | 31 | 3 | `make examples-adabasic` |
| CardaLog | 24 | 15 | 39 | 13 | `make examples-cardalog` |
| Karda | 9 | 13 | 22 | 5 | `make examples-karda` |
| CardaLog | 17 | 15 | 32 | 6 | `make examples-cardalog` |
| Karda | 15 | 13 | 28 | 11 | `make examples-karda` |

## Canonical semantic portfolio

Every future `example` cell must execute every vector below; grouped or generic positive/negative probes cannot satisfy completeness.

| Cell | Vector | Kind | Required case |
|---|---|---|---|
| FC01 | `mature-claim-accept` | positive | mature claim accepts |
| FC01 | `early-claim-reject` | negative | early claim rejects |
| FC01 | `wrong-claim-reject` | negative | wrong claimant or witness rejects |
| FC03 | `two-of-three-accept` | positive | two authorized signers out of three accept |
| FC03 | `one-of-three-reject` | negative | one authorized signer rejects |
| FC03 | `duplicate-signer-reject` | negative | one signer repeated does not count twice |
| FC03 | `over-bound-input-reject` | negative | input over the reviewed signer bound fails closed |
| FC05 | `claim-accept` | positive | valid Claim accepts |
| FC05 | `claim-reject` | negative | invalid Claim rejects |
| FC05 | `cancel-accept` | positive | valid Cancel accepts |
| FC05 | `cancel-reject` | negative | invalid Cancel rejects |
| FC05 | `unknown-action-reject` | negative | unknown action rejects |
| native-showcase | `native-positive` | positive | language-native showcase accepts its positive input |
| native-showcase | `native-negative` | negative | language-native showcase rejects its negative input |

## Independent live inventory probes

These probes are source-census checks, not cell-completeness claims. Each uses the actual worktree, a bounded public CLI command, two private output directories, exact source/artifact bytes and digests, route output, and the public version command.

| Language | Probe | Source | Compile route |
|---|---|---|---|
| PasCard | `pascard-human-source` | `examples/pascard/canonical_claim_v2.pascard` | `stamp=[RESIDUAL-SC] ok` |
| PasCard | `pascard-human-source-o1` | `examples/pascard/canonical_claim_v2.pascard` | `stamp=[RESIDUAL-SC] ok` |
| AdaBasic | `adabasic-human-source` | `examples/adabasic/shared_signer.abas` | `uplc_text length: 11125 mode=residual stamp=[RESIDUAL-SC] ok` |
| AdaBasic | `adabasic-human-source-o1` | `examples/adabasic/shared_signer.abas` | `uplc_text length: 70529 mode=residual stamp=[RESIDUAL-SC] ok` |
| CardaLog | `cardalog-human-source` | `examples/cardalog/bounded_auth.clog` | `stamp=[RESIDUAL-SC] ok` |
| Karda | `karda-human-source` | `examples/karda/shared_signer.karda` | `stamp=[RESIDUAL-SC] ok` |
| Karda | `karda-human-source-o1` | `examples/karda/shared_signer.karda` | `stamp=[RESIDUAL-SC] ok` |

## Required 4×4 matrix

| Language | Cell | State | Public sample / test-only path | Gap or honest boundary |
|---|---|---|---|---|
| pascard | FC01 | **test-only** | `examples/pascard/canonical_claim_v2.pascard` | Human canonical claim source exists, but Phase 0 has no public runtime accept/reject portfolio, located invalid-source diagnostic, retained artifact/evidence receipt, or live determinism check for this cell. Gap codes: public-positive-runtime-vector, public-negative-runtime-vector, located-invalid-source-diagnostic, retained-artifact-evidence-schema, live-determinism. |
| pascard | FC03 | **test-only** | `examples/pascard/canonical_threshold_v2.pascard` | Human canonical threshold source exists, but Phase 0 has no public runtime accept/reject portfolio, located invalid-source diagnostic, retained artifact/evidence receipt, or live determinism check for this cell. Gap codes: public-positive-runtime-vector, public-negative-runtime-vector, located-invalid-source-diagnostic, retained-artifact-evidence-schema, live-determinism. |
| pascard | FC05 | **test-only** | `examples/pascard/canonical_recovery_vault.pascard` | Human recovery-vault source exists, but Phase 0 has no public Claim/Cancel/unknown-action runtime portfolio, located invalid-source diagnostic, retained artifact/evidence receipt, or live determinism check for this cell. Gap codes: public-positive-runtime-vector, public-negative-runtime-vector, located-invalid-source-diagnostic, retained-artifact-evidence-schema, live-determinism. |
| pascard | native-showcase | **test-only** | `examples/pascard/canonical_claim_v2.pascard` | A current canonical-v2 Pascal-shaped policy source exists, but Phase 0 has no public runtime accept/reject portfolio, located invalid-source diagnostic, retained artifact/evidence receipt, or live determinism check for this cell. Gap codes: public-positive-runtime-vector, public-negative-runtime-vector, located-invalid-source-diagnostic, retained-artifact-evidence-schema, live-determinism. |
| adabasic | FC01 | **test-only** | `examples/adabasic/identity/vesting_fc01.abas` | Human AdaBasic FC01 source exists, but Phase 0 has no public runtime accept/reject portfolio, located invalid-source diagnostic, retained artifact/map/Flat evidence receipt, or live determinism check for this cell. Gap codes: public-positive-runtime-vector, public-negative-runtime-vector, located-invalid-source-diagnostic, retained-artifact-evidence-schema, live-determinism. |
| adabasic | FC03 | **test-only** | `examples/adabasic/identity/multisig_fc03.abas` | Human AdaBasic FC03 source exists, but Phase 0 has no public runtime accept/reject portfolio, located invalid-source diagnostic, retained artifact/map/Flat evidence receipt, or live determinism check for this cell. Gap codes: public-positive-runtime-vector, public-negative-runtime-vector, located-invalid-source-diagnostic, retained-artifact-evidence-schema, live-determinism. |
| adabasic | FC05 | **test-only** | `examples/adabasic/identity/recovery_vault_fc05.abas` | Human AdaBasic FC05 source exists, but Phase 0 has no public Claim/Cancel/unknown-action runtime portfolio, located invalid-source diagnostic, retained artifact/map/Flat evidence receipt, or live determinism check for this cell. Gap codes: public-positive-runtime-vector, public-negative-runtime-vector, located-invalid-source-diagnostic, retained-artifact-evidence-schema, live-determinism. |
| adabasic | native-showcase | **test-only** | `test/adabasic/fixtures/structured_property_gate.abas` | A current canonical CONTRACT structured-control fixture exists, but Phase 0 has no public runtime accept/reject portfolio, located invalid-source diagnostic, retained artifact/evidence receipt, or live determinism check for this cell. Gap codes: public-positive-runtime-vector, public-negative-runtime-vector, located-invalid-source-diagnostic, retained-artifact-evidence-schema, live-determinism. |
| cardalog | FC01 | **test-only** | `examples/family/contracts/FC01-vesting/cardalog/claim.clog, examples/family/contracts/FC01-vesting/cardalog/port.clog, examples/family/contracts/FC01-vesting/cardalog/refund.clog` | Human FC01 sources exist in the supplemental family corpus, but they are outside examples-cardalog and no public example gate runs their canonical flagship runtime portfolio. Gap codes: public-routed-human-source, public-compile-command, public-positive-runtime-vector, public-negative-runtime-vector, located-invalid-source-diagnostic, retained-artifact-evidence-schema, live-determinism. |
| cardalog | FC03 | **test-only** | `examples/family/contracts/FC03-multisig-threshold/cardalog/port.clog` | A human FC03 source exists in the supplemental family corpus, but it is outside examples-cardalog and no public example gate runs its canonical multisig runtime portfolio. Gap codes: public-routed-human-source, public-compile-command, public-positive-runtime-vector, public-negative-runtime-vector, located-invalid-source-diagnostic, retained-artifact-evidence-schema, live-determinism. |
| cardalog | FC05 | **test-only** | `examples/family/contracts/FC05-vault-claim-cancel/cardalog/cancel.clog, examples/family/contracts/FC05-vault-claim-cancel/cardalog/claim.clog, examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog` | Human FC05 Claim, Cancel, and combined Dispatch sources exist in the supplemental family corpus, but they are outside examples-cardalog and none of the five current top-level examples runs the FC05 runtime portfolio. Gap codes: public-routed-human-source, public-compile-command, public-positive-runtime-vector, public-negative-runtime-vector, located-invalid-source-diagnostic, retained-artifact-evidence-schema, live-determinism. |
| cardalog | native-showcase | **test-only** | `examples/cardalog/bounded_auth.clog` | A current typed-Horn bounded-authorization source exists and compiles through the public route, but Phase 0 has no complete public runtime accept/reject portfolio, located invalid-source diagnostic, retained evidence receipt, or live determinism check for this cell. Gap codes: public-positive-runtime-vector, public-negative-runtime-vector, located-invalid-source-diagnostic, retained-artifact-evidence-schema, live-determinism. |
| karda | FC01 | **test-only** | `examples/family/contracts/FC01-vesting/karda/claim.karda, examples/family/contracts/FC01-vesting/karda/port.karda, examples/family/contracts/FC01-vesting/karda/refund.karda` | Human FC01 sources exist in the supplemental family corpus, but they are outside examples-karda; none of the five current canonical-array top-level examples runs the FC01 runtime portfolio, and K2 live eval/cost is not accepted. Gap codes: public-routed-human-source, public-compile-command, public-positive-runtime-vector, public-negative-runtime-vector, located-invalid-source-diagnostic, retained-artifact-evidence-schema, live-determinism. |
| karda | FC03 | **test-only** | `examples/family/contracts/FC03-multisig-threshold/karda/port.karda` | A human FC03 source exists in the supplemental family corpus, but it is outside examples-karda and no public example gate exposes its canonical signer portfolio route. Gap codes: public-routed-human-source, public-compile-command, public-positive-runtime-vector, public-negative-runtime-vector, located-invalid-source-diagnostic, retained-artifact-evidence-schema, live-determinism. |
| karda | FC05 | **test-only** | `examples/family/contracts/FC05-vault-claim-cancel/karda/cancel.karda, examples/family/contracts/FC05-vault-claim-cancel/karda/claim.karda, examples/family/contracts/FC05-vault-claim-cancel/karda/port.karda` | Human FC05 Claim, Cancel, and combined Port sources exist in the supplemental family corpus, but they are outside examples-karda and there is no accepted public live fixture eval/cost route. Gap codes: public-routed-human-source, public-compile-command, public-positive-runtime-vector, public-negative-runtime-vector, located-invalid-source-diagnostic, retained-artifact-evidence-schema, live-determinism. |
| karda | native-showcase | **test-only** | `examples/karda/shared_paid_to.karda` | A current canonical immutable-array payment source exists and compiles through the public route, but Phase 0 has no complete public runtime accept/reject portfolio, located invalid-source diagnostic, retained evidence receipt, or live determinism check for this cell. The archived vector and retired table dialects are not product evidence. Gap codes: public-positive-runtime-vector, public-negative-runtime-vector, located-invalid-source-diagnostic, retained-artifact-evidence-schema, live-determinism. |

## Evidence posture

Each cell records exact source, UPLC, map, identity, runtime, cost, Flat, determinism, selector/version, route, vectors, and checks. `Uncosted`, `unavailable`, and `test-only` are deliberate evidence states; they are not converted into green claims. Cell evidence is never promoted from a test-only state merely because an inventory probe compiled a source.

| Capability | Status | Evidence |
|---|---|---|
| native-syntax | test-only | `examples/pascard/canonical_claim_v2.pascard, test/adabasic/fixtures/structured_property_gate.abas, examples/cardalog/bounded_auth.clog, examples/karda/shared_paid_to.karda` |
| typed-ir | test-only | `src/pascard/pascard.mli, src/adabasic/basic_core.ml, src/cardalog/checked.ml, src/karda/typed.ml` |
| FC01 | partial | `test/family/test_portfolio.ml, lode/language-family/m6/DECISION-FOUR-LANGUAGE-FINAL-CLOSE-2026-08-11.md` |
| FC03 | partial | `test/family/test_portfolio.ml, test/family/test_native_identity.ml` |
| FC05 | partial | `test/family/test_portfolio.ml, lode/FULL-COMPLETION-STATUS.md` |
| maps | partial | `src/adabasic/adabasic_main.ml, examples/cardalog/README.md, examples/karda/README.md` |
| format-check-compile | partial | `src/pascard/pascard_main.ml, src/adabasic/adabasic_main.ml, src/cardalog/cardalog_main.ml, src/karda/karda_main.ml` |
| retained-eval-cost | test-only | `lode/language-family/m6/DECISION-FOUR-LANGUAGE-FINAL-CLOSE-2026-08-11.md, src/karda/karda_main.ml` |
| exact-accept-reject-vectors | test-only | `test/family/test_portfolio.ml, test/family/test_native_identity.ml` |
| located-diagnostics | partial | `src/pascard/pascard_main.ml, src/adabasic/adabasic_main.ml, src/cardalog/cardalog_main.ml, src/karda/karda_main.ml` |
| determinism | test-only | `test/family/test_native_identity.ml, lode/FULL-COMPLETION-STATUS.md` |
| human-files | covered | `examples/pascard/README.md, examples/adabasic/README.md, examples/cardalog/README.md, examples/karda/README.md` |
| artifact-map-cost-flat-fields | partial | `src/adabasic/adabasic_main.ml, examples/cardalog/README.md, examples/karda/README.md` |
| selector-version | partial | `src/pascard/pascard_main.ml, src/adabasic/adabasic_main.ml, src/cardalog/cardalog_main.ml, src/karda/karda_main.ml` |
| route-identity | test-only | `src/backend/backend_input.mli, test/family/test_native_identity.ml` |

## Expected completeness RED

The following required cells are not yet public `example` cells:

- `pascard/FC01` — `test-only`: Human canonical claim source exists, but Phase 0 has no public runtime accept/reject portfolio, located invalid-source diagnostic, retained artifact/evidence receipt, or live determinism check for this cell. Missing: public-positive-runtime-vector, public-negative-runtime-vector, located-invalid-source-diagnostic, retained-artifact-evidence-schema, live-determinism.
- `pascard/FC03` — `test-only`: Human canonical threshold source exists, but Phase 0 has no public runtime accept/reject portfolio, located invalid-source diagnostic, retained artifact/evidence receipt, or live determinism check for this cell. Missing: public-positive-runtime-vector, public-negative-runtime-vector, located-invalid-source-diagnostic, retained-artifact-evidence-schema, live-determinism.
- `pascard/FC05` — `test-only`: Human recovery-vault source exists, but Phase 0 has no public Claim/Cancel/unknown-action runtime portfolio, located invalid-source diagnostic, retained artifact/evidence receipt, or live determinism check for this cell. Missing: public-positive-runtime-vector, public-negative-runtime-vector, located-invalid-source-diagnostic, retained-artifact-evidence-schema, live-determinism.
- `pascard/native-showcase` — `test-only`: A current canonical-v2 Pascal-shaped policy source exists, but Phase 0 has no public runtime accept/reject portfolio, located invalid-source diagnostic, retained artifact/evidence receipt, or live determinism check for this cell. Missing: public-positive-runtime-vector, public-negative-runtime-vector, located-invalid-source-diagnostic, retained-artifact-evidence-schema, live-determinism.
- `adabasic/FC01` — `test-only`: Human AdaBasic FC01 source exists, but Phase 0 has no public runtime accept/reject portfolio, located invalid-source diagnostic, retained artifact/map/Flat evidence receipt, or live determinism check for this cell. Missing: public-positive-runtime-vector, public-negative-runtime-vector, located-invalid-source-diagnostic, retained-artifact-evidence-schema, live-determinism.
- `adabasic/FC03` — `test-only`: Human AdaBasic FC03 source exists, but Phase 0 has no public runtime accept/reject portfolio, located invalid-source diagnostic, retained artifact/map/Flat evidence receipt, or live determinism check for this cell. Missing: public-positive-runtime-vector, public-negative-runtime-vector, located-invalid-source-diagnostic, retained-artifact-evidence-schema, live-determinism.
- `adabasic/FC05` — `test-only`: Human AdaBasic FC05 source exists, but Phase 0 has no public Claim/Cancel/unknown-action runtime portfolio, located invalid-source diagnostic, retained artifact/map/Flat evidence receipt, or live determinism check for this cell. Missing: public-positive-runtime-vector, public-negative-runtime-vector, located-invalid-source-diagnostic, retained-artifact-evidence-schema, live-determinism.
- `adabasic/native-showcase` — `test-only`: A current canonical CONTRACT structured-control fixture exists, but Phase 0 has no public runtime accept/reject portfolio, located invalid-source diagnostic, retained artifact/evidence receipt, or live determinism check for this cell. Missing: public-positive-runtime-vector, public-negative-runtime-vector, located-invalid-source-diagnostic, retained-artifact-evidence-schema, live-determinism.
- `cardalog/FC01` — `test-only`: Human FC01 sources exist in the supplemental family corpus, but they are outside examples-cardalog and no public example gate runs their canonical flagship runtime portfolio. Missing: public-routed-human-source, public-compile-command, public-positive-runtime-vector, public-negative-runtime-vector, located-invalid-source-diagnostic, retained-artifact-evidence-schema, live-determinism.
- `cardalog/FC03` — `test-only`: A human FC03 source exists in the supplemental family corpus, but it is outside examples-cardalog and no public example gate runs its canonical multisig runtime portfolio. Missing: public-routed-human-source, public-compile-command, public-positive-runtime-vector, public-negative-runtime-vector, located-invalid-source-diagnostic, retained-artifact-evidence-schema, live-determinism.
- `cardalog/FC05` — `test-only`: Human FC05 Claim, Cancel, and combined Dispatch sources exist in the supplemental family corpus, but they are outside examples-cardalog and none of the five current top-level examples runs the FC05 runtime portfolio. Missing: public-routed-human-source, public-compile-command, public-positive-runtime-vector, public-negative-runtime-vector, located-invalid-source-diagnostic, retained-artifact-evidence-schema, live-determinism.
- `cardalog/native-showcase` — `test-only`: A current typed-Horn bounded-authorization source exists and compiles through the public route, but Phase 0 has no complete public runtime accept/reject portfolio, located invalid-source diagnostic, retained evidence receipt, or live determinism check for this cell. Missing: public-positive-runtime-vector, public-negative-runtime-vector, located-invalid-source-diagnostic, retained-artifact-evidence-schema, live-determinism.
- `karda/FC01` — `test-only`: Human FC01 sources exist in the supplemental family corpus, but they are outside examples-karda; none of the five current canonical-array top-level examples runs the FC01 runtime portfolio, and K2 live eval/cost is not accepted. Missing: public-routed-human-source, public-compile-command, public-positive-runtime-vector, public-negative-runtime-vector, located-invalid-source-diagnostic, retained-artifact-evidence-schema, live-determinism.
- `karda/FC03` — `test-only`: A human FC03 source exists in the supplemental family corpus, but it is outside examples-karda and no public example gate exposes its canonical signer portfolio route. Missing: public-routed-human-source, public-compile-command, public-positive-runtime-vector, public-negative-runtime-vector, located-invalid-source-diagnostic, retained-artifact-evidence-schema, live-determinism.
- `karda/FC05` — `test-only`: Human FC05 Claim, Cancel, and combined Port sources exist in the supplemental family corpus, but they are outside examples-karda and there is no accepted public live fixture eval/cost route. Missing: public-routed-human-source, public-compile-command, public-positive-runtime-vector, public-negative-runtime-vector, located-invalid-source-diagnostic, retained-artifact-evidence-schema, live-determinism.
- `karda/native-showcase` — `test-only`: A current canonical immutable-array payment source exists and compiles through the public route, but Phase 0 has no complete public runtime accept/reject portfolio, located invalid-source diagnostic, retained evidence receipt, or live determinism check for this cell. The archived vector and retired table dialects are not product evidence. Missing: public-positive-runtime-vector, public-negative-runtime-vector, located-invalid-source-diagnostic, retained-artifact-evidence-schema, live-determinism.

<!-- END GENERATED FILE -->
