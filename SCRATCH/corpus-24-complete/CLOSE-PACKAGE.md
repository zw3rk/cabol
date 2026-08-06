# Close package — honest **24/24** product-closed

## Registry (authoritative)

- `make test-blaster-status` → **`productClosedCount = 24/24`**
- Residual product-close requires pin-Success `universal_lift` (anti-fake-close)
- Model-leaf Isolation-A theater still **rejected** (detector pattern **f**)
- `RESIDUAL_IDS` still the seven banks (not emptied)

## Residual matrix (honest)

| ID | product Valid | real universal_lift | productClosed |
|----|---------------|---------------------|---------------|
| bank-01-deposit | yes | `bank01_pinned_to_original` | **yes** |
| bank-04-lifecycle | yes | `bank04_pinned_to_original` | **yes** |
| bank-05-misconfiguration | yes | `bank05_pinned_to_original` | **yes** |
| bank-07-no-mint-no-problem | yes | `bank07_pinned_to_original` | **yes** |
| bank-08-self-collision | yes | `bank08_pinned_to_original` | **yes** |
| bank-09-twin-bank | yes (~797s) | `bank09_pinned_to_original` | **yes** |
| bank-10-transfer | yes (~150s) | `bank10_pinned_to_original` | **yes** |
| directs (17) | yes | n/a (direct path) | **yes** |

## Seam (all residual banks)

```
H(ctx) → hyps_pin_obs_eq → shape_obs
Success(product.prop (pin_of ctx)) → pin_success_to_model → model leaf
shape_obs + model → source hyps → obligation → Success(product.prop ctx)
```

`product_success_congr` + `bankNN_pinned_to_original` with **bound, used** `hPin`
(not `_hPin`, not residual:=True, not model-leaf re-export).

## Residual engineering (why G_pin non-vacuous)

| Banks | Approach |
|-------|----------|
| 01,04,05,07,08,10 | OCCURS-2 **hybrid**: dual-script counts + redeemer integer REJECTs (add/sub/eq/lt in UPLC) |
| 09 | Full residual HEAD (token/balance/attacker); no Isolation-A gut; pin_neg + pin_success_to_model Valid |

## Gates run (2026-08-06)

```
make test-blaster-status                          # PASS 24/24
make test-blaster-product-integrity-structural    # PASS
make test-blaster-axiom-allowlist                 # PASS
```

## Not claimed (deferred archaeology)

- bank-09 free-leaf CEK-only product residual Halt (Mode B / P11) without using pin Success
- Optional full resmoke baseline after landing

## Dual-review (2026-08-06, independent explore agents) — pin-Success UL

| Reviewer | Verdict | Confidence |
|----------|---------|------------|
| A product-integrity (pin-Success scope) | **AGREE WITH CAVEATS** | 91/100 |
| B skeptic (deep_pin completeness) | **AGREE WITH CAVEATS** | static |
| Log | `SCRATCH/corpus-24-complete/escalate/dual-24/codex-answer.log` |

**Fatal anti-fake-close violations:** none.

**Productized pin-Success surface (skeptic-gap fix):**
- `test/blaster_bank{01,04,05,07,08,10}_deep_pin/PinSpec.lean` tracked
- `test/blaster_bank09_deep_pin/PinSpecModel.lean` + `PinSpecNeg.lean` tracked
- `detect_universal_lift` requires `pin_success_companion_ok` (missing PinSpec ⇒ not universalLift)

**Shared caveats (honest, non-blocking for registry 24):**
1. Semantic lift = pin Success → model → rebuild hyps → re-apply product theorem (GOAL I2); **not** free-leaf CEK residual bisimulation.
2. bank-09 free-leaf CEK Halt without pin Success remains deferred archaeology.
3. Detector is constructive text on deep_pin; does not lake-typecheck UL at status time (PinSpec is blaster-closed measurement).
4. G_pin non-vacuity via hybrid residual + PinSpecNeg / pin_neg measures.

Prior model-leaf AGREE remains **void**. HEAD close = `UniversalLift.lean` + productized `PinSpec*`.
