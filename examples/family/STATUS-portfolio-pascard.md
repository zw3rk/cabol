# PasCard family portfolio coverage (Wave 11)

The family contracts (FC00–FC07) live in the controller repo under
`examples/family/contracts/`. The FC01 claim/refund and FC03 residual PasCard
programs are present in the integrated controller tree and are covered by the
family harness.

## FC01 / FC03 / FC05 / FC07 residual SC ports

These ports use the residual SC surface forms:

```pascard
require-tx-signed-by <pkh>
require-tx-lower-bound <deadline>
require-tx-value-paid-to <addr> <need>
```

which compile in the controller via `src/pascard/residual_sc_surface.ml`
(`Residual_sc_surface.try_compile`). FC01 claim and refund are separate
programs: claim requires `ben` and lower bound 1000; refund requires `cust`.
FC03 requires 2 of `a1`, `a2`, and `a3`.

The residual route is privileged line handling. These ports are not a claim
that all residual forms use the normal parser/AST pipeline.

## Where the observational tests live

The BE-009 −/+ observational tests for these residual SC ports are owned by the
**controller family harness** `test/family/test_portfolio.ml`, which loads each
FC PasCard port via
`Cabol_pascard.Pascard.compile_source` and evaluates pinned ScriptContext Data
accept/reject scenarios. FC01 claim/refund and FC03 are included across the
four FEs. Run there as:

```
make test-family-portfolio
```

W10-D002/FC03 is **closed** after the green hardened matrix: backend 46/46;
PasCard 285/285; AdaBasic 200/200; Karda 199/199; CardaLog 163/163; family
portfolio 13/13 after a PasCard fixture comment fix; optional C01 agreement
16/16. Hardened logs are recorded at
`lode/critical-review/family-waves-8-11-evidence-2026-08-08/wave11-suite-*-hardened.log`, including the family rerun
`lode/critical-review/family-waves-8-11-evidence-2026-08-08/wave11-suite-family-portfolio-hardened2.log`.

GLM transport returned empty or no-delta in the PasCard lane. Copilot Luna
fallback was explicitly authorized and used under the isolated ACL, followed
by lane review and tests. This is not normal GLM completion and must not be
described as transport success.

Adversarial hardening is closed: residual routing is order-independent and
fail-closed, duplicate validity and payment clauses are rejected, backend
N-of-M preconditions are enforced, and PasCard/CardaLog signer-count tokens
are strictly validated.
