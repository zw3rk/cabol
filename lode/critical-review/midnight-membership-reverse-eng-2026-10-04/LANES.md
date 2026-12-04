# LANES — implementation map for WO-MAP-EMISSION (E1–E6)

**Produced by:** Lane M-S (scoping, read-only), 2026-10-04. Every anchor below
was read in this session from the working tree at
`integration/corpus-idiomatic-translation-20260917` (HEAD `a53071d2f`).
Normative conventions: `ANALYSIS.md` §2.1–2.3 of this dossier (op programs,
field_repr opcode table, IR wiring). Upstream line refs in the dossier
(`ops.rs`, `construct.rs`, `proofs.rs`) were not re-read here — they are M2
capture products, cited as such.

Reader's note on module names (matters for Lane M1): the exec-IR cells
builder is **`src/midnight/exec_ir_emit.ml`** — a separate module from
`src/midnight/direct_zkir_emit.ml`. The WO's E1 text names `direct_zkir_emit.ml`;
the cells/descriptor/statement-mapper work (parse_compact_type, MapInsert
mapping) lives in `exec_ir_emit.ml`. Both files need changes, for different
E-items.

---

## E1 — map-typed exec cells (`src/midnight/exec_ir_emit.ml`)

### Current state (verified)

- **`parse_compact_type`** — `src/midnight/exec_ir_emit.ml:276-304`. Handles
  exactly `Boolean`, `Field`, `Uint<N>` (bits>0, mod 8 = 0), `Bytes<N>`.
  No `Map<K,V>` arm → returns `None`.
- **Error site** — `intern_descriptor` `src/midnight/exec_ir_emit.ml:347-369`;
  the `None` from parse falls to `error ("unknown-compact-type", compact)` at
  **:352**. This is the code in the shipped golden.
- **Golden pinning the failure** —
  `test/golden/midnight/map_insert_abi/contract.midnight-exec.json.golden`:
  top-level `status: "partial"`, `circuits[0]` (`update_balance`)
  `status: "unavailable"`, `unavailable = {"reason":
  "exec-ir-cells-unavailable", "detail": "unknown-compact-type:
  Map<Bytes<32>, Uint<64>>"}`, `notes[0]` = the same code (verified by
  loading the JSON with python3 this session).
- **Descriptor record + JSON** — `descriptor` record `:264-272`
  (`desc_id/desc_kind/desc_bits/desc_max/desc_length/desc_compact/
  desc_synthetic`); `descriptor_json` `:306-336` emits `id, kind,
  compactType, bits?, max?, length?, synthetic?+note`.
- **Cells construction** — `to_yojson_from_wire_program`
  `:1533-1687`: ledger declarations filtered `:1549-1551`, per-decl
  `intern_descriptor` `:1558` (fails for maps), `resolve_initial` `:1562`,
  cell record built `:1566-1576`; the `cells_result` error path marks every
  circuit `exec-ir-cells-unavailable` `:1580-1614`. Cell JSON `:443-451`.
  One cell per ledger declaration, indexed over the ledger-only list
  (`List.mai` at `:1578`) — this already matches compactc's one-array-slot-
  per-ledger-field layout (op-tables.md: all state starts
  `newArray().arrayPush(newNull())`, one seed block per field).
