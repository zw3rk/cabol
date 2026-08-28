# WORK ORDER — Step 4 AdaBasic semantic + ABI repair

**Lane:** adabasic  
**Cwd / worktree:** `/Users/angerman/Projects/zw3rk/cabol-adabasic`  
**Branch:** `family/adabasic-dev`  
**ACL (write only):** `src/adabasic/`, `test/adabasic/`, `examples/adabasic/`, `examples/family/contracts/FC00-always-accept/adabasic/`, `examples/family/contracts/FC01-vesting/adabasic/`, `examples/family/contracts/FC02-hello-owner/adabasic/`, `examples/family/contracts/FC07-gift-simple/adabasic/`  
**Test target:** `make test-adabasic`; `make test-family-portfolio` (FC00/01/02/07 cells)  
**Controller baseline:** Step 3 trust-boundary commit on `master`

## Goal

Close recorded frozen semantic and ABI gaps for AdaBasic family ports (same case
IDs as PasCard evidence):

- FC00 malformed ABI fail-closed on `abi-always-accept-malformed-consumed-txinfo-or-scriptinfo-field`.
- FC01 claim/port/refund semantic accept cases.
- FC02 port semantic accept cases.
- FC07 port semantic accept cases.

Fix AdaBasic diagnostic origins where checker errors were mislabeled as Parser
when touching family compile surfaces (preserve other routes).

## Acceptance

1. Listed semantic cases match census expected outcomes after execution.
2. FC00 malformed ABI case rejects.
3. FC01 `port` is an honest distinct program (FL-W4-01), not claim bytecode reuse.
4. `make test-adabasic` green; portfolio FC00/01/02/07 AdaBasic probes pass.
5. Shipped public compile/check entry points only.

## Non-goals

- Controller manifest edits (controller merges after review)
- L4 emission / synthetic publication facts
- Co-authored-by trailers

## Handoff

Commit hash on `family/adabasic-dev`; honest note if any gate remains blocked.
