# EVIDENCE — R7-FOLLOWUP: direct-ZKIR value-wire SSA versioning

**Date:** 2026-10-01 · **Implementor:** mus · **Controller:** kimi · **No commits**
(work order: `WORK-ORDER.md` in this directory).

## 1. Verdict

| Mission | Outcome |
|---------|---------|
| M1 root cause + census | DONE — both sites confirmed file:line; 9-consumer census (§2) |
| M2 SSA versioning | DONE — all three R7 families versioned; invariant stated + tested; zero-churn audited byte-identical (§3–§4) |
| M3 refuse/accept | KEEP REFUSAL, all three families — guard trap + uint range policy block; wires attested sound; narrower reason recorded (§5) |
| M4 tests | DONE — 14-test FU1 group green (§6) |
| M5 suite | GREEN both configs — 745/745 default (1755 s) + 745/745 MINOR=0 (1884 s) (§7); first run 741/744 triaged in §9 |

The §8 value-wire defect is fixed: reassigned Working names now get one
wire per assignment generation (`<name>@v<N>`, base = v0), the
single-assignment invariant holds across all three R7 candidates, and
circuits without reassignment are byte-identical at plan/draft/wire/exec
layers. The R7 loop families still refuse official-direct-zkir, but the
wire shape is no longer among the reasons: per-family evidence pins the
refusal to exactly the unroll-guard trap (no IrSource lowering exists)
plus the unpinned Uint-add range policy.

## 2. M1: root cause + consumer census

### 2a. Root cause (confirmed file:line)

- `role_for_value` (`src/midnight/direct_zkir_plan.ml:3487`; WO cited
  :3483 — 4 lines of drift from FU2): any `Working` decl with an
  initial value was labeled `"constant"` without consulting
  assignments.
- `build_wire_data` (`src/midnight/direct_zkir_draft.ml:203` — exact):
  `Hashtbl.replace value_wires name id` keeps one wire per compact
  name, so 512 writes collapse onto one candidate wire.

Census probe (temporary env-gated test, reverted; outputs in
`build/midnight-direct/fu1/*.census.txt`) confirmed the WO's numbers
and added the decisive shape fact:

| family | multi-assigned | roles (pre) | nested writes | op shape |
|--------|---------------|-------------|---------------|----------|
| r7_dyn_varying | idx ×513, total ×512 | constant | none | 2051 assign + 2 guard if/reject |
| r7_dyn_until | counter ×512 | constant | none | 1024 assign + 1 guard if/reject |
| r7_dyn_if_defer | counter ×512, accum ×512 | constant | none | 2560 assign + 1 guard if/reject |
| r7_inspect_tally/replacing | none | — | none | 13 assigns, 13 distinct wires |

All three loop families are **straight-line**: the source IF in
if_defer lowers to conditional-select expressions
(`__dynamic_if_condition_*` + `? :`), and the only surviving `if` ops
are the unroll-limit guard traps. No φ-nodes needed; per-name
fail-closed for branch writes is still implemented (defense in depth,
pinned by test).

### 2b. Consumer census (one-wire-per-name assumers)

1. `direct_zkir_draft.ml:212` — `value_wires` name→id map (last-wins);
   resolutions at :244 (value deps), :301 (sourceValueWireId), :440–441
   (value in/out wires). **Changed**: now resolves versioned names.
2. `direct_zkir_draft.ml:30-45` — `build_value_lookup` /
   `value_ref_json` by compact name. **Changed**: lookup extended with
   version rows (else `known:false` refs).
3. `direct_zkir_wire_program.ml:110-119` —
   `wire_table_refs_by_value_names`, first-row-per-name. Safe: used
   only for ledger refs; ledger names are never versioned.
4. `direct_zkir_wire_program.ml:388-389` — `constantWires` /
   `workingWires` role split. Role fix moves R7 names to working;
   downstream keys by wire id.
5. `exec_ir_emit.ml:64-72,1429` — `wire_of_json`; public-input lookup
   by (name, role) singleton. Safe: public names never versioned
   (blocked reason `public-input` if reassigned). `assign_points`
   per wire: versioned wires are single-point (sound).
6. `midnight_js_package.ml:376` — Lane E executor seeds env from
   `wire.constant` by wire **id**, role-independent. Safe: v0 base
   wire keeps the seed; versions have none.
