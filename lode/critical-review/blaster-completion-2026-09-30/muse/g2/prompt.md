# Muse Gate 2 — evidence and provenance implementation review

You are an independent reviewer. You did not author this work. **Read-only:
no edits, no builds, no Lean/Lake/Nix runs.** Cheap read-only shell commands
(grep, sed -n, python3 -c) are allowed.

## Candidate

- Candidate commit: `10b48d366` (this worktree's HEAD).
- Scope: the campaign's evidence trust boundary — plan
  `lode/BLASTER_NEXT.md` B1.1/B1.2/B1.3 (partial: live axiom checks run at
  proof time) + the supporting B2 repairs — implemented across Waves B/C and
  corrective lanes C-INT/C-INT2.
- Authority: `lode/critical-review/blaster-completion-2026-09-30/interfaces-freeze.md`
  (v1.1 — the frozen contract these lanes implemented), WORK-ORDER-COMMON.md,
  and the per-lane work orders WO-C1/C2/C3/C4, WO-C-INT, WO-C-INT2, WO-B-*.

## What to review (read the implementation, not just the diffs)

1. `scripts/blaster_provenance.py` — `toolIdentity` sealing
   (`seal_tool_identity`, `_generator_revision` with porcelain over
   Makefile/scripts/src/test/flake.*), `toolIdentityDigest`, evidence targets
   (`*.Theorems` + `CabolBlaster.UniversalLift` only), deepPin section
   (`build_deep_pin_section`, unified closureDigest formula), stamp/completion
   canonical-record laws.
2. `scripts/run_blaster_manifest.sh` — UL-evidence path (prior-object removal
   for UniversalLift olean/ilean, mandatory `BLASTER_NIX_PROOF_TOOLS`,
   `BLASTER_DEEP_PIN_BANK` gate), refusal of `BLASTER_ALLOW_EXTRA_TARGETS=1`
   on evidence-bearing runs, no other target emitting stamps.
3. `scripts/write_blaster_evidence_receipt.py` — proof-run-v3 emission,
   sealed-once `axiomCheck` inputs (repo-relative regular-file log,
   declaration-set digest), attempt/archive immutability paths.
4. `scripts/blaster_status.py` — v3 classification (exact field set,
   toolIdentity live re-hash, proofRevision+clean-tree closure eligibility,
   axiomCheck live validation), UL-v2 eligibility (deepPinClosure ==
   stamp closureDigest, per-bank required module re-verification,
   digest-only legacy demotion incl. Bank-09), v2 → unsupported-evidence,
   self-test hermeticity rework.
5. `scripts/check_blaster_axiom_policy.json` +
   `scripts/check_blaster_axiom_allowlist.py` +
   `scripts/print_blaster_product_axioms.sh` — policy v2 roles, exact
   heartbeat allowlist, required-module enforcement, the live-check contract
   (bounded, pinned tool, exit-code honest).
6. `scripts/test_blaster_evidence_mutation.py` (C4) — the B1.3 mutation
   classes over the REAL writer/provenance/status stack; check the negative
   coverage actually exercises each sealed input class and the positives are
   genuinely sealed.
7. `scripts/blaster_campaign.py` (Wave F, at this HEAD) — only as it bears
   on evidence: retention ordering (log copied into the immutable attempt
   dir BEFORE the writer), resume revalidation, blanket-override refusal.

## Known limitations to weigh (recorded, not hidden)

- `make test-blaster-evidence-freshness` (the one nix-realizing check) is
  DEFERRED: `nix path-info` times out under unrelated concurrent user
  builds. The controller recorded the contended run as inconclusive and will
  re-run it before the proof revision freezes. Its script content at this
  HEAD has NOT been updated for v3 (a C1 ACL repair reverted the one worker
  touch) — assess whether that file's v2-era expectations now disagree with
  the integrated writer, i.e. whether the deferred re-run will need a
  follow-up corrective lane.
- The full `make test-blaster-fast` aggregate run (OCaml suite via nix
  develop) is deferred for the same reason; its hermetic components all ran
  green individually (see below).
- Verified green at this HEAD (controller-run): status v3 unit (63),
  provenance v2 unit, axiom policy unit + checker scan, evidence mutation
  suite, campaign unit (22), self-test, drift, vacuity, status.sh, selector
  driver, matrix unit, structural integrity, caps unit, generator-identity
  unit, dry-run aggregate.

## Decide

1. Does the implementation match interfaces-freeze v1.1 exactly (field sets,
   digest formulas, eligibility rules, role table, per-bank module sets)?
2. Is there any path from a legacy/digest-only/unsupported receipt to product
   closure? Any way a mutated sealed input survives classification? Any way a
   non-manifest target or blanket timeout override produces evidence?
3. Are the mutation negatives (C4) strong enough to demonstrate the trust
   boundary, including mixed-run and copied-receipt cases?
4. Any place where the implementation is weaker than the plan's B1 exit
   criterion ("no old or source-unbound UniversalLift result can help close
   a row; mutation tests demonstrate this property")?
5. The deferred-freshness question above.

## Output format

End with exactly: `VERDICT: ACCEPT | REVISE | REJECT`

Before it: prioritized source-located findings (P1/P2/P3 + exact edit),
commands run + outcomes, explicit statements on frozen-syntax impact and
claims-vs-evidence. ACCEPT only if no P1/P2 remains.
