# Wave 11 — living status (residual path integrity + flagship evidence)

**Authority:** ChatGPT+Gemini synthesis  
`critical-review/EXTERNAL-REVIEW-SYNTHESIS-2026-08-08.md`  
**Baseline:** Wave 10 portfolio expose  
**Updated:** 2026-08-08

## Gating

| ID | Title | Status | Evidence |
|----|-------|--------|----------|
| W11-A1 | Multi-signer residual And | **done** | `compile_residual_sc_legs ~signers`; test_w11_multi_signer_and |
| W11-A2 | REJECT hard error on residual SC route | **done** | pascard/adabasic residual_sc_surface; tests |
| W11-A3 | Unknown/malformed residual lines hard error | **done** | residual_sc_surface; tests |
| W11-A4 | CardaLog requires `:- residual_sc.` | **done** | D012; without goal → Not_residual fallthrough |
| W11-B | Flagship residual evidence (vesting multipath / N-of-M) | **done, hardened matrix green** | FC01 claim/refund ×4 FE; FC03 2-of-3 +/− ×4 FE |
| W11-C | Cost envelopes | **done (text cap only)** | hard textual caps in `examples/family/COST.md`; ledger ExUnits CPU/memory unmeasured |

## Defects closed this wave

| ID | Status |
|----|--------|
| W10-D002 | **done** (FC03 2-of-3 residual programs ×4 FE; hardened matrix green) |
| W10-D009 | **done** (unknown lines error when residual route active) |
| W10-D010 | **done** (REJECT after residual requires errors) |
| W10-D011 | **done** (multi-signer And) |
| W10-D012 | **done** (CardaLog residual_sc goal required) |

## Honesty

Residual SC surface is still a **privileged line route**, not full Menhir/AST
lowering for all FE residual forms. W11-B is flagship residual evidence, not a
full normal-parser pipeline claim.

FC01 is represented by separate claim and refund residual programs in all four
FEs, not one redeemer-tag-dispatched UPLC program. Claim checks signer plus
lower-bound; refund checks custodian signer. FC03 has real residual programs in
all four FEs with 2-of-3 positive and 1-of-3 negative observations.

W10-D002 is **closed** after the hardened full verification matrix.

W11-C measures hard textual character caps only. Ledger ExUnits CPU and memory
remain unmeasured and are not inferred from text size.

GLM transport returned empty or no-delta in all four lanes. Copilot Luna
fallback was explicitly authorized, with isolated ACLs and per-lane review and
tests. This is fallback work, not normal GLM completion, and transport success
must not be implied.

## Suites

Hardened matrix: backend 46/46 · PasCard 285/285 · AdaBasic 200/200 · Karda
199/199 · CardaLog 163/163 · family portfolio 13/13 after a PasCard fixture
comment fix · optional C01 agreement 16/16. Hardened logs are recorded at
`lode/critical-review/family-waves-8-11-evidence-2026-08-08/wave11-suite-*-hardened.log`; the final family rerun is
`lode/critical-review/family-waves-8-11-evidence-2026-08-08/wave11-suite-family-portfolio-hardened2.log`.

Adversarial hardening is **closed**: residual routing is order-independent and
fail-closed; duplicate validity and payment clauses are rejected; backend
N-of-M preconditions are enforced; and PasCard/CardaLog signer-count tokens
are strictly validated.

## Residual audit items

Two **Low, diagnostic-only** consistency items remain:

- Karda recognizes `ASSERT <pkh> IN SIGNERS` as a vector candidate only at the
  exact token shape. Malformed standalone variants still reject, but may report
  a table-surface rather than vector-surface diagnostic.
- A quoted whitespace-only CardaLog signer-count token still rejects through
  backend `Invalid_argument`, rather than an earlier `CLOG-RESIDUAL-SC`
  diagnostic.

Neither item is fail-open or changes generated policy artifacts. They do not
reopen W10-D002, W11-B, or W11-C.
