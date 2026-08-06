# GLM wave3 findings (post M2→audit merge)

**Date:** 2026-08-06  
**Merge:** `645a4a62` M2 kernel into `audit/2026-06-17-findings`  
**Branch tip (this wave):** see `git log`

## Jobs

| ID | Effort | Result |
|----|--------|--------|
| **M2 merge** | — | **done** clean ort merge |
| W3-C11 Class A batch | HIGH | **25/25** identical (GLM) + orchestrator 30/30 identical on first 31 contracts |
| W3-R12 name-supply design | HIGH | `DESIGN-name-supply.md` — threaded supply plan (ideal) |
| W3-I16 name-supply impl | HIGH | **mutex serialization** interim (`7931f032`) + `NAME-SUPPLY-IMPL.md` |
| W3-D13 wire kernel plan | MED | `WIRE-KERNEL-PLAN.md` — purpose typing, backend dep |
| W3-R14 credential/schema review | MED | `REVIEW-credential-schema.md` — not fully PasCard-ready |
| W3-T15 interval/bounds tests | MED | `3b510886` edge tests |

## Class A

Backend ≡ legacy UPLC on expanded corpus (**0 differs** in orchestrator batch of 30 both_ok).  
See `CLASS-A-BATCH.md` and `CLASS-A-BATCH-ORCH.md`.

## Name supply

- **Shipped:** process-wide mutex around `compile_from_cps` + concurrent Domain test.
- **Designed (next):** real per-call `Name_supply` threaded through codegen (R12 doc); mutex is interim concurrency safety, not full isolation purity.

## Next (wave 4 / M3 prep)

1. Backend depends on `cabol.kernel`; type `purpose` field (WIRE-KERNEL-PLAN first PR)
2. Address R14 High items on Schema fingerprint stability
3. Optional: start name-supply threading per DESIGN doc
4. PasCard vertical slice using FE-HOWTO

## GLM offload score

All design/review/report/test-edge jobs ran on **glm-5.2**; only mutex implementation used Grok subagent (high-risk multi-module safety).
