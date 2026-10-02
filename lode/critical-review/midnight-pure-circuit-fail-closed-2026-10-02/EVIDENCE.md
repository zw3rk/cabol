# EVIDENCE — Midnight pure-circuit fail-closed (Lane A)

Dossier: `lode/critical-review/midnight-pure-circuit-fail-closed-2026-10-02/`
WO: `WORK-ORDER.md` (this directory). Implementor: mus. Controller: kimi.
No commits (controller commits). Load discipline: `dune -j 1`, `OUNIT_RUNNER=sequential`.

## 1. Defect (recap, WO §Defect + GAPS HIGH 2026-10-02)

For a circuit with no ledger interactions the direct backend emitted
exec-ready `provableCircuits={...}`, IrSource Ready status, and keygen-able
text IR — provability claims the platform denies. Proven on preprod
(`midnight-onchain-r7-native-2026-10-02`, controller-verified):
`SucceedEntirely` deploy, first call `/check` 400
`Public transcript input mismatch expected=None computed=Some(..)`.

## 2. Mission 1 — classification predicate (cited)

### 2.1 Upstream mechanism

- `zkir/src/ir_vm.rs:425-449` (`I::PiSkip`): every public-input
  consumption cross-checks `preimage.public_transcript_inputs[idx]`
  against the computed input; mismatch → bail
  `Public transcript input mismatch for input {idx}; ...`.
  (Vendored upstream: `implementer/midnight-r4/upstream/ledger/`.)
- `ledger/src/construct.rs:527-541`: the public transcript ops vector is
  collected **only** from `guaranteed_public_transcript` +
  `fallible_public_transcript` programs — i.e. transcript entries arise
  only from ledger transcript ops. A circuit with no ledger interactions
  has an empty transcript, so the PiSkip cross-check can never match.

### 2.2 Transcript-producing operations (our emitter)

`src/midnight/direct_zkir_emit.ml`:

- `type transcript_query = Q_read | Q_write | Q_witness` (~12100):
  `collect_transcript_queries` pulls `Q_read`/`Q_write` from ledger
  roles/cells and `Q_witness` from `witness_callback_return_wire_ids`
  (host-call instructions).
- `official_ir_source_candidate_json` (~12631): `uses_ledger_wires`
  (`ledger_read_wire_ids`/`ledger_write_wire_ids` non-empty),
  `uses_witness_inputs` (witness-callback returns), exotic inputs
  (data_constr/map evidence), and `transcript_binding`.

**Predicate (transcript-grounded):** a circuit is *platform-unprovable*
iff it has **no ledger wires** (`not uses_ledger_wires`). No ledger
wires ⇒ no public-transcript ops (construct.rs) ⇒ the PiSkip check
(ir_vm.rs) cannot pass ⇒ unprovable. Witness callbacks without ledger
wires are likewise unprovable (no transcript ops); compactc agrees
(`proof:false`, §2.3).

**Purity:** `pure` iff no transcript-producing operations of any kind
(no ledger wires AND no witness-callback returns). This mirrors
compactc's `pure` flag exactly (table §2.3).

**Pre-existing roots re-used (not reinvented):**

- IR level: `Compact_gen.circuit_is_pure` (ledger/witness refs,
  `MapInsert`/`HostCall` impure) already drives
  `export pure circuit` emission; `Backend.proof_circuits`
  (ledger-referencing circuits) + `proof_io_of_body` witness callbacks
  drive the manifest's three-way `proofSurface`
  (`provable-zkir`/`impure-witness-runtime`/`pure-runtime`,
  `Backend.proof_plan_circuit_json`, `Direct_zkir_boundary.proof_surface`).
- The Lane A emit flip keys on the transcript-level signal
  (`uses_ledger_wires`, closest to the transcript authority); the
  package flags join on the IR-level `proofSurface` root. Their
  agreement is pinned per-family on both sides, not in one battery
  test: ledger families pin `CandidateReady: true` + `proof:true`
  goldens (§5 M4a), pure families pin `CandidateReady: false` + the
  purity blocker + `proof:false` goldens (§4–§5). Both roots are
  ledger-keyed (`Backend.proof_circuits` = ledger-referencing
  circuits; the flip = `not uses_ledger_wires`), so they agree by
  construction on the pure/ledger split; witness-only circuits land
  `proof:false` + purity-blocked on both sides.

