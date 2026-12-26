# CABOL — Current Limitations (Midnight/ZKIR)

**Product integration update — 2026-10-04:** the default backend is
`direct-zkir`. The former backend selector and serializer flag remain deprecated
input aliases. Source/bundle check, automatic compilation and bundling, deploy,
contract call/read/describe, and transaction status/resume are implemented.
Ordinary compilation and runtime proof verification remain separate. The legacy
proof trust gate is unchanged.

**Native deployment record:** G4 completed the compactc-free local-devnet
full cycle on 2026-10-01; G5 completed the compactc-free public-preprod full
cycle on 2026-10-02 (blocks 2796106, 2796110, 2796114). The exact G5 source
and public logs/proof artifacts are preserved in
`lode/critical-review/midnight-g5-preprod-direct-2026-10-02/captured/`.
These historical native deployment results do not complete the separate
installed-product preprod wallet-readiness gate: its later sync/funding
qualification remains incomplete. See `lode/MIDNIGHT_NEXT.md` and the current
product status records for the distinction.

Current qualification binds composed source
`0658ea07d09765223710ef8566ba1141732f1408`, production source tree
`dddb6be00e45ccb201c99f15bad6c17c835eb429`, and native compiler
`/nix/store/1bgvirg8x4k4hzcndj6j7rb54k9lq8bk-ocaml5.3.0-cabol-0.1.0-midnight-product`.
The final source, affected product/CLI/compatibility/property/schema/walkthrough,
and installed shared-library gates passed at their exact recorded source pins.
The unchanged all-21 legacy producer/token guard passed in 498.811813 seconds
within its 900-second budget. Its expected compile exits remain 1; this result
is not proof verification.

Fresh installed qualification passed 11 runtime checks, 12 offline steps,
six SDK composition checks, and 18 replay steps with three verified local proofs.
Fresh local devnet qualification passed 42 steps: five distinct confirmed
transactions, nine public reads, and three later status/resume observations.
These receipts bind the current compiler and board/scalar packages. Earlier
`09gd4m95h780nk06rncmzidxa0fz50wy` and `wq1vhb4khiwjgfbx2nlpz190a74hf6rk`
results retain their older scope.

Runtime `vi0hnwcn3amisxh8lz8cb2yzhp98qw1k-cabol-midnight-runtime-1.0.0`
and its closure/test inputs remain exact. Independent review accepts scoped
carry-forward of the 195-test runtime aggregate. The current installed 11-test
check is fresh. No aggregate count combines overlapping old and new runs.
The approved registration restoration, selection guards, Dune module declarations,
and installed-library fixture corrections preserve the remaining assertions.
This Midnight qualification does not claim full unrelated language-family gates.

The existing Digestif C provider passed paired native/bytecode, linking,
negative-provider, and byte-identical artifact checks. A matched local pair
measured SHA time at 46.946529 then 4.891237 seconds, and summary time at
49.228467 then 7.697591. The separate compile-time reduction remains
unattributed. No general platform performance claim is made.

Preprod all-three wallet synchronization and spendable funding remain unverified.
The latest four-stream observation retained 260 numeric rows but ended incomplete
with a native OOM signature. Earlier observations and accepted instrumentation
checks remain archived at their exact scopes. They establish neither readiness
nor allocation ownership nor cause. No performance fix for wallet synchronization
is qualified. Allocation profiling remains optional. Current preprod smoke is
conditional on its separate live scope, readiness/funding, and matching fresh
prerequisites. Mainnet is rejected by supported profiles and remains unqualified.

The walkthrough retains the complete highlighted contract, witness/name rules,
privacy graph, and four-step installed CLI workflow. Its 17 source/static checks
passed; desktop/mobile visual QA was unavailable. Static checks do not establish
rendered layout quality.

Final source/evidence/documentation reviews are accepted. The original checkout
was safely fast-forwarded to `953bf4984`, with a clean tracked/index state and
all four unknown untracked files preserved. Controller merge `3ffb48abb` preserves
newer original `72038faa` with exact protected inputs. No required core
implementation work remains; preprod/mainnet/visual qualification remains conditional. See
`lode/MIDNIGHT-PRODUCT-WORKFLOW-STATUS.json` and
`lode/midnight-product-work-orders/H-remaining-gates-current.json` for current
receipts and conditional qualification work. Nothing was pushed.

## Historical spike limitations and evidence

The dated records below describe their own compiler revisions and networks.
They do not supersede the current product qualification above.

**As of:** 2026-09-30 (post R12/R13 + devnet AND Preprod deploy spikes;
readiness inventory 12/12 Green, suite 709/709 exit 0, first honest
`officialZkir:true`, first live devnet deployment, first public-network
deployment with call legs and readbacks)
**Backend default (2026-10-02, user-directed flip, dossier
`lode/critical-review/midnight-flip-default-direct-2026-10-02/`):**
`official-direct-zkir` became the default Midnight backend at that revision
(`src/midnight/backend.ml:87`); `compact-managed-zkir` stays selectable
and unchanged as the reference route, and the fail-closed per-compile
gate is unchanged. Entries below that name the Compact-managed route
describe that selectable route, not the default.
**Scope:** what Midnight/ZKIR cannot do at HEAD, the exact blocker for
each, and the condition that unblocks it. Machine-pinned source of truth:
`src/midnight/mzkr_readiness_inventory.ml` (`state_data` known-gaps);
execution history: `lode/MIDNIGHT_NEXT.md`; status matrix:
`lode/STATE.md`. For Cardano/UPLC limitations see `lode/GAPS.md`.