7. `direct_zkir_emit.ml:1103` — `wire_of_yojson`, id-keyed. Semantic
   `value_name` uses reviewed: `wire_source_label` (labels only),
   `ledger_cell_of_wire` (R7 has no ledger decls; miss = None as
   before), `branch_working_target_is_search_index`
   (search-index names are per-site fresh, single-assignment by
   construction — no corpus witness of multi-assignment; full suite
   covers embedded sources).
8. `direct_zkir_raw_preview.ml:87` / `encoder_input.ml:414` —
   `valueName` display/passthrough only.
9. `zkir_binary_emit.ml` (Lane X serializer) — consumes IrSource JSON
   (indices/ids; unknown fields ignored per serde default). R7
   IrSource is never produced (refusal kept, §5), so the serializer
   is unreachable for R7; nothing to handle.

Untouched by design: plan `valueFlow` stays declaration-level (D1
test intact); `working_constants_json` has no consumers — left as-is
(residual note, same as pre-fix).

## 3. M2: implementation

### Design (split per WO: threading in draft, roles in plan)

**Plan** (`direct_zkir_plan.ml`):
- `role_for_value` now takes the D1 multi-assignment inventory:
  Working + initial value + multi-assigned → `"working"`;
  single-assigned keeps `"constant"`. The multi-assignment gate is
  both the exact soundness boundary (one producer + initial seed is
  sound) and the byte-identity boundary. Public check stays first.
- Generation stamps: `"generation"` on operationTable rows
  (`stamp_operation_generations`, pre-order walk cross-checked
  against `gen_clock`) and expression rows (`row_gen` lookup), both
  gated on multi-assigned names present. Circuits without
  reassignment keep byte-identical plans.

**Draft** (`direct_zkir_draft.ml`):
- `version_inventory_of_circuit`: walks the nested operations tree;
  versionable = Working storage ∩ ¬public ∩ ≥2 top-level writes ∩
  0 nested writes ∩ ¬map-handle ∩ declared. Everything else
  multi-written gets an explicit blocked reason (`branch-write`,
  `public-input`, `map-handle`, `non-working-storage`,
  `undeclared-value`, `generation-stamps-missing`).
- `thread_versions`: one pass over ops in generation order; reads
  resolve to current versions (base at v0), writes mint v1..vK;
  per-generation snapshots resolve expression reads. Requires
  complete generation stamps, else the circuit deactivates loudly
  (fail-closed, never partial threading).
