# WORK ORDER — Step 4 PasCard semantic + ABI repair

**Lane:** pascard  
**Cwd / worktree:** `/Users/angerman/Projects/zw3rk/cabol-pascard`  
**Branch:** `family/pascard-dev`  
**ACL (write only):** `src/pascard/`, `test/pascard/`, `examples/pascard/`, `examples/family/contracts/FC00-always-accept/pascard/`, `examples/family/contracts/FC01-vesting/pascard/`, `examples/family/contracts/FC02-hello-owner/pascard/`, `examples/family/contracts/FC07-gift-simple/pascard/`  
**Test target:** `make test-pascard`; `make test-family-portfolio` (FC00/01/02/07 cells)  
**Controller baseline:** Step 3 trust-boundary commit on `master`

## Goal

Close recorded frozen semantic and ABI gaps for PasCard family ports without
weakening the census oracle. Evidence currently shows:

- **FC00** `port`: ABI case `abi-always-accept-malformed-consumed-txinfo-or-scriptinfo-field` must **reject** (observed `validator-failure`, not accept).
- **FC01** `claim`, `port`, `refund`: semantic accept cases fail (`fc01-claim-accept`, payment/time noninterference, refund accepts).
- **FC02** `port`: semantic accept cases fail (`fc02-accept`, output/unused-context noninterference).
- **FC07** `port`: semantic accept cases fail (`fc07-accept`, wrong-redeemer, unrelated-txid noninterference).

Implement true frozen-policy behavior through the **public compile/eval route**
only. No expected-answer tables, host oracles, or scanner shortcuts.

## Acceptance

1. Each listed semantic case observes `success-unit` when the census expects accept; negatives unchanged.
2. FC00 malformed ScriptContext ABI case observes strict `validator-failure`.
3. FC01 `port` program is an honest distinct vesting surface (FL-W4-01): do **not** borrow claim route identity or bytecode; if port cannot be qualified yet, document blocker in commit message without faking passes.
4. `make test-pascard` green; portfolio vectors for affected policies pass PasCard probes.
5. Shipped CLI entry points only; no controller-cwd edits.

## Non-goals

- L4 publication / `emit_l4_facts`
- Cost-driven lowering (FL-W3-01…06)
- Co-authored-by / Generated-by trailers

## Handoff

Commit on `family/pascard-dev` with hash; note any remaining census blockers honestly.
