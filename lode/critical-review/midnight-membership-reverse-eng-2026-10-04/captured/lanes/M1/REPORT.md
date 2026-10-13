# Lane M1 REPORT — E1: map-typed exec cells

**Lane:** M1 (`src/midnight/exec_ir_emit.ml`) of WO-MAP-EMISSION (E1–E6).
**Date:** 2026-10-04. **Branch:** `integration/corpus-idiomatic-translation-20260917`.
**ACL:** `src/midnight/exec_ir_emit.ml`, `src/midnight/exec_ir_emit.mli`,
`test/golden/midnight/map_insert_abi/contract.midnight-exec.json.golden`,
plus this report dir. `.mli` needed no change (only the three public
`to_yojson_from_wire_program`/`to_yojson`/`render` signatures are exposed;
none changed).

## 1. Changes (file:line, all in `src/midnight/exec_ir_emit.ml`)

Reads grounded in: LANES.md E1 items 1–4 + wire-row vocabulary table;
ANALYSIS.md §2.1 (op programs, constructor map init); SCRATCH
`analysis/info-diff.md` :43–54 (compactc ledger JSON `storage:"Map"` +
`key`/`value`); SCRATCH `analysis/op-tables.md` :45–56 (map-field init
triple) and :92–113 (insert/read shapes); `direct_zkir_emit.ml:2413-2442`
(`top_level_comma`/`map_type_parts` parsing reference);
`direct_zkir_draft.ml:600-606` (map-lookup draft payload) and
`:759-777` (map-insert draft payload); `midnight_js_package.ml:591-616`
(constructor two-pass init), `:85-98` (`constantValue`), `:69-82`
(`zeroValue`); `backend.ml:572-575`; `midnight_ir.ml:465-473`
(`compact_type_of_map_type` / `compact_type_of_map_decl` — the wire type
string is `Map<%s, %s>`, i.e. with a space after the comma, which the
splitter must handle — `String.trim` on both parts does).

1. **Map wire-type parsing (E1 item 1).**
   - `exec_ir_emit.ml:327-353` — new `string_has_prefix`, `top_level_comma`
     (shape mirror of `Direct_zkir_emit.top_level_comma`), and
     `map_type_parts : string -> (string * string) option` splitting
     `Map<K,V>` at the top-level comma (depth-counted, so nested
     `Map<K, Map<K2,V2>>` splits correctly; both parts trimmed).
   - `exec_ir_emit.ml:356-369` — `parse_compact_type` gains the recursive
     `Map<K,V>` arm returning `Some ("map", None, None, None)`. The arm is
     `map_type_parts`-guarded; sub-descriptor interning cannot happen in
     this pure function (no table access), so it lives in
     `intern_descriptor` below. Scalar arms unchanged.
2. **Recursive interning (E1 item 1, same item).**
   - `exec_ir_emit.ml:296-310` — `descriptor` record gains
     `desc_key : descriptor option` / `desc_value : descriptor option`
     (set only for kind `"map"`; `None` at the scalar construction sites
     `:512-513` and `dcell` `:533-534`).
   - `exec_ir_emit.ml:459-520` — `intern_descriptor` becomes recursive:
     kind `"map"` re-splits via `map_type_parts`, interns key then value
     through the same table, then interns the map descriptor itself
     (`desc_key`/`desc_value` attached, `:490-491`). Unknown key/value
     compact strings still fail with `unknown-compact-type` via the
     recursion (e.g. `Map<Bytes<32>, Foo>`), preserving the fail-closed
     contract of the old `:352` error site. Insertion order = key, value,
     map (d0, d1, d2 in the golden).
3. **Map descriptor JSON (E1 item 2).**
   - `exec_ir_emit.ml:391-440` — `descriptor_json` emits, for map
     descriptors, `"key": {"descriptor": dK, "compactType": K}` and
     `"value": {"descriptor": dV, "compactType": V}` after `length` and
     before `synthetic`. This mirrors compactc's contract-info ledger
     entry (`storage: "Map"` + `key`/`value` objects, info-diff.md
     :43–54) in this schema's vocabulary (sub-descriptor refs, like the
     cell→descriptor convention); the exec schema-invariant test's
     "descriptor refs resolve" walker covers the new refs.
