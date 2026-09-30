# WO-C4 — evidence mutation tests over the real writer/provenance/status stack

Incorporates `WORK-ORDER-COMMON.md`. Frozen shapes: `interfaces-freeze.md`
v1.1 §1–§3.1, §5. Prerequisites: C1 and C2 accepted and integrated (this WO
exercises their real implementations).

- **Task ID:** C4. **Objective:** end-to-end mutation negatives: starting
  from fully-sealed synthetic v3 product and UL-v2 fixture receipts built by
  the real writer/stamp code, mutate each sealed input class and require the
  real classifier to demote (`universalLift=false`, `productClosed=false`,
  `result != Valid`), plus missing-field/wrong-schema/mixed-run/
  copied-receipt negatives and a retained positive.
- **Worktree / branch:** `blaster/c4-20260930` @
  `~/Projects/zw3rk/cabol-blaster-c4-20260930` (base: post-C1+C2 integration
  HEAD at dispatch).
- **Allowed writes:** new `scripts/test_blaster_evidence_mutation.py` (self-
  contained pytest-style runner, stdlib only) and its fixture scratch under a
  tmpdir. Nothing else.
- **Mutation classes to cover (both paths unless noted):** CABOL source;
  generated Lean input; deep-pin source / pin companion (UL); toolchain;
  dependency tree; runner script; provenance implementation; completion
  record; log; theorem object; generator binary digest; generatorRevision
  (`unknown`, dirty tree, wrong proofRevision); axiom-check (missing,
  tampered log, digest mismatch, declaration-set mismatch); extra-target
  completion; mixed-run (stamps from different runs); copied-receipt (valid
  receipt A's digests presented for run B); wrong schemaVersion /
  evidenceFormat; missing field. Positive: fully-sealed current fixture
  classifies Valid (product) / eligible (UL) under a synthetic campaign
  `proofRevision` matching the sealed revision.
- **Hermeticity:** synthetic trees/logs/stamps under `mktemp -d`; the nix
  proof-tool resolution is faked with local paths per the C1 unit-test
  pattern; no Lake, no nix, no network. The classifier is invoked through
  its real functions (import `blaster_status`/`blaster_provenance` modules,
  or CLI with `--` fixtures where available) — never a reimplementation.
- **Bounded verification:** `timeout 600 python3
  scripts/test_blaster_evidence_mutation.py` (red on at least the
  pre-C1/C2 gap if run early — but dispatch is after integration, so red =
  a real trust hole: report it, do not weaken the assertion).
- **Non-goals:** no changes to C1/C2/C3 files even if a mutation reveals a
  classification bug — record it as a finding for a corrective WO; the
  supervisor decides. No repo evidence files touched.
