# W11 — table→list-walk residual bridge (table bulk rung)

Honest residual status for Karda W11. Lives under `test/karda/` (ACL);
`lode/language-family/karda/*` is **outside** ACL and is not edited here.

**Bottom line:** the library exit is **not** full complete. KARD-2 is **not**
done. This is the table→residual bridge — a table of rows feeds the existing
W6 list-walk sum residual — **not** the full on-chain ArrayCore table-kernel +
ledger-cost ceiling. Full recursive ArrayCore map/filter/group table UPLC
(table-row fusion, real `Constr` Data rows, multi-column schema) is **still
OPEN**. If product needs full table fusion kernels, **escalate to user** (do
not mark KARD-2 done).

## What shipped this wave (W11 — table→list-walk bridge)

`src/karda/array_core.{ml,mli}` gained a **table→list-walk residual bridge**,
the W11 bar (the table bulk rung):

- `table_sum_list_walk_residual_program` / `compile_table_sum_list_walk_residual`
  — read a table's row lovelace amounts into a fixed `int list` on the host
  (via `lovelace_amounts`, pure OCaml — the only host step), then emit the
  **same** W6 list-walk bulk-sum residual UPLC over that list.

The residual is genuine list-walk UPLC, not a host `sum_lovelace` +
`compile_decision` bool:

1. **Host read** (pure OCaml): `lovelace_amounts table` extracts each row's
   lovelace into `[int]`. This is permitted — rows carry `Value.t`; pulling
   out the lovelace field is not a host `List.fold` computing the threshold
   decision.
2. **Build** `List Data` via `build_int_list_data`
   (`PMkNilData` + `PIData` + `PMkCons`), right-to-left.
3. **Walk** with unrolled `PHeadList` / `PTailList` / `PUnIData`, accumulating
   each element with `PAdd`.
4. **Compare** `PLte threshold sum` under `TIf` → halt unit / `TError`.

Because the bridge **delegates** to `bulk_sum_list_walk_residual_program`
(the W6 builder), it does not fork a second fold; the
`table→list-walk bridge == W6 list-walk (delegation, not fork)` test proves
this by asserting the two CPS bodies carry the same primop multiset and the
same BE-009 outcome over a table with identical lovelace amounts.

Bound: N ≤ `max_bulk_residual_n` = 8 (same family as the other residuals),
enforced through the delegated builder. Empty table sums to 0 (the built
empty list is walked zero times); the threshold check runs against a literal
`int 0`. The walk is unrolled — no recursive `letcont` (codegen forbids a
free recursive continuation).

## Why the "list of Constr 0 [I lovelace]" better-path is not shipped

The WO flagged a stronger variant: a residual that walks a **list of
`Constr 0 [I lovelace]`** built in CPS from row amounts, instead of a flat
`List Data` of `I` cells. This is **not feasible under the project's BE-009
gate** (`Eval_reference`, `src/backend/eval_reference.ml`):

- The BE-009 residual fragment supports the Constr **destructors**
  (`UnConstrData`, `FstPair`, `SndPair`) but **not** the `ConstrData`
  **constructor** (arity −1 in `builtin_arity`; not in `reduce_builtin`). The
  only in-fragment Data **constructors** are `IData`, `PMkNilData`, `PMkCons`.
- A residual that *builds* `Constr 0 [I lovelace]` on chain needs
  `PConstrData`, which is outside the fragment. `Eval_reference` would reduce
  it to `Unsupported`, so the residual could not be observationally verified
  to a definite accept/reject — breaking the W6–W10 test contract.

The flat `List Data` of `IData` cells (the W6 shape, reused here) is therefore
the BE-009 ceiling for on-chain Data construction. If a future wave extends
`Eval_reference` to `ConstrData` (or switches to `pluc` for residual
verification), the Constr-walk variant becomes testable and can replace the
flat-list walk. Until then it stays out.

## pluc cost on the W11 residual (optional, done)

`pluc` is on PATH in this environment. `pluc --costs-stdout --arg '(con unit ())'`
on `compile_table_sum_list_walk_residual` (rows of `i × 1_000_000`, threshold
1, dummy `(con unit ())` ScriptContext stand-in) gives real on-chain CPU and
memory units — **not** the uplc-text-length proxy used by the cost-grows
tests:

| N (rows) | cpu          | mem    | uplc bytes |
|----------|--------------|--------|------------|
| 1        | 1,315,992    | 5,864  | 772        |
| 2        | 2,282,418    | 9,726  | 1,602      |
| 3        | 3,248,844    | 13,588 | 2,996      |
| 4        | 4,215,270    | 17,450 | 4,938      |
| 8        | 8,080,974    | 32,898 | 12,158     |

Per added row: ≈ 966,484 cpu / 3,862 mem (near-linear). This confirms the
cost-grows-with-N direction asserted by the text-length test, and is the
first W-wave karda residual with real ledger-era units recorded. Caveat:
these are `pluc` 0.1.0 units, not a final cost model; the residual is a
bounded unrolled walk, not a production validator. (These numbers are not
asserted in `make test-karda` — pluc is nix-shell-only and the suite must
stay green without it.)

