# KARD-2 — library exit interim; **measured residual bar landed (W15)**

**Updated:** 2026-08-07 (W15 Constr-row residual + ConstrData CEK + pluc costs)  
**Status:** GOAL §3.4 **KARD-2 measured residual emission + cost measurement** is
**met** (not library-only host-fold). See
`test/karda/W15-TABLE-ROW-RESIDUAL.md`, `W12-KARD2-MEASURED.md`,
`FOUR-COMPLETE-STATUS.md`.

## Full-goal bar (GOAL §3.4)

> ArrayCore → **CPS bulk or measured residual emission** with **cost measurement**
> (not library-only)

### Landed residual rungs

| Rung | Evidence |
|------|----------|
| List-walk sum/filter/map/group/fusion/scan | W6–W14 residual programs + Eval_reference |
| Table-shaped Constr-row residual | W15 `bulk_table_row_sum_*` + CEK unit/Failure |
| pluc costs | `pluc_cost_of_*` cpu/mem > 0 when pluc on PATH |
| Fusion source maps | residual `emit_source_map=true` → `source_map_v3 Some` |

### Not claimed

Unbounded recursive multi-column ArrayCore table kernels. Residual bar is
N≤8 unrolled walks + measured pluc costs — allowed by §3.4.

## Library embedding

Host `Array_core` bulk ops remain valid interim composition aids for fixtures.
They are **not** the KARD-2 full-complete path; residual UPLC + pluc is.
