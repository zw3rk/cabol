# Lane M2b / bugs — the two known emission bugs — IMPLEMENTED, build-verified (tests not run)

**Date:** 2026-10-05 · **Status:** both fixes implemented per prescription;
`dune build` green in the lane build dir; NO test execution (phase-1 cell —
the transcript cell owns test runs and golden regeneration).

Build dir: `_build-m2b1`. Command run (exit 0):

```
direnv exec . dune build -j 1 --build-dir _build-m2b1 test/test_midnight.exe
```

This compiles AND links the `cabol.midnight` library (both edited modules,
`exec_ir_emit`, `midnight_js_package` at its current parallel-cell state)
plus `test_midnight.exe` — a compile/link check only; the binary was not
executed.

## Prescriptions read

- `lode/critical-review/midnight-membership-reverse-eng-2026-10-04/LANES.md`
  §"The two known emission bugs" (:261-301) — exact sites + prescribed fixes.
- `lode/critical-review/midnight-ledger-loop-demo-2026-10-03/REPORT.md`
  items 2 (:64-71) and 3 (:72-75).
- `lode/GAPS.md:28-34` — the two OPEN items this cell closes.

## BUG 1 — per-generation output wires for unrolled inserts

Symptom `official-duplicate-output-wire`. Files: **only**
`src/midnight/direct_zkir_draft.ml` (detection lives in
`direct_zkir_emit.ml:1414-1423` and needs no change; it fires because the
draft collapsed both inserts onto the base map wire).

1. `collect_write_inventory` (now :224-249): the map-insert arm is
   depth-aware. Depth-0 map-insert writes count in `map_handles`
   (versionable candidates); branch-nested map-insert writes now count in
   `nested_writes` (branch writes), matching the assign treatment. Previously
   all map-insert writes landed in `map_handles` regardless of depth.
2. `version_inventory_of_circuit` (now :294-315): the `map_count > 0` arm no
   longer unconditionally blocks `"map-handle"`. A map-insert target written
   ONLY by top-level inserts (nested = 0 and top = 0) becomes versionable
   with `map_count` generations, requiring the base row to exist
   (`undeclared-value` otherwise) and be ledger storage
   (`non-working-storage` otherwise) — the ledger map row seeds version 0,
   each insert mints `<name>@v<N>` (followup1-D1 analog), so unrolled
   inserts each get their own output wire. Branch-nested or mixed shapes
   (`nested > 0 || top > 0`) stay blocked, now as `"branch-write"` — same
   fail-closed rule assigns follow. The `"map-handle"` blocked reason no
   longer occurs anywhere.
3. Header comment (:172-188) updated to match.

Kept intact by design: the duplicate-KEY policy
(`reject-duplicate-normalized-map-output-keys-v1`, backend.ml:8259) stays the
same-key guard — it is key-sensitive and proof-output-level; wire identity no
longer collapses (and no longer rejects) repeated inserts. Scalar ledger
writes (assign to a ledger PIC, e.g. `disclosed_scalar_ledger_write`) keep the
old behavior: `map_count = 0` → unchanged assign path → still
`"non-working-storage"` → still collapsed → the proof-runner
`reject-repeated-targets-v1` / `official-duplicate-output-wire` pins at
test_midnight.ml:12344/:24851/:25032/:54315 are unaffected (verified by path
reading: those flows have `map_count = 0`).

Post-fix threading is already supported upstream: `multi_assigned_names`
(direct_zkir_plan.ml:2096-2117) counts MapInsert map names, so two-insert
circuits get generation stamps (:3044-3096) and `thread_versions`
(direct_zkir_draft.ml:341+) activates. Single-insert circuits (map_count = 1
< 2) take none of this path — byte-identical draft (verified for
`map_insert_abi`, `map_data_insert`, both `map_read_js` circuits, and the
inline `ledger_map_lookup` fixture).

