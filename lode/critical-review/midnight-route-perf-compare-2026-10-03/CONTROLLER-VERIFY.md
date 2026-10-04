# CONTROLLER-VERIFY — Lane PERF — VERDICT: ACCEPT

Controller: kimi (pane 0:4.1). Verification 2026-10-03 ~22:50,
working tree at gap-closure HEAD `04f989dff` (merge in progress by
the concurrent session at verify time; dossier paths unaffected).

## Phase-1 matrix audit (controller-run, from raw CSV)

`SCRATCH/midnight-perf-2026-10-03/phase1-direct-clean.csv`:
- **30 clean data rows, 6 circuits × 5 runs** (plus header) — complete.
- **Zero rows with load1 ≥ 40** (awk sweep; clean-cell rule holds).
- **8 dropped records preserved in place** as `# dropped` comments
  with their load values and re-queue notes — the audit trail is
  intact, not silently deleted.
- Controller-recomputed medians from the CSV match REPORT.md exactly:
  bboard 1.597 s · until 99.515 s · varying 203.752 s ·
  if_defer 379.962 s · tally 1.243 s · replacing 1.347 s.
- Binary sha `e4c481b3` (FIX1+2+3 build) labeled on the clean cells;
  FIX2/FIX3 arms are error-path-only, unreachable on success timing —
  label verified plausible (both fixes touch rejection paths).

## Citation-phase spot checks (controller-run earlier this session)

- "6 inputs / 43 instrs" cell verified against the artifact itself:
  `build/midnight-direct/minor0/bboard/direct-zkir/official-text/post_message.ir-source-v2.zkir`
  = version {2,0}, num_inputs 6, 43 instructions. ✔
- Fee-absence claim verified: EVIDENCE tables record
  "not recorded / dust-upper-bound" per leg for both routes with
  reasons (indexer quirk, accrual exceeding fees). No unsupported
  fee/size claim anywhere. ✔
- minor0 taint relabeling (compactc-managed artifacts inside the
  minor0 tree) correctly identified and excluded from direct cells. ✔

## Process + ACL

Quiet-window gating observed across the whole run (poll chains,
drop/re-queue on mid-chunk spikes — 8 drops, all re-run to clean).
Mus touched only the dossier + its SCRATCH dir; ACL clean.
SCRATCH stays uncommitted per convention (reproducible via
`phase1-chunk.sh`/`phase2-inventory.sh`, both in scratch).

## Provenance note

The dossier's route table makes the strongest honest asymmetry
explicit: managed R7 artifacts DO NOT EXIST (upstream compactc depth
wall), while direct emits + deploys; proving R7 remains blocked on
the stateless-unprovable platform constraint. Both limitations are
recorded as such, not smoothed over.
