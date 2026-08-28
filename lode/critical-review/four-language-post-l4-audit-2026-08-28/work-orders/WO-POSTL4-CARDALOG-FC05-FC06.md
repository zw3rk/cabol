# WORK ORDER — CardaLog / FC05+FC06 frozen-policy repair

**Lane:** cardalog  
**Cwd:** `/Users/angerman/Projects/zw3rk/cabol-cardalog`  
**Branch:** `family/cardalog-dev`  
**ACL:** `src/cardalog/`, `test/cardalog/`, `examples/cardalog/`, `examples/family/contracts/FC05-vault-claim-cancel/cardalog/`, `examples/family/contracts/FC06-htlc-hashlock/cardalog/`  
**Test target:** `make test-cardalog`, FC05/FC06 portfolio cells

## Goal

Implement frozen FC05 claim/cancel action dispatch and FC06 claim/refund in
CardaLog Horn/residual form through public `cardalog compile` routes. Fix
wrapper-obscured diagnostics only within ACL if needed for FC05/FC06 tests.

## Acceptance

1. FC05/FC06 family ports pass portfolio vectors with action dispatch.
2. `make test-cardalog` green.
3. Unknown-action and malformed-action negatives fail at FE boundary.
4. No attribution trailers.

## Non-goals

- Broader diagnostic refactor (FL-W4-01)
- Cost optimization