---

## 0. Resolved 2026-09-30 — network submission leg (deploy + call + readback)

The last open mile — "CABOL compiles to Midnight artifacts but nothing
assembles/submits transactions" — is closed for the Compact-managed
route, demonstrated end-to-end on a local devnet:
`lode/critical-review/midnight-devnet-deploy-2026-09-30/` (WORK-ORDER +
EVIDENCE + harness). `privacy_bulletin_board.cabol` → CABOL compile with
the `CABOL_MIDNIGHT_COMPACTC` handoff → compactc 0.31.1 → midnight-js
4.0.4 + wallet-sdk 3.0.0 against a local docker devnet (node 0.22.3,
indexer 4.0.1, proof-server 8.0.3): deploy at block 107, POST-MESSAGE
positive (block 111) and negative (`BB-POST-001`, state unchanged),
CLEAR-MESSAGE (block 115), with full state readbacks after each step.

Reproduction notes that supersede the April compatibility matrix:
compactc 0.31.1 output hard-requires **compact-runtime 0.16.0** (0.15.0
throws `Version mismatch: compiled code expects 0.16.0`); genesis-seed
wallet derivation needs `wallet-sdk-hd`; the npm line resolves
transitively to ledger-v8 8.1.2 / onchain-runtime 3.1.1. Full deviation
record in the dossier EVIDENCE.md §6.

Remaining caveats: demonstrated on local devnet AND on the public
**Preprod** testnet (2026-09-30, all 6 AC GREEN —
`lode/critical-review/midnight-testnet-deploy-2026-09-30/`): deploy
block 2772845, POST/CLEAR blocks 2772849/2772853, full readbacks.
Preprod was NOT a pure endpoint-config change — it required chunked
wallet sync (genesis replay OOMs an 8GB heap), a spike-local dust
`batchSize` 10→1000 perf patch (~54→~420 events/s; pristine copy
preserved), polkadot-js direct submission to work around SDK error
opacity, and a human faucet step (Cloudflare Turnstile; 5000 tNIGHT
per address per day). Mainnet remains untested. The direct-ZKIR route
(bypassing compactc) HAS a demonstrated submission path as of
2026-10-01: gate G4 GREEN (`3c6f8ea71`, dossier
`lode/critical-review/midnight-direct-fullcycle-2026-10-01/`) ran the
full devnet cycle — deploy + POST + negative + CLEAR with real
proof-server 8.0.3 proofs verified on-chain against direct-produced
VKs — per `lode/MIDNIGHT-DIRECT-DEPLOY-PLAN.md` (lanes K/D/R/E/P/S/X/V,
gates G0–G5). The direct route’s G5 public-preprod full cycle later completed on
2026-10-02 (blocks 2796106, 2796110, 2796114); see
`lode/critical-review/midnight-g5-preprod-direct-2026-10-02/EVIDENCE.md`.
The later installed-product preprod wallet-readiness/funding gate is a separate,
incomplete qualification, not a reversal of that deployed-source result.

---

## 1. Map reads and transcript binding — CABOL implementation remains in progress

The earlier claim that upstream requires named `membershipProof` or
`selectedValueMembershipBinding` fields was a phantom premise. The pinned
ledger-v8 schema has no such fields. Public map transcript operations carry
read/member/insert claims, and verify-mode on-chain replay checks the claimed
reads against ledger state, like scalar reads. The MRE captures also showed
that asserted member lies fail at `/check` and `/prove`; they did not identify a
soundness failure. See the [final determination](critical-review/midnight-membership-reverse-eng-2026-10-04/DETERMINATION.md)
and [M2 evidence](critical-review/midnight-membership-reverse-eng-2026-10-04/EVIDENCE-M2.md).

