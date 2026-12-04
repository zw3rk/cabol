# AdaBasic dead-wedge retirement — cleared GPT-5.6-sol xhigh review

**Verdict: APPROVE — no findings.**

## Fixed evidence packet

- Base: `9929450fa3d56448c78d645b2acbf7178cbe4cba`
  - Tree: `1f4fda0728aa39e9205c1c5f491e3e3fdd26279f`
- RED: `4137c767a274465a6050f9408ab6a05a57121d50`
  - Parent is exact base
  - Tree: `39662e36f5242b7674495554c312afcbd476dc4d`
- GREEN/head: `e9127621a789abb83cd886d94668587d5eac27ce`
  - Parent is exact RED
  - Tree: `9d21481a37823a044e8c9db457fc58d3b3aae46f`

## ACL and deletion evidence

- Range: 22 paths, `+340/-4251`; every path is under `src/adabasic` or
  `test/adabasic`.
- No `examples/adabasic` or out-of-ACL change.
- Modified: `adabasic.{ml,mli}`, `basic_pluc_measurement.{ml,mli}`, both Dune
  files, `test_a4g_fc03_live.ml`, `test_a4h_fc01_live.ml`,
  `test_basic_eval.ml`, `test_membership_expression.ml`, and
  `test_signer_present.ml`.
- Added: `test_adabasic_installed_api.ml`.
- Deleted source files are exactly:
  - `basic_signer_envelope.{ml,mli}`
  - `basic_signer_residual.{ml,mli}`
  - `basic_vesting_residual.{ml,mli}`
- Deleted direct test files are exactly:
  - `test_a4c_signer_residual.ml`
  - `test_a4d_boolean_fc03.ml`
  - `test_a4e_signer_envelope.ml`
  - `test_a4f_fc01_vesting.ml`

## Public API

- Facade inventory changes from 19 to 16 module aliases.
- The only removals are `Basic_signer_residual`, `Basic_signer_envelope`, and
  `Basic_vesting_residual`.
- All retained aliases remain byte-for-byte named: canonical CLI/install,
  checker/Core, FC01/FC03/FC05/context, parser/formatter, `Residual`, `Surface`,
  and supporting syntax/types.
- The installed library has no file for any retired module.
- `Basic_signer_runtime` remains in Dune `private_modules`, has no installed
  `.cmi`, and retains six live consumers: canonical CLI, context, FC01, FC03,
  FC05, and FC06.

## Coverage re-home

- A4c checked spans moved to `signer_present:checked Core signer spans`.
- A4c membership, nominal injection, bounds, and IF behavior moved to
  `signer_present` membership/nominal tests plus `membership_expression`
  MAX-9 and checked-Core LET/IF tests.
- A4c CPS/map/determinism/name uniqueness moved to live FC03
  `artifact-is-live-residual`, `source-map-structural-evidence`, exact joins,
  and configuration/determinism.
- A4c malformed/handcrafted Core moved to
  `signer_present:malformed Core is closed`, BasicEval preflight guards, and
  live FC03 rejection matrices.
- A4d parser/Boolean graph moved to live FC03 checked-shape/source-identity
  tests plus existing ABAS-ID-03/04 parser coverage.
- A4d truth table, order, duplicates, bounds moved to the live FC03 matrix and
  malformed-context matrix.
- A4d forged input/errors moved to live canonical-envelope and checked-boundary
  rejection matrices.
- A4d short circuit moved to
  `basic_eval:Boolean short-circuit skips unassigned DIM`.
- A4e accept/reject, artifacts, sizes, determinism, CIP-57, and measurement
  moved to live FC03/FC01 configuration, artifact, Flat, and same-artifact
  measurement tests.
- A4e cost parsing moved to the new exact shared-cost-parser test with the same
  valid case and 11 invalid cases.
- A4f format and checker errors moved to two new focused FC01 tests.
- A4f beneficiary/deadline semantics, map/determinism, residual structure, and
  fail-closed behavior moved to the live FC01 matrix, artifacts/evidence,
  measurement, checked-boundary, malformed-context, and policy tests.
- Membership `compile_source` and `compile_and_evaluate` calls were replaced by
  checked-Core shape plus positive/negative BasicEval behavior. The explicit
  ELSE test still pins the exact `always` rejection.
- The removed A4h legacy assertion is replaced by the live artifact assertion
  that the mode is `Residual` and that fixture/host markers are absent.

## TDD and installed boundary

- RED changes only `test/adabasic/dune` and the new installed API test.
- At RED, the exact installed suite runs four cases: the supported facade
  passes; exactly the three retired-module negatives fail because all three
  still compile.
- At head, the same suite passes 4/4.
- Negatives require `ocamlfind`, `ocamlopt`, the installed facade, a nonzero
  compiler exit, and diagnostics containing both `Unbound module` and the
  exact retired name. They are non-vacuous.

## Independent gates

- `dune build @install`: PASS.
- Exact installed boundary: 4/4 PASS.
- Focused:
  - signer-present: 7/7 PASS
  - BasicEval: 13/13 PASS
  - membership-expression: 18/18 PASS
  - live FC03: 15/15 PASS
  - each new FC01 test selected directly: PASS
- `make examples-adabasic`: PASS, four examples.
- `make test-family-native-identity`: 4/4 PASS.
- `make test-family-portfolio`: 27/27 PASS.
- `make test-adabasic`: one failure only,
  `a4h-fc01-live:live-matrix`, on
  `beneficiary,x,x,x,x,x,x,x,x:100`.
- Exact-base focused A4h: the same input and failure, with identical
  fingerprint `cc147185a0c6d5a4b18fe89d237bf182` and cost
  `cpu=18844667 mem=72437`.
- The candidate adds two passing tests; it does not cause or weaken the
  protected expectation. This lane failure is pre-existing, not a regression.

## Integrity

- `git diff --check 9929450f..e9127621`: PASS.
- Trailer scan of both commits: empty.
- Status: clean, `family/adabasic-dead-wedges-r2`.
- No unrelated production behavior changed. Non-deletion source edits are
  facade/Dune removal and stale-comment cleanup only.

The pre-existing protected A4h ninth-signatory expectation remains outside
this range. It does not block approval of OX-B07/OX-F03.
