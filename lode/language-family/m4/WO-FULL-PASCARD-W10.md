# WO PasCard W10 — Constr when-bind residual + PASC-5 art honesty

**Lane:** pascard · ACL: `src/pascard` `test/pascard` `examples/pascard` · `make test-pascard`

## Deliverable

### 1. Constr payload field residual (NR-CONSTR-CEK rung)

Residual that takes a **Data** argument which is VestingDatum-shaped
`Constr 0 [B ben; I deadline]` (or uses ctx ScriptInfo path already known)
and projects field 1 (deadline) then `PLt 500 deadline` accept/reject.

Prefer: standalone residual with `evaluate_validator_with_data` on
`Sc_fixture.data_vesting_datum` accept (deadline=1000) vs reject (400).

Export compile/eval; tests anti-theater.

### 2. PASC-5 blueprint/cost honesty

- Ensure `blueprint_stub_json` (or alias `blueprint_json`) sets `pascardStub:false` when pluc works; test already exists — add test that when pluc on PATH, compiledCode hex length > 0.
- Cost report: if `pluc` can emit budget/cost, wire optional ledger fields; else keep explicit `"unit":"text-chars-not-ledger"` and document in AUDIT-FREEZE. Do **not** claim ledger costs if unavailable.

### 3. Honesty

No status `done` for full PASC-5/3. Commit `pascard(W10): …`.

## Verify

`make test-pascard`