M1, M2a, M2b and the testable M3 scope have landed. Per-generation insert wires
and DATA field widening are fixed. Slice 3b (`2ee245ef2c`) landed the
wide-value transcript builder check
(`test_midnight_map_lookup_builder_wide_claim` in
`test/test_midnight.ml` for an 8-byte `Uint<64>` map value with
`byte_length = 8`), the M4 positive replay-input bundle
(`test/golden/midnight/map_insert_abi/replay.valid.json` validated through
`Backend.official_replay_input_validation_json` in
`test_midnight_map_insert_positive_bundle`, covering replay-input
validation rather than proof-output verification), unrolled `PERFORM`
map-insert key-policy coverage
(`test_midnight_map_insert_unrolled_perform_key_policy`), and retired the 7
phantom map-lookup witness-scaffolding helpers in
`src/midnight/direct_zkir_emit.ml`.
`map_data_insert` (`MAP-OF BYTESTRING TO DATA` disclosed map insert from a
`USAGE DATA` public input) now lowers transcript-bound
(`officialIrSourceJsonCandidateReady = true`, 32-byte `Field` value slot in
the `0x11` push, locked in `test_midnight_exec_zkir_crosscheck` and
`test_midnight_map_data_insert_field_widening`), and general scalar
`USAGE DATA` (`Field`) lowering (public input, `identity<Field>`,
`GOBACK RETURNING` for `Field` exports, `=` / `<>` equality, conditional
selection, working assignment, disclosed scalar `Field` ledger writes,
`includes` needles on `Vector<Field>`, branch-selected disclosed `Field`
ledger writes, and branch-return-reject on `Field`)
also lowers on the direct-ZKIR path (`src/midnight/direct_zkir_emit.ml`,
`fieldByteWidths: [32]`), with `official-irsource-assign-type-mismatch`
and `official-irsource-return-type-mismatch` guarding all wires at the IR
emitter boundary, while Plutus `Constr` tag/field extraction
(`Expr_data_constr_call` / `WHEN CONSTR` / `data_constr_*`) stays
fail-closed (`official-irsource-data-constr-semantics-not-lowered`).
Rejection layers: a CABOL source author hitting arithmetic/ordering on
`USAGE DATA` fails at the lowering/plan stage with
`unsupported-binary-numeric-operand-type`; cross-type assignments and
`IDENTITY` operations between `USAGE DATA` (`Field`) and numeric
`PIC 9(...)` items (`Uint<64>`) fail at the frontend with
`MIDNIGHT-TYPE-001` / `MIDNIGHT-TYPE-002`, while cross-type
`GOBACK RETURNING` (returning a `USAGE DATA` item from a `Uint<64>` entry
or vice versa) fails at the frontend with `MIDNIGHT-GOBACK-001`
(`Midnight_ir.return_type_for_body` via `goback_return_type_diagnostic`
validates `GOBACK RETURNING` against the entry's inferred return type and
emits `MIDNIGHT-GOBACK-001`); the emitter codes
`official-irsource-data-boundary-semantics-not-lowered` and
`official-irsource-{assign,return}-type-mismatch` defend direct IR-level
inputs. `Map<Bytes<32>, Field>` (capability `c1-map-bytes32-field-v1`, `MAP-DATA-INSERT`, audited via
`Direct_executor_template.validate_field_map_audit` and
`Midnight_map_policy`) now has full C1 query-shape parity — `insert-unit`
(standalone disclosed insert, return `[]`), `present-read` (same-key read
returning `Field`), and `insert-present-read` (disclosed insert + same-key read
returning `Field`), including multi-entry contracts combining all three shapes
on one cell — supported end-to-end across all five languages
(`CABOL`, `AdaBasic`, `PasCard`, `Karda`, `CardaLog`) for source checking,
`prepare_map` / bundle compilation, ZKIR v2 (`--ir-major 2`) and ZKIR v3
(`--ir-major 3`) `.zkir` / `.bzkir` artifact emission
(`valueFieldByteWidths: [32]`, pinned by
`test_midnight_field_map_three_entry_end_to_end` with `ir_source_ready` and `[]`
blockers on v2 minor 0/1 and v3), Rust audit proof-adapter enrollment for
standalone `insert-unit` (`c1-bytes32-field-v1`; `Field` reads prove via Direct
ZKIR transcript + JS/product runtime), product CLI runtime argument encoding
(`Midnight_product_values.encode_arguments`), and the JS runtime
(`runtime/midnight/values.mjs` public-argument codec,
`map-capability.mjs` derivation, `abi.mjs` loading, `call` checkedCall,
`read` map readback, `describe`). Witness-guarded private ownership
(`c3-map-guarded-bytes32-field-v1`: `GET-LOCAL-WITNESS` + `bboard:pk:`
`persistent_hash` + key equality guard) covers `Map<Bytes<32>, Field>`
(`guarded-insert-unit`, `guarded-present-read`, `guarded-insert-present-read`,
plus unguarded cell-0 helpers) across all five frontends, the JS runtime
(`abi.mjs`, `map-capability.mjs`), and ZKIR v2 and v3, pinned end to end by
`Frontend_cli` composition bundles. The scalar value codec stays closed on
`raw-data`; only public `Field` arguments for the enrolled field map decode
via the sanitized scalar. Arithmetic credit/debit RMW (`c2`/`c3` `Uint<64>`)
and multi-key/cross-cell value transfers (`c4`/`c5`/`c7`/`c8` `Uint<64>`)
remain `Uint<64>`-specific (`Field` has no ordered non-negative balance
subtraction); arbitrary `member()` / nested maps stay out of scope. Both map
capabilities are supported standalone and multi-entry across all five
frontends for ZKIR v2 and ZKIR v3; the product CLI hardens the
`Map<Bytes<32>, Field>` storage-row invariant
(`Midnight_product_values.encode_arguments`) and the JS runtime checks the
enrolled capability on load (`abi.mjs`), with `Frontend_cli` bundle
compilation covering both capabilities end to end. `Mzkr_readiness_inventory`
is synced with October MRE map capabilities, scalar `USAGE DATA` (`Field`), and
opt-in ZKIR v3 / `ledger-v9`.
Still open in §1: in the Rust proof adapter under
`src/midnight_audit/proof_adapter/src/`, `enrolled_map_boundaries()`
(`map_registry.rs`) enrolls six boundaries — `MAP-READ-JS`
(`insert_and_read`, `read_balance` under `c1-bytes32-uint64-v1`),
`MAP-INSERT-ABI` (`update_balance`, `insert5`, `[]` under
`c1-bytes32-uint64-v1`), `MAP-DATA-INSERT` (`update_registry`,
`insert5`, `[]` under `c1-bytes32-field-v1`), and `MAP-DATA-READ`
(`insert_and_read_registry`, `insert5-read4`, `Field`; `read_registry`,
`read4`, `Field`; both under `c1-bytes32-field-v1`) — with request/replay
support in `map_request.rs` and `map_adapter.rs`.
`test/golden/midnight/map_insert_abi/zkir.update_balance.zkir.golden`,
`test/golden/midnight/map_data_insert/zkir.update_registry.zkir.golden`,
and `test/golden/midnight/map_data_insert/zkir.update_registry.bzkir.golden`
are committed repository goldens whose SHA-256 digests are pinned in
`UPDATE_BALANCE_ENROLLMENT` and `UPDATE_REGISTRY_ENROLLMENT` in
`src/midnight_audit/proof_adapter/src/map_registry.rs`, leaving only the
`prover-key` and `verifier-key` slots on deterministic
pending-certificate placeholders
(`cabol-midnight-map-adapter:v1:pending-controller-certificate-digest:<contract>:<circuit>:<slot>`
with `<slot>` in `{prover-key, verifier-key}`, plus `bzkir`/`zkir-text`
documented for the helper) that fail closed at runtime until
controller-certificate digests are captured; arbitrary
un-enrolled user map contracts and asymmetric-key (`secret_key` ->
`public_key`) capture remain open. Map support is not fully qualified; do not
describe the removed phantom fields as an upstream blocker or infer M4/M5
completion. See
`lode/critical-review/midnight-membership-reverse-eng-2026-10-04/WO-MAP-EMISSION-E1-E6.md`.

