# Muse Gate 2 round 2 — amended evidence/provenance implementation

You are an independent reviewer who has not seen round 1. **Read-only: no
edits, no builds, no Lean/Lake/Nix runs** (cheap grep/sed/python3 -c allowed).

## Candidate

- Amendment commit: `3ed1d3983` (this worktree's HEAD). Round 1 (a different
  fresh reviewer, at `10b48d366`) returned REVISE: 4×P1, 3×P2, 7×P3 — verdict
  line: "the boundary is sound but the campaign cannot close a row". The
  controller amended the freeze (undeclared-extras target rule; per-attempt
  durable sealed inputs) and ran three corrective lanes (WO-G2FIX Lane A/B/C),
  integrated at 939ba9657/79b989614/1c3e19c26/d02aef2a9.

## Your job

Verify each round-1 finding is genuinely resolved (cite the resolving code),
the amendment introduced nothing new, and the whole boundary still holds:

1. **P1-1** — `_product_targets_reason` (blaster_status.py): non-empty + ≥1
   `*.Theorems` + all manifest-DECLARED (zero UNDECLARED extras); old-rule
   tests re-pinned to undeclared extras; multi-target declared positives in
   statusunit + C4. Can an UNDECLARED target still classify Valid?
2. **P1-2** — `runner_env()` (rebuild_blaster_universal_lift.sh): now exports
   BLASTER_DEEP_PIN_BANK / BLASTER_NIX_PROOF_TOOLS / BLASTER_GENERATOR.
3. **P1-3** — production UL writer reads toolIdentity from the full stamp
   (`full_provenance.get("toolIdentity")`); C4 exercises the real
   `write_success_receipt` end-to-end (deviation workaround removed).
4. **P1-4** — campaign driver creates the workspace INSIDE `attempt-<n>/` and
   never deletes a sealed attempt workspace (no unconditional rmtree);
   sealed absolute paths resolve inside the retained attempt tree.
5. **P2-1** — freshness is now hermetic (real code copied into fixture repos,
   fake nix resolution, v3 writer inputs); the nix-identity test split into
   `test_blaster_evidence_freshness_nix.py` wired to
   `test-blaster-fast-integration`.
6. **P2-2/P2-3** — driver consults a fresh `blaster_status` classification
   (Valid + productClosed) before `closed`; UL skip live-validates.
7. **P3-1..P3-7** — logDigest re-hash + append-only negative; UL cabolHash
   cross-check; parser dedupe; Bank-09 prose; `universalLiftReceipt` drift
   pin; (P3-5 structural lexing and P3-6 C4 fidelity nits — check what was
   done or recorded).
8. **New-defect scan**: did the corrective lanes introduce any regression,
   weakened assertion, or new trust gap? The full hermetic battery +
   `make test-blaster-fast` aggregate + the nix-identity script all pass at
   this HEAD (controller-run, exit 0); treat that as given and check the code.

## Also verify (controller-claimed, cheap to check)

- Freeze amendments are recorded in `interfaces-freeze.md` (§2
  undeclared-extras; §5 durable sealed inputs) and the implementations match
  the amended text.
- Round-1 review preserved verbatim at `muse/g2/final-review.md`.

## Output format

End with exactly: `VERDICT: ACCEPT | REVISE | REJECT`

Before it: prioritized source-located findings (P1/P2/P3 + exact edit),
commands run + outcomes, explicit statements on frozen-syntax impact and
claims-vs-evidence. ACCEPT only if no P1/P2 remains.
