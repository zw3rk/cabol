# WO-F — campaign driver: resumable 24-row ledger, immutable attempts, retention

Incorporates `WORK-ORDER-COMMON.md`. Frozen shapes: `interfaces-freeze.md`
v1.1 §2 (writer v3 axiom inputs), §4 (live-check contract), §5 (ledger +
attempt layout + retention ordering), §6 (TSV authority). Prerequisites:
C1+C2+C3 accepted and integrated (receipt v3 writer, status eligibility, axiom
policy + live-check contract), B-ID accepted (keep tooling for identity runs
at Wave E — not needed by F itself).

- **Task ID:** F. **Objective:** implement the controller-facing campaign
  driver that runs the 24 rows (17 direct via per-fixture Make targets, 7
  refinement via the UL rebuild path) with exact row-set validation, one
  resumable ledger, immutable per-attempt logs/workspaces, retention of every
  artifact referenced by a canonical receipt, committed per-row timeout
  profiles, no blanket override, safe resume after interruption, and
  preservation of earlier successful evidence after a failed retry.
- **Worktree / branch:** `blaster/f-driver-20260930` @
  `~/Projects/zw3rk/cabol-blaster-f-driver-20260930` (base: post-C
  integration HEAD at dispatch).
- **Allowed writes:** new `scripts/blaster_campaign.py` (driver), new
  `scripts/test_blaster_campaign.py` (hermetic unit suite), new
  `lode/critical-review/blaster-completion-2026-09-30/campaign-driver.md`
  (operator doc: commands, resume semantics, retention policy layout).
- **Forbidden:** everything else — in particular `Makefile`, C1/C2/C3 files,
  `scripts/test_blaster_direct_matrix.sh` (already TSV-driven; the driver
  invokes make targets directly), `test/blaster_evidence/**` (the driver
  writes receipts only through the official writer CLI).
- **Required behavior (frozen §5):**
  1. Exact row-set validation: the requested set must be exactly the 24 known
     labels split 17 direct / 7 refinement (unknown, duplicate, missing ⇒
     fail before execution, naming the problem rows).
  2. Ledger: one JSON ledger per campaign at the frozen path
     (`…/blaster-completion-2026-09-30/ledger.json` rows section, shape per
     §5); every attempt appends `{n, startedAt, command, profile, capSeconds,
     exitCode, outcome, logPath, receiptPath}`; atomic writes (tmp+rename).
  3. Immutable attempts: campaign evidence root
     `test/blaster_evidence/campaign-2026-09-30/<fixture-id>/attempt-<n>/`;
     a new attempt never writes into an existing attempt dir; the bounded log
     is COPIED into the attempt dir BEFORE the writer is invoked with `--log`
     pointing at that copy (retention ordering); receipts therefore reference
     only campaign-root repo-relative paths.
  4. Caps: consume `test/blaster_prep_cek/ctf-matrix.tsv` per row; refuse a
     blanket timeout override; reject cap drift exactly like B-CAP.
  5. Direct rows: invoke the per-fixture Make target under
     `scripts/run_lake_timeout.sh` with the TSV cap, then the receipt writer
     CLI; refinement rows: the UL rebuild path then the product theorem, with
     both receipts required (per the plan's B5.4). Heavy execution is
     controller-scheduled; the driver must serialize rows itself (no parallel
     heavy rows) and honor `--rows`/`--resume`.
  6. Resume: revalidate ALL retained evidence for already-closed rows before
     skipping them (writer+status CLI); any invalidation downgrades the row
     to open and records it — never inherits closure.
  7. No row execution in unit tests: the suite drives the driver against
     PATH-shimmed make/lake/writer fakes (B-CAP's pattern) covering: row-set
     validation negatives; cap pinning (ctf-07/bank-13 3600) + cap-drift
     negative; **the required regression — successful receipt → failed retry
     → previous receipt and every referenced artifact byte-unchanged**;
     resume-after-interruption (kill mid-row, resume skips closed rows,
     reopens invalid ones); ledger append-only across retries; retention
     ordering (writer's --log arg points inside the attempt dir).
- **Bounded verification:** `timeout 600 python3
  scripts/test_blaster_campaign.py`; `python3 -m py_compile
  scripts/blaster_campaign.py`. No Lake/nix in the lane; the driver itself
  must route every heavy command through `run_lake_timeout.sh` (assert this
  in unit tests via the shim).
- **Non-goals:** no changes to receipt schemas (C1/C2 own them), no axiom
  live-check implementation (C3 owns it; the driver INVOKE it per §4 and
  pass its outputs to the writer), no Wave-E identity work, no real proof
  execution in the lane.
