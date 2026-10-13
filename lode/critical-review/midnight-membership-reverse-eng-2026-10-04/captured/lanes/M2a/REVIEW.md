# Lane M2a REVIEW — JS executor map-op programs + F1/F2

**Reviewer:** m2a-reviewer subagent (GLM-5.3, fresh context, not the author).
**Date:** 2026-10-05. **Reviewed state:** working tree at
`integration/corpus-idiomatic-translation-20260917` (uncommitted lane +
controller follow-ups, per `git status`).

**Verdict: ACCEPT** — every check the ask names passes with evidence; the
op programs are parameter-exact against the captured compactc bytes, F1 is
correctly implemented against the producer's construction, the goldens
carry only lane consequences, and all four named suites (plus the lane's
e2e suite) re-ran green. Findings below are low/informational only; none
block merge.

## Checks run (this session)

1. **Normative sources read:** ANALYSIS.md §2.1 (op-program rows +
   absent-read row); `SCRATCH/midnight-membership-re-2026-10-04/analysis/
   op-tables.md` in full (init :45–56, C1 insert :92–102, C1 read
   :104–113, cross-cutting invariants :242–248); `lode/critical-review/
   midnight-exec-ir-2026-09-30/SCHEMA.md` (post-edit, diff read);
   `lanes/M1/REVIEW.md` (F1/F2 definitions); `lanes/M2a/REPORT.md`.
2. **Byte-captured compactc read directly:**
   `SCRATCH/.../contracts/C1-map-rw/out/contract/index.js` lines 176–183
   (constructor map-init) and 192–229 (insert + read circuits) — the
   primary fidelity oracle, not just op-tables' prose.
3. **Code read in full:** the complete `git diff HEAD` for
   `src/midnight/midnight_js_package.ml` (all hunks), `src/midnight/
   exec_ir_emit.ml` (all 3 hunks), `test/test_midnight.ml` (all 6 hunks),
   `src/midnight/mzkr_readiness_inventory.ml` (1 hunk), both package
   golden pairs, SCHEMA.md; the current embedded descriptors/runner/
   contract sources and the map arms of `exec_ir_emit.ml`
   (:652–682, :694–760, :1004–1030, :1377–1429, :1182–1224); the producer
   `direct_zkir_draft.ml:505–620` (inputWireIds / mapInputWireId /
   keyInputWireId construction).
4. **Build (separate dir, per instructions):**
   `direnv exec . dune build -j 1 --build-dir _build-mre
   test/test_midnight.exe` → exit 0, no warnings.
