# WO PasCard W9 — residual lovelace from SC Data + combined three-axis

**Lane:** pascard · ACL: `src/pascard` `test/pascard` `examples/pascard` · `make test-pascard`

## Substrate (already on tree)

`Sc_fixture.to_script_context_data` encodes **lovelace_have** as TxInfo **fee**
field (`I n`) — teaching convention (see sc_fixture.ml comments).

ScriptContext Constr0: `[txInfo; redeemer; scriptInfo]`  
TxInfo fields: `[inputs; refInputs; outputs; fee; …]` → fee is index 3 after UnConstr+Snd.

## Deliverable

### 1. `residual_project_lovelace`

Walk: UnConstr ctx → Snd → Head (txinfo) → UnConstr → Snd → Tail×3 → Head → UnIData → have  
Require teaching `need=5` ≤ have via `PLte` (match c01 fixtures need=5).

Tests with_data:
- accept fixture (have=10) → unit  
- `c01_reject_lovelace_fixture` (have=3) → Failure

### 2. Optional three-axis residual

If stable: redeemer==0 ∧ 500<deadline ∧ 5≤have — accept + three reject fixtures.

### 3. Honesty

Document teaching fee=lovelace_have in comments. Commit `pascard(W9): …`. No goal-complete.

## Verify

`make test-pascard`
