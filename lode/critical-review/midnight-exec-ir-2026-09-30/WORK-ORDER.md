# WORK ORDER — Lane R: backend exec-IR emitter (feeds Lane E)

**Date:** 2026-09-30 · **Implementor:** mus · **Controller:** kimi (architecture + supervision)
**Plan of record:** `lode/MIDNIGHT-DIRECT-DEPLOY-PLAN.md` v2 — §"Architecture
decision" (lines ~96-122, the exec-IR content contract) and §"Lane R"
(lines ~179-188).
**Prior dossiers (read first):**
`lode/critical-review/zkir-ir20-compat-2026-09-30/` (G0/G1),
`lode/critical-review/midnight-direct-deploy-2026-09-30/` (G2 — esp. §10
"Lane E must know": executor template sites, witness shape, descriptor needs).

## Mission

Emit a new structured artifact `contract.midnight-exec.json` from the CABOL
Midnight backend — the execution-facing IR that Lane E's generic JS executor
will interpret. Today's `contract.midnight-ir.json` is declaration-plus-
string-bodies only and cannot drive an executor (analysis dossier, review
item 1). The exec-IR derives from the **same backend AST** that feeds the
ZKIR emitter — single source of truth, so the JS↔ZKIR semantic lock becomes
a shared-AST property.

## Required schema content (per plan §Architecture decision)

1. **Type-descriptor tables** — every type the executor must construct at
   runtime (tuple/Either/address/bytes descriptors etc., cf. Lane D §10).
2. **Ledger cell layout** — cell indices in declaration order, each cell's
   type descriptor ref + initial-value program.
3. **Per-circuit statement/op programs** — the `push`/`ins`/`dup`/`idx`/
   `popeq` query programs over encoded `StateValue`s, mirroring what
   compactc's executor emits per circuit (conformance source:
   `build/midnight-testnet-spike/compact-out-ref/contract/index.js` —
   executor bodies ~lines 84-143 and 253-410 for the bulletin board).
4. **Witness invocation points** — which witness each circuit calls, when in
   the transcript, and its return shape (e.g. `[privateState, secretKeyBytes]`).
5. **Transcript op ordering** and **public-input declaration order**.
6. **Gas/cost-relevant structure** — whatever compactc's executor uses to
   compute `gasCost`/running costs (Lane E's G3 conformance needs matching
   values; if a component cannot be derived from the AST, mark it
   `"unavailable": true` with a note rather than inventing it).

Schema design rule: JSON, versioned (`"execIrVersion": 1`), self-describing
field names, no string-embedded code. Document the schema in the dossier as
`SCHEMA.md` with one fully annotated example (the bulletin board).

## Implementation

- New emitter module `src/midnight/exec_ir_emit.ml` (+ dune wiring), hooked
  into the backend emit path so `contract.midnight-exec.json` is written
  alongside the existing artifacts for `COMPILER-TARGET MIDNIGHT-ZKIR-V1`
  compiles. Follow the existing emitter's structure/conventions; reuse its
  AST access patterns. Keep the hook minimal and non-breaking (artifact is
  additive; no existing artifact content changes).
- You may touch: `src/midnight/exec_ir_emit.ml` (new), `src/midnight/dune`,
  `src/midnight/backend.ml` (hook only), `test/` midnight golden files
  (additive: new golden artifact per family).
- Golden coverage: emit for the full midnight golden family set
  (`privacy_bulletin_board`, `pure_hash_commitment`, `scalar_public_return`,
  `field_public_return`, `ledger_group_leaf_read`, `ledger_read_abi`,
  `disclosed_scalar_ledger_write`, `vector_boundary`, and the R7 loop
  families if their shapes support it — record any family that cannot emit
  yet and why). Blocked families (map membership etc.) stay blocked — say so.

## Validation

- Golden tests for the new artifact (existence + schema invariants: version
  field, cell-count matches ledger declarations, circuit IDs match the ZKIR
  candidate's circuit set, descriptor refs resolve).
- A cross-check (script or test) that the bulletin-board exec-IR's per-circuit
  op programs match the operation list in the corresponding `.zkir` texts
  (same operations, same order — the semantic lock).
- Suite green: `dune build -j 1`, then the midnight test targets. Note the
  known pre-existing 600s timeout (`official direct external proof tool
  lifecycle`, reproduced on pristine baseline — not yours to fix; if it
  times out, verify it also times out without your diff and move on).

## Boundaries

- Files you may touch: only those listed above. Never: `examples/**/*.uplc`,
  `corpus-idiomatic/`, `CLAUDE.md`, other `src/**`, `migration-ledger.json`,
  other campaigns' dossiers.
- Scratch under `build/midnight-direct/exec-ir/`. **No git commits.**
- Load discipline: `dune build -j 1`; check `sysctl -n vm.loadavg`, hold
  heavyweight steps if 5-min avg > 40.

## Dossier + report

`SCHEMA.md` (the schema, annotated example) + `EVIDENCE.md` (per-family
emission status, golden results, cross-check output, suite state) in this
directory. Report when done or on a design fork you cannot resolve from the
plan (especially: any schema content that the backend AST genuinely cannot
provide — list precisely what's missing; Lane E's feasibility depends on it).