### 2.3 compactc 0.31.1 parity authority (probed this lane)

`build/midnight-tools/compact-0.31.1/compactc`, inputs+outputs preserved
in `probes/` (this dossier) and committed managed references:

| class | `pure` | `proof` | keys/zkir | provableCircuits |
|---|---|---|---|---|
| closed, no args (`closed`) | true | false | none | excluded |
| private args, no ledger (`privarg`, pure_hash shape) | true | false | none | excluded |
| witness callback, no ledger (`witonly`) | false | false | none | excluded |
| ledger ops (bulletin managed-reference) | false | true | emitted | included |

Package partition parity (`contract/index.js`): `circuits` stays total;
`impureCircuits` excludes pure; `provableCircuits` includes only
`proof:true`; `pureCircuits` exports the pure fns. Verified byte-level
against compactc output (`probes/`, `witonly-out`, and the committed
`test/golden/midnight/pure_hash_commitment/managed-reference-compact-0.31.1/`).

Note: `probes/witstate.compact` records a negative probe — Compact has
no `witness` argument syntax (parse error); private-argument state is
covered by `privarg` instead.

## 3. Mission 2 — parity shape (implementation)

### 3.1 IrSource Ready flip (`direct_zkir_emit.ml`)

In `official_ir_source_candidate_json`'s success branch: when
`not uses_ledger_wires`, `ir_source_ready=false` with blocker

    official-irsource-pure-circuit-platform-unprovable

while `ir_source_json`/`ir_source_text`/`ir_source_map`/paths/counts are
kept. Text IR stays emittable (WO item 3); only the Ready *claim* flips.
Candidate *files* are withheld via the pre-existing ready gate
(`official_ir_source_candidate_file_rows` requires Ready) — the same
rule that already governs structurally-blocked circuits, and compactc
parity (no zkir for pure). No new gating logic.

**Blocker-string deviation (controller review):** the WO proposed
`midnight-pure-circuit-platform-unprovable`. The repo's MZK-N emitter
blocker guard enforces a stable-token namespace (`official-irsource-`,
`official-wire-`, …); admitting a second namespace would weaken that
guard (WO Mission 3 forbids weakening). The blocker therefore uses
`official-irsource-pure-circuit-platform-unprovable`. One-line revert
if the controller insists on the proposed string.

### 3.2 Package partition (`midnight_js_package.ml`/`.mli`, `backend.ml`)

- `circuit_files` gains `pure`/`proof` (compactc names/semantics).
- `backend.ml` package join derives them from the manifest's
  `proofSurface` root (`Direct_zkir_boundary.proof_surface` over
  IR circuits; unknown names fail closed to
  neither-pure-nor-provable).
- `assemble_index_js` bakes `__cabolCircuitFlags = {pure:[...],
  provable:[...]}`; the template partitions `impureCircuits`,
  `provableCircuits`, and the `pureCircuits` export (witness-free fns —
  pure circuits never touch witnesses). External `loadExecIr(ir)`
  callers (R7 node harness, stale `build/` bytes) default safely.
- `compiler/contract-info.json` circuit rows gain `"pure"`/`"proof"`.

### 3.3 Fail-closed chain (no new machinery)

Serializer candidate-input validation already requires
`officialIrSourceJsonCandidateReady`; purity-blocked circuits fail it
with `candidate-input-irsource-not-ready:<circuit>` (plus the
mechanical digest-mismatch code shared with all not-ready rows) →
promotion blocked → proof tool not invoked → runner blocked →
`official_direct_success=false` → gate diagnostic error. Pure circuits
with key-producing tools therefore fail closed through existing gates.

## 4. Mission 3 — audit + re-pins

### 4.1 `test_midnight_official_direct_external_proof_tool_lifecycle` (test 36)

