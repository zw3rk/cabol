# WORK ORDER — Step 4 Karda semantic + ABI + compile_auto

**Lane:** karda  
**Cwd / worktree:** `/Users/angerman/Projects/zw3rk/cabol-karda`  
**Branch:** `family/karda-dev`  
**ACL (write only):** `src/karda/`, `test/karda/`, `examples/karda/`, `examples/family/contracts/FC00-always-accept/karda/`, `examples/family/contracts/FC01-vesting/karda/`, `examples/family/contracts/FC02-hello-owner/karda/`, `examples/family/contracts/FC07-gift-simple/karda/`  
**Test target:** `make test-karda`; `make test-family-portfolio`  
**Controller baseline:** Step 3 trust-boundary commit on `master`

## Goal

1. **Semantic + ABI gaps** (same IDs as other lanes): FC00 malformed ABI
   fail-closed; FC01/FC02/FC07 port (+ claim/refund) semantic accept cases.
2. **FL-W2-01:** `compile_auto` returns structured `compile_outcome` for
   controlled rejection. Remove span-from-message salvage that hides Typing vs
   Parser origins.
3. **FC00** if still using forbidden 0-of-1 threshold surrogate: replace with
   true unconditional always-accept through normal Karda array route (see
   `WO-POSTL4-KARDA-FC00.md` — still required if port.karda retains threshold).

## Acceptance

1. Frozen semantic/ABI cases listed in controller evidence observe census-expected outcomes for Karda.
2. New/updated tests prove `compile_auto` structured rejection (code + span), no invented 1:1 fallback.
3. FC00 Karda uses canonical always-accept route, not teaching threshold.
4. `make test-karda` green; portfolio probes for FC00/01/02/07 pass.
5. Shipped CLI only; no controller cwd edits; no attribution trailers.

## Non-goals

- FC05/FC06 (already dispatched earlier unless regressions found)
- L4 / emit_l4_facts
- Cost optimization

## Handoff

Commit hash; list any remaining census blockers.
