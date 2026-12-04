# Muse Gate 4 round 2 — driver after F-INT2

You are an independent reviewer who has not seen round 1. **Read-only: no
edits, no builds, no Lean/Lake/Nix runs** (cheap grep/sed/python3 -c ok).

## Candidate

- This worktree's HEAD. Round 1 (different fresh reviewer) found no P1 but
  two P2s: (P2-1) the C3 live-check bypassed `run_lake_timeout.sh` and the
  TSV cap, with an uncaught `TimeoutExpired` crashing the run; (P2-2) no
  fail-closed `BLASTER_NIX_PROOF_TOOLS` prerequisite (clean-shell campaigns
  would burn hours then fail every row's axiom gate). Corrective lane F-INT2
  applied both exact edits plus the P3 cheap wins (three commits, integrated).

## Your job (narrow follow-up)

1. Verify P2-1: `run_axiom_live_check` in scripts/blaster_campaign.py now
   routes through `scripts/run_lake_timeout.sh` with the row's TSV cap,
   keeps a Python safety net, and catches `TimeoutExpired` into a recorded
   error attempt; the rlt.tsv assertions pin the live-check cap; the doc
   names live-check in the routed set.
2. Verify P2-2: `main()` fails closed (exit 2, before any execution) unless
   `BLASTER_NIX_PROOF_TOOLS` names a dir with executable `bin/lake` (and
   `LAKE`, if set, equals it) with the build hint; the fake axioms shim
   enforces the same law; a fail-closed test exists; the doc has a
   Prerequisites section.
3. Confirm nothing new broke (spot-check the core machinery round 1 passed:
   immutable attempts, retention ordering, resume revalidation, fresh-status
   closure gate, byte-identity regression).
4. Any remaining P1/P2 in the driver's trust behavior?

The 26+ test suite passes at this HEAD (controller-run, exit 0). End with
exactly `VERDICT: ACCEPT | REVISE | REJECT`; before it, prioritized findings
(P1/P2/P3 + exact edit), commands run, frozen-syntax + claims statements.