## 2. Direct-backend IR 2.1 vs deployed proof-server line — RESOLVED (Lane K, flag `CABOL_MIDNIGHT_IR_MINOR=0`)

**Limitation:** CABOL's direct-ZKIR emitter hardcodes IR
`{major:2, minor:1}` (`src/midnight/direct_zkir_emit.ml:11906-11907`)
because the pinned zkir binary was built from the post-8.1.0/pre-8.2
master rev `b355195` (whose `IrMinorVersion` defaults to V1). The
**deployed** server line — proof-server 8.0.3, indexer-bundled
ledger-8.0.2 — predates `IrMinorVersion` and accepts only IR 2.0
(`ir-source[v2]`). Evidence: upstream changelog places "proof-server
support for ZKIR 2.1" under Unreleased after 8.1.0 (8.2 attribution is an
inference); compactc 0.31.1 emits `minor:0`; and the released npm
`@midnight-ntwrk/zkir-v2@2.1.1` rejects IR 2.1 outright (`Unhandled
version: 2.1` — recorded probe:
`lode/critical-review/midnight-direct-deploy-analysis-2026-09-30/probe-ir-version.log`).
The audit-side claim "zkir 2.1.0 accepts 2.1" holds only for the pinned
master-rev-built tools, not the released/deployed ones.

**Impact today:** none on shipped paths — Route A (b355195-built adapter)
accepts IR 2.1, and the Compact-managed deployment route never presents
direct-backend IR to anything (compactc emits its own minor:0 IR). The
mismatch bites exactly when direct-backend artifacts meet the deployed
proof-server/node — i.e. the direct-deployment programme
(`lode/MIDNIGHT-DIRECT-DEPLOY-PLAN.md`).

**Unblock condition:** ~~emit `minor:0` (one-line emitter change + key
regeneration + a V0-semantics verification pass ...)~~ **MET 2026-09-30
by Lane K (gates G0/G1 GREEN — dossier
`lode/critical-review/zkir-ir20-compat-2026-09-30/`):**
`CABOL_MIDNIGHT_IR_MINOR=0` flag added (`direct_zkir_emit.ml`,
default stays 1); V0 op-set equivalence proven by static-arm analysis
against `ir_vm.rs` (cond_select/constrain_bits/pi_skip — no delta for
our inventory); proof-server 8.0.3 `/check` AND `/prove` accept the
minor-0 artifacts (HTTP 200 ×2 rounds, 4508-byte versioned proofs);
digest-recorded `zkir/`+`keys/` layout produced compactc-free
(`build/midnight-direct/layout/`). One documented deviation: the
planned b355195-built second zkir binary does not exist on this host
(the compactc 0.30.0/0.31.1 bundled zkir are byte-identical), so
cross-binary agreement was substituted by the strictly stronger
proof-server acceptance evidence. Former backend gap for Lane D/X (no
OCaml bzkir serializer + `binaryZkirOutputPolicy` expecting the keygen
tool to write `.bzkir` while the real CLI writes keys only): **CLOSED
2026-10-01 by Lane X** (dossier
`lode/critical-review/midnight-direct-packaging-2026-10-01/`) — OCaml
JSON→bzkir serializer shipped byte-equal to the deployed-line JS
`jsonIrToBinary` (11 golden circuits + synthetic vectors, both IR
minors, fail-closed outside the covered subset); policy now honest —
the serializer writes `<circuit>.bzkir` before tool invocation, `zkir
compile` reads the binary and writes keys only (`requiredOutputs`
`[prover-key, verifier-key]`, `serializerOwnedOutputs` `[binary-zkir]`).

## 3. ledger-v9 / ZKIR v3 — Opt-in Implemented (`ledger-v8` / `ZKIR v2` remains default)

**Status:** ZKIR v3 is implemented opt-in; the default compilation and
proof-runner profile remains `ledger-v8` (`8.0.3`) + `zkir` `2.1.0`.

