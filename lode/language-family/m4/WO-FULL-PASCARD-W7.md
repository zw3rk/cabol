# WO PasCard W7 — multi-field SC residual + C01 residual path

**Lane:** pascard  
**ACL:** `src/pascard` `test/pascard` `examples/pascard`  
**Test:** `make test-pascard`

## Context

W6 landed `residual_project_redeemer` (field-dependent redeemer). Still open:
full multi-require C01 residual body; deadline from ScriptInfo/VestingDatum.

## Deliverable

### 1. Residual project deadline from SC Data (Spending)

`Sc_fixture` Spending shape (see `to_script_context_data` / host extract):

```text
ScriptContext = Constr 0 [ txInfo; redeemer; scriptInfo ]
scriptInfo Spending ≈ Constr 1 [ ownRef; maybeDatum; ... ]  # verify in sc_fixture.ml
maybeDatum Just = Constr 0 [ VestingDatum ]
VestingDatum = Constr 0 [ B beneficiary; I deadline ]
```

Implement residual that:

1. Walks to `I deadline` via UnConstr/Snd/Head/Tail/UnIData chain (verify exact field order against `sc_fixture.ml` — do not guess wrong indices).
2. Accepts iff a **teaching constant** lower-bound (e.g. `500`) is `< deadline` using `PLt` (or existing int compare primops) — match teaching vectors used by `c01_reject_deadline_fixture` / accept fixture.
3. `eval_residual_project_deadline` with `evaluate_validator_with_data`:
   - accept fixture → unit
   - `c01_reject_deadline_fixture` → Failure

If exact ScriptInfo layout makes deadline path too fragile in one WO, ship a **documented** residual that projects deadline from a **standalone Constr VestingDatum Data** argument plus a second residual that only proves ScriptInfo tag walk — but prefer full SC path.

### 2. Combined residual (optional if time)

`residual_c01_redeemer_and_deadline`: require redeemer==0 AND time check; accept/reject on fixtures that fail each axis.

### 3. Tests + honesty

- Anti-theater: same residual, different Data → opposite outcomes.
- Do not edit global status; no Co-authored-by; commit `pascard(W7): …`
- Export public API in `pascard.mli`.

## Non-goals

Goal complete; full TxInfo inputs list; ISO Pascal.

## Verify

`make test-pascard`

## Layout facts (from sc_fixture — use these indices)

- ScriptContext Constr0: fields [txInfo; redeemer; scriptInfo]
- After UnConstr+SndPair: fields list
- scriptInfo = Head(Tail(Tail(fields)))  # skip txInfo, skip redeemer
- Spending ScriptInfo Constr1: [outRef; maybeDatum]
- Just VestingDatum: Maybe Just tag + Constr0 [B ben; I deadline]
- Tags: read Cabol_kernel Plutus / Script_context / sc_fixture constants — do not hardcode wrong Maybe tags

Teaching check: accept deadline_ms=1000, reject fixture deadline_ms=400 with lower bound 500 (500 < deadline).
