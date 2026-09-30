# WO-B-CAP — direct-matrix cap enforcement and per-attempt artifacts

Incorporates `WORK-ORDER-COMMON.md` (all ten terms).

- **Task ID:** B-CAP. **Objective:** make the receipt-writing direct-matrix
  driver consume the committed per-row timeout/profile authority, stop the
  blanket override, and stop reusing mutable log/workspace paths across
  invocations; hermetic tests with a faked `make`.
- **Base commit:** `81e95a325` (dispatch base; code-identical to the
  plan-verified `bbb008a4a` via the docs-only chain recorded in
  `baseline-b0.md`)
- **Worktree:** `~/Projects/zw3rk/cabol-blaster-bcap-20260930`
- **Branch:** `blaster/bcap-20260930`
- **Allowed writes:** `scripts/test_blaster_direct_matrix.sh`, new file
  `scripts/test_blaster_direct_matrix_caps.sh`
- **Forbidden:** everything else (notably `Makefile`, `test/blaster_prep_cek/`
  — the TSV is read-only input — `write_blaster_evidence_receipt.py`,
  `blaster_status.py`).
- **Prerequisites / dependents:** none / Wave F campaign driver builds on
  this; B-FAST aggregates your tests.
- **Frozen interfaces:** per-row authority is `test/blaster_prep_cek/ctf-matrix.tsv`
  (label, profile, cap): 19× plain 1200, ctf-06/ctf-09 legacy-list 1200,
  ctf-07 legacy-list 3600, bank-04 legacy-list-data-only 1200, bank-13 plain
  3600 (see `interfaces-freeze.md` §6). The 17 direct-row set is unchanged.
- **Known defects:** line ~48 `export BLASTER_LAKE_TIMEOUT_SECONDS=${…:-1800}`
  pre-empts the per-fixture Make defaults (ctf-07/bank-13 need 3600); line
  ~50 pins one shared `BLASTER_CTF_WORKDIR` for all rows; line ~108 reuses a
  fixed `logs/<id>.log` path truncated by `>` on retry.
- **Required behavior:**
  1. read caps/profiles from the committed TSV; never export a blanket
     default timeout; per-row `BLASTER_LAKE_TIMEOUT_SECONDS=<cap>`;
  2. per-attempt immutable artifacts: each invocation of a row writes
     `logs/<id>.<stamp>.log` (unique stamp) and a fresh per-attempt workdir
     (`work/<id>.<stamp>/` or per-run root); no truncation of a previous
     attempt's log; failed retries never overwrite a previous attempt's
     artifacts (this is the seed of the Wave-F immutability regression);
  3. validate the requested row set exactly (17 direct labels; unknown,
     duplicate, or missing rows fail closed);
  4. cap-drift check: the TSV's label/cap/profile content must match the
     frozen expectations above; tamper → hard fail naming the drifted row.
- **Failing tests (new `scripts/test_blaster_direct_matrix_caps.sh`, fake
  `make` via PATH shim — no Lake, no nix, no real receipts written into the
  repo; use a temp scratch):** positive: ctf-07 and bank-13 invocations pass
  `BLASTER_LAKE_TIMEOUT_SECONDS=3600` (asserted from the shim's recorded
  env), a plain row passes 1200; negative: blanket-default presence in the
  script's exports must be impossible (grep-level regression), tampered TSV
  copy → fail; immutability: two consecutive invocations of one row produce
  distinct log paths and neither truncates the other.
- **Bounded verification commands (exact):**
  - `bash scripts/test_blaster_direct_matrix_caps.sh` (red→green)
  - `bash -n scripts/test_blaster_direct_matrix.sh`
  - `timeout 300 bash scripts/test_blaster_direct_matrix_caps.sh` re-run for
    determinism.
- **Non-goals:** no full-matrix execution, no receipt-schema changes, no
  resume/ledger logic (Wave F), no Makefile edits.
