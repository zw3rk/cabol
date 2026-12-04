# Independent four-language same-contract review

**Review date:** 2026-08-13
**Controller:** `audit/2026-06-17-findings` at `2126fd6958458d6520d3ffb8ec532a4ceb5f3bce`

## Scope inspected

Primary documents:

- `lode/language-family/FOUR-LANGUAGE-WHOLE-CODE-REMEDIATION-PLAN-2026-08-13.md`
- `lode/language-family/GOAL-FOUR-LANGUAGE-SAME-CONTRACT-PUBLIC-COVERAGE-2026-08-13.md`
- `lode/language-family/PREREQUISITE-STAGE0-2026-08-13.md`
- `lode/language-family/FOUR-COMPLETE-STATUS.md`
- `lode/language-family/dossier/11-CROSS-LANGUAGE-EXAMPLE-CONTRACTS.md`
- `examples/family/PORTFOLIO.md`
- `test/family/language_sample_parity.json`
- `test/family/test_portfolio.ml`
- `test/family/test_native_identity.ml`

Contract evidence:

- Every source under `examples/family/contracts/FC00-*` through `FC07-*`
- FC01, FC03, and FC05 `SPEC.md` and `STATUS.md`
- Selected PasCard and AdaBasic public matrix sources
- `src/cardalog/fc01_live_plan.ml`
- `src/cardalog/fc05_dispatch_plan.ml`
- Karda family FC01/FC03/FC05 sources

Review-input document identities:

| File | Lines | Bytes | SHA-256 |
|---|---:|---:|---|
| Whole-code audit | 949 | 49,456 | `8d81d633c6bd1e45208ffa2b58613dfec8a502f690e3bfdcf582bcb0aa1a2891` |
| Successor goal | 597 | 30,391 | `48af42191581517c6283a86dcfe001c53072b26bf4602724213efba8a6aac723` |

Scoped `git diff --check` passed. I did not run heavyweight product suites.

## L1–L4 finding

### L1 — human source parity: yes, scoped

All four languages have human-readable ports for:

- FC00 always-accept
- FC01 vesting
- FC03 2-of-3 multisig
- FC05 recovery vault
- FC07 gift

FC02 is only a signer approximation, not the original message-equality policy. FC04 and FC06 do not have four-language ports.

This is semantic-family coverage. It is not syntax identity. PasCard, AdaBasic, CardaLog, and Karda intentionally use different source forms.

### L2 — owned compiler-route parity: partial

FC01 and FC03 have cross-four family test execution over checked-in family sources.

FC05 has checked-in Claim and Cancel sources for all four languages, but `test/family/test_portfolio.ml` executes only the PasCard FC05 sources. Other four-language FC05 evidence comes from language-local or native-identity tests. Those tests use internal canonical sources or embedded strings in several routes. They do not establish exact checked-in source origin through one common public route.

### L3 — normalized semantic parity: no

The current routes do not yet execute one frozen semantic contract and vector set:

- FC01 has a known PasCard mismatch: `examples/pascard/canonical_claim_v2.pascard` adds a payment requirement absent from the signer-and-time family policy.
- FC03 has 2-of-3 accept and 1-of-3 reject across all four routes, but lacks separate cross-four duplicate-signer and over-bound-input observations.
- FC05 uses separate Claim and Cancel family artifacts. These cannot establish `unknown-action-reject` at one validator boundary.
- FC05 action tags differ: CardaLog uses 0/1 while Karda uses 1/2. This is acceptable only through an explicit checked, receipt-bound ABI adapter.

### L4 — qualified public example parity: no

The live registry contains exactly:

- `example`: 0/16
- `test-only`: 16/16
- `absent`: 0/16

All sixteen cells report retained receipt digests as `not-recorded`. Therefore there is no receipt parity, public-driver parity, or qualified public sample parity.

The audit’s main answer is correct:

> Yes at the nominal family-source boundary; no at the syntax-identical, normalized-policy, receipt, or qualified public-example boundary.

## Material correction required

The audit and goal name the PasCard FC01 mismatch, but omit a second concrete FC01 mismatch in the CardaLog public candidate.

`test/family/language_sample_parity.json` names the checked-in family FC01 sources while identifying the route as `Fc01_live_plan -> Fc01_live_cps`. However, `src/cardalog/fc01_live_plan.ml` defines its canonical policy as:

- sum payments to `ben`;
- require `Paid >= 5`;
- require validity lower bound `>= 100`;
- do not consume `tx_signatory` in the `fc01_vested` rule.

That is not FC01’s beneficiary-signer plus deadline-1000 policy. It is also not the exact checked-in family source. This is both a semantic mismatch and an origin mismatch.

Suggested audit addition:

> The current CardaLog FC01 flagship route is also not the family FC01 policy. `Fc01_live_plan.canonical_source` requires payment at least 5 and validity lower bound at least 100, while its rule does not consume `tx_signatory`. The family specification requires the beneficiary signer and validity lower bound at least deadline 1000, with payment noninterference. The registry names family source paths but identifies `Fc01_live_plan/Fc01_live_cps` as the route. This route cannot count as FC01 parity until the exact checked-in family bytes enter a public signer-and-time route, or a new idiomatic CardaLog route implements that exact policy. Require wrong-signer rejection and payment noninterference.

The goal’s FC01 gate should add the same explicit red condition.

## Goal and delegation assessment

The successor goal is otherwise comprehensive and correctly structured:

- It preserves the four non-substitutable L1–L4 levels.
- It keeps the matrix at 0/16 until accepted evidence supports promotion.
- It closes S-02, all P0/P1 routes, L-C3, K2, receipt R1–R5, and driver D1–D3 before dependent promotion.
- It freezes one semantic authority, exact source bytes, vector IDs, ABI adapters, artifacts, and receipts before implementation.
- It promotes common contracts atomically in four-language quartets.
- It requires bounded commands, TDD, exact source-origin checks, mutation controls, deterministic rebuilds, and no push or deployment.
- It assigns controller-owned implementation and mechanical work to Luna.
- It preserves frontend ownership: Luna middle-manager → actual GLM in isolated worktrees.
- It assigns architecture, semantic equivalence, trust-boundary, quartet, and final reviews to fresh Sol xhigh agents.
- It prevents Luna from serving as its own independent reviewer.
- It preserves rejected implementations as forensic evidence only.

## Verdict

**DEFERRED-DOCUMENT pending one correction.**

The L1–L4 conclusion, matrix boundary, goal architecture, and delegation law are sound. Add the explicit CardaLog FC01 semantic/origin mismatch to the audit and goal before treating the documents as final.

After that correction, my verdict is **PASS-SCOPED for the audit merge and goal prompt only**. Product parity remains **DEFERRED at 0/16 public examples**.