- **Matrix flip (101 pure spans):** every `compile_with_scripts` span
  with a pure program (pure_* / DEFAULT pure_hash_commitment / program /
  branch/evaluate / pure_*_ir) re-pinned to the blocked shape:
  `blocked-before-proof-artifacts` statuses,
  `replayInputValidationStatus: not-run`, `proofGenerationInvoked /
  verificationInvoked: false`, `proofRunnerSuccessTrusted: false`,
  omitted proof/verification outputs, withheld bzkir/prover/verifier
  files, `blocked-before-runner-invocation` outcomes. Scripted in three
  passes (`/tmp/lanea_matrix.py`, `/tmp/lanea_pass3.py`; rerun-safe,
  label rules keep every flipped pin's label honest); residuals fixed
  by hand against blocked-manifest fixtures.
- **Ledger switches (stage-subject scenarios keep running):** scenarios
  whose subject is a lifecycle/runner stage — not purity — moved to
  `disclosed_ledger_field_program` (+ disclosed replay input) with
  runner scripts re-emitting the `set_field` + `current_field=42`
  ledger shape: success, unpinned/invalid-pin/command-pin/pin-loops,
  invocation_failure, contract_reject, verifier_reject,
  output-validation helper + 16 agnostic callers, success_alias,
  legacy_verified_flag, deleted_replay_input, runner_not_configured,
  runner_version_failure, proof-tool version_failure/missing_output.
  Pins preserved (circuit renames only).
- **Malformed-input helper refactor:** the 19-caller
  `assert_replay_input_validation_failure` helper now pins the uniform
  blocked shape (`not-run`, `artifact` phase,
  `official-proof-runner-proof-artifacts-not-ready`); callers keep
  distinct malformed inputs as fail-closed robustness coverage.
  Ledger malformed helpers (read_only/bytes/duplicate_group_leaf)
  untouched — runner-stage validation still covered there.
- **Unit helper + return-output pins:** row-candidate redirect for
  withheld files (§4.2 pattern); `structuredReturnOutputRequired`,
  `payloadShape*`, circuit-match pins flipped to omit.

### 4.2 Emit/lifecycle boundary tests

- **Map/sidecar withhold mirrors (15 sites):**
  `official_ir_source_candidate_(map_)files` now `[]` for pure
  circuits (tests 59/71/72/73/78/79/81/82/87/90/195/197/218/220/221
  regions); content pins removed with the files they pinned.
- **Opcode-absence redirects (220 reject, 221 display):** lowering
  claims (`wire.reject`/`wire.display` absent) moved from the withheld
  file content to the embedded row candidate/map (same values the
  files print from); row metadata still names source opcodes.
- **Test 41 (pure public circuit):** `CandidateEmitted: false`,
  sidecars withheld, ~20 lowering content pins redirected to the row
  candidate/map.
- **Test 39 (serializer preflight):** unit candidate joins the commit
  candidate in `candidate-inputs-invalid` refusal (+ stable
  `candidate-input-irsource-not-ready:run`).
- **Test 34 (serializer contract):** whole test moved to the disclosed
  ledger write (subject is the tool contract; all three sections pass
  unchanged); new pure fail-closed tail pins
  `configured-not-invoked-artifact-generation-disabled` +
  `candidate-inputs-invalid` + never-invoked flags.

### 4.3 Coverage moves (no weakening)

- **ReturnValue defect matrix:** the 5 returnValue-defect integration
  callers (missing/malformed/ambiguous/ref/overwide) are unreachable
  post-flip — pure circuits never reach output validation and no
  ledger circuit has return outputs. Integration callers deleted;
  the 5 stable codes (+ ambiguous/ref metadata fragments) re-pinned
  at unit level in new
  `test_midnight_proof_output_validates_return_value_defects`
  (hand-built bytes boundary, same payloads). The 16 agnostic callers
  (proof-output + verification-output shape defects: invalid-json,
  not-object, circuit-missing/mismatch, flag/shape defects,
  missing/empty outputs) moved to the ledger program unchanged.
- **Goldens:** pure_hash_commitment + privacy_bulletin_board package
  contract-info/index.js re-blessed to the partition (pure/proof
  flags); bzkir goldens kept as encoder pins (row-sourced).

### 4.4 Property harness (`test_generated_properties.ml`, `generated_model.ml`)

- **12 pure-model renderer re-pins:** uint64 guarded arithmetic,
  fixed-byte length/slice/index, string concat, runtime
  STRING/UNSTRING (×2 each), INSPECT REPLACING/TALLYING, and the
  direct-public-return branch — `CandidateReady` true→false + added
  purity-blocker pin each. IR-content pins (opcodes/counts) untouched;
  `"status": "official-text-candidate-ready"` unchanged (text-level).
- **Replay-schema scenarios** (89 pure-blocked + 12 switched + ledger kept):
  - New `scenario_pure_blocked` predicate (Static_readiness +
    88 pure: Verified_success, Overwide, all pure-model Verified +
    malformed scenarios; witness-hash-disclosure is LEDGER-touching
    and excluded — verified empirically). Guard arms in
    `scenario_expectation` (blocked-before-proof-artifacts /
    artifact / official-proof-runner-proof-artifacts-not-ready /
    blocked-before-runner-invocation), official/trusted/gate/promotion
    (false/false/not-successful), validation status (not-run),
    top-level/section shapes (None), missing digests (3-field
    with-input variant; Static_readiness keeps its 5-field no-input
    variant), diagnostics (artifact-phase not-ready pair).
  - Row asserts + proof-output-validation block gated to skip pure
    scenarios (blocked artifacts echo no input rows —
    `replayInputValidation: null`, probed); versionProbe pins gated
    on blocked status (planned-not-executed); digestBinding.status
    `blocked-before-trusted-proof-artifacts` pinned for blocked.
  - 12 runner-stage scenarios SWITCHED to the disclosed ledger write
    (Successful_replay, 8 runner/output defects, 3 Replay_*): new
    `successful-replay` + `verified-success` model scenarios (fresh
    IDs, passing_value=7), program/contract/circuit maps split,
    8 mock scripts rewritten (set_value + current_value=7
    ledgerWrites, test-36 pattern), missing-section fixed input
    re-pointed. Keeps every defect-code/untrusted-success assert live
    (re-pinning them would have made those asserts unreachable).
  - Scenario indices (`scenario_for_iteration`) UNCHANGED — Lane B's
    iter-72 frame intact.
- **Production validator** (`src/midnight/replay_file.ml{,i}`,
  consumed by `cabol replay` + replay-file property): symmetric
  update — new `proof_runner_pure_blocked` constructor (88 pure
  entries converted), 12 switched contracts, static-readiness
  blocked + 5-field missing, `proof_runner_output_failure` takes an
  explicit contract.
- Purity-blocker string pinned literally in 12 renderer asserts +
  row-level candidate pins; replay artifacts carry the blocked shape
  (blocker itself lives in manifest/proof-index/official-text).

## 5. Mission 4 — negative controls

- **M4a (ledger-op circuits unaffected):** 11
  `officialIrSourceJsonCandidateReady: true` pins across ledger spans
  (disclosed field/write/bytes, witness hash, group disclosure,
  read_only/bytes/group-leaf) + `provableZkirCircuits`
  (e.g. `[set_counter]`) in the disclosed_scalar_ledger_write ABI
  golden + full verified/untrusted lifecycle success on ledger
  programs (test 36 green). No ledger pin weakened.
- **M4b (managed delegation):** new
  `test_midnight_managed_route_pure_circuit_compactc_parity` —
  managed-route compile of pure_hash_commitment carries
  `pure:true/proof:false` + unavailable zkir + untrusted compile,
  agreeing field-for-field with compactc 0.31.1's own reference
  output
  (`test/golden/midnight/pure_hash_commitment/managed-reference-compact-0.31.1/compiler/contract-info.json`).
  Test-only; no src change.

## 6. Decisions log

1. Ready flip keyed on transcript-level `uses_ledger_wires` (not IR
   refs) — closest to the transcript authority; cross-checked vs IR.
2. Blocker string renamed to the `official-irsource-` namespace (§3.1).
3. Candidate files withheld for purity-blocked circuits via the
   pre-existing ready gate (uniform with structurally-blocked; compactc
   parity). NOT a WO STOP case: the Ready claim is fixed by the flag,
   and LANE-6/official-emitter consumers (official text) are untouched.
4. Serializer/promotion/proof/runner: no new logic — existing gates
   already fail closed (§3.3).
5. MZK-J-01 + fake-serializer-lifecycle fixtures moved from
   pure_hash_commitment to a minimal disclosed ledger write (their
   subjects need fully-successful tools compiles; pins preserved).
6. bzkir goldens kept as encoder byte-correctness pins (sourced from
   row-embedded candidate JSON for refused circuits); ready-set pins
   flipped.
7. Stage-subject scenarios (pins, tools, rejects, validation defects,
   alias/legacy/deleted-input) moved to the disclosed ledger write
   rather than re-pinned to blocked — preserves runner-stage coverage
   1:1 (ledger flow ≡ pre-flip pure flow, verified: test 34 passes
   with zero pin changes after the switch).
8. ReturnValue-defect integration deleted + unit-pinned (§4.3):
   unreachable post-flip on both routes; codes preserved exactly.
9. Pure malformed-input helper refactored to the uniform blocked
   shape (19 callers = fail-closed robustness coverage); ledger
   malformed helpers keep runner-stage validation coverage.
10. Withheld-file content pins redirected to embedded row values
    (candidate/map JSON), never dropped — lowering claims preserved.
11. Property replay-schema: 89 pure scenarios re-pinned via a
    `scenario_pure_blocked` guard (uniform blocked shape); 12
    runner-stage scenarios SWITCHED to the disclosed ledger write
    (re-pinning them would have left defect-code/untrusted-success
    asserts unreachable = deleted checks). Model +2 scenarios, 8
    mock scripts rewritten (test-36 pattern), production
    `replay_file.ml` validator updated symmetrically. Scenario
    indices unchanged (Lane B safety).
12. Witness-hash-disclosure is NOT pure (discloses to ledger —
    initially misclassified, corrected empirically); map-insert is
    ledger-touching (success-verified, untouched). Ledger-vector
    (Lane B iter-72) carries pre-existing structural blockers, no
    purity blocker — Lane B's subject, not Lane A fallout.

## 7. Verification

- `dune build -j 1`: clean.
- Midnight OUnit suite (`OUNIT_RUNNER=sequential dune exec -j 1
  test/test_midnight.exe`, clean run, no concurrent load):
  **759 tests, OK, exit 0** (955.93s). A prior full run showed one
  `duplicate-group-leaf bare_compact` failure that did not reproduce
  in isolation (rerun green) and is absent from this clean run —
  recorded as load/flake, not a Lane A signal; the final-tree reruns
  below re-confirm the touched areas. A second full run (suite4) on
  the truly-final tree (incl. `replay_file.ml` changes): **759
  tests, OK, exit 0** (1255.16s).
- Final-tree reruns after removing the temporary `LANEA_MATRIX_DUMP`
  block (env-gated, default-off; deletion is semantics-preserving):
  test 36 (matrix, 474.96s), test 612 (M4b), MZK-N emitter blocker
  guard — all exit 0, 1 run / 758 skipped each.
- Property harness (all green on the final tree; the dump revert
  touched only `run_midnight_replay_schema_iteration`, so the
  direct-comparison/invalid legs need no rerun — they never execute
  that function; the replay-schema legs below were rerun
  post-revert):
  - `test_compiler_properties`: 5 tests OK.
  - fast profile (`--count 24 --property all`): exit 0, 60 oks.
  - midnight proof-runner trio: schema@59 exit 0 (60 oks),
    replay-file 120/120 exact, `cabol replay` 120/120 valid.
  - midnight direct-comparison trio: schema@9, replay-file, `cabol
    replay` 18/18 valid — all exit 0.
  - midnight invalid trio: schema@56, replay-file (122),
    `cabol replay` 122/122 valid — all exit 0.
  - Iter-72 (long profile, `--count 118`) belongs to Lane B; Lane A
    gates on fast + midnight@59. Courtesy check: seed 76 (= iter-72's
    scenario, Verified_ledger_vector_success) fails at compile with
    hasErrors — PROVEN pre-existing and unrelated to the flip: the
    program carries structural blockers
    (`type-unsupported`, `vector-return-length-missing`,
    `wire-memory-unbound`) and NO purity blocker, so the flip never
    fired for it (probe `lanea_probe`, since deleted). Lane B's
    subject stands.

## 8. Docs

- `lode/GAPS.md`: HIGH entry → RESOLVED (commit placeholder for the
  controller).
- `lode/CURRENT-LIMITATIONS.md` §9: platform truth kept; backend note
  + Summary now record the compile-time fail-closed.
- `lode/STATE.md`: R7 Ready paragraph superseded (stateless families
  now `ir_source_ready=false` + blocker); gap sentence → resolved.
- No user-facing doc ever claimed STAGE-SUBJECT/returnValue
  provability for pure circuits (repo-wide grep: only this dossier
  mentions stage-subject), so no further scoping edits were needed.
