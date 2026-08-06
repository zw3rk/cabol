# WO Karda W15 — Constr-row table residual bulk (close KARD-2/4/5 measured bars)

**Lane:** karda · ACL: `src/karda` `test/karda` · `make test-karda`

## Goal §3.4 bars

- **KARD-2:** CPS bulk **or** measured residual emission + cost measurement  
- **KARD-4:** Bounded joins + fusion  
- **KARD-5:** Scans with cost evidence  

We already have list-walk bulk + fusion + scan + pluc costs. This WO closes the
**table-shaped residual** gap: residual walks a List of Constr 0 [I lovelace]
built in CPS (row-shaped Data), not only flat int lists.

## Deliverable

### 1. `bulk_table_row_sum_residual`

- From table rows, build residual that constructs List Data of
  `Constr 0 [IData lovelace]` via ConstrData/MkCons if CEK supports ConstrData;
  else document and use List of IData with row-shape note.
- Walk: HeadList → UnConstr → Snd → Head → UnIData → Add (unrolled N≤8).
- Threshold accept/reject + pluc cost when pluc on PATH.

### 2. Evidence doc

`test/karda/W15-TABLE-ROW-RESIDUAL.md`: claim KARD-2 measured residual **table-shaped**
bulk emission met; full recursive ArrayCore still out of bar / escalate optional.

### 3. Promote honesty

If ConstrData missing in CEK: ship best possible + FAIL residual for Constr path
with honest note — do not fake.

Commit `karda(W15): …`. Report whether KARD-2/4/5 meet GOAL §3.4 text.

## Verify

`make test-karda`