4. **Map cell initial (E1 item 3).**
   - `exec_ir_emit.ml:203-205` — `value` gains `VMapInitial`;
     `value_json :211` emits `{"kind": "map-initial"}`.
   - `exec_ir_emit.ml:566-578` — `resolve_initial`'s no-operand branch:
     when the cell type splits as `Map<K,V>` it yields `Ok VMapInitial`
     instead of consulting `zero_value_for_type` (which intentionally
     keeps no map case — a map has no scalar zero VALUE; ANALYSIS 2.1
     constructor row says the initial is the op triple
     `Push fieldIdx / Push newMap / Ins`, op-tables.md :45–56). An
     explicit operand on a map still fails closed through the existing
     typed arms (`initial-*-for-non-*` / `initial-operand-not-lowerable`).
   - Cell construction (`to_yojson_from_wire_program` cells fold, now
     `:1844-1872`) is unchanged: it already interns the decl type (now
     succeeds for maps) and calls `resolve_initial` — one cell per ledger
     declaration, `initial` = `{"kind": "map-initial"}` for map decls.
5. **Map-insert op row → step (E1 item 4).**
   - `exec_ir_emit.ml:121-158` — `op_row` gains the twelve map-insert
     payload fields (`:142-158`) read in `op_row_of_json` `:160-197`
     from the wire
     row's `sourceInstruction` (`mapName`, `mapValueType`,
     `keyExpressionId`/`keyExpressionInputWireId`,
     `valueExpressionId`/`valueExpressionInputWireId`,
     `mapWriteOperation`, `mapWriteSourceOperation`, `mapWriteSemantics`,
     `mapReadModifyWrite`, `mapReadModifyOperator`, `disclosure`), all
     produced by `direct_zkir_draft.ml:759-777` and hoisted by
     `direct_zkir_wire_program.ml:200-208`.
   - `exec_ir_emit.ml:1341-1394` — new `Some "map-insert"` arm in
     `emit_op_step`: eval closure over `expr_roots` (= plan
     `expressionReadIds` `[keyId; valueId]`, `direct_zkir_plan.ml:3415`),
     then one **`query-map-insert`** step carrying `cell` (map cell
     index), `descriptor` (map descriptor id), `keyWire`, `valueWire`
     (stale-substituted like the assign arm), the row's `mapWrite`
     metadata object (`operation`/`sourceOperation`/`operationSemantics`/
     `readModifyWrite` + optional `readModifyOperator` — same field
     vocabulary as `Midnight_ir.map_write_operation_json_fields`,
     midnight_ir.ml:118-129), and `disclosure`. M2's JS side builds the
     compactc insert program (`idx{pushPath}; push key; push value;
     ins{cached:false}; ins{cached:true}`, op-tables.md :96–102) from
     this step.
   - **Malformed-row errors (replacing `exec-ir-map-unmapped`):**
     `exec-ir-bad-map-insert` (:1392-1393, missing mapName / key wire /
     value wire / mapWrite metadata), `exec-ir-map-insert-no-cell`
     (:1353, name not resolvable to a ledger cell), and the lockstep
     `exec-ir-map-insert-target-mismatch` (:1514, wire `mapName` ≠ IR
     `MapInsert.map_name` — both compact-name vocabulary: the plan reads
     the IR field verbatim at `direct_zkir_plan.ml:3420` and resolves it
     via `find_decl_by_compact` at `:2300-2306`).
   - `exec_ir_emit.ml:1505-1522` — `emit_stmts` `MapInsert` arm: lockstep
     `expect_row`/`expect_kind "map-insert"` + target-mismatch check +
     `emit_op_step` (mirrors the Assign arm). The
     `exec-ir-map-unmapped` error is gone.
