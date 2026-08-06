# WO PasCard W6 — SC Data field residual (NR-SC-DATA-CEK)

**Lane:** pascard  
**ACL (write only):** `src/pascard` `test/pascard` `examples/pascard`  
**Test:** `make test-pascard`  
**Base tip:** worktree HEAD after sync to controller  
**Goal:** `GOAL-FOUR-LANGUAGES-COMPLETE.md` §3.1 — advance PASC-3 (and evidence for S1); **do not** mark full goal done

## Context (honest)

- Residual `residual_use_sc_data` only `UnConstrData` then halt unit — proves arg is forced, **not** that field values drive accept/reject.
- Host `Data_project` / `with_sc_data_project` injects flat lets — still NR-SC-DATA-CEK open for residual CEK path.
- List-walk HeadList residual already exists (`Bound_coll.to_list_walk_sum_cps`).

## Required deliverable

### 1. Residual redeemer field from ScriptContext Data

Implement in `src/pascard` (prefer `smoke.ml` + exports in `pascard.mli`):

`residual_project_redeemer_cps` / `compile_residual_project_redeemer` / `eval_residual_project_redeemer`:

ScriptContext shape from `Sc_fixture.to_script_context_data`:

```text
Constr 0 [ txInfo; redeemer; scriptInfo ]
redeemer = I redeemer_int
```

CPS residual body (params `["ctx"]`):

1. `PUnConstrData` ctx → pair  
2. `PSndPair` → fields (List Data)  
3. `PTailList` fields → rest (skip txInfo)  
4. `PHeadList` rest → redeemer Data  
5. `PUnIData` → redeemer int  
6. `PEqInteger` (or `PEqualsInteger` / existing eq prim) vs `0`  
7. `TIf` → halt unit / `TError "redeemer"`

Use only primops already in CEK (`UnConstrData`, `SndPair`, `HeadList`, `TailList`, `UnIData`, integer eq, `ifThenElse`). Mirror patterns in `src/cps/transform_validate.ml`.

### 2. Tests (shipped entry points — no theater)

In `test/pascard/test_pascard.ml`:

| Test | Fixture | Expect |
|------|---------|--------|
| `test_residual_project_redeemer_accept` | `Sc_fixture.c01_accept_fixture` (redeemer 0) | `evaluate_validator_with_data` → unit success |
| `test_residual_project_redeemer_reject` | `Sc_fixture.c01_reject_redeemer_fixture` (redeemer 9) | Failure |
| Optional | flat `evaluate_validator` without Data may fail or be N/A — document |

Acceptance: **same compiled residual**, two different SC Data blobs → opposite outcomes. That is the anti-theater bar for field-dependent CEK.

### 3. Honesty

- Do **not** claim PASC-3 `done` in status files (coordinator owns status).
- Commit message: `pascard(W6): residual redeemer project from SC Data (NR-SC-DATA-CEK)`
- No `Co-authored-by` trailers.
- No edits outside ACL.

## Non-goals

- Full V3 TxInfo multi-input decode  
- Full PASC-0 ISO polish  
- Marking goal complete  
- Golden rewrites without need  

## Verify

```bash
make test-pascard
```

All prior tests green + new accept/reject pair green.
