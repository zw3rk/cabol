# OX-E05 PasCard real-Value review

**Date:** 2026-08-29
**Reviewer:** GPT-5.6-sol, xhigh, cleared context
**Reviewed worktree:** `cabol-pascard-ox-e05`
**Reviewed range:** `8f5a226b4..e9d9d4512`
**Integrated commits:** `21a822e22`, `5ccb8e762`

## Verdict

Approved for merge. No material correctness, regression, test-theater,
CPS/UPLC, or ACL findings.

## Finding

Low — controller documentation follow-up: `lode/DEBT.md` and
`src/kernel/sc_fixture.ml` still said the PasCard walk accepted only
`Teaching_constr`. OX-E05 made those claims false. Both files were outside the
PasCard lane ACL and are corrected in the controller integration.

## Verified behavior

- Empty maps reject. Duplicate empty policy/token keys aggregate. Negative
  quantities subtract. Foreign policies and tokens do not contribute.
- Relevant malformed shapes and the old teaching shape fail closed.
- PluC accepted Ada, multi-asset, and duplicate-key cases. It rejected empty,
  underfunded, wrong-policy, malformed-inner/key, and teaching cases.
- The nested walks are linear in visited entries and fixed in artifact size.
  Resource failure cannot become acceptance.
- Source-map behavior is unchanged and deliberate: this synthetic residual
  has `source_map_locs = None` and `emit_source_map = false`.
- Changed lane paths were only `src/pascard` and `test/pascard`. The range had
  no attribution trailers, and `git diff --check` plus worktree status were
  clean.

## Reviewer commands

- `timeout 600 nix develop -c dune build @test/pascard/ox-e05-real-value --force`
  — passed, 1/1.
- `timeout 1200 nix develop -c make test-pascard` — passed, including the
  407-test main suite and all focused PasCard executables.