6. **Map-lookup expression row → step (E1 item 5).**
   - `exec_ir_emit.ml:92-93,115-116` — `expr_row`/`expr_row_of_json`
     gain `map_wire` (`mapInputWireId`) / `key_wire` (`keyInputWireId`)
     per `direct_zkir_draft.ml:600-606`.
   - `exec_ir_emit.ml:653-664` — `map_cell_for_wire` resolves the map
     wire → wire name → map cell; fail-closed errors
     `exec-ir-map-read-no-cell`, `exec-ir-ledger-wire-nameless`,
     `exec-ir-ledger-wire-no-cell`, `exec-ir-map-read-not-map` (cell
     exists but is not a map — guards a scalar cell being read with the
     map op shape).
   - `exec_ir_emit.ml:974-994` — new `Some "map-lookup"` arm in
     `emit_eval_row`: one **`query-map-read`** step carrying `cell`,
     `descriptor` (map descriptor), `keyWire` (stale-substituted — the
     key rides the `Idx` path as the disclosed gather-time value per
     ANALYSIS 2.1 C1), and `into`; malformed shape (missing
     map/key wire) → `exec-ir-bad-map-lookup` (:994). Shape follows the
     scalar `query-read` step convention (step/cell/descriptor/into +
     keyWire as in query-write's valueWire).
   - `exec_ir_emit.ml:689-706` — reference arm: a reference to a **map**
     cell now binds the wire with a plain `eval` (no transcript query).
     Rationale: the map cell's `Idx{path:[field]}` is folded into the
     consuming `query-map-read` program (ANALYSIS 2.1 C1 read), so a
     scalar `query-read` for the map child of a map-lookup would be a
     spurious transcript touch. Scalar references are untouched
     (`desc_key = None` cells), so no existing family changes — the
     regenerated goldens for the other 13 families are byte-identical.
   - `exec_ir_emit.ml:1559-1567` — `transcript_entries` pushes
     `query-map-read` / `query-map-insert` entries (kind + cell +
     stepIndex), mirroring query-read/query-write, keeping transcript
     seqs contiguous (schema invariant).

Not done (out of lane): Display stays `exec-ir-display-unmapped` (E-item
belongs to another lane row of the vocabulary table); the JS executor
(`midnight_js_package.ml`) does not yet consume the new step kinds or the
`map-initial` cell marker — that is E2/Lane M2 per LANES ("Lane M2 emits
map read/member/insert op programs here… and the constructor map init").
Until M2 lands, the emitted package fails closed at runtime for map
surfaces (`constantValue`/`runSteps` throw `CompactError` on the unknown
kinds), which is the honest intermediate state; the exec-IR artifact
itself (this lane's product) is complete and pinned by the golden.

## 2. Design choice for map initials (E1 item 3 justification)

Chose the **`mapInitial` marker** (LANES item 3's second option) over a
`zero_value_for_type`/op-triple-in-JSON representation:

- The initial is not a value; it is the constructor op triple
  (`Push key; Push newMap; Ins`, op-tables.md :45–56). Emitting that
  triple into the exec JSON would duplicate `writeProgram`-shaped data
  the JS constructor already knows how to build from `(cell, value,
  desc)` — the exact duplication the scalar path avoids.
- The constructor's consumption shape is per-cell two-pass
  (`midnight_js_package.ml:603-616`): pass 1 writes type zeros via
  `zeroValue(desc)`, pass 2 writes `constantValue(cell.initial)`.
  compactc emits only ONE block per map field (no zero pass —
  op-tables.md :32–56), so M2's minimal constructor change is: skip map
  cells in pass 1, and in pass 2 dispatch on
  `cell.initial.kind === 'map-initial'` to emit
  `push key; push StateValue.newMap(new StateMap()).encode(); ins`.
  The marker slots exactly into the existing per-cell dispatch;
  a `zero_value_for_type` map arm would instead require inventing a
  fake scalar zero that pass 2 would then overwrite.
- Schema cost is one `value` variant + one JSON case; the map shape
  itself lives in the descriptor (`kind: "map"` + key/value), so nothing
  is duplicated.

## 3. Golden diff (old → new)

Full diff: `SCRATCH/midnight-membership-re-2026-10-04/lanes/M1/golden.diff`
(183 lines). Summary of what changed in
`test/golden/midnight/map_insert_abi/contract.midnight-exec.json.golden`:

- Top-level `status`: `"partial"` → `"ready"`; `descriptors` `[]` → four
  entries — `d0` Bytes<32>, `d1` Uint<64>, `d2` `Map<Bytes<32>, Uint<64>>`
  (kind `"map"` with `key: {descriptor d0, compactType Bytes<32>}`,
  `value: {descriptor d1, compactType Uint<64>}`), `dcell` (synthetic,
  unchanged convention); `cells` `[]` → one cell
  (`BALANCES`/`balances`, index 0, descriptor d2,
  `initial {"kind": "map-initial"}`); `notes` carried
  `unknown-compact-type` → `[]`.
- `circuits[0]` (`update_balance`): was
  `status: "unavailable"` with
  `unavailable = {"reason": "exec-ir-cells-unavailable", "detail":
  "unknown-compact-type: Map<Bytes<32>, Uint<64>>"}` and empty
  publicInputs/wires/body/transcriptOrder. Now `status: "ready"`,
  `unavailable: null`, with:
  - `publicInputs`: `account_key` (d0, wire-0001, order 0),
    `new_balance` (d1, wire-0002, order 1);
  - `wires`: the two public-input wires, the ledger map wire
    `wire-0003` (`Map<Bytes<32>, Uint<64>>`, role ledger, descriptor d2),
    and expression wires wire-0004/wire-0005;
  - `body`: eval(ref account_key) → eval(ref new_balance) →
    **`query-map-insert`** (cell 0, descriptor d2, keyWire wire-0004,
    valueWire wire-0005, `mapWrite {operation insert, sourceOperation
    assign, operationSemantics insert, readModifyWrite false}`,
    `disclosure true` — matching `MOVE … WITH DISCLOSURE`) →
    `return null`;
  - `transcriptOrder`: input×2 → query-map-insert (seq 2, cell 0) →
    return (seq 3).
- No other family's golden changed: after the regeneration pass,
  `git status -- test/golden/` listed only
  `map_insert_abi/contract.midnight-exec.json.golden` as modified.

## 4. Build/test evidence (verbatim commands + results)

1. Build (round 1, only round needed — passed first try):
   ```
   $ direnv exec . dune build -j 1 src/midnight
   dune exit: 0        # no errors, no warnings (/tmp/m1_build_round1.log)
   ```
2. Test binary:
   ```
   $ direnv exec . dune build -j 1 test/test_midnight.exe
   dune exit: 0
   ```
3. Golden regeneration (write env) — note: OUnit's `-only-test` path for
   this test is the `-list-test` form `Midnight backend:249:exec-IR goldens
   match` (verified via `-- -list-test | grep`; the naive
   `'Midnight backend::exec-IR goldens match'` spelling deselects
   everything and exits 0 — deselections surface as RSkip
   "Test disabled"). The dune arg needs `--` before `-only-test`:
   ```
   $ direnv exec . env OUNIT_RUNNER=sequential CABOL_MIDNIGHT_EXEC_GOLDEN_WRITE=1 \
       dune exec -j 1 test/test_midnight.exe -- \
       -only-test 'Midnight backend:249:exec-IR goldens match'
   exit: 0
   Ran: 759 tests in: 8.37 seconds.
   OK: Cases: 759 Skip: 758          # exactly the goldens test ran; only
                                     # map_insert_abi/contract.midnight-exec.json.golden
                                     # changed (git status)
   ```
4. Strict comparison (same command, NO write env):
   ```
   exit: 0
   Ran: 759 tests in: 10.42 seconds.
   OK: Cases: 759 Skip: 758
   ```
   This is the ask's named check: the map_insert_abi exec golden test,
   run at the only granularity the harness offers for it (the
   `exec-IR goldens match` loop covers all 14 exec families including
   map_insert_abi; the map golden is asserted inside it and is the only
   file the write pass changed).
5. Supplementary (NOT the gate; reported as what it is): the two sibling
   exec-IR tests:
   ```
   $ direnv exec . env OUNIT_RUNNER=sequential dune exec -j 1 test/test_midnight.exe -- \
       -only-test 'Midnight backend:250:exec-IR schema invariants' \
       -only-test 'Midnight backend:251:exec-IR/ZKIR cross-check'
   exit: 1
   FAILED: Cases: 759 Tried: 759 Errors: 0 Failures: 1 Skip: 757
   ```
   - `exec-IR schema invariants`: **passed** (OUnit log: "Test Midnight
     backend:250:exec-IR schema invariants is successful.") — the new
     descriptor/cell/step JSON satisfies the walker invariants
     (descriptor refs resolve incl. key/value refs; cell↔ledger-decl
     1:1; wire refs resolve; transcript seqs contiguous).
   - `exec-IR/ZKIR cross-check`: **failed** on the final
     `"exec/zkir skip set"` assert. Cause: the pinned skip list
     `midnight_exec_crosscheck_skipped` (test_midnight.ml:45153-45165)
     still contains `("map_insert_abi", "update_balance")`. That entry
     was only in the set because the exec side was unavailable; the
     ZKIR side (`officialIrSourceJsonCandidateReady` =
     `ir_source_candidate.ir_source_ready`, direct_zkir_emit.ml:13048)
     is already true for this insert-only circuit (the hard
     ir_source_ready=false gate is the map-LOOKUP lowering, E6). With E1
     the exec status flips to ready and the circuit legitimately leaves
     the skip set, so the pin is stale. The per-circuit locks ran and
     passed (0 failures besides the final set assert). Fix is one line
     in `test/test_midnight.ml` (drop the map_insert_abi entry) — that
     file is OUTSIDE this lane's ACL, so it was not touched; recorded in
     acl_escalations for the controller/E6.

## 5. Not run / not verified

- The FULL suite was not run — per the ask it is the script's gate.
- The JS executor path (`midnight_js_package.ml`) was not modified or
  executed (outside ACL; M2's work). The exec JSON's new step kinds are
  therefore not runtime-exercised here — they are pinned by the golden.
- The `query-map-read` arm and the map-reference eval skip are not
  exercised by the map_insert_abi fixture (it contains only an insert);
  they are covered by construction + the schema invariants walk but have
  no golden with a map read yet. A read-shaped fixture golden is a
  natural M2/M4 follow-up.
