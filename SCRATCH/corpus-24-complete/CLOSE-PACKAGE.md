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

## Dual-review request

Re-review this package for:

1. Detector `analyze_lift_source` True on all seven UniversalLift.lean files
2. No theatrical patterns (a–f) in residual deep_pin lifts
3. Evidence receipts Valid + cabolHash match HEAD fixtures
4. Hybrid residuals still ≥1 PROCEDURE REJECT and erosion floors
5. Registry regeneration idempotent (no hand-edited status)

Prior syntactic AGREE on fake 24 is **void**; this package is the re-open claim.
