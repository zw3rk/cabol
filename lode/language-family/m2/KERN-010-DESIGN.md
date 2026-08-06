# KERN-010 — Rejection-taxonomy conformance suite (design + skeleton)

**Updated:** 2026-08-06  
**ADR:** 036 (cross-language agreement)  
**Depends:** KERN-009b categories in `Cabol_kernel.Rejection`

## Purpose

Define **executable** observational agreement on rejection **categories** (not free-form messages) across languages for shared ScriptContext vectors.

## Category set (KERN-009b)

Auth, Value, Time, Datum, Redeemer, Phase1, Schema, Bounds, Purpose, Other(tag).

## Suite shape (v0 skeleton)

1. **Fixture row:** `{ id; purpose; script_context_fixture_id; expected_accept; expected_category option }`
2. **Observation channel (test-only):** after BE-009 Failure, classifier maps error string / host rejection record → category. **Must not** alter production UPLC.
3. **Agreement:** same accept/reject; same category when `expected_category = Some _`.

## Current implementation status

| Piece | Status |
|-------|--------|
| Rejection.category fixed variants | **landed** (KERN-009b) |
| Host unit tests for category strings | **landed** (`make test-kernel`) |
| Generated ScriptContext Data vectors | **not landed** (blocked on SC-decode) |
| Off-chain classifier over eval traces | **not landed** |
| CI job for ADR-036 suite | **not landed** |

## Exit for “category agreement live”

- Non-empty fixture table for C01–C03 with expected categories
- Classifier deterministic under seed
- At least one PasCard + one CABOL (or second FE) observational pair green

Until then: accept/reject observational agreement (Phase B) may proceed for C00/peq paths; **category** agreement remains deferred with this design note as the placeholder.
