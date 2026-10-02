# WORK ORDER — Flip gate (b): second-family devnet parity (confirmatory)

**Date:** 2026-10-02 · **Implementor:** mus · **Controller:** kimi ·
**No commits.** Runs AFTER the flip lane lands (it is the
"verify/confirm" the user ordered after the flip).

## Goal

Re-prove direct↔managed parity on a SECOND family (≠ privacy_bulletin_board,
which Lane V `34a72438e` already proved) on one devnet — the flip's
gate-(b) evidence, run as post-flip confirmation.

## Recipe

- Lane V dossier `lode/critical-review/midnight-direct-parity-2026-10-01/`
  is the template: same source through BOTH routes on one devnet
  (direct leg via the backend-emitted package, managed leg via
  compactc 0.31.1), deploy + calls + rejects, readbacks, state
  transitions, derived keys, fees.
- Family choice: pick from the 10 compactc-accepting non-loop families
  (FU2 dossier list). Must be deployable + callable with ledger state
  or observable return — suggested: `disclosed_scalar_ledger_write`
  (ledger state, simple). NOT `map_insert_abi` (open exec-crosscheck
  blocker), NOT R7 loop families (compactc depth wall — cannot run the
  managed leg). Justify the pick in the dossier.
- Devnet only (G4/G5 recipe); local proof-server 8.0.3 container,
  stopped+removed at closeout.
- The direct leg must compile with NO `--midnight-backend` flag
  (post-flip default) — record that this also exercises the flip.

## Acceptance

- 6/6-style tx matrix SucceedEntirely both routes; readbacks +
  identical state transitions + identical reject shape; derived-key
  comparison; fee comparison with the same honesty bars as Lane V
  (exact-match or analyzed delta vs same-route noise).
- EVIDENCE.md mirroring Lane V's structure, verdict PARITY HOLDS /
  DIVERGES (with evidence either way — a divergence is a STOP-and-
  report, never patch src in this lane).

## Boundaries

Writes: build scratch (`build/midnight-gateb-parity2/`) + dossier dir.
No src/ changes. No compactc changes. Load discipline; container
cleanup mandatory.
