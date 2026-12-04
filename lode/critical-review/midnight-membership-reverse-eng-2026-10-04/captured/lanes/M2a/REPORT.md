# Lane M2a REPORT — E2: transcript op programs + E3 groundwork (JS executor side)

**Lane:** M2a of WO-MAP-EMISSION (per LANES.md "E2 + E3"; the runtime-driver
artifact producer is `src/midnight/midnight_js_package.ml` — LANES
contradiction note 3). **Date:** 2026-10-04.
**Branch:** `integration/corpus-idiomatic-translation-20260917`.
**ACL used:** `src/midnight/midnight_js_package.ml`,
`src/midnight/exec_ir_emit.ml` (+ `.mli` — unchanged, no new exports),
`test/golden/midnight/map_insert_abi/contract.midnight-exec.json.golden`
(unchanged — no map-lookup in that fixture),
`test/golden/midnight/map_read_js/{map_read_js.cabol,
contract.midnight-exec.json.golden}` (new), `test/test_midnight.ml`
(additive), this report dir.

## 1. Changes

### 1a. `src/midnight/midnight_js_package.ml` (embedded executor, E2)

Reads grounded in: ANALYSIS.md §2.1 (op programs + absent-read row),
op-tables.md :37–56 (init) :92–113 (insert/read shapes) :242–248
(cross-cutting invariants), M1 REVIEW F2/F5, and a node probe against the
harness's own `@midnight-ntwrk/compact-runtime` (below).

1. **descriptors.mjs — `buildDescriptor` gains the `map` arm.** Per SCHEMA
   §1 a map descriptor is a schema-level composite, never a runtime
   CompactType; the arm returns a fail-closed codec (`alignment`/`toValue`/
   `fromValue` all throw `CompactError`). Without it `loadExecIr` threw
   `unknown descriptor kind 'map'` at descriptor-table build time for ANY
   map contract (this is also why M1 REVIEW F5's "zeroValue throws first"
   was off in site: the throw happened earlier, at `buildDescriptorMap`).
   Op-program builders resolve `def.key.descriptor` / `def.value.descriptor`
   through the same table.
2. **runner.mjs — new op-program builders** (verbatim compactc 0.31.1
   shapes, op-tables.md):
   - `mapInitProgram(cell, dcell)` — `push{storage:false,Cell(fieldIdx)};
     push{storage:true,newMap(new StateMap())}; ins{cached:false,n:1}`
     (op-tables "Map field", :45–56);
   - `mapReadProgram(cell, key, dkey, dcell)` — `dup{n:0};
     idx{cached:false,pushPath:false,path:[value fieldIdx]};
     idx{cached:false,pushPath:false,path:[value key]};
     popeq{cached:false}` (C1 read, :104–113);
   - `mapInsertProgram(cell, key, value, dkey, dvalue, dcell)` —
     `idx{cached:false,pushPath:true,path:[value fieldIdx]};
     push{storage:false,Cell(key)}; push{storage:true,Cell(value)};
     ins{cached:false,n:1}; ins{cached:true,n:1}` (C1 insert, :92–102);
   - shared `cellPathEntry`/`valuePathEntry` encode `{tag:'value',
     value:{value,alignment}}` AlignedValues (op-tables :242–248 invariant).
