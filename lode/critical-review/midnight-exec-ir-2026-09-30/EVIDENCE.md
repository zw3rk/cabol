# Lane R EVIDENCE — backend exec-IR emitter (schema-defining for Lane E)

**Date:** 2026-09-30 · **Implementor:** mus · **Work order:** `WORK-ORDER.md` (this dir)
**Plan of record:** `lode/MIDNIGHT-DIRECT-DEPLOY-PLAN.md` v2, Lane R +
Architecture decision (§96-122). **Requires:** Lane D §10 (executor notes,
consumed as requirements). **No commits** (controller reviews).
**Schema:** `SCHEMA.md` (this dir) — normative for Lane E.

## 1. Task 1 — AST capability inventory: DONE (no design fork)

| Schema need | Backend source | Verdict |
|---|---|---|
| Type descriptors | wire-table `type` strings (`Uint<N>`, `Bytes<N>`, `Boolean`, `Field`) + `ir` declaration types | ✓ complete |
| Cell layout + order | `ir.declarations` (`storage=Ledger`, flattened, in order) | ✓ = compactc cell order (verified vs managed ref) |
| Cell initials | structured `declaration.value : operand option` (int/literal/bool/LOW-VALUES/None) | ✓ complete |
| Per-circuit op programs | wire `expressionProgram`/`operationProgram` rows (opcodes, operators, literals, wire refs, expr DAG) | ✓ complete |
| If/else arm structure | `ir.circuit.body` nesting + verified 1:1 lockstep with flat wire rows (flattened counts match exactly, incl. 2056/2056 on r7_dyn_varying) | ✓ complete |
| Witness points | `host-call` rows (target, args, return wire+type) + `ir` HostCall verify | ✓ complete |
| Transcript order | op execution order + per-step kinds | ✓ derived |
| Public-input order | `ir` public_args declaration order | ✓ complete |
| Gas/cost | compact-runtime: `gasCost` accrues **exclusively** in `queryLedgerState` (`circuit-context.js`); all builtins pure | ✓ derivable, no new data |
| Reject codes/reasons | `ir` Reject + row verify | ✓ complete |

**No `unavailable`-by-necessity content**: everything §1-§6 of the schema is
derivable. `unavailable` triggers exist only for genuinely unmappable input
(unknown kinds, map/group-composite types, `display`, intra-closure ledger
multi-use).

## 2. Task 2 — Emitter: DONE

- `src/midnight/exec_ir_emit.ml` (~1450 lines) + `.mli`
  (`to_yojson`/`render`/`to_yojson_from_wire_program`).
- `src/midnight/dune`: module wired. `src/midnight/backend.ml`: 3-line hook
  (file var + `Exec_ir_emit.render ir` write + `midnightExec` manifest entry).
- Architecture: `render ir` consumes `ir` + `Direct_zkir_wire_program.to_yojson ir`
  (the established stage-composition convention — same call shape
  `Direct_zkir_emit` uses for the encoder input). No second frontend: all
  expression lowering is reused from the wire program; only `pad(N,…)`/
  integer constants are resolved (parsed, never embedded as strings).
- Key mechanisms: ir/wire lockstep with per-statement verification (target
  names, reject codes, host targets, return types — mismatch fails closed);
  expression-closure interleaving (reads observe prior writes); per-encounter
  ledger-read duplication with `#k` fresh wires + substitution (compactc
  re-queries per use site); in-closure multi-use guard
  (`exec-ir-shared-ledger-use`, untriggered); fail-closed `unavailable`
  circuits (never partial programs).
- Additive: no existing artifact content changes (manifest gains one key;
  no test enumerates manifest keys — verified).

## 3. Task 3 — Golden coverage: DONE (13 ready, 1 blocked-as-designed)

`contract.midnight-exec.json.golden` blessed for all 14 families
(`CABOL_MIDNIGHT_EXEC_GOLDEN_WRITE=1`, diffs reviewed):

- **ready**: privacy_bulletin_board (2 circuits), pure_hash_commitment,
  scalar/field_public_return, ledger_group_leaf_read, ledger_read_abi,
  disclosed_scalar_ledger_write, vector_boundary, **all 5 R7 families**
  (incl. r7_dyn_varying: 8719 steps, 2056 lockstep-verified ops).
- **partial (blocked, honest record)**: `map_insert_abi` →
  `update_balance` unavailable (`exec-ir-cells-unavailable:
  unknown-compact-type Map<Bytes<32>, Uint<64>>`). Map membership stays
  blocked per WO; the source additionally fails CLI validation (TYPE004),
  so no end-to-end artifact exists for it.

Reviewed by hand: bboard `post_message` body matches SCHEMA's annotated
example step-for-step (modulo the faithful extra env-copy eval the wire
program carries); read_status arms carry the `#1` duplication with correct
substitution; map golden pins the blocked shape.

## 4. Task 4 — Validation: DONE (3 tests, all green)

- `exec-IR goldens match`: 14/14 byte-pinned.
- `exec-IR schema invariants`: version pin; cells ⟺ ledger decls (+contiguous
  indices); circuit ids ⟺ ir set; every `descriptor`/`wire`/`into`/
  `valueWire`/`targetWire`/`conditionWire` ref resolves; transcript seqs
  contiguous; partial contracts have all-unavailable circuits + notes.
- `exec-IR/ZKIR cross-check` (the semantic lock, vs independent
  `render_official_text`): per ready circuit, `#persistent_hash` and
  `#assert` equal the exec hash/fail step counts, and hash evidence precedes
  the first output. Skip set pinned to the 4 R7 circuits with no ZKIR
  candidate (blockers recorded: dynamic-unroll/range-policy/dependency-cycle)
  + map — new skips fail loudly.

Deliberate scope notes (documented, not gaps): output-count and
assert-before-output rules were designed but REJECTED after measurement —
`output` packing is alignment-dependent (Uint-write→1, Bytes<32>→2,
Bytes<12>→1, bboard 3-writes→6) and clear_message's auth assert follows an
output in ZKIR constraint order. The lock anchors on operations (hash/assert
presence + order), which is what the levels share. Output-encoding
correspondence is open for Lane E/G3.

## 5. Task 5 — Lane E handoff: DONE

`SCHEMA.md` §1-§7 + annotated `post_message` + §10-adjacent rules (64-byte
post arg validation, witness return shape, private-state shape carried from
Lane D §10 — all representable: args carry descriptors, witness steps carry
return descriptors, no private-state content needed beyond the existing
`{secretKey}` convention).

## Suite gate

`dune build -j 1` green. `test_midnight.exe`: 712 tests (709 + 3 new) —
**711 pass, 0 errors, 0 failures, 1 timeout**, the timeout being the known
pre-existing `Midnight backend:31:official direct external proof tool
lifecycle` 600 s hang (Lane K finding, baseline-reproduced, unrelated to
this lane — this lane's diff cannot alter that test's path).

## Files touched (this lane only)

- `src/midnight/exec_ir_emit.ml` + `.mli` (new), `src/midnight/dune`,
  `src/midnight/backend.ml` (hook), `test/test_midnight.ml` (3 new tests +
  registration), 14 goldens under `test/golden/midnight/*/`, this dossier
  (`SCHEMA.md`, `EVIDENCE.md`). No other files.
