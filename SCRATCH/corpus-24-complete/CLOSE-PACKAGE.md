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

## Dual-review (2026-08-06, independent explore agents)

| Reviewer | Verdict | Confidence |
|----------|---------|------------|
| Skeptic (anti-fake-close checklist) | **AGREE WITH CAVEATS** | static |
| Product-integrity auditor | **AGREE WITH CAVEATS** | 87/100 |

**Fatal anti-fake-close violations:** none.

**Shared caveats (honest, non-blocking for registry 24):**
1. Semantic lift = pin Success → model → rebuild hyps → re-apply product theorem (GOAL I2 / detector shape); **not** free-leaf CEK residual bisimulation.
2. bank-09 free-leaf CEK Halt without pin Success remains deferred archaeology.
3. Detector is constructive text on deep_pin UniversalLift; PinSpec lemmas live in product/SCRATCH workdirs; status does not lake-typecheck UL.
4. G_pin non-vacuity claimed via hybrid residual + measured pin_neg/pin_success_to_model; not a separate registry field.

Prior syntactic AGREE on model-leaf fake 24 remains **void**. HEAD truth is `UniversalLift.lean` pin-Success transport for all seven residuals.

Commit: `9ba14519` (bank-09/10 close). Gates re-run post-commit: `make test-blaster-status` PASS 24/24 (no drift).
