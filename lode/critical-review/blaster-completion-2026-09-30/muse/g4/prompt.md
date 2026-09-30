# Muse Gate 4 — campaign driver and immutable retention

You are an independent reviewer. You did not author this work. **Read-only:
no edits, no builds, no Lean/Lake/Nix runs** (cheap grep/sed/python3 -c ok).

## Candidate

- Commit: this worktree's HEAD. Subject: `scripts/blaster_campaign.py` +
  `scripts/test_blaster_campaign.py` + the operator doc
  `lode/critical-review/blaster-completion-2026-09-30/campaign-driver.md`
  (Wave F + F-INT corrective). Authority: `interfaces-freeze.md` v1.1 incl.
  the G2 amendments (§2 declared-extras; §5 per-attempt durable sealed
  inputs, retention ordering, never delete sealed inputs), the frozen §4
  live-check contract, §6 TSV authority, and plan `lode/BLASTER_NEXT.md`
  B5.1 (driver implemented/tested/reviewed/committed BEFORE the proof
  revision freeze; required regression: successful receipt → failed retry →
  previous receipt + every referenced artifact byte-unchanged).

## Review

1. Row-set/TSV/ledger validation fails closed (unknown/dup/missing rows,
   cap drift, blanket-override refusal).
2. Immutable attempts: `attempt-<n>/` creation, no reuse/overwrite; log
   copied into the attempt dir BEFORE the writer (`--log` points at the
   copy); workspace INSIDE the attempt dir; NO deletion of sealed inputs.
3. Resume: complete retained-evidence revalidation before skipping; invalid
   rows downgraded to open; closed only when a FRESH status classification
   says Valid + productClosed (not writer self-claim).
4. Refinement rows require BOTH UL + product evidence; UL skip only on a
   live-validated eligible receipt.
5. Heavy commands routed through `scripts/run_lake_timeout.sh` with TSV caps;
   rows serialize; C3 live-check invoked per row with outputs to the writer.
6. The required retry regression exists and genuinely asserts
   byte-uniqueness (not just existence).
7. Unit-suite honesty: are the shims strong enough to catch the failure
   classes they claim to cover (list any untestable seam as a finding)?
8. Claims-vs-evidence and frozen-syntax statements.

End with exactly `VERDICT: ACCEPT | REVISE | REJECT`; before it, prioritized
findings (P1/P2/P3 + exact edit) and commands run. ACCEPT only if no P1/P2
remains.
