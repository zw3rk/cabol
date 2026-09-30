# WO-C2 — status v3 / UL-v2 eligibility, self-test hermeticity rework

Incorporates `WORK-ORDER-COMMON.md`. Frozen shapes: `interfaces-freeze.md`
v1.1 §1 (closure eligibility), §2 (v3 classification), §3+§3.1 (UL receipt
v2), §5 (campaign evidence root).

- **Task ID:** C2. **Objective:** make `blaster_status.py` classify v3
  product receipts and v2 UniversalLift receipts per the freeze, reject every
  legacy/digest-only path from product closure, and rework its self-test to
  isolated fixtures that accept an honestly open registry.
- **Worktree / branch:** `blaster/c2-20260930` @
  `~/Projects/zw3rk/cabol-blaster-c2-20260930` (base: post-B-integration HEAD
  at dispatch).
- **Allowed writes:** `scripts/blaster_status.py`,
  `scripts/rebuild_blaster_universal_lift.sh`, plus new
  `scripts/test_blaster_status_fixtures/` (hermetic fixture set) and new
  `scripts/test_blaster_status_v3_unit.py`.
- **Forbidden:** everything else — notably C1's three files, `Makefile`,
  `lode/BLASTER_STATUS.*` (machine-derived; regenerate only via
  `--write` where the WO says so).
- **Required behavior:**
  1. §2 classification: v3 requires the exact field set, `toolIdentity`
     live re-hash for runner+provenance (path exists + digest differs ⇒
     stale), `toolIdentityDigest` match, `axiomCheck` live validation (log
     present + digest match, declaration-set match, theorem-object agreement),
     and §1 closure eligibility: `generatorRevision.gitRevision` ==
     campaign `proofRevision` from `ledger.json` AND `dirty == false`, else
     `stale`. v2 ⇒ `unsupported-evidence`; legacy ⇒ unchanged. Product
     closure requires v3.
  2. §3/§3.1: `<id>-universallift.json` v2 (`universallift-rebuild-v2`)
     validated live: `deepPinClosure` == stamp `closureDigest`, every
     `moduleDigests` entry re-verified against `test/blaster_bankNN_deep_pin/`
     per the frozen per-bank required set (missing required module ⇒ fail
     closed), `toolIdentity` rules as above, completion/theorem-object
     binding, targets all manifest-declared. Legacy digest-only UL receipts
     (incl. Bank-09 `trusted-digest-only`) classify `legacy-unsealed`; no
     digest-only receipt closes a row. `proofRevision: null` ⇒ nothing closes.
  3. B2.2 self-test rework: self-tests use isolated fixtures under
     `scripts/test_blaster_status_fixtures/` (synthetic receipts/logs/trees),
     accept an honestly open or stale corpus registry, and never require
     completed live corpus proofs.
- **Failing tests (new unit suite, hermetic):** mutation negatives per freeze
  §B1.3 classes for BOTH paths (CABOL source, generated Lean, deep-pin
  source, pin companion, toolchain, dependency, runner, completion record,
  log, theorem object, missing-field, wrong-schema, mixed-run,
  copied-receipt, dirty-tree, unknown-revision, wrong-proofRevision,
  missing-axiom-check, tampered-axiom-log, extra-target completion) each
  forcing `universalLift=false`/`productClosed=false`; one positive for a
  fully-sealed synthetic v3 fixture (and one synthetic UL-v2 positive).
  (C4 later exercises the real writer/runner; these test classification.)
- **Bounded verification commands:** `python3
  scripts/test_blaster_status_v3_unit.py`; `python3 scripts/blaster_status.py
  --self-test`; `--check-drift`; `--check-vacuity`; `--check-anti-fake-close`.
  Do not run `--write` against the real corpus in the lane (the supervisor
  regenerates at C-int).
- **Non-goals:** no runner/provenance changes (C1), no axiom policy (C3), no
  registry regeneration, no Makefile changes.
