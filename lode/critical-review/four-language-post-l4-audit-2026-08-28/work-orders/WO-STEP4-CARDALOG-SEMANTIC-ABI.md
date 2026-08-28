# WORK ORDER — Step 4 CardaLog semantic + ABI repair

**Lane:** cardalog  
**Cwd / worktree:** `/Users/angerman/Projects/zw3rk/cabol-cardalog`  
**Branch:** `family/cardalog-dev`  
**ACL (write only):** `src/cardalog/`, `test/cardalog/`, `examples/cardalog/`, `examples/family/contracts/FC00-always-accept/cardalog/`, `examples/family/contracts/FC01-vesting/cardalog/`, `examples/family/contracts/FC02-hello-owner/cardalog/`, `examples/family/contracts/FC07-gift-simple/cardalog/`  
**Test target:** `make test-cardalog`; `make test-family-portfolio`  
**Controller baseline:** Step 3 trust-boundary commit on `master`

## Goal

Close recorded frozen semantic and ABI gaps for CardaLog (same case IDs as
evidence):

- FC00 malformed ABI fail-closed.
- FC01 claim/port/refund semantic accepts.
- FC02 port semantic accepts.
- FC07 port semantic accepts.

**FL-W2-02 scope (partial):** `Surface.compile` must return structured outcomes
for controlled rejection. Remove evidence wrapper that invents `CLOG-CHECK` at
`1:1`. Carry native Horn spans on family compile surfaces touched by this WO.

## Acceptance

1. Census-expected outcomes for listed cases after execution on shipped route.
2. Structured rejection tests for compile/check on at least one negative family fixture.
3. FC01 `port` honest distinct surface (FL-W4-01), not claim borrow.
4. `make test-cardalog` green; portfolio FC00/01/02/07 CardaLog probes pass.
5. No controller cwd edits; no attribution trailers.

## Non-goals

- Full Wave 2 diagnostic sweep outside touched routes
- L4 emission

## Handoff

Commit hash on `family/cardalog-dev`; honest residual blockers.
