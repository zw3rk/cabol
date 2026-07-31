# Blaster residual deep-pin audit (2026-07-30)

Committed pin-fidelity matrix for residual banks under
`test/blaster_bank{01,04,05,07,08,09,10}_deep_pin/`.

**Vocabulary** (see also `lode/STATE.md`):

- **pattern-closed** — hand deep-pin proves residual ↔ model + pattern TheoremsDeep
  via `rw prop_spec; exact h`. **Not** product-closed.
- **product-closed** — generated Make / `CabolBlaster.Theorems` path from VERIFICATION
  DIVISION with Valid evidence. Isolation A counts residual banks product-close as
  **direct+exact** (`residualStrength=isolationA-counts`; PLAN_CHANGE 2026-07-31).
  Deep-pin refinement path empty while no fixture uses deep-pin product residual.
- **pattern artifact** — deep-pin under `test/blaster_*_deep_pin/` (optional O5 /
  stronger residual; bank-09 O5 still OPEN).

| Bank | Status | Model | Pin fidelity vs CABOL theorem | First product refinement? |
|------|--------|-------|-------------------------------|---------------------------|
| 01 | pattern-closed | conservation ∧ non-neg balances | Structure-concrete pin; free balance leaves | Candidate (after 09) |
| 04 | pattern-closed | `0 == forgedBal+(after-before)` | Constructive prop_spec; lifecycle pin | Later |
| 05 | pattern-closed | `0 == fakeBal+(after-before)` | **Narrower:** empty reference inputs (CABOL mentions fake-config ref UTxO) | **Avoid** first closure |
| 07 | pattern-closed | conservation ∧ non-neg ∧ deposit | Structure-concrete + free balance leaves | Candidate (after 09) |
| 08 | pattern-closed | conservation ∧ non-neg | **Narrower:** 1 bank + 1 account (CABOL theorem 2 acct) | **Avoid** first closure |
| 09 | pattern-closed | `0 ≤ balAfter` | Twin-bank structure-concrete; non-trivial faithful model | **Preferred first** |
| 10 | pattern-closed (model non-vacuous) | `negativeBal < 0` | Transfer pin; sat/unsat witnesses | Later (after real lift) |

## Product Obligations link (bank-09)

Generated `Obligations` source hypotheses for
`TWIN-BANK-CAN-DOUBLE-SATISFY-WITHDRAWAL` include:

```text
cabolBoolHolds (lessThanEqualsInteger 0 (account_balance_after of bank redeemer))
```

That antecedent is the deep-pin model `0 ≤ balAfter`.

| Step | Module | Status |
|------|--------|--------|
| hyps → model leaf | `Refinement.lean` / `LiftObs.lean` (model leaf from hyps) | **proved** (pattern) |
| model ↔ pinned residual | `PropSpecDeep.lean` `bank09_deep_prop_spec` | **proved** |
| hyps → structure obs (O1) | `LiftObs.lean` `bank09_hyps_structure_counts` | **proved** |
| product residual @ closed pin (O4) | `LiftKernel.lean` `bank09_product_kernel_at_canon` | **proved** (blasterProven) |
| deep pin Term = spendingInputs (O5.2) | `LiftEq.lean` `bank09_deep_pin_eq_spendingInputs` | **proved** (`rfl`) |
| free-leaf product pin-kernel (O5.1) | — | **FAIL** (hang >20m) |
| free leaves @ Isolation A pin (O5.1d) | FreeLeafKernel | **Valid** pin-shape only |
| constructive product residual collapse (O5.8) | — | **FAIL** (simp no progress) |
| prep co-host deep+product under productize | — | **FAIL** (PreparedDeep exit 134) |
| prep-correctness / obs CEK congruence (O5) | — | **OPEN** (blocked) |
| hyps+hPin→residual via blaster | UniversalLift attempt | **Valid but pin non-essential** (control: hyps alone Valid) |
| pinned residual → original residual(ctx) | real universal lift | **OPEN** — **leave pattern-closed** |

**Theater note (2026-07-31):** Fake `Lift.lean` modules (all residual banks)
that re-exported product Theorems with residual:=True / unused `_hPin` /
residual=model identity were **deleted**. Detector TDD-rejects those patterns.
Do **not** reintroduce name-only lifts.

**Measured blocker (2026-07-30):** product residual is
`applied_bank_09_twin_bank_double_satisfaction_defect.prop` via symbolic
`spendingInputs`; deep residual uses `bank09DeepPinnedSpendingInputs`. Need
congruence under hyps (or CEK independence of non-leaf pin fields). Do **not**
Make-wire; leave pattern-closed. Phase D formal leave until real O5 lift.

Pattern-only residual↔model is **not** product-close. Anti-fake-close
(`scripts/blaster_status.py`) refuses `productClosed` until real universal lift
(pin used, non-vacuous residual) + Valid product receipt. Machine status:
`lode/BLASTER_STATUS.md` (**17/24**).

## Closers

All residual deep-pin finals must close with `rw prop_spec; exact h` (or constructive
proof of residual↔model). **No** `blaster` / `blasterProven` / `sorry` / product `axiom`
on pattern finals (enforced by `scripts/check_blaster_axiom_allowlist.py`).

## Heartbeats

Hand deep-pin modules may use `set_option maxHeartbeats 0` (allowlisted exemption
asserted by `make test-blaster-product-integrity-structural`). Product generator emits
finite `40000000` only.
