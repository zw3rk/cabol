# Wave 11 — living status (residual path integrity)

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
| W11-B | Full-pipeline flagship (vesting multipath / N-of-M) | **open** | next slice |
| W11-C | Cost envelopes | **open** | deferred after B |

## Defects closed this wave

| ID | Status |
|----|--------|
| W10-D009 | **done** (unknown lines error when residual route active) |
| W10-D010 | **done** (REJECT after residual requires errors) |
| W10-D011 | **done** (multi-signer And) |
| W10-D012 | **done** (CardaLog residual_sc goal required) |

## Honesty

Residual SC surface is still a **privileged line route** (not yet full Menhir/AST lower for all FE residual forms). Wave 11-A removes **silent miscompilation**; W11-B moves product residual through normal pipelines for a flagship.

## Suites

backend 42 · pascard 274 · adabasic 194 · karda 193 · cardalog 152 · portfolio 8 — green.