Versioned map wires classify correctly downstream (path-verified):
`version_row_json` copies the base row, so `balances@v<N>` keeps
`storage/role = "ledger"` and the `Map<...>` type → picked up by
`ledger_wire_refs_for_field` (direct_zkir_wire_program.ml:121-127, which
reads the DRAFT instruction rows' top-level `valueWrites`) →
`ledgerWriteWireIds` → `map_insert_map_wire_ledger_write`
(direct_zkir_emit.ml:8808-8813) passes per insert; `map_insert_map_wire`
(:8787-8802) finds each instruction's own map-shaped output wire;
`wire_table_refs_by_value_names` (:110-119) resolves each versioned name.

## BUG 2 — DATA-valued map lowering (Field widening)

Symptom `official-irsource-map-insert-value-type-unsupported`.
File: **only** `src/midnight/direct_zkir_emit.ml` (:8836-8857).
`map_insert_type_width_blocker` and `map_insert_type_widths` now route
through `field_byte_widths_for_identity_type` (:2526-2528, the Field
identity path, `Some "Field" -> Ok [32]`) instead of plain
`field_byte_widths_for_type` (:2505-2514). MapData lowers its value boundary
to `"Field"` (`compact_type_of_map_type`, backend.ml:572-575 and
midnight_ir.ml:466-469), so a DATA-map insert's value widths are now
`Ok [32]` instead of the unsupported-type blocker. The general scalar
table `field_byte_widths_for_type` stays narrow per its scoping comment
(:2516-2517); the widening is scoped to the map-insert checks. The
key side of Bytes/Uint maps is behavior-identical (Bytes<32>/Uint<64> are
not "Field", so they fall through to the scalar table as before); a
hypothetical Field-typed map KEY widens symmetrically.

Residual, expected, NOT part of the two bugs: a `USAGE DATA` value wire is a
raw-data wire (`raw_data_wire`, direct_zkir_emit.ml:3173-3174: type Field +
usage DATA), whose proof-input plan is `Wire_blocked
data_boundary_semantics_blocker` (:4993-4996) → the circuit still carries
`official-irsource-data-boundary-semantics-not-lowered` (the DEMO REPORT's
other blocker, E3 scope) and the value wire's memory widths stay unbound, so
`wire_widths` (:8970/:8980-8982) may add `official-irsource-type-unsupported`
for that wire. Both are the DATA-identity/boundary-semantics gap, distinct
from the two bugs fixed here; the phase-2 goldens will pin the exact
resulting blocker list for `map_data_insert`.

## New fixtures (authored; goldens NOT written — see "Not done")

- `test/golden/midnight/map_insert_twice/map_insert_twice.cabol` — two
  top-level inserts, distinct variable keys (two linkage octet-vectors) =
  the DEMO REPORT's "distinct-keys variant": must pass with per-generation
  wires (`balances@v1`/`balances@v2`). The same-key variant is the
  duplicate-KEY policy's job and is deliberately NOT duplicated here.
- `test/golden/midnight/map_data_insert/map_data_insert.cabol` —
  `MAP-OF BYTESTRING TO DATA` + `USAGE DATA` linkage value, single
  disclosed insert (v5 shape from the DEMO probes, minimized to
  map_insert_abi style) — exercises the Field widening.

Both mirror `map_insert_abi.cabol` (single ENTRY-POINT, MOVE ... WITH
DISCLOSURE, EXIT-CIRCUIT). IR-level diagnostics verified clean by path
reading: `map_value_assignment_diagnostics` expects `KindField` for MapData
(midnight_ir.ml:1351) and a `USAGE DATA` decl has compact type `"Field"`
(midnight_ir.ml:501-502) → KindField = KindField, no diagnostic (the exec
render asserts `ir.diagnostics = []`).

## Not done (owned by the phase-2 transcript cell)

- No test execution of any kind (phase-1 rule). In particular
  `test_midnight.exe` was built, never run.
- The four golden JSONs were NOT authored — I cannot run the binary, so any
  content would be fabricated. The phase-2 cell generates them by
  registering the families and running with `CABOL_MIDNIGHT_EXEC_GOLDEN_WRITE=1`
  / `CABOL_MIDNIGHT_ABI_GOLDEN_WRITE=1` (both create missing files:
  test_midnight.ml:44942-44944, :45016-45018).
- Family registration in `test_midnight.ml` and `mzkr_readiness_inventory.ml`.

## Escalations / heads-up for the phase-2 cell

1. `test/test_midnight.ml:70349-70367` (`test_fu1_map_handle_blocked`) pins
   the OLD BUG-1 behavior and WILL fail post-fix: for `fu1_double_insert`
   the marker flips to `versioned = [balances → 2]`, `blocked = []`, and
   `@v` names appear in the draft. The test needs updating to pin the new
   per-generation-wire behavior (rename suggested: map inserts version per
   generation). This is the intended semantic flip, not a regression.
2. Family registration: add `map_insert_twice` and `map_data_insert` to
   `midnight_exec_families` (test_midnight.ml:44981-45000, after
   `map_read_js`) with ABI golden tests in the map_insert_abi pattern
   (:44957-44958), and to `mzkr_readiness_inventory.ml`. Golden JSONs to
   regenerate: `contract.midnight-exec.json.golden` +
   `contract.midnight-abi.json.golden` in both new family dirs.
3. Expected post-fix blocker surface for `map_data_insert`: the
   `official-irsource-map-insert-value-type-unsupported` code must be GONE;
   `official-irsource-data-boundary-semantics-not-lowered` (and possibly
   `official-irsource-type-unsupported` on the raw-data value wire) is
   expected to REMAIN (open DATA-identity item, not one of the two bugs).
   Pin accordingly.
4. Existing-family golden stability predicted: no registered family has >1
   insert per circuit (scanned all `test/golden/midnight/*/*.cabol` and all
   inline sources), so no existing exec/abi/draft golden should move.
   Inline two-insert sources other than `fu1_double_insert`
   (test_midnight.ml ~:50056/:50103/:50354/:50399/:59589) assert only IR
   diagnostics / compact emission — unaffected. The
   `ledger_map_proof_output` replay fixture (replay_file.ml:695-714) is
   two-insert but its contract comes from `midnight_abi_json` (IR-level,
   backend.ml:15064-15110), which my changes do not touch; counts stay
   2/0/2/0.