- **Initial values** — `zero_value_for_type` `:401-407` and `resolve_initial`
  `:415-441` have no map arm. Per ANALYSIS §2.1 (constructor init row), a map
  field's initial is the constructor op triple (`Push fieldIdx cell / Push
  newMap / Ins`), not a scalar zero — the cell/step model needs a map-initial
  representation, or the JS constructor special-cases map cells.
- **Statement mapper** — `emit_stmts` `:1136-1243`. `MapInsert _ -> error
  ("exec-ir-map-unmapped", ctx.circuit_name)` at **:1243** (`Display _` at
  :1242). `emit_op_step` `:1007-1133` handles op kinds
  `assign/reject/host-call/return/return-unit` only.
- **Row consumption** — `expect_row` `:989-994` walks op rows taken from
  `assoc_list "operationProgram" wire_circuit_json` (`:1339`), re-ordered by
  `operationInstructionOrder` (`:1341`, `:1397-1401`); row shape from
  `op_row_of_json` `:140-167` (reads `sourceInstruction.operationKind` etc.).

### What Lane M1 changes

1. `parse_compact_type` (:276-304): recursive `Map<K,V>` arm producing a map
   descriptor (kind `"map"`, key/value sub-descriptors interned through the
   same table). Key/value compact types already exist:
   `Backend.compact_type_of_map_type` `src/midnight/backend.ml:572-575`
   (`MapBytestring→"Bytes<32>"`, `MapInteger→"Uint<64>"`,
   `MapData→"Field"`); the wire type string is `Map<K,V>` (see
   `map_type_parts` `src/midnight/direct_zkir_emit.ml:2426-2442`).
2. `descriptor_json` (:306-336): map descriptor JSON with key/value type
   refs — mirror compactc's contract-info ledger entry `storage: "Map"` +
   `key`/`value` object fields (`SCRATCH/.../analysis/info-diff.md` :43-108;
   CABOL's ABI analogue `map_boundary_json` `backend.ml:592-597` and
   `declaration_abi_json` mapOf/mapBoundary `backend.ml:14895-14924` already
   carry key/value boundaries).
3. Cells (:1549-1578): map ledger declarations get a cell (array slot) whose
   initial is the empty-map constructor op (per op-tables.md "Map field"
   init), not a scalar zero; `zero_value_for_type`/`resolve_initial` need a
   map case or the cell carries a `mapInitial` marker consumed by the JS
   constructor (`midnight_js_package.ml:591-616`, see E2).
4. `emit_stmts`/`emit_op_step` (:1136-1243, :1007-1133): map the
   `map-insert` op row kind (the plan already emits it — see row vocabulary
   below) to a `query-map-insert`-class step carrying map cell, key wire,
   value wire, and the mapWrite metadata fields the draft row provides
   (`direct_zkir_draft.ml:759-777`). Reads/member need expression-level
   support (below).

---

## Wire-row vocabulary (rows consumed by `exec_ir_emit.ml` and their producer)

Producer chain (all verified): `Midnight_ir.t` →
**`Direct_zkir_plan.to_yojson`** (builds `operationTable`/`expressionTable`
with `op`/`kind` discriminators) → **`Direct_zkir_draft.to_yojson`**
(`Direct_zkir_wire_program.ml:499` calls it; draft flattens to instructions
with `opcode` + `operationKind`/`expressionKind`, `direct_zkir_draft.ml:694-799`)
→ **`Direct_zkir_wire_program.to_yojson`** (`:496-546`; wraps into
`expressionProgram`/`operationProgram` sections, `:319-400`) → consumed by
`Exec_ir_emit.to_yojson` (`exec_ir_emit.ml:1690`) and by
`Direct_zkir_emit`'s typed model.

| row kind (plan `op` / expr `kind`) | producer site | draft opcode | wire opcode | consumed by `exec_ir_emit.ml`? |
|---|---|---|---|---|
| op `assign` | `direct_zkir_plan.ml:3327` | `draft.assign-expression` (`direct_zkir_draft.ml:68`) | `wire.assign` | ✅ `emit_op_step` :1009 |
| op `if` | `direct_zkir_plan.ml:3351` | `draft.branch` (:69) | `wire.branch` | ✅ `emit_stmts` :1156-1184 |
| op `return` | `direct_zkir_plan.ml:3377` | `draft.return-expression` (:70) | `wire.return` | ✅ :1110 |
| op `return-unit` | `direct_zkir_plan.ml:3390` | `draft.return-unit` (:71) | `wire.return-unit` | ✅ :1130 (ExitCircuit at :1236) |
| op `map-insert` | `direct_zkir_plan.ml:3418` (fields :3419-3442) | `draft.map-insert` (:72) | `wire.map-insert` | ❌ `exec-ir-map-unmapped` :1243 |
| op `host-call` | `direct_zkir_plan.ml:3459` | `draft.host-call` (:73) | `wire.host-call` | ✅ :1063 |
| op `display` | `direct_zkir_plan.ml:3482` | `draft.display` (:74) | `wire.display` | ❌ `exec-ir-display-unmapped` :1242 |
| op `reject` | `direct_zkir_plan.ml:3494` | `draft.reject` (:75) | `wire.reject` | ✅ :1049 |
| expr `reference` | plan :2382-2400 | `draft.expr.reference` (:151) | `wire.expr.reference` | ✅ :505 |
| expr `persistent-hash` | plan :2361 | :152 | :65 | ✅ :749 |
| expr `map-lookup` | plan :2402-2421 (classifier :1934-1936) | `draft.expr.map-lookup` (:153) | `wire.expr.map-lookup` | ❌ no arm in `emit_eval_row` :504-787 |
| expr `length-property` | plan :2436-2452 | :154 | :68 | ❌ |
| expr `includes-call` | plan :2472-2491 | :155 | :69 | ❌ |
| expr `index-access` | plan (draft :156) | :156 | :70 | ❌ |
| expr `function-call` / `data-constr-call` | plan :2500-2514 | :157-158 | :71-72 | ❌ |
| expr `unary-op`/`conditional`/`slice`/`bytes-concat`/`binary-op`/literals | plan :2515+ | :159-167 | :73-81 | ✅ :543-748 |

**Missing row kinds for map read/member/insert ops:**
- `map-insert` op row exists end-to-end (plan→draft→wire) but has no
  exec-IR step mapping (E1 item 4).
- `map-lookup` expression row exists end-to-end but has no `emit_eval_row`
  arm — a map read needs a `query-map-read` step carrying the key (as a
  disclosed value for the `Idx` path, ANALYSIS §2.1 C1 row).
- **Member check has no row kind at all**: the IR statement vocabulary
  (`Midnight_ir.stmt`, `midnight_ir.ml:131-174`) has `MapInsert` but no
  Member/membership statement, and `includes-call` (plan :2472-2491) is
  vector-shaped, not map-shaped. Lane M2 must either lower member checks
  onto a new op row kind (e.g. `map-member`) produced by the plan, or derive
  the member-guard from the read's lowering (the mandatory member-guard
  rule, ANALYSIS §2.1 absent-key row :61).

---

## E2 + E3 — transcript op programs + IR public-input wiring

### `Expr_map_lookup` in the typed model (`src/midnight/direct_zkir_emit.ml`)

Variant `:29`; string mapping `:801`/`:829`; scope blocker (none) `:849`;
payload kind `"map-lookup"` `:870`; required payload fields `:1032-1043`
(`mapExpressionId, mapType, mapInputWireId, keyExpressionId, keyType,
keyInputWireId, expressionType, valueDependencyWireIds,
outputExpressionWireId`); in `supported_official_text_opcodes` `:2210`.

### Phantom-binding context and every JSON it feeds

- Context record `ir_source_emit_context` `:4123-4170`:
  - `map_lookup_selected_entry_commitment_indices` **:4134**,
  - `map_lookup_membership_proof_indices` **:4146**,
  - `map_lookup_selected_value_membership_binding_indices` **:4147-4148**,
  - `transcript_binding_model` (Lane S switch, comment :4135-4140) **:4141**,
  - `write_value_indices` :4145.
  All created in `make_ir_source_context` `:4174-4202` (:4186-4189).
- Input collectors (which lookups get phantom slots):
  `map_lookup_selected_value_inputs` :4790-4811;
  `map_lookup_snapshot_commitment_inputs` :4813-4860;
  `map_lookup_selected_entry_commitment_inputs` :4862-4915;
  `map_lookup_membership_proof_inputs` :4917-4935;
  `map_lookup_selected_value_membership_binding_inputs` :4937-4955.
  Map-shaped wires otherwise take `Wire_no_slots`
  (`wire_proof_input_plan` map arm :4986-4990).
- Allocation (`initialize_proof_inputs` :5010-5147): selected-value outputs
  are bound as public inputs `:5043-5052`; snapshot commitment :5063-5070;
  selected-entry commitment fills the ctx hashtable + public_input_indices
  `:5071-5088`; membership proof `:5089-5101`; binding `:5102-5114`; Lane S
  gates the legacy legs at `:5123-5128` and the legacy declare block at
  `:5143-5146`.
- **Where the hashtables feed emitted output (all to replace with real op
  wiring):**
  1. `emit_map_lookup_selected_entry_commitment_assertion` :8535-8583
     (reads `ctx.map_lookup_selected_entry_commitment_indices` :8541;
     emits persistent-hash + test_eq + assert IR).
  2. `emit_map_lookup_selected_value_membership_binding_assertion`
     :8585-8657 (reads all three hashtables :8589-8595).
  3. `lower_map_lookup_instruction` :8659-8781 — the lookup lowering; checks
     the hashtables (:8729), emits the assertions (:8763-8773), and always
     ends by adding `map_lookup_semantic_blockers` (:8776-8781; function
     :8290-8302 — **both arms of every branch are non-empty, so ≥1 semantic
     blocker is unconditional**).
  4. Legacy `num_inputs` exotic legs `:12785-12829` (the phantom widths are
     counted into proof-input widths when not transcript-bound).
  5. `uses_exotic_inputs` :12704-12713 → forces `transcript_binding=false`
     for any map circuit (`:12714-12716`); `map_insert_present`
     :12649-12652 does the same for inserts (comment :12645-12648).
  6. The `mapLookupEvidenceLowering` JSON block: hardcoded
     `membership_proof_bound = false` **:11527** and
     `selected_value_membership_binding_bound = false` **:11528**; emitted
     fields :11529-11739+ (e.g. `membershipProofBound` :11646,
     `selectedValueMembershipBindingBound` :11709); surfaced as
     `mapLookupEvidenceLowering` :12983, summary :14142.

### The Lane S scalar pattern to extend (E3's template)

All in `direct_zkir_emit.ml`:
- `collect_transcript_queries` :12256-12458 — walks instructions, collects
  `Q_read`/`Q_write`/`Q_witness` (reference_pull :12289-12323, assign_pull
  :12324-12351, host_pull :12352-12367, branch writes :12414-12451).
- `emit_transcript_op` :12473-12477 (opcode immediate + value vars as
  declare_pub_input + pi_skip grouping — compactc per-op shape).
- `emit_transcript_read_block` :12516-12524 — **scalar read op program**:
  `dup 0x30; idx 0x50 [1,1,cell]; popeq 0x0C [1,len,result...]`.
- `emit_transcript_write_block` :12529-12540 — **scalar write op program**:
  `push 0x10 [1,1,1,cell]; push 0x11 [1,1,len,value...]; ins 0x91`.
- `emit_transcript_skeleton_prologue` :12546-12591 — **where public inputs
  are wired for SCALAR reads today**: per `Q_read`, `emit_public_input` per
  field width (:12565-12569, primitive :4387), `constrain_all` :12570,
  `set_wire_memory ~binding_kind:"ledger-read-public-input"` :12571-12572,
  then the read block :12573-12575. `Q_witness` binds via
  `emit_private_input` :12576-12588 (primitive :4397).
- `emit_transcript_skeleton_epilogue` :12597-12643 — write programs from
  `ctx.write_value_indices` (recorded at assign lowering :9274-9281; ledger
  echo outputs dropped under binding :9282-9293 and :10420-10431).
- num_inputs = input leg only under binding :12827-12831; ready gate
  (blockers ⇒ `ir_source_ready=false`) :12878-12890; final candidate record
  :12945-12959; other primitives: `emit_load_imm` :4361,
  `emit_constrain_bits` :4482, `emit_declare_pub_input` :4501,
  `emit_pi_skip` :4505, `set_wire_memory` :4254, `wire_memory` :4284.

Map extensions per ANALYSIS §2.1: read = `Dup;Idx(field);Idx(key-as-value);
Popeq{cached:false}`; member = `Dup;Idx(field);Push(key);Member;Popeq{cached:
true}`; insert = `Idx{pushPath};Push;Push;Ins;Ins(cached)`. The key-as-VALUE
`Idx` path entry needs the disclosed key's AlignedValue; stack keys were not
observed (EVIDENCE-M2 §4 open point). Mandatory lowering rule: possibly-
absent reads must be member-guarded (or replicate the fail-closed abort),
per the C3 capture. Gas convention: guarded-insert replay needs a multiple
of gather gasCost (>1x, OK at 10x).

### Where the gather-side op programs are emitted (runtime-driver artifacts)

The direct route's equivalent of compactc's `contract/index.js` gather
functions is the embedded JS executor in **`src/midnight/midnight_js_package.ml`**
(not `direct_executor_template.ml`, which is the installed-template
validator/renderer — see its `.mli` header):
- `readProgram(cell, dcell)` :243-260 and `writeProgram(cell, value, desc,
  dcell)` :262-281 build the exact compactc query programs today (scalar
  shapes only).
- `runSteps` interprets exec-IR steps and calls
  `RT.queryLedgerState(context, partialProofData, program)` for
  `query-read`/`query-write` :293-303; witnesses push into
  `privateTranscriptOutputs` :322-325.
- Constructor: state array `newArray()` + one `newNull()` per cell :592-593,
  two-pass init (type zeros, then cell initials) via `writeProgram`
  :605-616 — the map-field init must instead emit the constructor op triple
  (`Push fieldIdx cell / Push newMap / Ins`, op-tables.md "Map field").
- `freshProofData` starts `publicTranscript: []` :396-401 — the gather-side
  transcript vector the runtime serializes into the preimage.

Lane M2 emits map read/member/insert op programs here (new step kinds from
E1 + program builders mirroring `readProgram`/`writeProgram`), and wires the
IR-side public inputs in preimage order (popeq results in op order; keys via
`Idx` path field-reprs; `num_inputs`/`pi_skip` per the C1 reference —
29-instruction get, ANALYSIS §2.3), replacing the phantom hashtables above.

---

## The two known emission bugs (exact sites + prescribed fix)

Provenance correction: these are **not** in `implementer/midnight-r4/
REPORT.md` — its audit table (REPORT.md:63-81) is the blocked-state
verification. The two bugs are prescribed in **EVIDENCE-M1.md §4
(:128-131)** and detailed in
`lode/critical-review/midnight-ledger-loop-demo-2026-10-03/REPORT.md`
items 2–3 (:63-75); status OPEN in `lode/GAPS.md:28-34` ("held for codex",
now absorbed by this WO).

1. **Per-generation output wires for unrolled inserts.** Symptom
   `official-duplicate-output-wire`. Site chain:
   - `collect_write_inventory` `direct_zkir_draft.ml:222-241` routes
     map-insert `valueWrites` into `map_handles` (:229-230; comment: "map-
     insert targets are handles, never SSA values").
   - `version_inventory_of_circuit` `:275-295` **blocks** any name with
     `map_count > 0` as `"map-handle"` (:284-285) instead of making it
     versionable → `thread_versions` `:337-406` keeps the base name for
     every write → all unrolled `wire.map-insert` rows share one collapsed
     output wire.
   - Detection: `typed_model_validation_issues` /
     `duplicate_output_issues` `direct_zkir_emit.ml:1414-1423` raises
     `official-duplicate-output-wire`.
   Prescribed fix (DEMO REPORT :63-71): give map-insert outputs the same
   per-generation identity assignments got (`<name>@v<N>`, followup1-D1
   analog), keep the duplicate-KEY policy
   (`reject-duplicate-normalized-map-output-keys-v1`) as the same-key guard;
   verify with an invariant-key variant (expect the KEY policy, not the
   wire error) and a distinct-keys variant.
2. **DATA-valued map lowering.** Symptom
   `official-irsource-map-insert-value-type-unsupported`. Root:
   `field_byte_widths_for_type` `direct_zkir_emit.ml:2505-2514` accepts
   only `Bytes<N>`/`Uint<N>`/`Boolean`; surfaced by
   `map_insert_type_width_blocker` `:8836-8842` and
   `map_insert_type_widths` `:8844-8850` (field `"value"`); shape check at
   `:8908-8909`. Prescribed fix (DEMO REPORT :72-75): lower DATA-map values
   at IrSource, or formally restrict maps to INTEGER values and document.
   (MapData lowers to `"Field"` per `compact_type_of_map_type`
   backend.ml:575 — the Field identity path, `:2516-2528`, is the natural
   widening point.)

---

## E4 — preimage transcript builder

- **Rust adapter (primary site):** `src/midnight_audit/proof_adapter/src/
  lib.rs:848-856` — `ProofPreimage { inputs: vec![input_low, input_high],
  private_transcript: Vec::new(), public_transcript_inputs:
  vec![input_low, input_high], public_transcript_outputs: Vec::new(),
  binding_input, communications_commitment, key_location }`. This is the
  hash-commitment-shaped (empty/private-transcript) construction; `/check`
  at :864-869 and `prove` at :899-908 consume it. Extend to full op lists:
  `public_transcript_inputs` = §2.2 field_repr encodings (Popeq 0x0c/0x0d +
  result; Push 0x10/0x11 + value; Member 0x18; Dup 0x30|n; Idx
  0x50–0x80|(len-1) + path entries; Ins 0x90|n/0xa0|n; Ckpt 0xff),
  `public_transcript_outputs` = popeq results in op order.
- **There is no OCaml ProofPreimage builder.** Grep for
  `proof_preimage|ProofPreimage|public_transcript` across `src/**.ml`
  matches only the Rust crate (plus the JS executor's `publicTranscript: []`
  at `midnight_js_package.ml:399`). The OCaml-side mirror the dossier
  mentions is the **replay-input bundle** construction:
  `Replay_file.map_lookup_fail_closed_replay_input_for`
  `src/midnight/replay_file.ml:1045-1111` (entryArguments/ledgerSnapshots/
  witnessReturns JSON), validated by
  `Backend.official_replay_input_validation_json`
  `src/midnight/backend.ml:10586` (mli :2294); digest binding to the
  artifacts incl. `officialDirectMapLookupEvidence`
  `replay_file.ml:1684-1698` (the :1691 site named in the ask — it is a
  sha256-status comparison of `ledger-map-lookup.official-direct-map-
  evidence.json` = `Direct_zkir_emit.render_official_text` of the inline
  `ledger_map_lookup` fixture, artifacts built at `:778-784`). A full
  transcript-op builder slots into (a) the JS gather side (op programs into
  `partialProofData.publicTranscript`, E2 above) and (b) the Rust adapter
  preimage for local /check+/prove; the OCaml side gains the replay-bundle
  fields that carry the claimed values/keys.
- **Build requirement:** the proof adapter is a standalone cargo binary
  crate (`src/midnight_audit/proof_adapter/Cargo.toml` —
  `cabol-midnight-proof-adapter` 0.7.0, has `src/main.rs` with `async fn
  main`). `src/midnight_audit/dune` builds only the OCaml
  `midnight_official_audit` executable; no dune rule, `.ml`, or script in
  `src/`, `test/`, `scripts/` invokes the crate (targeted grep this
  session; references are `lode/` docs only). It is invoked as the external
  `midnight-proof-runner` command configured in
  `src/midnight_audit/midnight_official_audit.ml:80-92`. **Conclusion: not
  build-required for the compiler (`dune build src/midnight` never touches
  it); required only for audit/local-proving runs.**

---

## E5 — replay bundles + goldens (where Lane M4 extends)

- **Replay fixtures consumed today** (`find test/golden/midnight -name
  "replay*.json"`): per-family `replay.malformed.json` in 9 families
  (`privacy_bulletin_board`, `field_public_return`, `vector_boundary`,
  `ledger_group_leaf_read`, `pure_hash_commitment`, `scalar_public_return`,
  `disclosed_scalar_ledger_write`, `ledger_read_abi`, **`map_insert_abi`**)
  plus the `replay_schema_freeze` family: `replay.valid.json`,
  `replay.stale-abi-digest.json`, `replay.stale-proof-index-digest.json`,
  `replay.wrong-circuit.json`, `replay.missing-circuit.json`,
  `replay.malformed-witness-return.json` (+ proof/verification fixtures).
  **The only map-surface replay today is `map_insert_abi/replay.malformed.json`**
  — no positive map replay exists anywhere (matches DETERMINATION E5).
- **Harness entry points** (`test/test_midnight.ml`):
  - `midnight_golden_dir` :165; ABI goldens
    `assert_midnight_abi_golden_matches` :44927-44944 (opt-in regen via
    `CABOL_MIDNIGHT_ABI_GOLDEN_WRITE=1` :44942-44943); map golden registered
    at :44957-44958; full goldens `assert_midnight_golden_matches`
    :44900-44925.
  - Exec-IR goldens: `midnight_exec_families` :44981-44997 (map_insert_abi
    :44996), `assert_midnight_exec_golden_matches` :45005+.
  - Malformed replay family loop :45271-45321.
  - Replay validation: `freeze_fixture_dir` :65696;
    `test_midnight_replay_schema_freeze_fixtures` :65715-65809 (positive
    `replay.valid.json` :65729 via
    `Backend.official_replay_input_validation_json` :65722-65727;
    negatives table :65734-65763); registered suite :67334-67345.
  - Exact-replay machinery in `src/midnight/replay_file.ml`:
    `generated_map_abi_contract_replay` :1700+, fixtures parsed inline via
    `replay_fixture_ir` :722-759, artifacts `:778-784`.
- **How r4 pinned its audit captures** (the pattern to extend):
  uncommitted evidence bundle under `implementer/midnight-r4/upstream/`
  (`fetch.log`, `tree-files.txt`, `grep-map-vocab.txt` — REPORT.md:22-28)
  plus registered tests in `test/test_midnight.ml` (commit `34f71c784`, 5
  tests, REPORT.md:58-94). Lane M4 analog: positive replay JSONs per map
  surface under `test/golden/midnight/<family>/`, golden transcripts + IR
  pinned from the M2 capture, and golden tests asserting our emitted op
  programs equal compactc's captures.
- **Pinning source (verified present):**
  `SCRATCH/midnight-membership-re-2026-10-04/analysis/` contains
  `op-tables.json`, `op-tables.md`, `ir-diff-C1-C0.md`, `ir-diff-C2-C0.md`,
  `ir-diff-C3-C0.md`, `ir-inventory.md`, `info-diff.md`. Per the WO, the
  controller copies the load-bearing ones into the dossier/goldens at
  implementation time (the spike does not commit).

---

## E6 — un-gate honestly

- **Phantom inventory entry:** `src/midnight/failure_surface_inventory.ml`
  id `"emitter-map-blocked"` :548-565; codes :553-558 include the phantom
  `membershipProofBound=false` (**:556**) and
  `selectedValueMembershipBindingBound=false` (**:557**); pinned as
  `Covered` via "R4 MZK-K pins" :561-564.
- **Where `ir_source_ready` for map lookups is decided:** in
  `src/midnight/direct_zkir_emit.ml`, not backend.ml —
  `lower_map_lookup_instruction` :8659-8781 unconditionally adds semantic
  blockers (:8776-8781; `map_lookup_semantic_blockers` :8290-8302 has no
  empty path), so `blockers <> []` ⇒ `ir_source_ready = false` at
  :12878-12890 (record type `official_ir_source_candidate` :4059-4060;
  final gate :12945-12959). Companion hardcoded flags: emit JSON
  `direct_zkir_emit.ml:11527-11528`; replay row
  `backend.ml:10016` inside `redacted_map_lookup_evidence_row_json`
  (function starts :9837).
- **The `backend.ml:10907/10920/12644` citations** (from the inventory's
  verifier-reject row comment :545) were read: :10907 is a `payloadRedacted`
  field in a `not_valid ~status:"replay-input-validation-failed"` verdict
  (:10899-10913); :10915-10920 the proof-runner command template + DEF-E-12
  comment; :12644-12661 the replay-expansion-failure `not_run` verdict.
  These are **runner/verifier verdict mappings** (the verifier-rejected
  pin's provenance), not the ir_source verdict — see contradictions.
- **Un-gating per DETERMINATION E6:** replace the phantom codes with real
  gates keyed on E1–E5 (golden op programs + positive /check+/prove +
  replayed verify-mode match flip `ir_source_ready`); keep duplicate-key
  boundary policy `MIDNIGHT-INPUT-004`; optional one-line
  `CABOL_MIDNIGHT_MAP_READS=1` opt-in in the same inventory module;
  diagnostics state "map read via official transcript-replay convention,
  verified against compactc 0.31.1 capture" and claim official status only
  after user sign-off.

---

## Where `Expr_map_lookup` flows today (end-to-end)

```
CABOL MAP-NAME(KEY) expression
  └─ Midnight_ir expression (compact text "MAP(KEY)")
  └─ direct_zkir_plan.ml: parse_map_lookup classifier :1934-1936
     → expression node kind "map-lookup" :2410-2421
       (mapExpressionId/mapType/keyExpressionId/keyType/resultType;
        emitterSupport reasons :1066-1067, :1936)
  └─ direct_zkir_draft.ml: expression instruction opcode
     "draft.expr.map-lookup" (:153), payload fields incl.
     mapInputWireId/keyInputWireId/outputExpressionWireId
  └─ direct_zkir_wire_program.ml: row opcode "wire.expr.map-lookup" (:67)
     inside expressionProgram
  └─ direct_zkir_emit.ml (typed model): Expr_map_lookup (:29/:801)
     with required payload :1032-1043 →
       a) irsource lowering lower_map_lookup_instruction :8659-8781
          (phantom inputs allocated in initialize_proof_inputs :5043-5140;
           assertions :8535-8657; ALWAYS ≥1 semantic blocker :8290-8302 ⇒
           ir_source_ready=false :12878-12890)
       b) mapLookupEvidenceLowering JSON :11529-11739
          (bound flags hardcoded false :11527-11528)
       c) legacy num_inputs exotic legs :12785-12829; forces
          transcript_binding=false via uses_exotic_inputs :12704-12716
  └─ exec_ir_emit.ml: expression row reaches emit_eval_row :504-787 —
     NO map-lookup arm (would be exec-ir-unknown-expr-kind); in practice
     map circuits die earlier at cells (unknown-compact-type :352).
  └─ Emitted JSON field names: "mapLookupEvidenceLowering" :12983,
     validation assoc :13933, summary :14142; ABI-side mapBoundary/
     mapOf backend.ml:14895-14924.
```

No `Expr_map_lookup` reaches a transcript op program today: the JS executor
(`midnight_js_package.ml` readProgram/writeProgram :243-281) only builds
scalar dup/idx/popeq and push/push/ins programs.

---

## Contradictions / drift found while scoping

1. **The two "known emission bugs" are mis-attributed to the r4 REPORT.**
   `implementer/midnight-r4/REPORT.md` contains no such bugs; its map
   table (:63-81) pins the blocked state. The actual prescriptions are
   EVIDENCE-M1.md §4 (:128-131) and the ledger-loop-demo REPORT items 2–3
   (:63-75), recorded OPEN in `lode/GAPS.md:28-34`. Implementation briefs
   must cite those, not r4.
2. **No OCaml ProofPreimage mirror exists** despite DETERMINATION E4's
   "and its OCaml mirror" (DETERMINATION.md:98). OCaml builds replay-input
   JSON (replay_file.ml:1045-1111, backend.ml:10586); preimage construction
   lives in the JS gather side + the Rust adapter only. Lane M3's OCaml
   work is replay-bundle fields, not a preimage serializer.
3. **The runtime-driver artifact producer is `midnight_js_package.ml`**,
   not `direct_executor_template.ml` (ask hint). The latter is the
   installed-template validator/renderer (see `direct_executor_template.mli`).
4. **`failure_surface_inventory.ml:545`'s "backend.ml:10907/10920/12644
   verdict mapping"** points at runner replay/verifier verdict code, not
   where map-lookup `ir_source_ready` is decided (that is
   `direct_zkir_emit.ml`, see E6). Cosmetic citation drift; the un-gate
   work should anchor on the direct_zkir_emit sites.
5. **WO Lane M1 names `direct_zkir_emit.ml`** for the map-typed exec cells,
   but the cells builder (parse_compact_type, descriptors, MapInsert
   mapping) is `exec_ir_emit.ml`. Both files are in scope across E1–E3, but
   the cells work is exec_ir_emit.ml.
6. Not a contradiction, but a scope note for Lane M2: **Member has no IR
   statement and no wire row kind** — the member-guard op needs either a
   new plan op row or a derived lowering; `includes-call` (the only
   membership-flavored row) is vector-shaped (plan :2472-2491).
