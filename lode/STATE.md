# CABOL Implementation State

> **Living snapshot — 2026-08-22 re-trim (DEBT AUDIT-M2 relapse fixed).**
> This file carries the feature/status matrix, the corpus/suite snapshot,
> conventions, and recently-shipped highlights only. It had regrown to
> ~10,000 lines of dated Blaster/Midnight narrative since the 2026-06-17
> AUDIT-M2 trim; that narrative duplicates `git log` and buries the status,
> so it was removed again. For per-commit detail use `git log` and the
> `lode/SESSION-*.md` handoff docs; `lode/ROADMAP.md` tracks deferred work;
> `lode/GAPS.md` / `lode/DEBT.md` track open items; family readiness lives
> in `lode/language-family/LANGUAGE-READINESS.md`.

## Current state (2026-08-23)

- **Compiler pipeline:** CABOL source → parser → AST → CPS transformation →
  `compile_from_cps` → UPLC + `uplc.map` sourcemap. **Single lowering path**
  (the `CABOL_LEGACY_COMPILE=1` parallel pipeline was removed 2026-08-21);
  backend diagnostics run on every compile.
- **All six Plutus V3 script purposes** are wired end-to-end: SPENDING,
  MINTING, CERTIFYING, REWARDING, VOTING, PROPOSING.
- **Language surface:** MAP-OF declarations / MAP-NAME(KEY) lookup /
  PERFORM VARYING K,V IN MAP iteration, Constr pattern matching
  (`EVALUATE MATCHING WHEN CONSTR N … WHEN OTHER`), the generic Data
  destructuring CALL family (`data-constr-tag`,
  `data-constr-field-{int,bytes,data}`), and BLS12-381 / ed25519 / secp256k1
  signature primitives via FUNCTION syntax. See the matrix below for the
  full feature inventory.
- **Default optimization level O3 (2026-10-17):** all five compilers (CABOL,
  PasCard, AdaBasic, Karda, CardaLog) compile at O3 when no `-O` is given
  (ruling 6 of `lode/language-family/cost-autoresearch-2026-10-13/PLAN.md`);
  `-O0`..`-O3` and `--no-optimize` stay. At O3 a source map keeps about half
  its names; compile with `-O1` for full maps (ruling 25). Compile time at O3
  is a recorded follow-up (`lode/DEBT.md`, ruling 26).
- **Check classes (2026-10-17):** `--unchecked=ledger-context|fault-guards|purpose`
  and `--checked=CLASS|all`, plus one in-source form per language, turn
  classes of run-time checks off on the locked route (rulings 17 to 20;
  registers CBL-56, PAS-35, ABA-48, KRD-43, CLG-39). Default: every check on.
- **Protocol version 11 (2026-10-19):** all five compilers target Plutus V3
  at PV11 by default (user decision in
  `lode/language-family/cost-autoresearch-2026-10-13/PLAN.md`, Open
  decisions). The UPLC AST carries the 1.1.0 `case` term and the
  `dropList` builtin (CIP-132); at O3 only, `ifThenElse` with a
  Bool-known condition becomes `case` and 3+ nested `tailList` become
  `dropList` plus the failure-preserving final `tailList`. Measured
  against the run-3 baseline: verdicts unchanged on all 201 rows, total
  CPU -22% (-20% to -25% per language). PV11b-r2 (2026-10-20): pair
  destructuring at the binder (2+ total projections, 1+ unconditional;
  lone projections stay builtins) plus the unblocked list-case rewrite;
  measured against pv11/final-r2 on all 201 rows with identical
  verdicts: accepting fees -3.5% to -13.2% per language, no program
  rises, tracer exact on 84/84 accepting rows.
- **Interval semantics are Plutus-correct (2026-08-21):** upper bounds are
  exclusive in `before`, and the Interval closure booleans are honored
  end-to-end (kernel, CPS, residual walks).
- **Reference evaluator (`eval_reference`):** full builtin arity table plus
  the division family with Haskell `div`/`mod` semantics
  (floor + sign-of-divisor, matching UPLC `DivideInteger`/`ModInteger`) and
  bitwise/bytes/hash builtins; unsupported crypto builtins are named, not
  silent `-1`.
- **Purpose gating:** `Backend_input.purpose` is load-bearing — `residual_c01`
  is gated and `purpose_gate` fails closed (2026-08-21).
- **Source maps:** unambiguous module names after the 2026-08-21 rename
  (writer in `uplc/`, reader in `backend/`); the dead `common/` map systems
  and the orphan `named_debruijn.mli` were deleted (binder-discipline gap
  recorded as DEBT-SUB1).
- **Scratch dirs:** `SCRATCH/` is gitignored (2026-08-21); no product receipt
  in `lode/` depends on untracked scratch paths.
- **Language family:** PasCard / AdaBasic / Karda / CardaLog all lower
  through the same substrate (`cabol.kernel` + `cabol.backend`); current
  readiness, claim boundaries, and suite counts live in
  `lode/language-family/LANGUAGE-READINESS.md`.
- **Blaster formal corpus:** 0/24 currently product-closed. All 24 prior proof
  receipts bind older CABOL source hashes and predate the sealed v2 proof-log
  provenance boundary. The machine registry classifies them as stale historical
  evidence. Editing a legacy top-level `cabolHash` cannot make one current; only
  a fresh stamped proof run can create a current receipt. A current v2 receipt
  also requires a fresh Theorems object and the eligible runner's terminal
  completion record from the same bounded log. It seals every manifest proof
  input and each post-patch dependency source tree. Failed attempts are archived
  separately and never overwrite the canonical Valid receipt. Evidence accepts
  only the exact current-flake Nix proof-tools output. Nix vendor path locks are
  sealed as final source trees bound to the manifest-declared pins.
- **Midnight/ZKIR:** second compiler target. The 2026-09-30 R12/R13 S7
  readiness inventory is a historical snapshot; current deployment, product
  qualification and map-emission continuation are recorded below and in
  `lode/MIDNIGHT_NEXT.md`.
