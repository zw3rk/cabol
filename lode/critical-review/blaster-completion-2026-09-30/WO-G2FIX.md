# WO-G2FIX-A/B/C — Muse G2 corrective lanes

Three lanes with disjoint ACLs fixing Muse G2's P1/P2 findings against the
controller-amended freeze (commit `a8df9b036`). Each incorporates
`WORK-ORDER-COMMON.md`. Common law: never weaken an assertion — where a test
pinned the OLD ambiguous rule, re-pin it to the AMENDED rule at equal or
higher strength, and ADD the positive the old rule lacked.

## Lane A — C-INT4 (status/provenance/rebuild positive leg)

- **Objective:** make the pipeline able to classify its own honest evidence:
  P1-1 (multi-target declared completions), P1-2 (rebuild runner env), P1-3
  (production UL writer toolIdentity source), plus P3-1/P3-2/P3-3/P3-4/P3-7.
- **Worktree / branch:** `blaster/g2fix-a-20260930` @
  `~/Projects/zw3rk/cabol-blaster-g2fix-a-20260930` (base at dispatch).
- **Allowed writes:** `scripts/blaster_status.py`,
  `scripts/rebuild_blaster_universal_lift.sh`,
  `scripts/test_blaster_status_v3_unit.py`,
  `scripts/test_blaster_evidence_mutation.py`,
  `scripts/check_blaster_axiom_allowlist.py`,
  `scripts/test_blaster_axiom_policy_unit.sh`.
- **Required changes (exact findings, file:line in muse/g2/final-review.md):**
  1. P1-1 `_product_targets_reason` (blaster_status.py:1045): require
     non-empty + ≥1 `*.Theorems` + all manifest-DECLARED (declaredness check
     already at :1061). Re-pin `test_extra_target_completion_stale` and C4's
     `test_product_extra_target_completion_stale` to an UNDECLARED extra
     target; add a multi-target DECLARED positive to both suites.
  2. P1-2 `runner_env()` (rebuild_blaster_universal_lift.sh:293): export
     `BLASTER_DEEP_PIN_BANK` (from the bank arg), `BLASTER_NIX_PROOF_TOOLS`
     (the resolved `$PROOF_TOOLS`), and `BLASTER_GENERATOR="$CABOL"`.
  3. P1-3 (rebuild :205): `tool_identity = full_provenance.get("toolIdentity")`
     (post-C-INT extensions hold only deepPin); add a production-writer UL
     positive to the C4 suite (real stamp → real receipt) replacing the
     documented-deviation workaround if now unnecessary.
  4. P3-1: product `logDigest` live re-hash (mirror the UL
     `sha256_bounded_file` check) + C4 append-only-tamper negative.
  5. P3-2: UL `cabolHash`↔stamp-source cross-check in `_validate_ul_v2_receipt`.
  6. P3-3: unify declaration-set parsers (dedupe both sides).
  7. P3-4: reword the two stale Bank-09 prose sites to "research provenance;
     not a product path".
  8. P3-7: pin `universalLiftReceipt` in `_drift_fixture_projection`.
- **Bounded verification (all green):** mutation suite, provunit, statusunit,
  self-test, drift, vacuity, axiom policy unit + checker, C-INT2's un-marked
  finding test still passing. No nix/Lake/dune.

## Lane B — F-INT (campaign driver guards)

- **Objective:** P1-4 + P2-2 + P2-3 in `scripts/blaster_campaign.py`.
- **Worktree / branch:** `blaster/g2fix-b-20260930` @
  `~/Projects/zw3rk/cabol-blaster-g2fix-b-20260930`.
- **Allowed writes:** `scripts/blaster_campaign.py`,
  `scripts/test_blaster_campaign.py`,
  `lode/critical-review/blaster-completion-2026-09-30/campaign-driver.md`.
- **Required changes:**
  1. P1-4: per-attempt durable workspace — create the generated project /
     proof workspace INSIDE `attempt-<n>/` (frozen §5 amendment); NEVER
     rmtree a sealed attempt workspace (the current unconditional rmtree at
     :899 goes); cleanup may only remove scratch no receipt references.
  2. P2-2: after a successful writer call, classify via `blaster_status`
     (import or CLI) and require `Valid` + `productClosed` before
     `status="closed"`; record the verdict + reason in the ledger attempt.
  3. P2-3: UL skip-if-sealed must live-validate the existing receipt via the
     status classifier before skipping the rebuild.
  4. Unit tests: extend the shimmed suite to cover all three (durable
     workspace asserted present post-row; writer-Valid-but-status-open ⇒ row
     NOT closed with recorded reason; stale-shaped UL receipt ⇒ rebuild not
     skipped).
- **Bounded verification:** campaign unit suite + `py_compile`. No nix/Lake.

## Lane C — C-FRESH (hermetic freshness)

- **Objective:** P2-1 — make `scripts/test_blaster_evidence_freshness.py`
  pass at HEAD as a HERMETIC suite (v3 shapes, `generator` args, sealed
  axiom inputs), and split its one genuinely nix-dependent test (official
  tool identity + Make wiring) into a new small integration script
  `scripts/test_blaster_evidence_freshness_nix.py` invoked by
  `test-blaster-fast-integration` (Makefile edit ALLOWED for this lane only:
  adjust that one target's recipe).
- **Worktree / branch:** `blaster/g2fix-c-20260930` @
  `~/Projects/zw3rk/cabol-blaster-g2fix-c-20260930`.
- **Allowed writes:** `scripts/test_blaster_evidence_freshness.py`, new
  `scripts/test_blaster_evidence_freshness_nix.py`, `Makefile` (ONLY the
  `test-blaster-fast-integration` recipe; coordinate via the controller —
  lane A/B do not touch the Makefile).
- **Hermetic pattern:** converge on the C4/C2 fixture approach
  (`fake_nix_proof_tools`, synthetic repos, synthetic generator) for all
  sealing/stale-source/writer-fail-closed tests; keep every existing
  negative assertion's strength (adapt shapes, never drop checks); the
  Makefile-wiring assertion moves to the nix script (it greps the real
  Makefile — keep it there, reading is nix-free but the tool identity is
  not).
- **Bounded verification:** `timeout 600 python3
  scripts/test_blaster_evidence_freshness.py` (hermetic, no nix) green;
  `python3 -m py_compile` both files; `make -n
  test-blaster-fast-integration` parses; do NOT run the nix script.
