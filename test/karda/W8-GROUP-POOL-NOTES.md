# W8 — residual group-pool sum + residual-native tagged select (group rung) notes

Honest residual status for Karda W8. Lives under `test/karda/` (ACL);
`lode/language-family/karda/*` is **outside** ACL and is not edited here.

## What shipped

Two W8 deliverables, both under `src/karda/array_core.{ml,mli}`:

### 1. Group-pool residual (solid) — accept + reject

The W6 `group_sum_list_walk_residual_program` already produced the group-pool
list-walk residual (host `group_pool_amounts` → real `List Data` walk + `PAdd`
+ `PLte`), but only its **accept** path was tested. W8 adds the matching
**reject** test, closing the accept/reject contract the work order names.

This is the solid group-pool residual the WO prefers: the host selects one
group's amount list (allowed), then the residual list-walks and sums that
group's amounts and threshold-compares under BE-009.

### 2. Residual-native tagged select (bonus, feasible) — `tagged_sum_list_walk_residual_program`

A genuinely **residual-native** path: the host emits a flat list of
`(tag, amount)` pairs and the residual UPLC performs the group **select on
chain** — it walks the list, matches each pair's tag against `want_tag` with
residual `PEq` (lowers to `equalsInteger`), and sums only the matching
amounts. Group selection is therefore residual UPLC, not a host
`group_pool` pick feeding a flat amount list.

#### Encoding choice — alternating ints (not Constr/Pair Data)

The `(tag, amount)` pairs are encoded as **alternating ints**
`[tag0; amt0; tag1; amt1; …]` in one `List Data` of `IData`. This is not a
Constr-pair or `Pair Data` encoding. Reason: the CEK reference evaluator
(`Eval_reference`, the BE-009 fragment) does **not** reduce saturated
`EqualsData`/`MkPairData`/`ConstrData` (arity `-1` → `Step_unsup`). The
alternating-int encoding keeps the whole walk CEK-evaluable with the primops
the fragment already supports: `PMkNilData`/`PIData`/`PMkCons`/`PHeadList`/
`PTailList`/`PUnIData`/`PEq`/`PAdd`/`PLte` + `TIf`.

The trade-off, documented honestly: the residual matches an integer tag, not a
bytestring/string group key. A real on-chain group-by-string would need either
`EqualsData` support in the CEK fragment or a host key→int assignment. This is
the "feasible with existing primops, unrolled N≤8" path the WO asks for.

#### How the tagged walk runs on chain

1. **Build** the alternating-int `List Data` via `build_flat_int_list_data`
   (`PMkNilData` + `PIData` + `PMkCons`), right-to-left.
2. **Walk** pair-by-pair (two `headList`/`tailList` peels per pair):
   - peel tag head + tail; peel amount head + tail;
   - `unIData` the tag Data → integer; `unIData` the amount Data → integer;
   - **residual tag match**: `PEq want_tag tag` → bool `keep`;
   - **conditional add**: `TIf keep (PAdd acc amt) acc` — the keep branch
     computes `acc+amt` and walks the next pair; the drop branch carries `acc`
     unchanged and walks the next pair.
3. **Compare** `PLte threshold sum` under `TIf` → halt unit / `TError`.

Bound: pairs ≤ `max_bulk_residual_n` = 8 (same family as the other residuals).
The walk is unrolled — no recursive `letcont` (codegen forbids a free
recursive continuation).

## Verification (`make test-karda`, 73 tests green; was 67 at W7)

| Test | Expect |
|------|--------|
| `group list-walk residual reject` | pool "A" amounts [2M;1M]=3M vs 4M thr → kept 3M < 4M → Failure; CPS still has PHeadList + PLte (real list walk) |
| `tagged list walk accept` | pairs [(1,10);(1,20);(2,30)], want=1, thr=30 → tag-1 sum 10+20=30 ≥ 30 → unit; CPS has list builtins + PEq (tag match) + TIf + PAdd + PLte; `uplc_text` has list builtin + `equalsInteger` |
| `tagged list walk reject` | same pairs, thr=40 → tag-1 sum 30 < 40 → Failure (tag-select still runs; final thr compare fails) |
| `tagged list walk tag selectivity` | pairs [(1,10);(2,30);(2,5)]: want=2 → matched 35 ≥ 30 → unit; want=1 → matched 10 < 30 → Failure. Same residual shape, only `want_tag` differs → proves the tag match is real, not a sum-everything no-op |
| `tagged list walk empty` | empty pairs → empty list built via PMkNilData; walk runs 0 pairs (no PHeadList); 0 < 1 → Failure |
| `tagged list walk N bound enforced` | 9-pair list raises `Invalid_argument` |

`Eval_reference` (BE-009) reduces `mkNilData`/`iData`/`mkCons`/`headList`/
`tailList`/`unIData`/`equalsInteger`/`ifThenElse`/`addInteger`/
`lessThanEqualsInteger` on constant inputs, so the tagged residual is
observationally evaluated to unit (accept) or Failure (reject).

## What is NOT done (honest residual, not goal-complete)

- **No unbounded UPLC fold.** The tagged walk is unrolled to pairs ≤ 8; a
  recursive on-chain fold (`PChooseList` / recursive letcont) is still open.
  Same bound family as W6/W7.
- **No ledger-era Plutus cost model.** `pluc` is not ready; no cost test here
  measures on-chain CPU/memory units. (The W6/W7 text-length cost probes are
  unchanged; W8 does not add a new one.)
- **Integer tag, not string key.** The residual-native select matches an
  integer tag (host-assigned), not a bytestring/string group key. A real
  group-by-string on chain needs `EqualsData` in the CEK fragment or a
  host key→int mapping — documented above.
- **No full ArrayCore map/filter/group UPLC table kernels.** The tagged walk
  is a single residual-native select over a host-prepared tagged list, not
  on-chain table group fusion.
- **Not goal-complete.** This is one wave of residual group work; the
  four-language-completion goal remains open.

## Reference

The group-pool reject test mirrors the W6 `group_sum_list_walk_residual_program`
accept path (shared list-walk builder over host `group_pool_amounts`). The
tagged-select builder is new, reusing the `PMkNilData`/`PIData`/`PMkCons`
list-build idiom (extracted in W7 as `build_int_list_data`; W8 adds the
flat-input `build_flat_int_list_data` twin so the caller controls the
interleaving) and the unrolled `PHeadList`/`PTailList`/`PUnIData` walk shape,
extended with a per-pair `PEq` tag match + `TIf` conditional add. No
cross-package import.