## What bulk residual rungs now exist (cumulative)

The bounded-integer-fold list-walk residual ladder, all N ≤ 8, all observed
under BE-009 `Eval_reference` (which reduces the list builtins + integer
primops + `ifThenElse` on constant inputs):

| Rung | Builder | Per-element residual | Wave |
|------|---------|----------------------|------|
| sum | `bulk_sum_list_walk_residual_program` | none (raw `PAdd`) | W6 |
| filter-then-sum | `bulk_filter_sum_list_walk_residual_program` | `PLte min_keep` + `TIf` | W7 |
| tagged-select sum | `tagged_sum_list_walk_residual_program` | `PEq want_tag` + `TIf` | W8 |
| map-then-sum | `bulk_map_sum_list_walk_residual_program` | map `PAdd` per `map_mode` | W9 |
| filter+map fusion sum | `bulk_filter_map_sum_list_walk_residual_program` | `PLte min_keep` + `TIf` + map `PAdd` per `map_mode` | W10 |
| **table→list-walk bridge sum** | `table_sum_list_walk_residual_program` | host reads rows → W6 list-walk (no per-element residual beyond W6 `PAdd`) | **W11** |

The W11 rung is the **table bridge**: unlike W6–W10, the host prepares the
list from a *table of rows* (not a hand-supplied amount list), and the
residual is the W6 walk over that table-derived list. Group/join/matrix
(KARD-3/4/5) already reuse the shared list-walk builder over host-prepared
amount lists; W11 names the table→list-walk step explicitly.

## What is still OPEN for full KARD-2 (NOT done)

KARD-2 full completion (`GOAL-FOUR-LANGUAGES-COMPLETE.md` §3.4;
`KARD-2-LIBRARY-EXIT.md` FULL-COMPLETION ESCALATION) is **not** reached. The
library exit is **interim**; these remain open:

- **No unbounded UPLC fold.** Every rung above is unrolled to N ≤ 8. A
  recursive on-chain fold (`PChooseList` / recursive `letcont`) is still
  open. W11 does not change this.
- **No table-fusion UPLC kernels.** The W11 bridge reduces a
  **host-prepared flat lovelace list** read from a table of rows. Full
  on-chain ArrayCore map/filter/group/reduce over table rows (real row
  `Constr` Data, multi-column schema, table-level fusion) is not landed. W11
  reads lovelace on the host and walks a flat int list; it does not walk
  table rows as Data on chain.
- **`pluc` is not wired into the gate.** This wave recorded real `pluc`
  cpu/mem units for the first time, but the residual cost is **not** asserted
  in `make test-karda` (pluc is nix-shell-only). Wiring `pluc --costs-stdout`
  into a skip-not-fail cost test (mirroring the PasCard `pluc_on_path` guard)
  remains open.

## Do NOT claim

- Do **not** claim KARD-2 done.
- Do **not** claim the library exit is full complete.
- Do **not** claim on-chain table fusion or recursive table fold shipped.
- Do **not** claim the `Constr 0 [I lovelace]` row-walk variant shipped (it
  is not BE-009-testable; see above).
- Do **not** mark the four-language-completion goal complete. This is one
  wave of table-bridge residual work; the goal remains open.

## Verification (`make test-karda`, 95 tests green; was 89 at W10)

6 new W11 tests added; all prior tests stay green.

| Test | Expect |
|------|--------|
| `table→list-walk bridge accept` | 3-row table (1+2+3 = 6 ADA) → W6 list-walk residual sum ≥ 6 ADA → unit; CPS has full list-walk primop set (PMkNilData/PIData/PMkCons/PHeadList/PTailList/PUnIData/PAdd/PLte); `uplc_text` has a list builtin; BE-009 unit success |
| `table→list-walk bridge reject` | same table vs 7 ADA thr → 6 ADA < 7 ADA → BE-009 Failure |
| `table→list-walk bridge empty` | empty table → PMkNilData built, zero walk steps (no PHeadList), threshold PLte present; BE-009 Failure (0 < 1) |
| `table→list-walk bridge cost grows with N` | `uplc_text` length strictly grows N=1→2→3→4 |
| `table→list-walk bridge == W6 list-walk (delegation, not fork)` | same lovelace amounts → equal primop multiset + equal BE-009 outcome (bridge delegates, does not fork) |
| `table→list-walk bridge N bound enforced` | 9-row table raises `Invalid_argument` through the delegated builder |

`Eval_reference` (BE-009) reduces `mkNilData`/`iData`/`mkCons`/`headList`/
`tailList`/`unIData`/`lessThanEqualsInteger`/`ifThenElse`/`addInteger` on
constant inputs, so the bridge residual is observationally evaluated to unit
(accept) or Failure (reject).

## Reference

The bridge delegates to the W6 `bulk_sum_list_walk_residual_program`
(read-only reference, same module), after a pure-OCaml host read of the
table's lovelace amounts via `lovelace_amounts`. No cross-package import. The
Constr-feasibility finding is grounded in
`src/backend/eval_reference.ml` `builtin_arity` / `reduce_builtin`.
