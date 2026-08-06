# WO Karda W11 — residual table row sum (table bulk rung) + escalate note

**Lane:** karda · ACL: `src/karda` `test/karda` · `make test-karda`

## Deliverable

### 1. Residual over table rows (not pre-flattened host list only)

- Host may still extract lovelace per row into amounts list (allowed), but add API:

`compile_table_sum_list_walk_residual ~table ~threshold` that:
  - uses `Array_core` host only to **read** row lovelace amounts into fixed list
  - residual is list-walk sum (existing) — document as table→residual bridge

Better if feasible: residual that walks a **list of Constr 0 [I lovelace]** built in CPS from row amounts (same as list walk).

### 2. Escalation honesty

In `test/karda/W11-TABLE-RESIDUAL.md` state:

- Full recursive ArrayCore map/filter/group table UPLC **still OPEN**
- If product needs full table fusion kernels, **escalate to user** (do not mark KARD-2 done)
- Current: N≤8 unrolled residual rungs only

### 3. Optional pluc cost on residual

If cheap: run pluc --costs-stdout on a residual and record cpu/mem in test note.

Commit `karda(W11): …`. **Never** claim KARD-2 done.

## Verify

`make test-karda`
