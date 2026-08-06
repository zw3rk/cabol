# W15 — KARD-2 measured residual, table-shaped bulk (row Constr Data)

KARD-2 table-shaped evidence for Karda W15 (+ substrate ConstrData CEK fix).

**Bottom line:** the **KARD-2 measured-residual bar is met for table-shaped
row form** under GOAL §3.4 (*CPS bulk or measured residual emission with cost
measurement*):

1. Residual emits `List Data` of `Constr 0 [IData lovelace]` via `PConstrData`
2. Walk: `HeadList`→`UnConstrData`→`SndPair`→`HeadList`→`UnIData`→`Add` (N≤8)
3. Threshold accept/reject under BE-009 **Eval_reference** (unit / Failure)
4. **pluc** `--costs-stdout` measures real cpu/mem (`pluc_cost_of_table_row_residual`)

## CEK note (updated after substrate fix)

`Eval_reference` now reduces **`constrData`** (backend W15). Tests assert:

- accept → `is_unit_success`
- reject → `is_failure`
- structural anti-theater vs W6 flat list-walk (CPS has `PConstrData` only on table-row)

Earlier drafts claimed ConstrData unsupported; that is **obsolete**.

## Not claimed

Unbounded recursive ArrayCore table kernels over multi-column schemas remain
**out of residual bar** (optional future). GOAL §3.4 does not require them for
KARD-2 once measured residual emission + cost is met.

## Tests

- `test_bulk_table_row_sum_residual_accept_build`
- `test_bulk_table_row_sum_residual_reject_build`
- `test_bulk_table_row_differs_from_flat_list_walk`
- `test_w15_pluc_cost_table_row_n2` / `test_w15_pluc_cost_table_row_grows_with_n`
