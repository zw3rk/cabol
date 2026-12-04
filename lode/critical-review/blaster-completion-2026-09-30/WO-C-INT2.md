# WO-C-INT2 — corrective: unify the deepPin closureDigest formula (writer vs classifier)

Incorporates `WORK-ORDER-COMMON.md`. Cross-lane finding from C4 (recorded as
`test_finding_deep_pin_closure_digest_formula_divergence`, an
`@unittest.expectedFailure`): the real writer and the real classifier compute
the stamp's `deepPin.closureDigest` with different formulas, so an honest
writer-sealed UL stamp can never pass live classification (fail-closed — no
dishonesty, but the UL eligibility path for all 7 refinement rows is blocked).

- **Controller-frozen formula decision (freeze §3.1 clarification):**
  `closureDigest := sha256_json({module: sha256} over EXACTLY the frozen
  per-bank required module set)` — no `bank` field, no extra modules. This is
  what `scripts/blaster_status.py:844 deep_pin_closure_digest` already
  implements. The writer side must use the same formula for the stamp's
  `closureDigest` field. A separate digest over the whole section
  (`{bank, moduleDigests}`) may exist ONLY under a different field name with
  a distinct purpose; if nothing consumes it, delete it rather than keep a
  divergent twin.
- **Task ID:** C-INT2. **Objective:** make writer-sealed UL stamps classify
  against the real classifier with no fixture reconciliation: C4's
  `faked_campaign_seams` must be reducible back to `fake_nix_proof_tools`
  (drop the closureDigest reconciliation seam), the `expectedFailure` marker
  on the finding test must be REMOVED (it must pass as a plain test — this is
  the fix landing, not a weakening), and the full verification chain stays
  green.
- **Worktree / branch:** `blaster/cint2-20260930` @
  `~/Projects/zw3rk/cabol-blaster-cint2-20260930` (base: current HEAD).
- **Allowed writes:** `scripts/blaster_provenance.py`,
  `scripts/blaster_status.py` (only if a second genuine divergence surfaces —
  justify), `scripts/test_blaster_evidence_mutation.py` (remove the seam +
  un-`expectedFailure` the finding test), and — only if their fixtures carry
  the old formula — `scripts/test_blaster_provenance_v2_unit.py`,
  `scripts/test_blaster_status_v3_unit.py`,
  `scripts/test_blaster_status_fixtures/`.
- **Forbidden:** everything else. No assertion weakening anywhere else; the
  mutation tests' negative classes must all still fail-closed.
- **Bounded verification (exact, all green):**
  - `timeout 600 python3 scripts/test_blaster_evidence_mutation.py`
  - `timeout 400 python3 scripts/test_blaster_provenance_v2_unit.py`
  - `timeout 400 python3 scripts/test_blaster_status_v3_unit.py`
  - `timeout 400 python3 scripts/blaster_status.py --self-test`
  - `PYTHONDONTWRITEBYTECODE=1 python3 scripts/blaster_status.py --check-drift`
  - `PYTHONDONTWRITEBYTECODE=1 python3 scripts/blaster_status.py --check-vacuity`
  - No nix, no Lake, no dune (evidence-freshness stays controller-deferred).
- **Non-goals:** no schema changes beyond the unified formula, no new
  features, no Makefile/CI.