**What now works opt-in (`--ir-major 3` / `--zkir-version 3.0.0|3.1.0` /
`--ledger-version 9.1.0.x` / `CABOL_MIDNIGHT_IR_MAJOR=3` /
`CABOL_MIDNIGHT_ZKIR_VERSION=3.0.0|3.1.0` /
`CABOL_MIDNIGHT_LEDGER_VERSION=9.1.0.x`):** `IrSource` v3 JSON envelope
(`version: {major: 3, minor: 0}`, typed `inputs: [{name, type}]` and
`outputs`, `Midnight_ir.zkir_v3_type` with 15 IR type constructors in
`src/midnight/midnight_ir.ml`, and `do_communications_commitment`),
`declare_pub_input` + `pi_skip` fused into `impact {guard, inputs}`,
authentic `ir-source[v3-generic]` binary `.bzkir` emission in
`src/midnight/zkir_binary_emit.ml`
(`Zkir_binary_emit.serialize_json_text`, tagged envelope
`midnight:ir-source[v3-generic]:`, encoding all 15 upstream
midnight-zkir 3.0.0/3.1.0 `IrType` constructors at tags `0..15` —
`Scalar<BLS12-381>`, `Bytes<32>` (tag 1, no payload), `Point<Jubjub>`,
`Scalar<Jubjub>`, `Point<Secp256k1>`, `Base<Secp256k1>`,
`Scalar<Secp256k1>`, `Point<Secp256r1>`, `Base<Secp256r1>`,
`Scalar<Secp256r1>`, `Point<Curve25519>`, `Base<Curve25519>`,
`Scalar<Curve25519>`, `Bool` (tag 13), `Byte` (tag 14), and
`Bytes<n>` at any other width (tag 15 + u32 width payload) — and all 33 `zkir-v3`
`Instruction` discriminants `0..32`, including the 9 v3-specific opcodes
`encode`, `impact`, `into_coordinates`, `from_coordinates`,
`into_bytes32`, `from_bytes32`, `bytes32_into_low_high`,
`bytes32_from_low_high`, and `jubjub_scalar_from_native`), and the v9 /
ZKIR v3 toolchain profile fixture
`test/midnight_product/fixtures/profile-v9-zkir-v3.json` (package
`@midnightntwrk/ledger-v9` `9.1.0.1`, zkir crate `3.0.0`, accepted zkir
`3.0.0` / `3.1.0` and ledger `9.1.0` / `9.1.0.0` / `9.1.0.1`) with
`Backend.compile_to_directory` key-generation lifecycle wiring (covered
with a mock 3.x CLI in `test/test_midnight_zkir_v3_ledger_v9.ml`;
authentic upstream 3.x keygen execution remains gated on an installed
upstream `zkir` 3.x binary). Short spellings (`--zkir-version 3.0`,
`--ledger-version 9.1.0`) canonicalize; conflicting era selections fail
closed via `Official_external_contract.resolve_version_selection`.

**What remains gated:** `ledger-v8` (`8.0.3`) + `zkir` `2.1.0` (IR major
`2`, IR minor default `1`) remains the default compilation and
proof-runner profile. There is no `tools/midnight-zkir-v3-probe/`
directory and no `9.0.0-alpha.2` pin at HEAD; the v9 pin above is the
implemented one.

## 4. Compact/direct comparison gate — ADVISORY (controller decision)

**Limitation:** the Compact-managed vs CABOL-direct comparison executes
for real (compactc 0.31.1 managed reference fixtures committed at
`test/golden/midnight/privacy_bulletin_board/managed-reference-compact-0.31.1-ledger-8.0.2/`)
and reports `byte-mismatch-present`: managed emits IR format **v2.0**,
CABOL direct emits **v2.1** — a genuine structural divergence, recorded
not massaged. The gate does not block official success claims.

**Exact blocker:** flipping advisory → required is a release-policy
decision (controller-owned), and byte-equality across IR versions is the
wrong test — a semantic-equivalence basis (same circuit behavior on same
inputs) must be defined first. Note the managed toolchain is a moving
target ("Compact toolchain 0.30 or later" guidance).

**Unblock condition:** controller defines the semantic comparison basis
and orders the flip.

## 5. Maintenance-mode residuals — no blockers

- **Closed-semantics broadening (design-doc row 2):** open-ended by
  design — one pure operation at a time, only with explicit upstream
  IrSource semantics, fixtures, and verified replay before promotion.
  Today's promoted subset: scalars, fixed bytes, vectors
  (length/membership/indexed reads/returns), conditionals, disclosed
  ledger writes, map inserts, the pure-hash commitment circuit, and the
  two-circuit privacy bulletin board.
- **MZK-P residual:** 6 identity payload families deferred as beyond the
  minimal contract (enumerated in `lode/MIDNIGHT_NEXT.md` S6). Map
  read-modify scenarios + shrink integration shipped R11 (`a3af3e423`,
  `4c0e3dd9a`).
- **S2 `__dynamic_*_condition_*` subshape:** DEFER-NAMED — parenthesized-
  atom retry-loop convergence needs topological lowering;
  controller-owned follow-up.