- `build_wire_data` itself needed **no change** (row-keyed by
  construction — noted deviation from the WO's parenthetical):
  version rows (`<name>@v<N>`, `versionOf`, `ssaVersion`,
  nulled constant) are synthesized once upstream and flow through
  it, the value lookup, and the `values` passthrough. Base rows
  keep position and wire ids; version wires append after.
- `value_wire_json` gained optional `versionOf`/`ssaVersion` fields
  (absent for unversioned rows — zero churn).
- Circuit marker `"valueVersioning": {"versioned": [...],
  "blocked": [...]}` emitted iff multi-assigned names exist.

Single-assignment invariant (stated, tested in §6): every value wire
is defined exactly once — v0 wires by declaration (never appear in
any `valueOutputWireIds`), v≥1 wires by exactly one instruction
which precedes all its op-phase consumers.

### Files changed

- `src/midnight/direct_zkir_plan.{ml,mli}` (roles, stamps)
- `src/midnight/direct_zkir_draft.{ml,mli}` (inventory, threading,
  markers; instruction-builder signatures)
- `src/midnight/direct_zkir_emit.ml` (M3 refusal comment only)
- `test/test_midnight.ml` (FU1 group, §6)
- `test/golden/midnight/r7_dyn_{varying,until,if_defer}/contract.midnight-exec.json.golden`
  (re-blessed, §4)
- `test/golden/midnight/fu1_zero_churn/` (new: source + 3 goldens, §4)

## 4. Blast radius + byte-identity audit

Post-fix census (same probe): varying value-wires 1031→2056
(+513+512), until 514→1026 (+512), if_defer 1539→2563 (+512+512);
assign-instrs == distinct-output-wires in all three (2051/1024/2560).
Inspects unchanged (89/14, 79/15 wires).

Exec goldens: exactly the 3 R7 loop families DIFF; the other 11
families (incl. bulletin-board, map_insert_abi) byte-identical.
R7-3 diffs reviewed structurally before re-blessing
(`CABOL_MIDNIGHT_EXEC_GOLDEN_WRITE=1`): wires +exact version counts,
body step counts identical (9237/5130/13324), status ready,
public-input wire ids unchanged; only other delta is a d0/d1
descriptor-id swap (interning order over the resized wire table,
deterministic per input) propagating to descriptor references.
Semantics proven by R7 exec convergence: 9/9 Lane E cases green over
the fresh versioned exec-IR (values + UNROLL-LIMIT throws).

Zero-churn (new `fu1_zero_churn` single-assignment circuit): plan,
draft and wire-program goldens verified **byte-identical** against
pre-fix renders from a clean HEAD worktree (`/tmp/fu1-prefix`,
`cmp` clean on all three). Goldens contain no `@v` /
`valueVersioning` / `generation` artifacts; foo/bar keep
role=constant with seeds.

## 5. M3: per-family decision — KEEP REFUSAL (all three)

Source-shape blockers per family (exact, pinned): varying →
`...-perform-varying-dynamic-unroll-not-lowered`; until/if_defer →
`...-perform-until-dynamic-unroll-not-lowered`. Nothing else blocks
at that layer; if_defer carries no branch-merge blocker.

Why the guard blockers are load-bearing (file:line): the unrolled
loop ends in `If (active && !until) [Reject]` (`midnight_ir.ml`
`dynamic_loop_overflow_check`, :6917). A branch-arm Reject is
**skipped** by IrSource lowering (`direct_zkir_emit.ml:10678-10682`,
`mark_operation_skipped`), and guard-shaped branches
(`[Reject]`/`[]`) are refused
(`official-irsource-branch-arm-shape-unsupported`, :10522-10524).
Lifting the guard blockers would silently drop the overflow trap.
Value-versioning changes nothing about the guard.

Full `official_text_json` A/B (pre-fix worktree vs post-fix, bounded
probes in `build/midnight-direct/fu1/*.official.txt`):

| family | pre-fix IrSource blockers | post-fix IrSource blockers |
|--------|--------------------------|---------------------------|
| varying | guard + range-policy:add | guard + range-policy:add + wire-memory-unbound |
| until | guard | guard + range-policy:add + wire-memory-unbound + dependency-cycle |
| if_defer | guard | guard + range-policy:add + wire-memory-unbound + dependency-cycle |

Text candidate stays ready in all three (typedModelValid, empty
scopeBlockers — wire-model sound). IrSource stays withheld
(Ready=false, path null, no bytes) in all three — the Lane X
serializer is unreachable for R7; the pipeline refuses loudly
before it.

Reading of the new classifications: they are fail-closed
deferral classifications (`classify_deferred_ir_source_instruction`,
:10933+), not miscompilations. Pre-fix lowering "completed" over
collapsed wires via first-producer binding (stale-masked — the §8
defect); post-fix, each version wire must bind, and the first
non-constant Uint ADD has no range policy, so its output never
binds and the fixpoint classifies the cascade (unbound downstream,
wait-graph SCCs). The versioned wire program itself is proven sound
by the exec oracle (every op executed, 9/9 convergence), which rules
out a threading bug as the stall cause; the stall is the emitter's
pre-existing range-policy gap, now surfacing the true blocker
instead of stale-masking it.

Narrower reason (recorded): the refusal now rests on exactly {guard
trap unlowered, Uint-add range policy unpinned}, with value wires
attested SSA-sound — previously the wire collapse was a third,
joint defect. Committed as: refusal codes kept (they name the guard
precisely; churn would buy nothing), documenting comment at the
refusal site, per-family decision tests pinning the guard singleton
at the source-shape layer + IrSource withheld + text ready (§6).
Revisit only with a guard lowering + range policy.

## 6. M4: FU1 test group (14 tests, green in 111 s)

`SSA value wires (FU1)`: per-generation wires ×3 families (exact
marker + wire census + distinct assign outputs + no dangling refs),
version seed split (v0 seed kept, versions nulled), SSA invariant
×3 (≤1 producer per wire, versioned bases unassigned,
producer-before-consumer, all inputs resolve), roles (R7 multis →
working; foo/bar stay constant), zero-churn structural (inspects:
no marker/versions/stamps) + bytes (3 goldens), branch-write
blocked (PROBE-REASSIGN mixed: w→v2, flag_b→branch-write,
collapsed), map-handle blocked (double insert), refusal ×3
families (guard singleton + IrSource withheld + policy present +
text ready), observed-pointer refused (§9 miscompile witness).

## 9. Suite triage: 3 failures (all resolved, no test weakened)

First full default-config run: 741/744. Root causes:

1. **MZK-R live pins** (`matrix golden families match disk`): the new
   `fu1_zero_churn/fu1_zero_churn.cabol` fixture tripped the
   on-disk-family census. Fix: fixture source renamed to
   `circuit.cabol` (a byte-pin is not a corpus family; precedent:
   `mzk_p_replay/` et al have no same-named `.cabol`). Goldens
   re-blessed; delta verified path-strings-only
   (path-normalized `cmp` clean vs pre-fix renders).
2. **inspect replacing handoff** (`NumInputs` 3→7): versioning splits
   text_data@v1 (slices) / @v2 (return); the byte-split check sees
   per-version receiver sets and restores the scalarized 7-input
   allocation — the R7-dossier H form, CLI-verified to keys
   (k=9 rows=269 exit 0; §7b). Same category as R7's own 7→3
   repin of this exact assert. Ready + no blockers +
   fieldByteWidths unchanged. Repinned with justification.
3. **runtime string pointer handoff** (`Ready: true` lost):
   NEWLY-CORRECT REFUSAL of a pre-fix miscompile. Twice-assigned
   PTR carried role=constant, so `initialize_constants`
   (`direct_zkir_emit.ml:5106`) bound it to its initial value 1 and
   folded the `input_ptr + K` advance. Proof: the GOBACK RETURNING
   PTR variant pre-fix returns **constant 6 for every INPUT-PTR**
   with Ready=true and zero blockers (backward slice from the
   output cell reaches only `load_imm 06`; the delimiter
   conditions and input_ptr are all dead; cell model verified
   sequentially consistent). Correct: input_ptr + 2 here (delim
   at index 2). Post-fix the versions expose the genuinely
   dynamic add → `range-policy-not-pinned:add` + loud refusal.
   Test reworked to pin the refusal; FU1 pins the witness.

No test was weakened: (1) is a fixture-path fix, (2) repins to a
CLI-verified equivalent form (project precedent), (3) replaces a
provably-miscompiled acceptance with a refusal pin.

## 7. M5: suite results

[PENDING — full `test_midnight` green under default and
`CABOL_MIDNIGHT_IR_MINOR=0` required. Load gate: 5-min < 40.]

- Targeted suites green post-fix: MZK-O R7 (19/19 incl. Lane E
  convergence), exec goldens (post-bless), FU2 (6/6), undeclared
  refs (7/7), R9 worklist (6/6), MZK-K (5/5), MZK-J-01 (5/5),
  FU1 (14/14), both reworked handoff tests, MZK-R live pins.
- First full run (default config, 5-min load 36.0 at launch):
  741/744, 3 failures — triaged in §9, all resolved.
- Rerun (default config, 5-min load 32.7 at launch, 20:24→20:54 KST):
  **745/745 OK** in 1754.77 s, sequential runner.
- `CABOL_MIDNIGHT_IR_MINOR=0` config (5-min load 36.0 at launch,
  21:21→21:53 KST): **745/745 OK** in 1884.39 s, sequential runner.

## 8. Boundaries and load

- Writes: `src/midnight/{direct_zkir_plan,direct_zkir_draft}.{ml,mli}`,
  `src/midnight/direct_zkir_emit.ml` (comment only),
  `test/test_midnight.ml`, 3 re-blessed exec goldens, new
  `fu1_zero_churn` fixture+goldens, this dossier,
  `build/midnight-direct/fu1/` scratch. No commits.
  `migration-ledger.json` and other campaigns' files untouched.
- No changes outside `src/midnight` (STOP not triggered).
- All builds/tests `dune -j 1`, sequential OUnit. Full suite gated
  on 5-min load < 40 per WO (host under external contention; Java/Lean
  load is other campaigns' — never signaled). Every compactc/official
  probe bounded (`timeout`); no docker started.
- Pre-fix A/B via clean HEAD worktree at `/tmp/fu1-prefix`
  (throwaway; removed at end).
- Residuals noted (not this WO): `working_constants_json` still
  lists reassigned names (no consumers); `undeclared-value` /
  `non-working-storage` blocked reasons have no pipeline witness
  (defensive); search-index × versioning interaction reviewed-clear
  (per-site fresh names; suite covers).
