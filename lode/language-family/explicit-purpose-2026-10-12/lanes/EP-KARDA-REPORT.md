## Progress
Status: IN PROGRESS
- Done: read rules/WO/AUTH; base build green; baseline recorded (fixture ok, 117/154 pass, 37 refused).
- In work: M1 tests-first (R1/R2 sources + six-purpose matrix helper).
- Next: M1 impl (validator/anyValidator, deep index, wrong-name fixes, eval/cost); lane tests; M2..M4.

## Baseline (base 5fe1d6bcd, branch family/ep-karda)
- Full per-file list: test/karda/ep_karda_baseline.txt (155 files x check+compile; the two commands agree everywhere).
- Fixture test/family/locked_fc01/family_vesting_claim.karda: check exit 0, compile exit 0, UPLC text 30435 bytes (incl. trailing newline; WO cites 30412).
- Corpus: 117 pass (exit 0), 37 refused (exit 1): 17 KARD-E2832 no-combinator, 14 non-locked "karda vector: empty" (no KARD code), 4 KARD-E2826 unknown datum key, 2 KARD-E2830 undeclared type.

## M1 — The two missing purpose forms
- Pending.

## M2 — Lambdas that can be called, and smaller modules
- Pending.

## M3 — Modules in source and constrType
- Pending.

## M4 — The PlutusV3 adapter in Karda
- Pending.

## Diagnostic codes
- Pending (one new range).

## Commands run
- timeout 1200 dune build -j 1 src/karda/karda_main.exe -> exit 0.
- karda check / karda compile over fixture + 154 corpus files -> recorded above.
