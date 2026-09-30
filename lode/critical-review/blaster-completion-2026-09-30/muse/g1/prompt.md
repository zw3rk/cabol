# Muse Gate 1 — workflow DAG and frozen-interface design review

You are an independent reviewer. You did not author this work. Review the
campaign design below and return a verdict. **Read-only: make no edits, run no
builds, run no Lean or Lake commands, run no Nix realizations.** You may run
cheap read-only shell commands (grep, sed -n, git log/show/diff, python3 -c
for hashing) if needed to verify claims against the tree.

## Candidate under review

- Candidate commit: `81e95a325` (this worktree's HEAD).
- Authority chain: goal `lode/GOAL-BLASTER-COMPLETION-GLM-WORKFLOW-2026-09-30.goal`
  → plan `lode/BLASTER_NEXT.md` (accepted by
  `lode/critical-review/blaster-plan-2026-09-29/r3-astra-review.md`) → campaign
  dossier `lode/critical-review/blaster-completion-2026-09-30/`.
- Files to review completely:
  - `lode/critical-review/blaster-completion-2026-09-30/CAMPAIGN.md` (DAG,
    lane/worktree/ACL table, gate + resource schedule)
  - `lode/critical-review/blaster-completion-2026-09-30/interfaces-freeze.md`
    (the frozen shared interfaces — the core of this gate)
  - `lode/critical-review/blaster-completion-2026-09-30/baseline-b0.md`
  - `lode/critical-review/blaster-completion-2026-09-30/WORK-ORDER-COMMON.md`
  - `lode/critical-review/blaster-completion-2026-09-30/WO-B-SEL.md`,
    `WO-B-ENV.md`, `WO-B-HB.md`, `WO-B-CAP.md`
  - `lode/critical-review/blaster-completion-2026-09-30/ledger.json`
- Cross-check the design against the plan's B1–B5 requirements and against the
  real code where the design makes factual claims:
  - `scripts/blaster_status.py` (receipt classification, self-test),
  - `scripts/blaster_provenance.py` (stamp/completion formats),
  - `scripts/run_blaster_manifest.sh` (runner, tool resolution),
  - `scripts/write_blaster_evidence_receipt.py` (receipt writer),
  - `scripts/test_blaster_direct_matrix.sh`, `test/blaster_prep_cek/run_ctf_matrix.sh`,
  - `scripts/test_blaster_ctf_strict.sh`,
  - `scripts/test_blaster_product_integrity_structural.sh`, `flake.nix`,
  - `scripts/check_blaster_axiom_allowlist.py`,
  - `scripts/test_blaster_generator_identity.py`, `Makefile` (blaster targets),
  - `test/blaster_evidence/README.md`.

## What this gate must decide

1. Is the dependency DAG correct and acyclic, with every plan requirement
   B0–B7 mapped to a wave, and ordering that respects the plan's hard
   constraints (driver before proof-revision freeze; identity repin after
   theorem-semantics fixes; status self-tests accepting an open registry;
   axiom checks live at proof time)?
2. Are the frozen interfaces sound and complete for their consumers: the
   `toolIdentity` provenance block, product receipt v3 (proof-run-v3) field
   set, UniversalLift receipt v2 (universallift-rebuild-v2), axiom-policy v2
   role table, campaign ledger + immutable attempt layout, ctf-matrix.tsv as
   sole cap authority, and the fast-aggregate split (hermetic vs
   Nix-realization integration)? Do they close the trust gaps the plan names
   (runner/provenance/generator identity binding; no legacy or digest-only
   UniversalLift receipt closing a row; fail-closed mutation coverage;
   retention of every referenced artifact)?
3. Is Wave B correctly scoped — do the four first-wave lanes (B-SEL, B-ENV,
   B-HB, B-CAP) have disjoint write ACLs, no shared hotspots, and work orders
   that force red→green tests without Lake/Nix? Is anything in Wave B missing
   that the plan's B2 requires before later waves?
4. Are there hidden dependency cycles or hotspot conflicts (Makefile,
   flake.nix, CI, `test_blaster_theorem.ml`, the five trust-critical scripts)
   in the lane ownership table?
5. Does any part of the design quietly require changing frozen CABOL syntax,
   weakening a theorem, weakening mutation/anti-fake-close controls, or
   treating structural checks as live proofs?

## Required output format

End your review with exactly one verdict line:

VERDICT: ACCEPT | REVISE | REJECT

Before it, give:

1. Prioritized, source-located findings (file:line, severity P1/P2/P3, exact
   suggested edit for each P1/P2).
2. Exact commands you ran and their outcomes (or "none beyond reading").
3. An explicit statement whether any element of the design would require
   frozen CABOL syntax to change.
4. An explicit statement whether any claim in the dossier exceeds its
   evidence (check baseline-b0.md claims against the tree).
5. An explicit statement whether the design preserves formal honesty: no path
   from legacy/digest-only receipts to product closure, no silent repinning.

A P1 finding is anything that would make the campaign unsound, blocked, or
dishonest if executed as written. REVISE if P1/P2 findings require edits
before dispatch; REJECT only if the design is fundamentally wrong.
