## Progress

Status: IN PROGRESS

Steps done: brief read; base builds; baseline recorded (test/baseline_ep_cabol.txt).
Step in work: M1 failing tests (fixture copies + test_ep_purpose.ml).
Next: M1 impl (purpose.ml, AST wrapper, parser, validator PURP001-4, transform, cip57); M2; M3; M4; M5.

## Baseline (spec: parse/compile locked fixture + 154 corpus)

Full list: test/baseline_ep_cabol.txt (exit + first error code per file).
Parse: 155/155 pass (locked + 154 corpus). Compile: 7 pass (CU-033, CU-052,
CU-095, CU-115, CU-162, CU-166, CU-167), 148 fail: 129 TARGET007 (incl locked
fixture 36:19 BYTE-STRING), 18 no-code (CPS/transform errors, incl CU-201
wrong-purpose gate), 1 BE-CODEGEN. `make compile-examples`: 0 pass / 252 fail.

## M1 — Named purpose on the locked text

TBD.

## M2 — R1/R2

TBD.

## M3 — Migration

TBD.

## M4 — LINKAGE schema

TBD.

## M5 — COPY

TBD.

## Diagnostics

TBD (one new code range).

## Open problems

None yet.