- **S6 target-evolution buffer:** out of scope for this line ("needs
  v3/ledger-8"); folds into the retarget round when policy unfreezes.

## 6. R7 unrolled PERFORM loops never converge — RESOLVED exec-side 2026-10-01 (direct-path IrSource RESOLVED 2026-10-02 per §8; ZKIR-side comparison evidence still blocked by the upstream compactc depth wall, §8)

**Was:** the unrolled `PERFORM VARYING`/`UNTIL` exec-IR never converged
for ANY inputs — the UNTIL test sampled `idx` before the `FROM start`
assign, folding to a loop-invariant; all 512 iterations gated on the
stale sample and `PERFORM-UNROLL-LIMIT` always fired (Lane E trace).

**Resolution (dossier
`lode/critical-review/midnight-r7-unroller-2026-10-01/`):** TWO defects,
both midnight-local (the unroller and the shared CPS/wire substrate are
structurally exonerated — Midnight_ir op order and `.compact` shape both
correct): **D1** `src/midnight/direct_zkir_plan.ml` — expression identity
was type + compact text, so all 512 unrolled per-iteration tests shared
one plan node; fixed with per-generation identity keyed on a
program-point clock (circuits without reassignment keep byte-identical
keys). **D2** `src/midnight/exec_ir_emit.ml` — `emitted_exprs` reused
rows on purity, but a pure reference to a reassigned wire is not
value-stable; fixed with stability-based reuse (assignment-point
tracking; stale re-encounters re-emit into fresh wires) plus a
conditional-arm rewrite. Fix green 9/9: zero-iteration `[9,1,5]→0`
(TEST-BEFORE preserved), normal `[1,1,5]→15`, guard-as-guard
(99999 throws PERFORM-UNROLL-LIMIT), across all three families; the fix
also cured a second miscompile in `r7_inspect_replacing`. Only 4 exec
goldens changed; every other artifact byte-identical. Suite 725/725 both
configs; controller independently re-ran the R7 group 19/19 including
the Lane E convergence test. One NumInputs assert repinned 7→3 with
bisection evidence (dossier §7b — the new shape is *more* correct: the
merged wire was hiding a whole-array use).

## 7. Direct-backend ledger-circuit shape is not provable by deployed proof-server — RESOLVED (Lane S, 2026-10-01)

**Was:** CABOL's direct-ZKIR bulletin-board circuits were structurally
unbindable by proof-server 8.0.3 (`/check` and `/prove` HTTP 400 against
G1 key material; `num_inputs` 6 vs 3, no `public_input`/`private_input`,
4 vs 45 `declare_pub_input` — Lane P finding,
`lode/critical-review/midnight-direct-proving-2026-09-30/` EVIDENCE §2).

**Resolution (Lane S, dossier
`lode/critical-review/midnight-circuit-shape-2026-09-30/`):** the direct
emitter's ledger-circuit lowering was reshaped to the transcript-binding
discipline compactc uses, with binding rules derived from pinned upstream
source (`ir_vm.rs:221`, `ir.rs:430/439/194/111-116`, `ops.rs:427-430`,
`fab.rs:504/581/588`). The transcript skeleton now matches compactc
0.31.1 exactly (`post_message`: 45 declares / 12 pi_skips / 1+2
public+private transcript inputs, `num_inputs` 3; `clear_message`:
55/15/3+2, `num_inputs` 0). All three circuits proven PER CIRCUIT
against real proof-server 8.0.3 with fresh key material
(`layout-v2/`, SHA256SUMS 9/9): `post_message` /check 200 (12 nulls) +
/prove 200 (4508 B versioned), `clear_message` /check 200 (15 nulls) +
/prove 200, `commit` /check 200 ([None], byte-identical to Lane K's
digest) + /prove 200. Verbatim response bytes + digests on disk under
`build/midnight-direct/shape/`; suite 712 tried / 0 failures (test-31
WO-excepted 600s timeout, solo-green in 1309s); Lane R cross-check and
goldens green throughout; controller independently re-verified evidence
bytes, citations, digests, build, and suite.

**Principled carve-outs (not blockers):** index-access over a
transcript-bound value and any circuit containing a map insert stay on
the legacy emission path (E-20 byte-split pin preserved; a mixed
transcript/map output leg would be incoherent — map-ABI remains honestly
partial per Lane R).

**Residual action (G4):** Lane D's G2 devnet deployment embedded VKs
from the unprovable producer chain — redeploy with `layout-v2` key
material as part of the G4 full-cycle gate. Review-process lesson
recorded in Lane P: gate acceptance is per-circuit, no
green-by-assumption.

## 8. R7 follow-ups (2026-10-02: FU1 + FU2 + guard-range RESOLVED; compactc depth wall OPEN, upstream)

The §6 fix made the exec-IR for unrolled PERFORM loops correct, with
both defects midnight-local. Two follow-ups were filed; their state now:

- **R7-FOLLOWUP — direct-ZKIR value wires SSA-versioned (RESOLVED
  2026-10-01, dossier
  `lode/critical-review/midnight-r7-followup-value-wires-2026-10-01/`).**
  Reassigned Working names now get one wire per assignment generation
  (`<name>@v<N>`; v0 = declaration seed, never instruction-assigned);
  the single-assignment invariant is stated and tested across all three
  R7 candidates. Versioning applies to straight-line writes only —
  branch-nested writes, public inputs, map handles, non-Working
  storage, and undeclared names stay collapsed with explicit blocked
  reasons (fail-closed); circuits without reassignment are
  byte-identical at plan/draft/wire/exec layers. **M3 decision: refusal
  KEPT for all three R7 loop families** — the wire shape is no longer
  among the reasons; the refusal now rests on exactly {unroll-guard
  trap has no IrSource lowering (a branch-arm `Reject` is skipped —
  lifting would silently drop the overflow trap), Uint-add range policy
  unpinned}. Side-effect catch (§9): a pre-fix silent miscompile —
  twice-assigned `PTR` folded to its initial value, returning constant
  6 for every input with `Ready=true` and zero blockers — now refuses
  loudly; controller independently re-confirmed the pre-fix acceptance
  via a stash-isolated control compile. **Remaining blocker for
  flipping R7 families to the direct path:** RESOLVED 2026-10-02 by
  the guard-range lane (next bullet).
- **R7-GUARD-RANGE — guard-trap IrSource promotion + Uint range policy
  pinned (RESOLVED 2026-10-02, dossier
  `lode/critical-review/midnight-r7-irsource-guard-range-2026-10-02/`).**
  M1 found the canonical upstream idioms in the pinned trees (ledger-8
  `b355195`, zkir 2.1.0): there is no Abort opcode — the trap idiom is
  `Assert { cond }` (`zkir/src/ir.rs:204-211`; violated assert bails in
  preprocess `ir_vm.rs:323-327` and becomes `assert_non_zero` in
  synthesis `:606`, failing BOTH `/check` and `/prove`), and the range
  idiom is `ConstrainBits` (`ir.rs:223-231`, `ir_vm.rs:268-292`,
  `:630-635`). M2: the emitter already lowered reject-arm guards to
  `Assert(!cond)`; what refused the R7 families was the FU1
  source-shape blockers, which now lift ONLY via a promotion predicate
  requiring an actually-emitted conditional assert in THIS circuit +
  no branch-arm-shape refusal + otherwise empty blocker set (fail-closed
  default kept, never deleted). M3: Uint `+`/`*` pinned exact-or-abort
  (FU2 semantics) — field `Add`/`Mul` + adjacent
  `constrain_bits(result, w)`; field-safe limits add w≤252, mul w≤126;
  subtract/divide/non-uniform/over-width keep honest fail-closed
  blockers. M4: all three loop families now IrSource **Ready, zero
  blockers** (guard asserts present with inverted conditions and
  guard-branch map provenance — never elided; every add's abort
  mechanically adjacent, 1024/511/1022 audited); declaration seeds
  (producer-less VALUE wires) now bound at init, never-blocking; the
  FU1 §5 cascade (`wire-memory-unbound`, `dependency-cycle`) cleared
  as diagnosed; official `jsonIrToBinary` + `zkir compile` keygen
  accept all three (two serializer implementations byte-agree);
  exec-IR byte-identical ×3 (9/9 convergence authority stands);
  `r7_inspect_tally` flipped Ready as a bonus to the same bar; product
  gate stays `blocked-no-public-official-zkir-contract` (pre-existing).
  M5: suite 750/750 both configs (controller re-verified: M1 citations
  exact, guard asserts + adjacency + counts audited independently on
  probe artifacts, exec-IR `cmp` clean ×3, `zkir compile` re-run
  byte-identical keys, GR/FU1/FU2/R7 groups re-run green).
- **R7-FOLLOWUP-2 — compact emitter Uint arithmetic typing (RESOLVED
  2026-10-01, dossier
  `lode/critical-review/midnight-r7-followup2-compact-typing-2026-10-01/`).**
  The emitter gained a parallel `compact_checked` rendering carrying the
  upstream-cited `as Uint<64>` checked-cast idiom (vendored
  `dust.compact:130,155`, `micro-dao.compact:167`) on Uint `+`/`*`
  results — exact-or-abort overflow semantics, matched to the UPLC
  line's exact arithmetic (`src/cps/transform.ml:1956`) and Midnight's
  existing no-silent-wrap loudness (MIDNIGHT-ARITH-001,
  MIDNIGHT-TYPE-007). Plan/exec/ABI/bzkir bytes are byte-identical by
  construction (only `compact_gen`'s file emission reads the checked
  form); 10/10 non-loop corpus families now compactc-accept (previously
  exit 255 on any Uint arithmetic). **Residual blocker — compactc depth
  wall (UPSTREAM, route-symmetric):** pinned compactc 0.31.1 spins
  exponentially on deep unrolled const chains (N=10 → 0.3 s, N=20 →
  timeout; cast-free type-correct control spins identically), so the
  512-unrolled R7 families cannot be compiled by the pinned toolchain
  on EITHER route — no emitter-side typing strategy can change this,
  and reducing the 512 guard would be a product semantic change.
  Controller independently re-confirmed all load-bearing claims:
  chain-10 exit 0 (1.2 s), chain-20 timeout (45 s, no output),
  bulletin-board golden exit 0, `r7_inspect_tally` exit 0, R7-until-512
  timeout (90 s), cast-free control timeout (60 s). **Flip-gate
  consequence:** ZKIR-side R7 evidence is blocked symmetrically for
  both routes (the managed route compiles the same emitted `.compact`),
  so it is not a differential parity risk for the flip decision; gate
  (a)'s residual is upstream, not ours. M4's proof-server ladder is
  doubly inapplicable: the depth wall yields no layouts, and the pinned
  toolchain assigns `proof:false` to stateless circuits (no keys even
  with a compile). `build/midnight-direct/r7/ladder/r7-rehearse.mjs`
  stands ready for a toolchain that clears the wall.
- **Incidental latent findings (recorded by FU2; both RESOLVED
  2026-10-02 in the flip+verify campaign):** (i) RESOLVED (lexer fix,
  user-directed) — `src/parser/lexer.mll` used to treat any `*`
  beginning before column 20 as a comment start, silently turning
  `COMPUTE C = A * B` at early columns into `COMPUTE C = A`. New rule
  (dossier `lode/critical-review/lexer-star-comment-fix-2026-10-02/`,
  controller-verified incl. an independent column matrix): `*` is a
  comment ONLY as the first non-whitespace character of its line;
  after any token it is ALWAYS `MULTIPLY`; a would-be trailing-comment
  `*` fails the parse loudly. Tracked in `lode/GAPS.md` (RESOLVED);
  (ii) RESOLVED (fail-closed)
  2026-10-02 — the emitter used to render `Divide` as `/`, but Compact
  0.23 has no `/` operator (any DIVIDE emitted unparseable Compact; no
  corpus witness). Idiom check (lane dossier
  `lode/critical-review/midnight-divide-fail-closed-2026-10-02/`):
  compactc 0.31.1 rejects `/` (parse error) and has no division stdlib
  call (div/divide/quotient/remainder/mod/udiv all unbound); a
  witness-and-constrain gadget is expressible in principle but needs
  pinned divide semantics + controller approval (proposed, not
  implemented). Dynamic DIVIDE now refuses loudly at emission with
  `MIDNIGHT-ARITH-002` (reason
  `compact-binary-op-uint-arithmetic-not-expressible:divide`); constant
  divides still fold to literals. Direct-route status, consistently:
  source DIVIDE now refuses at lowering for BOTH routes (the lowering
  runs before either backend's emission); the direct route's
  `range-policy-not-pinned:divide` remains as defense-in-depth for
  synthetic/direct-IR inputs.

## 9. Stateless (pure) circuits are platform-unprovable — OPEN (proven on preprod 2026-10-02)

Proven on-chain by the flip+verify campaign's R7 native lane (dossier
`lode/critical-review/midnight-onchain-r7-native-2026-10-02/`,
controller-verified incl. independent indexer re-query). The
512-unrolled `r7_dyn_until` package DEPLOYS cleanly on preprod
(contract `d5e2efe6…9106`, block 2800696, `SucceedEntirely`, VKs match
deploy/zkconfig/indexer 3-way) — but its first call can never prove:
proof-server 8.0.3 `/check` 400s deterministically with `Public
transcript input mismatch expected=None computed=Some(..)`.

**Mechanism** (source-cited to the pinned upstream): every zkir
public-input consumption (`declare_pub_input` + `pi_skip`)
cross-checks the consumed input against the preimage's
`public_transcript_inputs` (`zkir/src/ir_vm.rs:425-449`); transcript
entries arise ONLY from ledger transcript ops
(`ledger/src/construct.rs:527-541`). A circuit with no ledger
interactions produces an empty transcript, so its inputs can never
match — and outputs fail symmetrically (`Popeq`-derived). compactc
0.31.1 agrees with the platform's verdict: the equivalent pure Compact
circuit compiles to `"pure": true, "proof": false` with NO zkir/keys
emitted. Forcing keys anyway (native `zkir compile` succeeds — keygen
is pure crypto) yields artifacts the proof server rejects at `/check`:
**keygen success does not imply provability.**

**Consequences.** (a) The original `r7_dyn_*` / `r7_compound_until`
loop families are all stateless, so no R7 on-chain call demo was
possible on ANY route; a demo needs a loop family WITH ledger effects.
The missing stateful example now exists:
`examples/midnight/r7_ledger_loop.cabol` provides the corpus's first
stateful `PERFORM VARYING` / `UNTIL` loop family with disclosed ledger
effects (scalar `ACCUMULATED-TOTAL` and `ITERATION-COUNT` plus
straight-line disclosed `BALANCES` map inserts). It lowers with zero
diagnostics and emits candidate-ready ZKIR
(`officialIrSourceJsonCandidateReady = true`,
`officialIrSourceJsonCandidateBlockers = []`) across ZKIR v2 (`ir_minor`
0 and 1) and
v3, verified by value-level execution and proof-output validation tests
in `test/test_midnight_ledger_loop.ml`. End-to-end native `zkir` proving
and on-chain deployment qualification remain separate from
candidate-readiness and executor tests, so a successful on-chain call
demo has not been established by these tests. Map inserts stay
straight-line after the dynamic loop: an insert inside a dynamically
bounded loop is refused with `official-duplicate-output-wire` (pinned in
the same test file). The original stateless families remain
compile-time refused for proving by the pure-circuit gate.
(b) **CABOL backend soundness gap — RESOLVED 2026-10-02
(Lane A, dossier
`lode/critical-review/midnight-pure-circuit-fail-closed-2026-10-02/`,
tracked in `lode/GAPS.md`):** the backend now fails closed at compile
time — pure circuits get `ir_source_ready=false` + stable blocker,
package `pure:true/proof:false` partition, withheld candidate files,
and no runner invocation — instead of emitting exec-ready
`provableCircuits`, Ready status, and keygen-able claims à la the old
behavior. Keygen success still does not imply provability (platform
truth above is unchanged); the failure now surfaces at compile time
instead of `/check` time.

---

**Historical summary — as of 2026-10-02; superseded for map status by the
October MRE in §1:** this spike record concluded that the remaining map
membership limitation was an upstream instruction gap. The MRE later showed
that this named membership-binding premise was false: public transcript
operations and on-chain replay provide the map-read convention. CABOL's map
emission work remains incomplete for the concrete tasks in §1. The separate
stateless-circuit restriction and R7 compactc depth comparison limit above
remain scoped to their recorded evidence. This paragraph is retained to mark
the earlier conclusion, not as the current map blocker.
