# AdaBasic locked-surface revision — focused correction review

**ACCEPT — the R2 P2 authority-consistency finding is closed.** Candidate
`8199b90a8` corrects both stale requirements identified in report commit
`77035af2541e118f15a811d20918a0ffae306108`. Acceptance covers this design and
evidence correction only. It does not qualify frontend implementation or
runtime behavior.

Reviewed on `integration/four-language-completion-20260908`, 2026-09-16, against
the R2 report commit. Only four files changed: the Phase 8 authority, the
fixture manifest, the Phase 8 action ledger, and the analysis HTML.

## Finding closure

- The shared boundary summary now names AdaBasic `SPENDING CONTEXT` plus typed
  `DIM` initialization. It no longer calls `DATUM ... REQUIRED` a locked form.
- The AdaBasic syntax inventory now lists `SPENDING CONTEXT, DIM, REQUIRE`.
  The retired `DATUM` declaration is removed from that current inventory.
- Inspection of decoded HTML text and the active goal found no remaining
  requirement to implement `DATUM ... REQUIRED` or purpose-first
  `SPENDING VALIDATOR` as the current target. The goal explicitly says those
  forms were superseded. The analysis retains a clearly labelled abandoned
  sketch and current-product examples for comparison; neither is presented as
  the replacement target. CABOL's `SPENDING DATUM IS REQUIRED` error string is
  unrelated and remains valid.

The accepted design assessment from R2 remains intact: an ordinary validator,
explicit Spending context, general typed local initialization, declared member
access, no identifier magic or purpose inference, and the previously specified
failure locations. No parser, checker, lowering, compatibility route, or schema
marker test changed in this correction.

## Exact evidence

The authority SHA-256 is
`454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4`.
The fixture manifest and action ledger bind that exact value. The analysis
footer uses its matching `454ed2ab…` prefix; replacing the old hash prefix is
the entire analysis-file delta.

All five locked fixture files are byte-identical to `98c0b90a7` and match their
recorded lengths and SHA-256 values. AdaBasic remains 363 bytes and 15 lines,
SHA-256 `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`.
The new authority prose does not alter the locked block or its failure rules.

## Verification and preservation

- `make test-locked-fc01-sources` — PASS; 3 unit tests and exact source drift
  check.
- `make test-phase8-action-ledger` — PASS; 4 unit tests and the 21-row authority
  comparison.
- `python3 -m unittest -q scripts.test.family.test_locked_surface_migration_ledger.LockedSurfaceMigrationLedgerTest.test_owned_host_with_source_markers_requires_inventory`
  — PASS; 1 test.
- `git diff --check 77035af2541e118f15a811d20918a0ffae306108 8199b90a8`
  — PASS.
- Read-only Python assertions — PASS for the authority hash, both generated
  hash bindings, analysis hash-only delta, unchanged fixture bytes/hashes, and
  removal of both stale authority requirements.

No heavy build or runtime gate was needed for this prose/hash correction.
The protected modified migration ledger was neither edited nor staged. Its
SHA-256 before and after review is
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
This review writes and commits only this report. No push was made.
