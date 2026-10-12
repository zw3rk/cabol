## Progress
Status: IN PROGRESS
- Done: baseline; M1 done (R1/R2, matrix, wrong-name fixes, locked eval; suite green, baseline unchanged).
- In work: M2 tests-first (helper calls via static inlining).
- Next: M2 impl + LS split; M3 (modules/constrType); M4 (PlutusV3 in Karda).

## Baseline (base 5fe1d6bcd, branch family/ep-karda)
- Full per-file list: test/karda/ep_karda_baseline.txt (155 files x check+compile; the two commands agree everywhere).
- Fixture test/family/locked_fc01/family_vesting_claim.karda: check exit 0, compile exit 0, UPLC text 30435 bytes (incl. trailing newline; WO cites 30412).
- Corpus: 117 pass (exit 0), 37 refused (exit 1): 17 KARD-E2832 no-combinator, 14 non-locked "karda vector: empty" (no KARD code), 4 KARD-E2826 unknown datum key, 2 KARD-E2830 undeclared type.

## M1 — The two missing purpose forms
- R1 `PlutusV3.validator[f]` (f nullary): closed body, script ignores arg, no decode. R2 `PlutusV3.anyValidator[f]` (f `[ctx]`): ctx keys tx/redeemer/scriptInfo; 2-3-key index paths; reads below scriptInfo refused; no purpose check; backend purpose None.
- New tests: test/karda/ep_karda_purpose.ml (matrix helper; shapes copied from test/pascard/test_gen10_context_purpose.ml:99-171, bases built locally) + test/karda/test_ep_karda_m1.ml (29 tests: R1/R2 matrices, refusals, fixture matrix, locked eval incl. CLI).
- Wrong-name fixes: duplicate combinator now names first+second kinds at second span; duplicate export located at second. No test asserted the old text.
- eval/cost: new Teaching_locked route ([FIXTURE-LOCKED] spending context, declared-shape datum) for validator/anyValidator/spendingValidator; other four purposes stay Unsupported (exit 3). Changed: test_gen9_cli_honesty string_of_honesty_route gains the new arm (mechanical).
- Choices: redeemer is raw Data usable in byte equality; `ctx[`tx;`signatories]` accepted; TTx/TDatum/TCtx/TScriptInfo cannot be bound (KARD-E2904, was an unlocated crash); R2+malformed-scriptInfo accepts (scriptInfo never read).
- Lane suite: green (OUNIT_RUNNER=sequential dune build -j 1 @test/karda/runtest --force, exit 0). Baseline diff: unchanged (all 310 runs). Fixture UPLC 30435 -> 31395 bytes (redeemer cell in bind_context); verdicts unchanged.

## M2 — Lambdas that can be called, and smaller modules
- Pending.

## M3 — Modules in source and constrType
- Pending.

## M4 — The PlutusV3 adapter in Karda
- Pending.

## Diagnostic codes (new range KARD-E29xx)
- KARD-E2900 R1 policy takes parameters; KARD-E2901 R2 policy arity; KARD-E2902 context path (unknown ctx key, bad path, redeemer subread, mint view without context); KARD-E2903 unnarrowed scriptInfo read; KARD-E2904 binding a checked value.

## Commands run
- timeout 1200 dune build -j 1 src/karda/karda_main.exe -> exit 0.
- karda check / karda compile over fixture + 154 corpus files -> recorded above.
- M1 suite: 29 tests OK.