5. **Ask's check suites re-run** (`OUNIT_RUNNER=sequential
   _build-mre/default/test/test_midnight.exe -only-test '<suite>'`;
   suite names confirmed against `-list-test` first — indices 249/250/
   251/611 all present exactly as the ask spelled them, no shift):
   - `Midnight backend:249:exec-IR goldens match` → `Ran: 760 tests in:
     4.57 seconds.` / `OK: Cases: 760 Skip: 759`, exit 0.
   - `Midnight backend:250:exec-IR schema invariants` → `Ran: 760 tests
     in: 7.77 seconds.` / `OK: Cases: 760 Skip: 759`, exit 0.
   - `Midnight backend:251:exec-IR/ZKIR cross-check` → `Ran: 760 tests
     in: 20.89 seconds.` / `OK: Cases: 760 Skip: 759`, exit 0 (includes
     the pinned skip-set assert with the two new map_read_js entries).
   - `Midnight backend:611:midnight-js package emitted` → `Ran: 760
     tests in: 0.31 seconds.` / `OK: Cases: 760 Skip: 759`, exit 0.
6. **Supplementary (not one of the ask's four; the lane's own e2e):**
   `Midnight backend:252:map-read-js executor (Lane M2a)` → `Ran: 760
   tests in: 1.06 seconds.` / `OK: Cases: 760 Skip: 759`, exit 0 — this
   runs the pinned executor bytes through node against the harness
   `@midnight-ntwrk/compact-runtime`, covering insert-then-read = 41,
   cross-circuit state mutation = 41, and absent-read
   `expected a cell, received null`.
7. **Digests independently recomputed** (python sha256 over the three
   extracted `{|…|}` string literals of the working file):
   descriptors `dcecf81b…6ef405`, runner `3424a203…98987`, contract
   `21cc95c9…9f6d8` — all three equal the header comment, the
   `executor_source_digests` list, and the `midnight_package_executor_pins`
   test pins. The 611 suite passing is the same check again, executed.

## 1. Op-program fidelity (core claim) — exact on all three shapes

Compared parameter-by-parameter against the captured C1 `index.js` bytes
(check 2), not only the op-tables prose:

- **Constructor map-init** (`mapInitProgram`, runner.mjs in
  `midnight_js_package.ml:336-347`) vs C1 index.js:176–183:
  `push{storage:false, newCell({value: dcell.toValue(cell),
  alignment: dcell.alignment()}).encode()}`;
  `push{storage:true, newMap(new StateMap()).encode()}`;
  `ins{cached:false, n:1}`. Captured: same three ops, same storage flags,
  same `_descriptor_6` (Uint<8> = dcell) key cell, same empty-StateMap
  storage operand, same single uncached ins. **Verdict: exact.**
- **Map read** (`mapReadProgram`, :355-374) vs C1 index.js:212–229:
  `dup{n:0}; idx{cached:false,pushPath:false,path:[{tag:'value',
  value:{value,alignment}} of dcell fieldIdx]}; idx{cached:false,
  pushPath:false,path:[{tag:'value', value: dkey-encoded key}]};
  popeq{cached:false, result:undefined}`; result bound via the VALUE
  descriptor's `fromValue` (`cx.env[s.into] = dvalue.rt.fromValue
  (res.value)` = captured `_descriptor_1.fromValue(…).value`). **Verdict:
  exact.**
- **Map insert** (`mapInsertProgram`, :381-405) vs C1 index.js:192–208:
  `idx{cached:false, pushPath:TRUE, path:[value dcell fieldIdx]}`;
  `push{storage:false, newCell(dkey key).encode()}`;
  `push{storage:true, newCell(dvalue value).encode()}`;
  `ins{cached:false,n:1}; ins{cached:true,n:1}`. Key uses the KEY
  descriptor (captured `_descriptor_0` Bytes<32>), value the VALUE
  descriptor (captured `_descriptor_1` Uint<64>), both `path`/cell
  entries are `{tag:'value', value:{value,alignment}}` per the op-tables
  cross-cutting invariant (:242-248). **Verdict: exact.**

The one intentional representational difference — compactc binds `k_0`/
`v_0` as JS function args, the executor resolves them from env wires via
`envGet` + `checkValue` — is the established exec-IR convention
(`query-write`'s `valueWire`), and does not touch the op programs handed
to `queryLedgerState`. Runtime confirmation beyond the static diff:
suite 252's three cases pass against the real compact-runtime (insert
round-trips 41n; the mutation persists across circuit calls through the
`ins{cached:true}` state-array write-back; absent read throws the
runtime's own error).

## 2. F1 — map-lookup key from the closure-prewritten input wire: fixed

- Producer shape verified: `direct_zkir_draft.ml:516-521` sets
  `inputWireIds = child_expression_input_wires` (when non-empty) and
  `:558-560` draws `mapInputWireId`/`keyInputWireId` from that same list
  (first/second child wire) — so `input_wires` = `[mapOperandWire;
  keyWire]` by construction, and element 2 is exactly the old
  `row.key_wire`.
- `emit_eval_closure` rewrites: `exec_ir_emit.ml:1207-1208` builds
  `expr_row = { row with input_wires = rewrite row.input_wires }` where
  `rewrite` runs over the FULL closure `subst` (which ledger dups write
  into at `:1140` — `dup_emitted_row ~stale:false` adds to `subst` only),
  then `:1221` passes that pre-rewritten row to `emit_eval_row`.
- The new arm (`:1016-1029`) takes `key_wire` from `row.input_wires`
  (second element) — the pre-rewritten wire — and keeps `row.map_wire`
  only as the `Some _map_wire` malformed-shape guard. This is precisely
  M1 REVIEW F1's prescribed fix and the same convention as the other
  consuming arms (the map-insert arm achieves the equivalent via the
  returned full `subst` at `:1383-1387`). **Fixed as specified.**
- **F3 (new, bundled here)** is sound and correctly scoped:
  `map_cell_for_lookup` (`:665-682`) walks `row.children` to the operand
  reference row and resolves the cell from ITS input wire — the ledger
  map wire (name-stable: `subst` rewrites output wires only, so the
  table row's input wire stays the ledger wire even after a dup). The
  draft code at `:559` confirms `mapInputWireId` is the operand's
  expression wire, which is nameless — the old `map_cell_for_wire
  (mapInputWireId)` could not have worked. The e2e suite (252) and the
  golden render (249) both exercise the fixed path.

## 3. JS quality

- Style matches the module throughout: `RT.CompactError` with the
  `cabol-compact-executor:` prefix, `lookupDescriptor`/`checkValue`
  reuse, `where`-qualified messages, comment blocks citing SCHEMA/
  ANALYSIS/op-tables like the pre-existing Lane E sources. The bundled
  golden output (`function mapInitProgram…` — `export ` stripped) shows
  the new sources pass the existing `strip_module_syntax` shape check.
- Insert state mutation is delegated to `RT.queryLedgerState` (the
  compact-runtime applies the `ins` write-back), not reimplemented —
  correct compact-runtime mirroring; proven cross-circuit by 252 case 2.
- Absent-read: no default-value path exists anywhere; the executor adds
  nothing around the runtime's own throw, and the test pins the exact
  captured string `expected a cell, received null` (matches ANALYSIS
  §2.1's C3 row verbatim).
- No debug leftovers: `grep -n "console\.\|debugger\|TODO\|FIXME\|XXX"`
  over `midnight_js_package.ml` → no hits.
- Digests consistent three ways (header, module list, test pins), each
  independently recomputed by me and re-asserted by suite 611 (check 7).
- F2 marker plumbing (`__ledgerMapRef`) is documented at all three sites
  (envGet :150-159, evalExpr reference case :180-186, runCircuitBody
  :517-545) and fails closed at every value-consumption site because the
  guard lives inside `envGet` itself.

## 4. Golden honesty

- **New family** `test/golden/midnight/map_read_js/` is untracked-new;
  no tracked golden changed besides the four package-golden files
  (`git status -- test/golden/` confirms). Suite 249 passing proves the
  golden is render-exact (not hand-edited); the body/transcriptOrder
  match the fixture's two circuits and the report's §1d description
  (insert → map-ref eval → read → return; read_balance absent-read path).
- **Package goldens** (`privacy_bulletin_board`, `pure_hash_commitment`):
  the two `package.index.js.golden` diffs are byte-identical to each
  other after normalizing the digests (verified by diffing the two
  ±-line streams), contain exactly the embedded-executor change (map
  descriptor arm, envGet/evalExpr/runCircuitBody F2 legs, three op
  builders, two map step kinds, constructor map-init, currentQueryContext
  write-back) plus the forced `executorDigestSha256` bumps; the only
  removed lines are the ones those edits replaced. `contract-info`
  goldens changed exactly two digest fields each
  (`entrypointDigestSha256` — differs per family, `executor.digestSha256`
  — same new value in both); `execIrDigestSha256` unchanged in both,
  i.e. these families' exec-IR did not change. Nothing smuggled in.
- **MZK-R matrix**: exactly one added line `"golden:map_read_js";` in
  sorted position (`mzkr_readiness_inventory.ml:211`).
- **Package test regen path**: `CABOL_MIDNIGHT_PACKAGE_GOLDEN_WRITE=1`
  writes to exactly the two paths the asserts read
  (`package.index.js.golden`, `package.contract-info` ^ `info_suffix` =
  `package.contract-info.minor1.json.golden` — the fixed, suffix-correct
  form), opt-in, before the byte asserts — same convention as the
  ABI/EXEC golden-write vars. Minimal.
- **No test weakened**: the `test_midnight.ml` diff is additive
  throughout (family registration with dated comment, two pinned skip
  entries for the still-blocked ZKIR side, digest pin updates forced by
  the source change and independently verified, the new 252 test, the
  regen path, suite registration). The cross-check skip-set assert still
  pins both directions (suite 251 green with the entries).

## 5. SCHEMA.md controller updates match the behavior

All four edit sites check out against the code: §2 constructor note
("map cells initialize like compactc's constructor init op program") =
`initialState` pass-2 `mapInitProgram` dispatch; §3.1 `query-map-read`
("op program is dup/idx-field/idx-key/popeq with compactc-exact
parameters; absent keys fail closed … 'expected a cell, received null'")
= `mapReadProgram` + observed runtime error; `query-map-insert`
("idx-pushPath/push/push/ins/ins-cached, then the local state mutation")
= `mapInsertProgram` + runtime write-back; the new §3.1 note (F2:
ledger-map reference binds a non-readable reference, envGet rejects it
as a value) = the three JS sites. The earlier controller commit's map
descriptor/step vocabulary (SCHEMA :41-44, :76, :134-145) is present and
consistent with the emitted golden.

## Findings

- **L1 (low, observation — healed pre-existing drift):** at HEAD the
  header digest comment said contract.mjs `1c0ca41c…` while the enforced
  `executor_source_digests` pin said `0a1c685f…` — I hashed HEAD's
  embedded contract source and the pin (`0a1c685f…`) was the correct
  one, i.e. the header comment was stale before this lane. M2a updates
  both to `21cc95c9…`, so header and pins now agree. No action needed;
  recorded so the healed drift isn't mistaken for a lane inconsistency.
- **L2 (low, recorded limitation — not a defect):** `ledger()` getters
  are still scalar-shaped; for a map cell the getter's `desc.rt.fromValue`
  hits the map arm's fail-closed codec ("no scalar value codec") instead
  of exposing compactc's accessor surface (`member`/`size`/`isEmpty`/
  `iter`, op-tables :115-154). Fail-closed, lazily (the getter is only
  built, not called, when a witness context is created); the report's
  "Not done" already lists the accessor op shapes. Keep visible for the
  lane that adds them.
- **L3 (low, pre-existing, honestly recorded in the report §4):** the F4
  write-back covers `currentQueryContext` only; the witness step's
  `currentPrivateState` mutation on the per-call spread copy still does
  not propagate to the caller's context (same defect class). No map
  relevance; the report records it. Controller should keep it on the
  books so it is not rediscovered as new.
- **L4 (informational):** map-ness is now predicated in two places — the
  emitter decides via the cell's `desc_key` (`exec_ir_emit.ml:710`) and
  the runner via `w.role === 'ledger' && descriptor kind === 'map'`
  (`midnight_js_package.ml:540-544`). Both derive from the same interned
  descriptor table today (the golden's wire-0003 carries descriptor d2,
  kind map), so they cannot disagree in practice, but a future producer
  change that decouples wire descriptors from cell descriptors would
  split the predicate. Not actionable now.

## Positives worth recording

- Fidelity work is verifiable at three independent layers in this
  review: static diff vs captured bytes, render-exact golden (249), and
  live compact-runtime execution (252) — including the absent-key and
  cross-circuit-state cases, which are exactly the two behaviors an
  op-shape-only implementation usually gets wrong.
- F1's fix is the module-convention-correct one (pre-rewritten input
  wires) rather than a local patch, and F3 shows real first-fixture
  debugging with the fail-closed golden never landing in the tree.
- The skip-set pinning for the still-blocked ZKIR side (both map_read_js
  circuits) keeps the 251 lock honest instead of un-gating E6 early.
- Golden hygiene is exemplary: family-identical executor diffs across
  both package goldens and unchanged `execIrDigestSha256` values make
  the "only lane consequences" claim mechanically checkable.