3. **runner.mjs — `runSteps` consumes the M1 step kinds:**
   - `query-map-read`: resolves the map descriptor (fail-closed unless
     `kind==='map'`), the key/value sub-descriptors, the key value from
     `envGet(cx.env, s.keyWire)` (unbound → CompactError) validated through
     the key descriptor's `checkValue` (not-a-plain-value → CompactError;
     a leaked map-cell reference included), runs `mapReadProgram` through
     `RT.queryLedgerState`, binds `dvalue.rt.fromValue(res.value)` to
     `into` — mirroring how scalar `query-read` binds via `fromValue`.
     **ABSENT-READ SEMANTICS:** the fail-closed comes from the runtime
     itself — probe (this lane, harness node_modules,
     `@midnight-ntwrk/compact-runtime` 0.16.x): reading an absent key
     throws `CompactError | Error: expected a cell, received null` inside
     `RT.queryLedgerState`, replicating the C3 capture exactly; the
     executor adds no default-value path.
   - `query-map-insert`: same descriptor/key/value validation, runs
     `mapInsertProgram`; the runtime applies the state mutation (new map
     with the key inserted). `mapWrite` metadata + `disclosure` are
     exec-neutral at the gather layer (same convention as the assign
     step's disclosure, SCHEMA §3.1).
4. **runner.mjs — F2 resolution (map-reference eval meaning).**
   `runCircuitBody` computes `ledgerMapWires` (ledger-role wires whose
   descriptor kind is `map`); `evalExpr`'s `reference` case returns a
   non-readable `{__ledgerMapRef: wire}` marker for those wires instead of
   throwing `unbound wire`; `envGet` rejects the marker wherever a value is
   required (`... is a ledger map cell reference, not a value`). Net: the
   emitted eval-reference step binds exactly once (SCHEMA §3.1), is not a
   transcript touch, and consuming a ledger-map wire as a value fails
   closed. Scalar ledger wires keep the unbound-wire throw. Comments on
   all three sites state the invariant in SCHEMA vocabulary.
5. **contract.mjs — constructor consumes the map-initial cell marker**
   (SCHEMA §2 / M1 REPORT §2 design): pass 1 skips `map-initial` cells (a
   map has no scalar zero); pass 2 dispatches on the marker and emits
   `mapInitProgram` — the exact op-tables "Map field" triple, one block per
   map field, matching the scalar cell init path's structure.
6. **contract.mjs — cross-circuit ledger-state write-back (new finding
   F4, §3 below):** after `runCircuitBody`, `makeCircuit` propagates
   `context.currentQueryContext` back to the caller's context object.
7. **Digest pins refreshed** for all three changed sources (header comment
   + `executor_source_digests`): descriptors.mjs
   `dcecf81b…6ef405`, runner.mjs `3424a203…98987`, contract.mjs
   `21cc95c9…9f6d8`.

### 1b. `src/midnight/exec_ir_emit.ml` (M1 review fixes + one new fix)

1. **F1 (M1 REVIEW, medium):** the `map-lookup` arm now takes the key from
   the closure-prewritten `row.input_wires` (second element;
   `inputWireIds` is `[mapWire; keyWire]` per
   `direct_zkir_draft.ml:517-523,559,604-605`), which `emit_eval_closure`
   rewrites through the full closure subst (`exec_ir_emit.ml:1172`) — the
   same convention as every other consuming arm. The raw payload
   `keyInputWireId` + `stale_subst` alone would miss a ledger-dup fresh
   wire recorded only in `subst`. `row.map_wire` is kept only as the
   malformed-shape guard.
2. **F2 (M1 REVIEW, low):** the map-reference eval arm's comment now
   defines the emitted-JSON ↔ executor agreement (non-readable ledger-map
   cell reference; envGet rejects it as a value; the field Idx folds into
   the consuming query-map-read/insert step). Emitted JSON shape unchanged.
3. **F3 (new, found rendering the first map-read fixture — medium):** the
   map cell cannot be resolved from the draft's `mapInputWireId`: that
   field is the map OPERAND's *expression* wire (`mapInputWireId =
   first_child_wire` of `child_expression_input_wires`,
   `direct_zkir_draft.ml:517-523,559,604`), which is nameless — the first
   render failed both circuits with `exec-ir-ledger-wire-nameless`
   (wire-0007/wire-0006). New `map_cell_for_lookup` walks the operand (the
   first child expression, a `reference` row) to its input wire, which IS
   the ledger map wire — the same shape the scalar read arm consumes. The
   pre-fix golden state was briefly blessed and immediately replaced; the
   tracked `map_insert_abi` golden never changed (`git diff test/golden/`
   empty).

### 1c. `test/test_midnight.ml` (additive, per the ask's one exception)

1. `midnight_package_executor_pins` — the changed digest lines only
   (contract.mjs; plus the descriptors/runner lines that changed as part of
   the same embedded-JS edit; ask's sanctioned exception).
2. `midnight_exec_families` += `"map_read_js"` (existing 14-family pattern;
   automatically covers 249 goldens / 250 invariants / 251 cross-check).
3. `midnight_exec_crosscheck_skipped` += `("map_read_js", "insert_and_read")`
   and `("map_read_js", "read_balance")` with a dated comment — both
   circuits carry a map-lookup, whose IrSource lowering still blocks
   unconditionally (E6 semantic blockers); exec side ready, ZKIR candidate
   not. Verified: 251 passes with these exact entries (the pinned-set
   assert would fail on any mismatch in either direction).
4. New test `"map-read-js executor (Lane M2a)"`
   (`test_midnight_map_read_js_executor`, suite position
   `Midnight backend:252`): end-to-end through the JS executor. It
   materializes the PINNED embedded executor sources
   (`Midnight_js_package.executor_sources`) into a temp dir — deliberately
   NOT the stale `build/midnight-direct/executor` copy the r7 driver
   reuses (that copy predates Lane A; out of lane ACL) — symlinks the
   Lane E harness `node_modules` for runtime resolution, renders the
   `map_read_js` exec-IR via `midnight_exec_render`, and asserts:
   - `insert_then_read_returns_readback` = 41 (initialState map-init →
     query-map-insert → query-map-read → popeq → fromValue → return);
   - `insert_mutates_shared_state` = 41 (`read_balance` on the same
     context observes the first circuit's insert);
   - `absent_read_fails_closed` = CompactError
     `expected a cell, received null` (fresh state, key never inserted).

### 1d. Fixture

`test/golden/midnight/map_read_js/map_read_js.cabol` — mirrors
`map_insert_abi` (one `BALANCES MAP-OF BYTESTRING TO INTEGER` ledger
field); `INSERT-AND-READ` moves the value into the map WITH DISCLOSURE
then `GOBACK RETURNING BALANCES(ACCOUNT-KEY)` (insert-then-read, returns
the read-back value); `READ-BALANCE` reads only (exercises the absent-key
fail-closed path and cross-circuit state visibility).

Golden (regenerated via `CABOL_MIDNIGHT_EXEC_GOLDEN_WRITE=1`, write pass
over all 15 families): descriptors d0/d1/d2(map)+dcell; cells `[BALANCES
index 0, initial {"kind":"map-initial"}]`; both circuits `status:"ready"`;
`insert_and_read` body = eval(key) → eval(value) → `query-map-insert`
(cell 0, d2, mapWrite{insert/assign/insert/false}, disclosure true) →
eval(reference → ledger map wire wire-0003 → wire-0007, the F2 bind) →
`query-map-read` (cell 0, d2, keyWire wire-0004, into wire-0006) →
return; transcriptOrder input×2 → insert(seq 2) → read(seq 3) → return;
`read_balance` = map-ref eval + key eval + query-map-read + return; notes
`[]`. No tracked golden changed (`git diff test/golden/` empty; write pass
touched only the new file).

## 2. Evidence (all commands run this session, sequential OUnit runner)

| Check | Command | Result |
|---|---|---|
| Runtime op semantics probe | `node /tmp/m2a-probe/probe.mjs` vs harness runtime | map-init/insert/read-present OK (roundtrip 41n); absent read throws `CompactError: expected a cell, received null` |
| Context persistence probe | `node /tmp/m2a-e2e/persist2.mjs` | A: same-object reuse persists (41); B1: `queryLedgerState` REPLACES `currentQueryContext` on the handed object; B2: second spread of the stale origin throws `expected a cell, received null`; C: write-back restores 41 |
| Build | `direnv exec . dune build -j 1 --build-dir _build-mre test/test_midnight.exe` | exit 0, no warnings |
| Golden bless | `CABOL_MIDNIGHT_EXEC_GOLDEN_WRITE=1 … -only-test 'Midnight backend:249:exec-IR goldens match'` | wrote only `map_read_js/contract.midnight-exec.json.golden`; tracked goldens untouched |
| **Ask's check 1** (exec-golden) | `OUNIT_RUNNER=sequential _build-mre/default/test/test_midnight.exe -only-test 'Midnight backend:249:exec-IR goldens match'` | `Ran: 760 … OK: Cases: 760 Skip: 759`, exit 0 |
| **Ask's check 2** (invariants) | `… -only-test 'Midnight backend:250:exec-IR schema invariants'` | `OK: Cases: 760 Skip: 759`, exit 0 |
| **Ask's check 3** (cross-check) | `… -only-test 'Midnight backend:251:exec-IR/ZKIR cross-check'` | `OK: Cases: 760 Skip: 759`, exit 0 (skip-set pin matches: map_read_js both circuits) |
| **Ask's check 4** (new family e2e) | `… -only-test 'Midnight backend:252:map-read-js executor (Lane M2a)'` | `OK: Cases: 760 Skip: 759`, exit 0 |
| Manual driver reproduction | `node /tmp/m2a-e2e/driver.mjs <exec.golden> results.json` | all three cases ok (41 / 41 / CompactError) |
| Observation: package test | `… -only-test 'Midnight backend:611:midnight-js package emitted'` | **FAILS**: `privacy_bulletin_board: contract/index.js bytes not equal` — expected, see ACL escalations |
| Observation: package official | `… -only-test 'Midnight backend:612:midnight-js package official populates proof bundle'` | exit 0 (does not compare index.js bytes) |
| Digest pins | inside 611 run, before the byte assert | module pins == test pins == sha256 of embedded sources (passed; failure below is the golden byte assert) |

## 3. Deviations / new findings

- **F3 (map-cell resolution)** — new M1-arm defect, fixed (§1b.3). Without
  it no map-read fixture can render; first bless of the golden briefly
  pinned the two-circuit `unavailable` state and was replaced in the same
  lane before review.
- **F4 (cross-circuit ledger-state divergence)** — pre-existing executor
  defect surfaced by the fixture's second case: `queryLedgerState`
  replaces `currentQueryContext` on the object it is handed (probe B1),
  and `makeCircuit`'s per-call `{...contextOrig, gasCost}` spread dropped
  that replacement, so any NEXT circuit call replayed from stale ledger
  state (scalar flows included — never observed because no prior exec test
  ran two ledger circuits against one context; r7 convergence is
  single-circuit). Fixed with the `initialState`-tail-style write-back
  (§1a.6; probe A/B2/C).
- **Fixture shape** — the ask says "whose circuit INSERTS then READS";
  `insert_and_read` is that circuit. A second minimal circuit
  (`read_balance`) exists to exercise the ask's ABSENT-READ requirement
  and F4 end-to-end (an insert-only contract cannot observe either).
- **JS-run harness** — a JS harness DOES exist (r7 convergence driver, node
  vs `build/midnight-direct/executor`), but that build copy is a stale
  pre-Lane-A snapshot outside this lane's ACL, so the new test
  materializes the pinned embedded bytes instead (same Lane E surface,
  digest-pinned). `midnight_exec_render` is reused for the exec-IR side.
- **SCHEMA.md not edited** (outside ACL): §2's "until then map cells fail
  closed" and §3.1's "op program built in Lane M2" are now stale in the
  direction of MORE support, and the F2 executor-side meaning
  (non-readable ledger-map reference) is new vocabulary. Recorded for the
  controller; the in-repo code comments cite SCHEMA sections as they now
  stand.

## 4. Not done / out of scope

- `member`/`isEmpty`/`size` op shapes (ANALYSIS §2.1 rows) — no IR
  statement or wire row kind exists (LANES scope note 6); not an M2a item.
- The Rust preimage adapter / E3 IR-side public-input wiring
  (`direct_zkir_emit.ml` phantom hashtables) — Lane M2b/E3 per LANES.
- E6 un-gating (`failure_surface_inventory.ml` phantoms,
  `ir_source_ready` for lookups) — untouched; the 251 skip entries pin the
  still-blocked ZKIR side honestly.
- `currentPrivateState` propagation across circuits (witness path) shares
  F4's class but has no map relevance and predates this lane — observed,
  not changed.
- Full `test/test_midnight.exe` suite not run — per the ask it is the
  script's gate; the named suites + observations above are this lane's
  scope.