- **Midnight docs-state refresh (2026-11-14, verified at HEAD):** ZKIR v3
  is opt-in behind `--ir-major 3` / `--zkir-version 3.0.0|3.1.0` /
  `--ledger-version 9.1.0.x` (`CABOL_MIDNIGHT_IR_MAJOR`,
  `CABOL_MIDNIGHT_ZKIR_VERSION`, `CABOL_MIDNIGHT_LEDGER_VERSION`,
  `CABOL_MIDNIGHT_IR_MINOR`); default stays v2 (`2.1.0` / `8.0.3`).
  v3 JSON (`{"version":{"major":3,"minor":0}}`, typed `%in`/`%v` inputs,
  `copy` immediates) is rendered by
  `Direct_zkir_emit.official_text_json ~ir_major:3` and serialized by
  `Zkir_binary_emit.serialize_json_text` (`midnight:ir-source[v3-generic]:`);
  v9 line pins `@midnightntwrk/ledger-v9` `9.1.0.1` with fixture
  `test/midnight_product/fixtures/profile-v9-zkir-v3.json` and coverage
  in `test/test_midnight_zkir_v3_ledger_v9.ml`. Bounded
  `PERFORM VARYING` / `UNTIL` loops with disclosed ledger effects are
  covered by [r7_ledger_loop.cabol](examples/midnight/r7_ledger_loop.cabol)
  and `test/test_midnight_ledger_loop.ml` (no `src/midnight/loop_unroll.ml`
  exists; lowering lives in `src/midnight/direct_zkir_emit.ml` plus the
  exec-IR path). Map coverage: `MAP-READ-JS` (`insert_and_read`,
  `read_balance`), `MAP-INSERT-ABI` (`update_balance`),
  `MAP-DATA-INSERT` (`update_registry`, `USAGE DATA` `Field` value
  transcript-bound via `src/midnight/direct_zkir_emit.ml` with goldens
  under `test/golden/midnight/map_*`), and `MAP-DATA-READ`
  (`insert_and_read_registry`, `read_registry`); the M4 replay bundle is
  `test_midnight_map_insert_positive_bundle`. The Rust proof adapter
  (`src/midnight_audit/proof_adapter/src/map_registry.rs`
  `enrolled_map_boundaries`, `lookup_enrollment`, `map_request.rs`,
  `map_adapter.rs`) enrolls six boundaries: `MAP-READ-JS`
  (`insert_and_read`, `read_balance` under `c1-bytes32-uint64-v1`),
  `MAP-INSERT-ABI` (`update_balance`, `insert5`, `[]` under
  `c1-bytes32-uint64-v1`), `MAP-DATA-INSERT` (`update_registry`,
  `insert5`, `[]` under `c1-bytes32-field-v1`), and `MAP-DATA-READ`
  (`insert_and_read_registry`, `insert5-read4`, `Field`; `read_registry`,
  `read4`, `Field`; both under `c1-bytes32-field-v1`), with
  `test/golden/midnight/map_insert_abi/zkir.update_balance.zkir.golden`,
  `test/golden/midnight/map_data_insert/zkir.update_registry.zkir.golden`,
  and `test/golden/midnight/map_data_insert/zkir.update_registry.bzkir.golden`
  committed as repository goldens whose SHA-256 digests are pinned in
  `UPDATE_BALANCE_ENROLLMENT` and `UPDATE_REGISTRY_ENROLLMENT` in
  `src/midnight_audit/proof_adapter/src/map_registry.rs`, leaving only the
  `prover-key` and `verifier-key` slots on deterministic
  pending-certificate placeholders
  (`cabol-midnight-map-adapter:v1:pending-controller-certificate-digest:<contract>:<circuit>:<slot>`
  with `<slot>` in `{prover-key, verifier-key}`, plus `bzkir`/`zkir-text`
  documented for the helper) for the two standalone insert rows so
  uncertified runtime bundles fail closed (other triples fail
  `map-enrollment-missing`). Both native `Field` (`ZK-FIELD-ELEMENT`) and
  scalar `USAGE DATA` (`Field`: public input, `identity<Field>`,
  `GOBACK RETURNING` for `Field` exports, `=` / `<>`, conditional
  selection, `MOVE`, disclosed scalar ledger writes, disclosed map value
  inserts, `includes` needles on `Vector<Field>`, branch-selected disclosed
  `Field` ledger writes, and branch-return-reject on `Field`) lower on the
  direct-ZKIR path, with `official-irsource-assign-type-mismatch` and
  `official-irsource-return-type-mismatch` guarding all wires at the IR
  emitter boundary; `Expr_data_constr_call` / `WHEN CONSTR` /
  `data_constr_*` extraction stays fail-closed with
  `official-irsource-data-constr-semantics-not-lowered`. Rejection layers: a
  CABOL source author hitting arithmetic/ordering on `USAGE DATA` fails at
  the lowering/plan stage with `unsupported-binary-numeric-operand-type`;
  cross-type assignments and `IDENTITY` operations between `USAGE DATA`
  (`Field`) and numeric `PIC 9(...)` items (`Uint<64>`) fail at the
  frontend with `MIDNIGHT-TYPE-001` / `MIDNIGHT-TYPE-002`, while
  cross-type `GOBACK RETURNING` (returning a `USAGE DATA` item from a
  `Uint<64>` entry or vice versa) fails at the frontend with
  `MIDNIGHT-GOBACK-001` (`Midnight_ir.return_type_for_body` via
  `goback_return_type_diagnostic` validates `GOBACK RETURNING` against the
  entry's inferred return type and emits `MIDNIGHT-GOBACK-001`); the
  emitter codes `official-irsource-data-boundary-semantics-not-lowered`
  and `official-irsource-{assign,return}-type-mismatch` defend direct IR-level
  inputs. `Map<Bytes<32>, Field>` (capability `c1-map-bytes32-field-v1`, `MAP-DATA-INSERT`,
  audited via `Direct_executor_template.validate_field_map_audit` and
  `Midnight_map_policy`) now has full C1 query-shape parity (`insert-unit`,
  `present-read` returning `Field`, `insert-present-read` returning `Field`,
  including multi-entry contracts combining all three shapes on one cell)
  supported end-to-end across all five languages
  (`CABOL`, `AdaBasic`, `PasCard`, `Karda`, `CardaLog`) for source checking,
  `prepare_map` / bundle compilation, ZKIR v2 (`--ir-major 2`) and ZKIR v3
  (`--ir-major 3`) `.zkir` / `.bzkir` artifact emission, Rust audit
  proof-adapter enrollment for standalone `insert-unit` (`c1-bytes32-field-v1`;
  `Field` reads prove via Direct ZKIR transcript + JS/product runtime), product
  CLI runtime argument encoding
  (`Midnight_product_values.encode_arguments`), and the JS runtime
  (`runtime/midnight/values.mjs` public-argument codec,
  `map-capability.mjs` derivation, `abi.mjs` loading, `call` checkedCall,
  `read` map readback, `describe`). Witness-guarded private ownership
  (`c3-map-guarded-bytes32-field-v1`: `GET-LOCAL-WITNESS` + `bboard:pk:`
  `persistent_hash` + key equality guard) covers `Map<Bytes<32>, Field>`
  (`guarded-insert-unit`, `guarded-present-read`,
  `guarded-insert-present-read`, plus unguarded cell-0 helpers) across all five
  frontends, the JS runtime (`abi.mjs`, `map-capability.mjs`), and ZKIR v2 and
  v3, pinned end to end by `Frontend_cli` composition bundles. The scalar value
  codec stays closed on
  `raw-data` (only public `Field` arguments for the enrolled field map decode
  via the sanitized scalar; `valueFieldByteWidths: [32]` pinned by
  `test_midnight_field_map_three_entry_end_to_end` with `ir_source_ready` and
  `[]` blockers on v2 minor 0/1 and v3). Arithmetic credit/debit RMW
  (`c2`/`c3` `Uint<64>`) and multi-key/cross-cell value transfers
  (`c4`/`c5`/`c7`/`c8` `Uint<64>`) remain `Uint<64>`-specific (`Field` has no
  ordered non-negative balance subtraction); arbitrary `member()` / nested maps
  stay out of scope. Both `c1-map-bytes32-field-v1` and
  `c1-map-bytes32-uint64-v1` admit `insert-unit`/`present-read`/`insert-present-read`,
  including multi-entry contracts combining all three shapes on one cell,
  supported standalone and
  multi-entry across all five frontends for ZKIR v2 and ZKIR v3; the product
  CLI hardens the `Map<Bytes<32>, Field>` storage-row invariant
  (`Midnight_product_values.encode_arguments`) and the JS runtime checks the
  enrolled capability on load (`abi.mjs`), with `Frontend_cli` bundle
  compilation covering both capabilities end to end. `Mzkr_readiness_inventory`
  is synced with October MRE map capabilities, scalar `USAGE DATA` (`Field`), and
  opt-in ZKIR v3 / `ledger-v9`. The 4 sibling frontends
  (`AdaBasic`, `PasCard`, `Karda`, `CardaLog`) and `Frontend_cli` now have
  ZKIR v3 (`--ir-major 3` / `~ir_major:3`) test coverage under
  `test/midnight_family/`.

## Midnight product integration and qualification record

The core product workflow is implemented and integrated into
`integration/corpus-idiomatic-translation-20260917`.
The default backend is `direct-zkir`; the previous selector and serializer flag
are deprecated input aliases. Ordinary compilation publishes a checked immutable
bundle with `proofVerified: not-requested`. Explicit replay keeps proof verification
separate. Source/bundle check, deploy, contract call/read/describe and transaction
status/resume are implemented. Local cancellation uses exit4; actual chain failure
uses exit6. Accepted fixes retain the approved existing-test corrections.

The qualification checkout is `midnight/product-final-composition-20261004`
at `0658ea07d09765223710ef8566ba1141732f1408`. Its production source tree is
`dddb6be00e45ccb201c99f15bad6c17c835eb429`. The composed source checks passed:
61 OUnit cases and native/bytecode digest consumers; affected product, CLI,
compatibility, property, schema and walkthrough checks; and the installed shared
library's native/bytecode consumers plus missing-provider rejection. Counts
retain their individual execution scopes. The unchanged 900-second legacy guard
passed all 21 source invocations in 498.811813 seconds. Its intended compile
exits remain 1; this guard does not make the legacy proof trust gate green.

The final native compiler is
`/nix/store/1bgvirg8x4k4hzcndj6j7rb54k9lq8bk-ocaml5.3.0-cabol-0.1.0-midnight-product`.
Fresh installed acceptance passed 11 runtime checks, 12 offline steps, six SDK
composition checks, and 18 replay steps with three verified local proofs.
Fresh local devnet acceptance passed 42 steps: five distinct confirmed
transactions, nine public reads and three later status/resume observations.
The board and scalar bundles bind that exact compiler, source and toolchain.
Historical `wq1vhb4khiwjgfbx2nlpz190a74hf6rk` receipts retain their older scope.

The existing Digestif C provider is now selected for common digest APIs.
Paired native/bytecode, linking and artifact checks passed. All 33 measured
artifacts are byte-identical. The matched local SHA measurement fell from
46.946529 to 4.891237 seconds; summary time fell from 49.228467 to 7.697591.
The separate compile-time reduction remains unattributed. This one local pair
does not establish a general platform speed claim.

Runtime `vi0hnwcn3amisxh8lz8cb2yzhp98qw1k-cabol-midnight-runtime-1.0.0`
and its closure/test inputs are unchanged. Independent audit
`REVIEW-CURRENT-MINIMAL-REMAINING-GATES-1.json` accepts scoped carry-forward of
its195 Node tests and installed11/singleton checks with exact closure binding.
It does not require repeated runtime rebuilds or unchanged suites for controller
documentation changes. Fresh affected compiler checks passed at their recorded
source pins; earlier acceptance results retain their original identities.

Preprod all-three wallet readiness and spendable funding remain unverified.
The latest260-row four-stream observation ended incomplete with a native OOM
signature; it establishes neither cause nor readiness. The allocation mock helper
passed independent19 tests. Its separate PUBLIC synthetic native capability test
passed2 tests on Node24.1.0/V8 13.6.233.10-node.16. Fresh review accepts only
the callback API and numeric schema facts. It does not establish wallet readiness. Allocation
profiling remains an optional investigation. Full-plan preprod smoke still needs
its separate live scope and prerequisites. Mainnet is rejected and unqualified.
Authorized visual QA was unavailable; 17 walkthrough/source checks retain their
scoped acceptance. Static checks do not establish rendered layout quality.

The detailed current schedule and immutable evidence references are in
`lode/MIDNIGHT-PRODUCT-WORKFLOW-STATUS.json` and
`lode/midnight-product-work-orders/H-remaining-gates-current.json`.
Archived raw reports, external reviews and earlier results are preserved under
`lode/critical-review/midnight-product-implementation-2026-10-03/` and Git history.
Final source/evidence/documentation reviews are accepted. The original checkout
was safely fast-forwarded to `953bf4984`. Controller merge `3ffb48abb` preserves
original `72038faa` and all 14 outstanding path updates with exact protected inputs.
Tracked files and the index are clean; all four unknown untracked files remain.
No required core implementation work remains. Preprod/mainnet/visual qualification
remains conditional. Nothing was pushed.

The direct native route also has earlier deployed-source records: G4 completed
a compactc-free local-devnet cycle on 2026-10-01, and G5 completed a
compactc-free public-preprod cycle on 2026-10-02 (blocks 2796106, 2796110 and
2796114). The installed-product candidate `0658ea07d` passed its recorded
local-devnet workflow; its later installed-product preprod wallet sync/funding
gate remains incomplete. These scopes are distinct. G4/G5 evidence and the
exact deployed G5 source are preserved in their dossiers.

Map status reflects the October MRE: the claimed upstream named membership
binding fields were absent; reads use public transcript operations and
verify-mode replay. The October 14 native batch binds the complete ledger cell
and byte encoding, executes the pinned independent VM, and verifies both exact
C1 map circuits against captured SDK final statements. The public ordinary
runtime path now accepts the exact opt-in C1 subset. All five installed
language routes pass native SDK qualification against the observed official
proof-server 8.0.3 (20 proofs), with a renamed PasCard source adding two proofs.
The installed CABOL C1 map completes a fresh local-devnet cycle with three
confirmed transactions and actual indexer readback. Current installed
Boolean checks and board/scalar offline/SDK/replay compatibility gates pass.
Generic DATA, member source syntax and unrestricted multiple-cell promotion remain future
slices. The separate persistent self-hosted public-Preprod stack on
`midnight/preprod-selfhost-20261014` passed startup/authenticated SQL and
node/indexer genesis plus HTTP/WebSocket checks. On October 15 the user stopped
all eight services and Docker Desktop to reclaim memory; persistent data remains.
Before shutdown Cardano reported 82.55% sync, db-sync block 3751009 dated
August 4, 2025, and Midnight best 0. The latest public-Preprod map run still needs
current provider/SDK qualification, recovered-wallet readiness and a chain cycle.
The Kalxas–Midnight adapter spec received independent and Astra acceptance;
implementation work continues separately in Kalxas. On return, check its current
implementation/evidence before choosing the provider or restarting Docker.
For resumed work, start at the
[current pickup](MIDNIGHT_NEXT.md#current-pickup-2026-10-28).
The October 28 check retains the qualified compiler/runtime identities and
passes all 35 installed source checks again; the current Kalxas funded wallet
and reference-readiness failures still prevent the required live CABOL cycle.
On October 15, C2 full-Uint64 accounting passed 65 real native contract proof
verifications across all five frontends, including swapped-proof refusal.
The SDK WASM strictness flag alone does not verify contract proofs in the
pinned build; these new results use the separately built official native
ledger verifier with `proof-verifying` enabled. Independent historical Rust
`vk.verify` results retain their original scope. The public `--prove` route
also passes a four-call C2 cycle on the unmodified installed runtime, with
encrypted evidence and actual native verification. C3 privacy/map passes
fifteen native verifications across all five languages. C4 atomic transfer passes
fifty-five, including actual SDK preflight overflow probes with zero writes.
C5 transfer between two ledger maps passes seventy-five and the same zero-write
overflow controls. The first bounded-vector CABOL slice passes nine native proofs, with
fixed two-element Uint64 public inputs, static indexes and scalar state/results;
malformed and sparse inputs refuse before proving. Astra's final bounded review
accepts the integrated batch with F1–F5 closed. Family and affected runtime/backend
checks pass. The two loop-wire assertions recorded at that handoff were resolved
on October 16 with corrected unique-wire predictions and actual executor value
checks; see GAPS.md. That checkpoint stopped its owned proof server.

On October 16, the new immutable installed compiler/runtime packages qualify
all 35 C2–C8/language combinations through public source check, compile and
`check BUNDLE --prove`: 205 actual native call verifications and 90 local ledger
readbacks. C7/C8 are separately derived privately guarded transfer capabilities;
the existing C1–C5 meanings and map opt-in remain. All five languages support
the bounded pair input, direct element returns and direct Uint64 scalar ledger
read-after-write returns. Post-write guards, captures, computed returns and
Boolean returns retain the native ordering refusal. General collections and
vector storage/witness/results remain outside this slice. The canonical reports
preserve the two incomplete driver runs and the focused runs that complete
their missing cells; no incomplete report was relabeled complete.
The installed source-only smoke target now checks all 35 C2–C8 routes without
a profile or prover. Current usage docs link each frontend's C6–C8 examples
and preserve its indexing convention. Offline Kalxas admission controls now
reject an unready indexer and mismatched owner receipts before contract work;
these controls remain separate from live integration qualification.
The final handoff, remaining Kalxas lifecycle gate, limits, replay commands and
owned-service state live at the top of MIDNIGHT_NEXT.md. Docker stays off.
The local qualification indexer remains a distinct local-devnet service.
All five Boolean and approved privacy references pass public native
compilation, SDK state cycles and two local proofs per reference. Current scope,
commands, public evidence and remaining gates live in `lode/MIDNIGHT_NEXT.md`.
The section retains historical 2026-10-04 installed-product results alongside
the current 2026-10-14 map qualification; those records use distinct sources
and tool qualifications.
Historical deployment and readiness records above remain tied to their original
sources and tool pins. `SCRATCH/` is disposable; durable captures are tracked in
`lode/critical-review/`.

## Blaster dual-path vocabulary and registry

> - **product-closed** — Make/product gates prove generated
>   `CabolBlaster.Theorems` (or an emitted deep path wired into those gates)
>   from the CABOL `VERIFICATION DIVISION` obligation path.
> - **pattern-closed** — hand deep-pin under `test/blaster_*_deep_pin/`
>   proves residual ↔ model + pattern TheoremsDeep; **not** the generated
>   product obligation unless a refinement theorem is wired.

**Honest registry: productClosedCount = 0/24** (2026-08-23). The former
24/24 result remains valid only for the source hashes named by its 2026-08-06
legacy receipts. Later source edits changed every corpus fixture, and those
receipts have no sealed post-generation provenance, so none can close the
current sources. The seven residual-bank deep proofs
remain pattern evidence, but their product rows are stale too. The status
registry is **machine-derived** — `lode/BLASTER_STATUS.{json,md}` via
`make blaster-status`; `make test-blaster-status` checks it without rewriting
tracked files. Do not hand-edit status tables. Anti-fake-close rules remain:
residual without `universal_lift` cannot product-close; pure-ACCEPT bank
residuals cannot product-close; vacuous models cannot close. Rebuild fresh
proof receipts before restoring any product-closed row.

## Recently shipped

### 2026-08-21/22 — adversarial-review fix wave (branch `fix/adv0821`)

Six-agent adversarial review (`lode/critical-review/adversarial-deep-review-2026-08-21.md`,
baseline `44348396`); all S1–S8 findings fixed:

- **S1 (CRITICAL) — real Plutus V3 residual walks.** Residual ScriptContext
  fragment walks (outputs/Address/Credential/Value, inputs/TxInInfo/TxOutRef,
  valid_range with closure booleans) migrated from the teaching ABI to real
  ledger shapes; `src/kernel/sc_fixture.ml` emits ledger-shaped fixtures
  built from canonical `Plutus_v3` tags; all walks fail closed; signatories
  derived via canonical `Plutus_v3.TxInfo` indices everywhere (no raw
  `~n:8/7/2`).
- **S2 (CRITICAL) — no silent signer drop.** PasCard fixture/residual route
  refuses signer+require-mints-one with a located error naming both
  requirements (comment/directive/neither variants pinned); the
  `Invalid_argument` crash on always-accept+signer became a located
  diagnostic.
- **S3 — route honesty.** PasCard general compiler gets first refusal
  (fixture-value dispatch deleted, ~270 lines); vault route only after
  general refusal. Karda live FC01/FC05 residuals read the deadline from
  the datum (CLI baked values cross-validated + loud warnings). AdaBasic
  FC01 sources can state Beneficiary/Deadline literals which must agree
  with CLI (mismatch = located refusal). CardaLog canonical-source refusal
  located+explanatory; `tx_output` multiplicity resolved per-output-row
  (one row per output index; both the reference model and the residual
  walk sum every output; limitation stays `supported` in plan JSON with a
  truthful reason — user decision 2026-11-14, lane 97 r2).
- **S4 — comments inert everywhere.** All comment-substring mode sniffing
  removed: Karda MODE directive + `--mode` flag; CardaLog `MODE HOST-FOLD.`
  pragma + dispatch by parsed state; AdaBasic/PasCard MODE directives via
  the shared `src/backend/residual_line_dsl.ml`.
- **S5 — dedup.** Residual line-DSL core deduplicated into
  `src/backend/residual_line_dsl.ml` (3 forks → thin wrappers); AdaBasic
  pluc harness deduplicated in-FE (765→584 lines). Deferred with migration
  sketches in `lode/DEBT.md`: DEBT-SURF1 (flagship envelope pascard↔karda),
  DEBT-SURF2 (cross-FE pluc harness), DEBT-ABAS-1 (AdaBasic dead teaching
  wedges ~2,072 lines; deletion is a user-approval breaking change).
- **S6 — all reproduced crashes fixed:** Karda hex `Failure` + missing-file
  `Sys_error`; PasCard `compile_program` hex raise + E999 collapse;
  CardaLog `Option.get` + int overflow + legacy missing-file; AdaBasic
  `invalid_arg` routes wrapped.
- **S7 — honest exit codes/CI signals.** `cabol batch` exits 1 on any
  failure; `karda eval` exits 3 on Unsupported (documented); PasCard 5.0s
  timeout clamp retired (20s default flows); `CABOL_REQUIRE_PLUC=1` on
  pascard+adabasic cost tests makes pluc skips FAIL (CI-enforceable);
  residual O3 forcing disclosed (BE-OPT-FORCE info +
  `effective_optimization` stamp).
- **Substrate follow-ups:** `CABOL_LEGACY_COMPILE` removed; interval
  semantics Plutus-correct; `eval_reference` division family + full arity
  table; `Backend_input.purpose` load-bearing; source-map modules renamed
  unambiguously; `named_debruijn.mli` deleted (DEBT-SUB1 records the
  binder-discipline gap); `adabasic eval` routes through the compiled
  artifact; AdaBasic explain honest (cannot-determine, no fabricated
  ACCEPT); AdaBasic keyhashes hex-decode on every route; `SCRATCH/`
  gitignored.

### Earlier 2026-08 highlights (condensed; detail in git log / SESSION-*)

- 2026-08-16: Karda R5 tabular-dialect removal landed (`d184243a`;
  user-authorized controller exception after both GLM offload routes were
  dead — evidence `lode/critical-review/karda-no-table-r5-controller-2026-08-16/`).
- 2026-08-07: `STATE_OF_PLAY-2026-08-07.md` snapshot (24/24 product-closed
  claim boundary, Qwen 3.8-max review, next moves); `BLASTER_NEXT.md` /
  `BLASTER_CORPUS_WRITEUP.md` / `BLASTER_STATUS.{json,md}` landed.
- 2026-08-06: ambitious four-language MVP closed; 2026-08-06 regression
  (in-controller PasCard DIY) recorded and fenced in `Agents.md`.

## Midnight/ZKIR implementation status (condensed 2026-08-22; historical snapshot)

In-progress second compiler target, unchanged in shape since the 2026-06/07
work (per-commit MZK-* history in git log):

- Required `COMPILER-TARGET` dispatch; canonical target names
  (`CARDANO-UPLC-V3`, `MIDNIGHT-ZKIR-V1`; `PLUTUS-UPLC-V3` is not an alias).
- CABOL-owned Midnight IR, Compact source generation, machine-readable
  artifact manifest, optional Compact toolchain invocation.
- Supported Midnight contract shape: `LEDGER-STORAGE`, `WITNESS-STORAGE`,
  `ENTRY-POINT`, structured `REJECT-TRANSACTION CODE`,
  `FUNCTION PERSISTENT-HASH(...)`, `MOVE … WITH DISCLOSURE` /
  `DISCLOSE source TO target`, byte-vector vs field-element type families,
  `LOW-VALUES` init, local `COMPUTE`/`ADD`/`SUBTRACT`/`SET`, `EVALUATE`/
  `WHEN` control flow with explicit disclosure.
- `MAP-OF` lowers to Compact `Map<K,V>` for BYTESTRING/INTEGER/DATA keys and
  values; `MAP-NAME(KEY)` → `map.lookup`; disclosed map insert and integer
  read-modify-write; ledger maps are the only mutable map storage; linkage
  maps are read-only entry inputs. Map/`OCCURS` reads lower through
  range-checked finite selection (no raw Compact array access).
- Loops: static `PERFORM VARYING` fully unrolled when bounds are
  compile-time; public-runtime bounds lower as bounded dynamic unrolls with
  snapshot `FROM`/`BY`, `BY = 0` rejection, and active guards; witness-
  tainted `DISPLAY` is a privacy diagnostic.
- Working-storage and witness `MAP-OF` declarations remain diagnostics until
  local/default map values and private map ABI semantics are specified.

## Midnight/ZKIR S7 readiness record (transcribed 2026-09-29; historical snapshot)

User-facing residual summary with exact blockers + unblock conditions:
`lode/CURRENT-LIMITATIONS.md`.

Machine-checkable source: `src/midnight/mzkr_readiness_inventory.ml`
(`state_data`; pinned in-suite, zero unknowns). Readiness matrix at R13
close: **11 GREEN / 0 BLOCKED / 1 CONTROLLER** (all S2–S6 slices GREEN with
commit/gate evidence; S7 gates `g-baseline-guard`, `g-tool-suites`,
`g-comparison-fixtures` GREEN; `g-state-transcription` is controller-owned
and closes with this transcription + the inventory flip). R12 (2026-09-29)
resolved the last BLOCKED gates: `g-tool-suites` — zkir 2.1.0 rebuilt from
the pinned ledger-8 rev `b3551952…` (binary sha256 `ad0ab522…`), official
audit re-run clean at HEAD with artifacts byte-identical to 2026-08-26
(dossier `zkir-real-tool-audit-2026-09-29`); serializer/proof-tool/
proof-runner evidence rows all audited-executed with digests (R12 Items
1/2/4); the proof-runner leg executes for real via the Route A in-process
adapter 0.7.0 (binary sha256 `4cca6d37…`; full audit exit 0,
`officialZkir:true` promotion-decided — dossier
`zkir-proof-runner-adapter-2026-09-29`); `g-comparison-fixtures` —
compactc 0.31.1 managed reference fixtures landed (Item 3, dossier
`zkir-compact-toolchain-2026-09-29`), comparison executes advisory
`byte-mismatch-present` (managed IR v2.0 vs CABOL direct v2.1 — structural
divergence recorded, not massaged). R13 (2026-09-29/30) repaired the
coupled replay goldens the R12 evidence flips invalidated (controller
bisect: `cfabc0eae` PASS → `849d7e95b` FAIL via
`propertyReplay.stableFields` binding; fixes `1eda51d4e`, `0f5984cd1`).
Gate: full suite 709/709 (group-31 lifecycle 600s in-suite timeout =
conventional INCONCLUSIVE; solo rerun GREEN, exit 0, 1183s);
`midnight_cli_machine_tokens.sh` 6/6 PASS; `midnight_unlowered_guard.sh`
PASS (39 sources); property exit codes proven both directions
(green→0, tampered→1, empty→1).

Post-S7 deployment spike (2026-09-30, dossier
`midnight-devnet-deploy-2026-09-30`): `privacy_bulletin_board.cabol`
taken end-to-end through the Compact-managed route to a live local
devnet — CABOL compile with `CABOL_MIDNIGHT_COMPACTC` handoff →
compactc 0.31.1 → midnight-js 4.0.4 + wallet-sdk 3.0.0 → docker devnet
(node 0.22.3 / indexer 4.0.1 / proof-server 8.0.3). Deploy block 107,
POST-MESSAGE positive (block 111) + negative (`BB-POST-001`, state
unchanged), CLEAR-MESSAGE (block 115), full state readbacks. Documented
deviations: compact-runtime 0.16.0 hard requirement, wallet-sdk-hd
addition. Details: `lode/CURRENT-LIMITATIONS.md` §0.

Preprod testnet spike (2026-09-30, dossier
`midnight-testnet-deploy-2026-09-30`, all 6 AC GREEN): the same
bulletin board (byte-identical compact artifacts) deployed to the
public Preprod network — fresh HD wallet synced to strict completion
(chunked sync + documented dust `batchSize` perf patch), 5000 tNIGHT
faucet drip `001585fd…`, dust registration in block 2772749, deploy tx
`003ac3f9…` block 2772845 (contract `24aa6df2…13f`), POST
`HELLO FROM CABOL` block 2772849 (author key identical to devnet —
deterministic cross-network), BB-POST-001 negative client-side, CLEAR
block 2772853, indexer readbacks after each step. Proofs via local
proof-server 8.0.3 container; faucet is Cloudflare-Turnstile human-gated
(5000 tNIGHT/address/day). Educational walkthrough: `REPORT.html` in
the same dossier.

Direct-deploy (compactc-free) programme Lane K (2026-09-30, dossier
`zkir-ir20-compat-2026-09-30`, gates G0+G1 GREEN): the direct-ZKIR
backend now emits IR 2.0 behind `CABOL_MIDNIGHT_IR_MINOR=0`
(default 1 unchanged); V0 op-set equivalence proven (no delta for
CABOL's op inventory); proof-server 8.0.3 accepts the direct minor-0
artifacts on both `/check` and `/prove` (real 4508-byte proofs,
twice, reproducible with recorded secret); digest-recorded
compactc-free `zkir/`+`keys/` layout for bulletin-board + commit
(`build/midnight-direct/layout/`). Deviation recorded: single distinct
zkir binary on host (planned second binary absent); compensated by the
stronger proof-server acceptance. Lane D (2026-09-30, dossier
`midnight-direct-deploy-2026-09-30`, gate G2 GREEN): first compactc-free
**deployment** — 182-line hand-written Contract-class shim (initialState
+ VK embedding, no executors) + G1 artifacts → devnet block 84,
contract `be85e3e7…cdcbb`, indexer readback verified, VK bytes
byte-identical 4/4 on-chain. Lane R (2026-09-30, dossier
`midnight-exec-ir-2026-09-30`): backend exec-IR emitter shipped —
`src/midnight/exec_ir_emit.ml` emits `contract.midnight-exec.json`
(schema v1: descriptor tables, cell layout, per-circuit op programs,
witness points, transcript ordering, queryLedgerState-only cost model)
from the same AST/wire program as the ZKIR emitter; 13 golden families
ready (map_insert_abi honestly partial); soundness fix for shared
ledger-reference rows (per-encounter duplication). Suite 711/712 (1
known pre-existing timeout). Lane E (2026-09-30, dossier
`midnight-direct-executor-2026-09-30`, gate G3 GREEN): generic JS
executor `cabol-compact-executor` shipped — 7/7 conformance cases match
the compactc oracle (transcripts + gasCost, negatives included);
controller independently re-ran the differential GREEN. Lane P
(2026-09-30, dossier `midnight-direct-proving-2026-09-30`): proof
plumbing fully proven through wired providers (real 4508-B
`midnight:proof-versioned:` proof in 4.0s; Lane E preimages
server-valid; BB-POST-001 negative short-circuits client-side with zero
server contact) — and found G1's bboard key material unprovable
(circuit-shape mismatch vs compactc; recorded as CURRENT-LIMITATIONS
§7). Lane S (2026-10-01, dossier
`midnight-circuit-shape-2026-09-30`, §7 RESOLVED): direct emitter
reshaped to compactc's transcript-binding discipline (source-cited:
`ir_vm.rs:221`, `ir.rs:430/439/194`, `ops.rs:427-430`, `fab.rs`); the
transcript skeleton now matches compactc 0.31.1 exactly and all three
circuits (`post_message`, `clear_message`, `commit`) prove PER CIRCUIT
against real proof-server 8.0.3 (/check 200 with all-null pi_skip
vectors + /prove 200 4508-B versioned proofs, verbatim bytes on disk).
Fresh `layout-v2/` key material delivered (SHA256SUMS 9/9). Suite
712/712 (test-31 WO-excepted timeout, solo-green); Lane R cross-check
green. **Gate G4 GREEN** (2026-10-01, dossier
`midnight-direct-fullcycle-2026-10-01`): the first on-chain acceptance
test of direct-produced keys/proofs — a contract produced entirely by
the CABOL direct backend (exec-IR + Lane E executor + layout-v2 keys,
zero compactc anywhere; producer chain CABOL exec-IR → executor +
layout-v2 → zkir CLI keys) deployed to fresh docker devnet (contract
`e3861e61…0ca0`, block 75) and exercised end-to-end in 107s: POST
`HELLO G4` with real 4508-B proof (block 79, sha `6deebe6c…5b62238`),
BB-POST-001 negative short-circuiting client-side with server counters
unchanged (check 1→1, prove 5→5, no tx submitted), CLEAR with real
proof (block 83, sha `ee86ac26…4a3fb3ac`); indexer readbacks verified
at every step; VK bytes byte-identical to layout-v2 from both
deploy-side and indexer-side. Controller hard-verified proof bytes,
run-log rows, digests, and docker cleanup. Lane X (2026-10-01, dossier
`midnight-direct-packaging-2026-10-01/`): OCaml bzkir serializer
byte-equal to `jsonIrToBinary`; honest serializer/tool output split;
backend emits the midnight-js-consumable package (generated
`contract/index.js` + `zkir/` + `keys/` + CABOL-valued
`compiler/contract-info.json`), smoke-loaded through real compact-js
machinery GREEN A–D against the package's own real keys; and
`official-direct-zkir` promoted to selectable (controller-approved;
default stays `compact-managed-zkir`; fail-closed per-compile gate
unchanged; supported subset = transcript-path circuits proven through
proof-server 8.0.3, legacy carve-outs per CURRENT-LIMITATIONS §7, MZK-K
+ R7 loops open). Suite 718/718 OK under both default (1472 s) and
`CABOL_MIDNIGHT_IR_MINOR=0` (1628 s), test-31 green in-run. Lane V
(2026-10-01, dossier `midnight-direct-parity-2026-10-01/`): PARITY
HOLDS on every equivalence-basis row — same source through both routes
on one devnet (direct leg via the backend-emitted Lane X package,
managed leg via compactc 0.31.1), 6/6 txs SucceedEntirely with
readbacks, identical state transitions and reject shape, byte-identical
derived author key, proofs accepted on-chain both routes, fees exact-
match on deploy+post with a 0.012% clear delta analyzed and dwarfed by
demonstrated same-route noise (3.3%). Advisory-gate flip proposal:
DO NOT flip the default yet — gated on the R7 loop fix and a second
parity-proven family (decision: controller + user). Lane R7 (2026-10-01,
dossier `midnight-r7-unroller-2026-10-01/`): RESOLVED exec-side — two
midnight-local defects (D1 `direct_zkir_plan.ml` expression identity now
per-generation via a program-point clock for expressions mentioning
multi-assigned names; D2 `exec_ir_emit.ml` `emitted_exprs` reuse now
gated on assignment-point staleness), unroller and shared CPS/wire
substrate exonerated. Convergence matrix 9/9 across all three loop
families (zero-iteration, normal, guard-as-guard, UNTIL/IF-defer
equivalents, trap cases); fix also cured a second miscompile in
`r7_inspect_replacing`. Only the 4 `r7_*` exec goldens changed; suite
725/725 both configs; controller independently re-ran the R7 group
19/19. Follow-ups OPEN (CURRENT-LIMITATIONS §8): R7-FOLLOWUP
(direct-path value wires collapse for reassigned names — blocks
R7-on-direct) and R7-FOLLOWUP-2 (compact emitter `Uint<64>`
over-ascription — blocks ZKIR-side convergence evidence and ZKIR-side
closure of flip gate a). Lane FU2 (2026-10-01, dossier
`midnight-r7-followup2-compact-typing-2026-10-01/`): R7-FOLLOWUP-2
RESOLVED — parallel `compact_checked` rendering carries upstream-cited
checked `as Uint<64>` casts on Uint `+`/`*` (exact-or-abort, matched to
UPLC exactness and MIDNIGHT-ARITH-001/TYPE-007); plan/exec/ABI/bzkir
byte-identical by construction (zero golden churn); 10/10 non-loop
corpus families now compactc-accept (previously exit 255 on any Uint
arithmetic). Honest negative: pinned compactc 0.31.1 hits an
exponential depth wall on 512-deep unrolled const chains (N=10 → 0.3 s,
N=20 → timeout; cast-free control spins identically — controller
re-confirmed), so R7 ZKIR-side evidence is blocked symmetrically on
BOTH routes — not a differential parity risk for the flip; M4 ladder
doubly inapplicable (no layouts + `proof:false` for stateless
circuits). Suite 731/731 both configs (mus) + controller re-ran full
suite 731/731 (2489 s) and targeted FU2/R7 groups 25/25; controller
integration fix: `test/property/test_generated_properties.ml` record
literals (WO boundary hid it from mus's per-exe runs). Controller
control run proved the `generated-model-positive-renderers` property
failure pre-existing at HEAD (recorded in GAPS.md, root cause
unassigned). Also recorded: lexer `*`-before-column-20 comment quirk
(GAPS.md, shared substrate), emitter `Divide → /` unparseable in
Compact 0.23 (CURRENT-LIMITATIONS §8). Lane FU1 (2026-10-01, dossier
`midnight-r7-followup-value-wires-2026-10-01/`): R7-FOLLOWUP RESOLVED —
direct-ZKIR candidate value wires are SSA-versioned for reassigned
Working names (`<name>@v<N>`, v0 seed; straight-line writes only;
branch/public/map-handle/non-working/undeclared fail-closed with
explicit reasons; single-assignment invariant stated + tested;
non-reassigning circuits byte-identical at plan/draft/wire/exec).
M3 decision: refusal KEPT for all three R7 loop families — wires no
longer among the reasons; refusal rests on exactly {guard-trap has no
IrSource lowering, Uint-add range policy unpinned}. Side-effect catch:
a pre-fix silent miscompile (observed-pointer returned constant 6 for
every input, Ready=true, zero blockers — controller re-confirmed via
stash-isolated control compile) now refuses loudly. Suite 745/745 both
configs (mus, load-gated); controller re-ran FU1 14/14 + R7 19/19 and
audited the re-blessed until golden structurally (+512 wires exact,
5130 steps identical). Lane G5 (2026-10-02, dossier
`midnight-g5-preprod-direct-2026-10-02/`): PASS — direct-route
(`official-direct-zkir`) full cycle on PREPROD, compactc-free:
funding gate passed (5000 tNIGHT + dust, read-only balance check),
deploy + post + BB-POST-001 negative (client-side assert, zero
server contact) + clear all `SucceedEntirely`; controller
independently verified all three legs on the preprod indexer at
blocks 2796106 (ContractDeploy), 2796110 (`post_message`), 2796114
(`clear_message`) for contract `6b7b1b6d…46cf`, VK shas match
deploy-side/indexer-side/zkconfig, 2× 4508-B real
`midnight:proof-versioned` proofs persisted, proof-server container
stopped+removed. Caveats recorded: SDK txId ≠ indexer tx-hash
representation (explorer links keyed on SDK ids 404 — verify by
block height + contract address instead); dust accrual makes fee
deltas upper-bound-only. R7-on-direct lane (guard-trap IrSource
lowering + Uint exact-or-abort range policy, dossier
`midnight-r7-irsource-guard-range-2026-10-02/`) RESOLVED 2026-10-02:
the guard trap promotes to genuine `Assert(!cond)` (upstream-cited
idiom, ledger-8 `b355195` / zkir 2.1.0 — no Abort opcode exists) via a
promotion predicate that keeps the FU1 blockers fail-closed unless the
assert actually emitted; Uint `+`/`*` pinned exact-or-abort (field
arith + adjacent `constrain_bits`, add w≤252/mul w≤126;
subtract/divide/mixed-width stay refused honestly); all three loop
families now IrSource Ready with zero blockers, guard asserts present
with inverted conditions + guard-branch map provenance (never elided),
every add's 64-bit abort mechanically adjacent (1024/511/1022
controller-audited); declaration seeds bound at init (never-blocking);
official `jsonIrToBinary` + `zkir compile` accept all three (two
serializer implementations byte-agree; controller re-ran `zkir
compile` → byte-identical keys); exec-IR byte-identical ×3 (9/9
convergence authority stands); `r7_inspect_tally` flipped Ready as a
bonus; suite 750/750 both configs (mus) + controller re-ran the
GR/FU1/FU2/R7 groups green and audited probe artifacts independently.
(Superseded the same day by Lane A: the stateless R7 families are
platform-unprovable, so the backend now reports them
`ir_source_ready=false` + blocker instead of Ready — the R7 lowering
work itself stands; only the Ready verdict changed.)
FLIP (2026-10-02, user-directed "Flip; then verify/confirm!", dossier
`midnight-flip-default-direct-2026-10-02/`): default Midnight backend
is now `official-direct-zkir` (`backend.ml:87`); `compact-managed-zkir`
stays selectable and unchanged as the reference route; fail-closed
per-compile gate unchanged. Second-family parity (flip gate b) ran
post-flip as the verify/confirm leg (dossier
`midnight-gateb-parity2-2026-10-02/`, controller-verified): PARITY
HOLDS on `disclosed_scalar_ledger_write` through the full devnet
protocol, direct leg compiled with no flag (flipped default exercised
end-to-end); 0.092% set-42 fee delta fully reduced to tx-size variance
(exact size→fee mapping, stronger than Lane V's bound); reject/witness
rows honestly N/A (family admits none, Lane V coverage cited).
R7-on-preprod native leg (dossier `midnight-onchain-r7-native-2026-10-02/`,
controller-verified incl. indexer re-query): honest STOP — deploy of
the 512-unrolled `r7_dyn_until` package SUCCEEDED on preprod (contract
`d5e2efe6…9106`, block 2800696, VKs 3-way match) but the call can
never prove: stateless circuits are platform-unprovable (zkir public
inputs require transcript entries that only ledger ops produce;
compactc 0.31.1 agrees — `"pure": true, "proof": false`, no keys).
Recorded as a current limitation; the controller-owned backend
soundness gap (emit proving artifacts only for provable circuits)
was RESOLVED 2026-10-02 by Lane A (fail-closed at compile time:
`ir_source_ready=false` + stable blocker, compactc-parity package
partition; dossier `midnight-pure-circuit-fail-closed-2026-10-02/`).

- **Supported source shapes** (golden families):
  `disclosed_scalar_ledger_write`, `field_public_return`,
  `ledger_group_leaf_read`, `ledger_read_abi`, `map_insert_abi`,
  `map_insert_twice`, `map_data_insert`, `map_read_js`,
  `privacy_bulletin_board`, `pure_hash_commitment`, `scalar_public_return`,
  `vector_boundary`, `zkir_v3`, `zkir_serializer_vectors`.
  Stateful loop example (2026-11-14):
  `examples/midnight/r7_ledger_loop.cabol` (with
  `test/test_midnight_ledger_loop.ml`). R7 loop-temp families (2026-09-29):
  `r7_dyn_if_defer` (named deferral witness), `r7_dyn_until`,
  `r7_dyn_varying`, `r7_inspect_replacing`, `r7_inspect_tally`.
  Map transcript implementation remains incomplete; the named upstream
  membership-binding premise was disproved by the October MRE. DATA identity
  and map read-modify output promotion remain gated. Deferred: S5-undeclared
  `LENGTH OF` (DEFER-NAMED); S2 `__dynamic_*_condition_*` subshape
  (parenthesized-atom + IrSource retry-loop convergence — needs
  topological lowering, controller-owned follow-up).
- **Commands:** `cabol compile [--midnight-summary-json] FILE`
  (`COMPILER-TARGET MIDNIGHT-ZKIR-V1`); `cabol replay [--replay-json] PATH`
  (invalid-profile / proof-runner / direct-comparison artifacts).
- **Artifact names:** `contract.midnight-ir.json`,
  `contract.midnight-abi.json`, `contract.compact`,
  `contract.direct-zkir-plan.json`, `contract.direct-zkir-draft.json`,
  `contract.direct-zkir-wire-program.json`,
  `contract.direct-zkir-encoder-input.json`,
  `contract.direct-zkir-official-emitter.json`,
  `contract.direct-zkir-official-emitter.map.json`,
  `contract.direct-zkir-official-text.json`,
  `contract.direct-zkir-raw-preview.json`,
  `contract.direct-zkir-raw-encoder.json`,
  `contract.direct-zkir-raw-text.json`,
  `contract.direct-zkir-comparison.json`, `contract.proof-artifacts.json`,
  `contract.midnight-artifacts.json`. Lane X package emission adds
  `contract/index.js`, `compiler/contract-info.json`,
  `zkir/<circuit>.bzkir`, `keys/<circuit>.{prover,verifier}` (emitted per
  compile by the Lane X packager; key/zkir rows honestly absent when the
  lifecycle did not produce them).
- **Tool versions:** `@midnight-ntwrk/ledger-v8@8.0.3` (ref
  `ledger-8:b3551952593f44e82308ca4802bfb849453ea199`);
  `midnight-zkir@2.1.0`; serializer contract `midnight-zkir-ir-json-v2`
  (`midnight-zkir-2.1.0-ledger-8-b355195`); proof-tool contract
  `midnight-zkir-proof-artifact-compile-v1`; proof-runner contract
  `midnight-zkir-proof-runner-replay-v1` (`ledger-v8-8.0.3-zkir-2.1.0`);
  binaries `zkir` (serializer + proof tool) and `midnight-proof-runner`;
  IrSource format `serde-json-ir-source-v2-generic`; instruction set
  `ir-source-v2.1`. Audited tool instances (R12): zkir 2.1.0 binary sha256
  `ad0ab522…` (nix-built from pinned rev `b3551952…`); proof-runner adapter
  `cabol-midnight-proof-adapter@0.7.0` in-process Route A (binary sha256
  `4cca6d37…`, source + `Cargo.lock` committed at
  `src/midnight_audit/proof_adapter/`); `compactc@0.31.1` (language 0.23.0,
  ledger-8.0.2, runtime 0.16.0; managed reference fixtures); proof-server
  container `midnightntwrk/proof-server:8.0.3` digest-verified as
  provenance (arm64 `sha256:0ba5c3fe…`), not used at prove time.
- **Verification commands:** `dune build --build-dir=_build_midnight -j 1
  test/test_midnight.exe src/cabol.exe`;
  `_build_midnight/default/test/test_midnight.exe` (sequential OUnit; the
  lifecycle group needs ~1300s, no shorter timeout — positional group
  index: 22 at R5, 26 at R6, 27 at R7; matrix string tracks the current
  index, name-based reference is a follow-up); `bash
  scripts/test/midnight_unlowered_guard.sh`;
  `_build_midnight/default/src/cabol.exe replay
  test/golden/midnight/mzk_p_replay/<family>.json`;
  `make test-midnight-unlowered-guard`; `make test-midnight-cli-tokens`.
- **Known gaps (historical MZK matrix):** map transcript implementation and
  DATA identity remain incomplete. The earlier named membership-binding
  premise was disproved by the October MRE; do not treat it as an upstream
  blocker. See the current continuation above.
  S6 target-evolution buffer deferred (needs IR v3 / ledger evolution;
  MZK-Q CLI/LSP fully closed R8 + `aa838abc9`); the Compact/direct
  comparison gate stays advisory — the required-flip is controller-owned;
  ledger-v9 / ZKIR 2.2 retarget remains policy-frozen
  (observed-not-selected, `official_external_contract.ml:32-37`); MZK-P
  read-modify scenarios + shrink integration shipped R11 (`a3af3e423`,
  `4c0e3dd9a`) — the residual is the 6 identity payload families deferred
  as beyond the minimal contract (enumerated in `MIDNIGHT_NEXT.md` S6).

## Feature Status Legend

- **DONE** — Fully implemented and tested
- **PARTIAL** — Implemented but incomplete or simplified
- **STUB** — Placeholder that compiles but produces wrong results
- **MISSING** — Not implemented

## Parser & Frontend

| Feature | Status | Notes |
|---------|--------|-------|
| IDENTIFICATION DIVISION | DONE | Contract name, author, script purpose |
| ENVIRONMENT DIVISION | DONE | SELECT UTXO-REFERENCE, SCRIPT-HASH (parse only) |
| DATA DIVISION | DONE | WORKING-STORAGE section with level hierarchy |
| LINKAGE SECTION | DONE | Multiple 01-level records for Plutus parameters |
| PROCEDURE DIVISION | DONE | Paragraph-based structure |
| Level numbers 01–49 | DONE | Hierarchical data grouping |
| Level 77 | DONE | Independent items |
| Level 88 | DONE | Condition names |
| PIC clauses | DONE | Numeric (9, S9, V), alphanumeric (X, A), edit chars (Z, *, $, +, -, comma, period, /, B, 0, P) — edit chars are documentation-only at runtime (UPLC has no formatted output). |
| OCCURS | DONE | Fixed-size arrays with INDEXED BY |
| REDEFINES | DONE | Alternate interpretation of same storage |
| FIELD-INDEX | DONE | Explicit txInfo field position override (named or integer) |
| Blockchain types | DONE | PKH, PolicyId, Lovelace, Timestamp, TxHash, ScriptHash, etc. |
| COPY directive | DONE | Via preprocessor with -I search paths |
| REPLACE directive | DONE | Preprocessor text substitution |
| Error reporting | DONE | Location-aware with fuzzy keyword suggestions |

## Statements

| Statement | Status | Notes |
|-----------|--------|-------|
| MOVE | DONE | Simple and CORRESPONDING |
| MOVE CORRESPONDING | DONE | Group-to-group field transfer by matching leaf field names |
| ADD | DONE | TO form, ON SIZE ERROR / NOT ON SIZE ERROR / END-ADD |
| SUBTRACT | DONE | FROM form, ON SIZE ERROR / NOT ON SIZE ERROR / END-SUBTRACT |
| COMPUTE | DONE | Arithmetic expressions, ON SIZE ERROR / END-COMPUTE |
| IF / ELSE | DONE | Nested conditionals |
| EVALUATE / WHEN | DONE | Multi-way branching, WHEN OTHER, WHEN THRU ranges |
| PERFORM paragraph | DONE | Simple paragraph invocation |
| PERFORM VARYING | DONE | Static loop unrolling plus bounded public-runtime FROM / BY / UNTIL unrolling with active guards, deterministic data-constr CALL, fixed-width STRING, and fixed-byte INSPECT TALLYING/REPLACING body effects, and public runtime IF/EVALUATE/MATCHING body branches |
| PERFORM UNTIL | DONE | Static loop unrolling plus bounded public-runtime condition unrolling with active guards, deterministic data-constr CALL, fixed-width STRING, and fixed-byte INSPECT TALLYING/REPLACING body effects, and public runtime IF/EVALUATE/MATCHING body branches |
| PERFORM THRU | DONE | Execute range of paragraphs in declaration order |
| SEARCH (basic) | DONE | Sequential search through table |
| SEARCH ALL | DONE | Iterative list scan via fix combinator (linear — lists don't support random access) |
| SET | DONE | Variable assignment, index manipulation |
| STRING | DONE | Concatenation with DELIMITED BY |
| UNSTRING | DONE | Delimiter splitting via byte-level scan with SliceByteString |
| CALL literal | DONE | Maps to builtins: SHA256, Blake2b, get-current-time |
| CALL identifier | DONE | Compile-time dispatch via equalsByteString comparison chain |
| DISPLAY | DONE | Debug output |
| ACCEPT | DONE | Transaction acceptance (preferred idiom for validator success) |
| REJECT | DONE | Transaction rejection |
| GOBACK | DONE | Return to caller; supports RETURNING clause for explicit values |
| VALIDATE SIGNATURE | DONE | Bounded NullList/HeadList/EqualsData scan when txInfo.signatories is declared with `FIELD-INDEX SIGNATORIES OCCURS n TIMES`; recursive `PListContains` fallback otherwise; V3 txInfo field 8 |
| VALIDATE TIME | DONE | V3 POSIXTimeRange destructuring from txInfo field 7 |
| ASSERT | DONE | OUTPUT HAS VALUE/DATUM, OUTPUT MATCHES, MINTED VALUE |
| INSPECT (TALLYING) | DONE | Occurrence counting via recursive list traversal |
| INSPECT REPLACING | DONE | Byte-level replacement via fix combinator (ALL/FIRST/LEADING modes) |
| INSPECT ALL | DONE | Recursive occurrence counting via fix combinator with EqualsData |
| INSPECT ANY ASSET | DONE | Inspects txInfo.mint (V3 field 4) via recursive list scan |

## Environment Division

| Feature | Status | Notes |
|---------|--------|-------|
| SELECT UTXO-REFERENCE | DONE | Creates TxOutRef Data constant (Constr 0 [B hash, I index]); Blaster selected-UTxO helpers use the same decoded binary hash bytes. |
| SELECT SCRIPT-HASH | DONE | Binds the named identifier to `B hash_bytes` Data; comparable via PEqualsData against script hashes (GAP-M10) |
| LENGTH OF / LENGTH-OF | DONE | Arithmetic atom; lowers to PListLength on a list-valued identifier via `transform_v3_helpers.with_iter_list` (GAP-M11) |
| CALL "value-of-output-asset" | DONE | Indexed output Value lookup: N, policy, name → Integer amount. Literal `"" ""` uses the direct lovelace lookup; other assets use declared output `Value` map bounds when present and fall back to recursive map walkers otherwise; returns 0 on absent key or missing index (GAP-M12, AMM Stage-2). |
| CALL "value-of-input-asset" | DONE | Indexed resolved-input Value lookup: N, policy, name → Integer amount over `txInfo.inputs[N].resolved.value`. Literal `"" ""` uses the direct lovelace lookup; other assets use declared input `Value` map bounds when present and fall back to recursive map walkers otherwise; returns 0 on absent key or missing index. |
| ASSERT OUTPUT N AT SCRIPT-HASH | DONE | Verifies output's payment credential is a ScriptCredential hashing to the SELECT SCRIPT-HASH binding (GAP-M13, AMM Stage-2). |
| ASSERT OUTPUT N HAS-DATUM FROM record REPLACING ... | DONE | Expands record leaves, applies explicit replacements, builds the corresponding Constr inline, and compares against the output's inline datum (GAP-M14 follow-up, AMM Stage-2). Syntax decision recorded 2026-06-05: this is the settled datum-replacement spelling. Update 2026-06-14: bare `REPLACING FIELD` is accepted as shorthand for `REPLACING FIELD BY FIELD` across assertions and Blaster theorem datum-from predicates. |

## CPS Transformation

| Feature | Status | Notes |
|---------|--------|-------|
| Core transform | DONE | All DONE statements above transform correctly |
| Field position tracking | DONE | Via field_analysis.ml |
| REDEFINES support | DONE | Numeric extraction from PIC X |
| Location tracking | DONE | Via `add_locations_enhanced.ml`. `build_split_loc_map` returns (decl, use) maps so the source-map layer can prefer use-site positions over declarations (GAP-L10, 2026-05-17/18) |
| CPS well-formedness validator | DONE | `cps_validator.ml` runs between optimize and codegen. Catches free TVars (with the original CABOL identifier still in scope) AND free continuations (default-on as of 2026-05-19, after CondCompare / CondContains / CondIn / CondIdentifier / PERFORM VARYING transforms were closed under the cont-binding invariant). Codegen TPrimApp fallback removed — unbound conts now fail loudly. |
| Transform error handling | DONE | Descriptive error messages |
| Loop accumulator threading | DONE | Mutated vars threaded through fix combinator |
| Array element assignment | DONE | Static + dynamic index via ListUpdate / fix combinator (GAP-H9) |

## UPLC Code Generation

| Feature | Status | Notes |
|---------|--------|-------|
| Integer constants | DONE | Via Zarith |
| Boolean constants | DONE | Native UPLC Bool constants |
| String/ByteString constants | DONE | Including VByteString for raw bytes |
| Arithmetic builtins | DONE | AddInteger, SubtractInteger, MultiplyInteger, DivideInteger, ModInteger |
| Comparison builtins | DONE | EqualsInteger, LessThanInteger, LessThanEqualsInteger |
| PNeq / PGt / PGte | DONE | Removed from primop type — desugared in CPS transform |
| String builtins | DONE | AppendByteString, LengthOfByteString, EqualsByteString |
| List builtins | DONE | HeadList, TailList, NullList, MkCons, MkNilData |
| Data builtins | DONE | ConstrData, UnConstrData, FstPair, SndPair, ListData, IData, BData |
| Crypto builtins | DONE | Sha2_256, Blake2b_256, VerifyEd25519Signature |
| IfThenElse | DONE | Force/Delay pattern |
| Lambda / Apply | DONE | — |
| Let bindings | DONE | — |
| Continuations | DONE | Compiled as lambda + apply |
| Record field access | DONE | Via HeadList/TailList chains |
| Linkage data access | DONE | Via UnConstrData + SndPair + positional access |
| List operations | DONE | Contains, Length, Nth — special-cased in generate_term |
| V3 ScriptContext destructuring | DONE | Single-param validator with positional role fallback |
| Spending validator preamble | DONE | Extracts datum, redeemer, txInfo from V3 ScriptContext |
| Minting policy preamble | DONE | Extracts CurrencySymbol from V3 ScriptInfo |

## Optimization

| Feature | Status | Notes |
|---------|--------|-------|
| CPS dead code elimination | DONE | O1+ |
| CPS constant folding | DONE | O1+ |
| CPS field access optimization | DONE | O2 |
| CPS array access optimization | DONE | O2 |
| UPLC Force-Delay reduction | DONE | O1+ |
| UPLC beta reduction | DONE | O2 |
| UPLC unused binding removal | DONE | O2 |
| Default level | DONE | O3 in all five compilers since 2026-10-17 (ruling 6); fee on the locked vesting fixture -18.6% to -23.8%, verdicts unchanged |
| CPS shrink soundness at O3 | DONE | four capture/scope defects fixed 2026-10-17; `test/cps/test_shrink_differential.ml` compares shrink on/off over generated terms |

## Source Maps

| Feature | Status | Notes |
|---------|--------|-------|
| V3 format generation | DONE | VLQ encoded |
| Span tracking | DONE | Via span_final_complete.ml |
| Position tracking | DONE | Line/column for UPLC output |
| Golden tests | DONE | 43 test cases with reference maps |
| Coverage at O3 | PARTIAL | At the default O3 a map keeps about half its names (locked fixtures: CABOL 120, AdaBasic 108, Karda 104, PasCard 108, CardaLog 119; pinned by `test/family/test_o3_sourcemap_coverage.ml`); `-O1` gives full maps (ruling 25) |
| Use-site precision | DONE | Procedure-level identifier uses resolve to use-site (GAP-L10, 2026-05-17). V3-preamble-only LINKAGE bindings now attribute to the entry paragraph (2026-05-18 follow-up). |

## Tooling

| Tool | Status | Notes |
|------|--------|-------|
| LSP server | DONE | Diagnostics, folding, hover, symbols |
| VSCode extension | DONE | Syntax highlighting, LSP integration |
| Source map visualizer | DONE | Single consolidated variant |
| Watch mode | DONE | `cabol watch` via find + entr for auto-recompilation |
| `cabol run` | DONE | Compile + evaluate via pluc with `--` arg forwarding |
| `cabol batch` | DONE | Batch compilation; exits 1 when any file fails (2026-08-21, S7) |
| `cabol cip171` | DONE | Emits CIP-0171 source-verification manifest JSON for uplx metadata encoding |
| Type checker | DONE | PIC-type classification, MOVE/arithmetic type warnings |
| Makefile | DONE | Self-documenting with build/test/dev targets |
| Cost harness | DONE | `scripts/cost/` measure, fee score, verdict guard (matrix/compare/equal/expect, unchecked profile); `loop.py` run/judge/status for cost experiments (USAGE.md) |

## Test Coverage

Corpus file counts refreshed 2026-08-22 (filesystem count, no build needed);
test-case rows are from their last measured run (not re-run this session).

| Category | Count | Type |
|----------|-------|------|
| Contract samples | 355 | .cabol source files in test/contracts/ (all compile) |
| Golden UPLC | 114 | Reference output files in test/golden/ |
| Golden source maps | 390 files | Per-contract reference .uplc.map trees in test/golden/sourcemaps/ |
| Example contracts | 93 | examples/*/*.cabol — all compile |
| Integration tests | 3 | Compilation pipeline tests |
| Roundtrip tests | 27 | Parse → pretty-print → reparse |
| pluc integration tests | 49 | End-to-end UPLC evaluation via pluc (ASSERTs, AMM Stage-1/2 swap math, multi-asset value lookup, script-hash address check) |
| O3 correctness tests | 49 | Optimized contracts accept/reject parity (includes overflow-safe fold check) |
| CIP-57 blueprint tests | 53 | Blueprint generation + CBOR round-trip per contract |
| CIP-0171 manifest test | 1 | Manifest JSON validation + optional uplx encode/inspect compatibility |
| Cross-language equivalence | 15 | CABOL-vs-Aiken via QCheck + `aiken uplc eval` (non-blocking in CI), including targeted vesting, multisig, and NFT minting accept/reject regimes |
| Property-based tests | 5 | QCheck over the corpus: determinism, optimized-compilation determinism (O1/O2/O3), totality |
| Cost-profile baseline | 28 | bench/baseline.txt scenarios |
| LSP tests | 22 | 12 build-only smoke + 10 OUnit2 assertion-based regression suites |
| Unit tests | 55 | OUnit2 test cases across modules |
| Family FE suites | see LANGUAGE-READINESS | test/{kernel,backend,pascard,adabasic,karda,cardalog,family}; counts and readiness in `lode/language-family/LANGUAGE-READINESS.md` |
