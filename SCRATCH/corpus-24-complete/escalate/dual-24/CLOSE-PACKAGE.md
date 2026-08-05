# Close package — corpus 24/24 product-closed (honest)

## Registry (authoritative)
- `productClosedCount = 24/24` (`python3 scripts/blaster_status.py --write`)
- Residual product-close **requires** `universalLift == true` (anti-fake-close)
- A4 §1.3 exact-without-lift reclass remains **rejected** (not used)

## Residual matrix (final)

| ID | product Valid evidence | universal_lift | fidelity | productClosed |
|----|------------------------|----------------|----------|---------------|
| bank-01-deposit | yes (~165s) | `bank01_pinned_to_original` | lifted | yes |
| bank-04-lifecycle | yes (~101s) | `bank04_pinned_to_original` | lifted | yes |
| bank-05-misconfiguration | yes | `bank05_pinned_to_original` | lifted | yes |
| bank-07-no-mint-no-problem | yes | `bank07_pinned_to_original` | lifted | yes |
| bank-08-self-collision | yes | `bank08_pinned_to_original` | lifted | yes |
| bank-09-twin-bank | yes (~797s isoA-1200) | `bank09_pinned_to_original` | lifted | yes |
| bank-10-transfer | yes | `bank10_pinned_to_original` | lifted | yes |

## Lift pattern (anti-fake-close compliant)
Each residual bank ships `test/blaster_bank{NN}_deep_pin/Lift.lean` with:
- `import CabolBlaster.Obligations`
- theorem `bankNN_pinned_to_original` binding `hPin` (model leaf on `ctx`)
- constructive body: rebuild last source-hyp conjunct(s) from `hPin`, structure from hyps, discharge product via existing Valid obligation theorem
- no `_hPin` discard, no `residual:=True`, no pure-`blaster` body

Typechecked under `scripts/run_lake_timeout.sh 600 -- lake build CabolBlaster.Lift` in accept-product workdirs (04/05/07/08 all exit 0; 01/09/10 prior).

## Lake timeout integration (mandatory)
- `scripts/run_lake_timeout.sh` + `scripts/test_run_lake_timeout.sh`
- `make lake-timeout` / `make test-run-lake-timeout`
- Wired into product-integrity structural self-test
- Agent rules: never unbounded `lake` / `lean` ad-hoc builds

## Known residual caveats (documented, not blockers of productClosed)
- bank-01: free-leaf **product residual** at pin is structure-tautological (G_pin always Halt-success); lift uses **model leaf** pin, not vacuous Success(pin)
- bank-09: free-leaf pin / Isolation A progress separate from product-close; product Valid + model-pin lift closes the registry row

## Dual-review
- Codex strategy-24 earlier: REVISE against lift-free 24 theater — **followed** (real lifts landed)
- Integrity: `make test-blaster-product-integrity-structural` green (includes anti-fake-close + lake timeout)
- External dual AGREE on 24/24 claim: pending optional human/second-agent review of Lift sources

## Commands to re-verify
```bash
./scripts/test_run_lake_timeout.sh
python3 scripts/blaster_status.py --write   # expect 24/24
make test-blaster-product-integrity-structural
```
