# WO-F-INT2 — driver corrective: live-check RLT routing + proof-tools prerequisite (G4 P2s)

Incorporates `WORK-ORDER-COMMON.md`. Muse G4 (fresh session, verdict REVISE,
no P1) found two P2s; the verbatim review with exact edits is at
`muse/g4/final-review.md` (P2-1, P2-2, and the P3 items you may fix in the
same files if cheap). Apply the P2 exact edits faithfully:

1. **P2-1:** `run_axiom_live_check` routes through
   `scripts/run_lake_timeout.sh` with the row's TSV cap (keep the Python
   timeout as a safety net, catch `TimeoutExpired` into a
   `(None, None, "live-check timed out…")` outcome instead of crashing the
   run); update the three `rlt.tsv` count assertions (+1 entry each, pinning
   the live-check cap); fix the operator-doc sentence to name live-check in
   the routed set.
2. **P2-2:** `main()` fails closed (exit 2, before any execution) unless
   `BLASTER_NIX_PROOF_TOOLS` names a dir with an executable `bin/lake`
   (and `LAKE`, if set, equals it), printing the
   `nix build .#blaster-proof-tools --no-link --print-out-paths` hint; add a
   Prerequisites section to the operator doc; make the fake axioms shim in
   the test suite require the variable like production does, and add a test
   for the new fail-closed prerequisite path.

- **Task ID:** F-INT2. **Worktree / branch:** `blaster/f-int2-20260930` @
  `~/Projects/zw3rk/cabol-blaster-f-int2-20260930` (base at dispatch).
- **Allowed writes:** `scripts/blaster_campaign.py`,
  `scripts/test_blaster_campaign.py`,
  `lode/critical-review/blaster-completion-2026-09-30/campaign-driver.md`.
- **Bounded verification (all green):** `timeout 600 python3
  scripts/test_blaster_campaign.py`; `python3 -m py_compile
  scripts/blaster_campaign.py`. No nix/Lake/dune; no proof runs.
- **Non-goals:** anything outside the G4 findings; no schema changes.
