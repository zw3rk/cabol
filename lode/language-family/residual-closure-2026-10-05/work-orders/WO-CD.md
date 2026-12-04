# WORK ORDER — Lane CD — cabol defect: uncaught int_of_string (CU-130)

RESIDUAL-CLOSURE-2026-10-05, stage R1. Worktree
`/Users/angerman/Projects/zw3rk/cabol-cd-res01`, branch
`family/cd-res01`; branch point = the R0 baseline HEAD (controller
record). Common laws: `work-orders/COMMON-LAWS.md` (binding — read it
first). Your row input: the class cards + per-row source windows in
`lode/language-family/gap-closure-2026-10-03/residuals-report.html` (worktree-root-relative; read your lane's class card(s) and every row detail first).

## Mission

defect ticket: located refusal (or Z-parse) for out-of-range integer literals

## Your rows (1)

| unit | artifact (language file) | live span | first error (close HEAD) |
|------|--------------------------|-----------|---------------------------|
| [CU-130-spectrum-finance-cardano-dex](examples/corpus-idiomatic/cardano-2026-08-29/CU-130-spectrum-finance-cardano-dex/CU-130-spectrum-finance-cardano-dex.cabol) | `CU-130-spectrum-finance-cardano-dex.cabol` | no live span | int_of_string… |

Live spans/diagnostics are from the close-HEAD sweep
(`gap-closure-2026-10-03/sweep-w3-boundary.jsonl`); re-run the route on
each artifact in your worktree to confirm before and after.

## Class guidance

The one defect-class residual (R1 stage-0 defect item): `MOVE
9223372036854775807` (2⁶³−1) crashes the cabol literal path with an
uncaught OCaml `int_of_string` — a 63-bit host int cannot hold it. A
compiler must never crash on source text.

Fix (this lane owns the choice, justify it):
- **preferred**: Z-parse integer literals (the pipeline's integer carrier
  supports bignums if the lowering does) so 2⁶³−1 parses with its exact
  value; **or**
- **located refusal**: emit a proper located diagnostic naming the range
  boundary (±2⁶²−1 on the int path) instead of the crash.
Either way: value-level tests at the exact literal, ±(2⁶²−1),
±(2⁶³−1), and a located-diagnostic test for whichever side refuses.
Then disposition CU-130 per the chosen fix (rewrite the artifact's literal
if it must stay in range — the row note names ±2^62−1 as the interim
sanctioned range).

## ACL (hard)

Write ONLY inside your worktree, ONLY:
- `src/parser/`, `src/cps/`, `src/test_move_parse.ml`, and the root cabol test files `test/test_call_cps.ml`, `test/test_call_statement.ml`, `test/test_features.ml` (extend, never weaken) (surface/tests, only where your guidance sanctions implementation work; artifact-only rows need neither);
- the artifact files of YOUR rows above under
  `examples/corpus-idiomatic/cardano-2026-08-29/` and their unit
  `VERIFICATION.md`/`LIMITATIONS.md` sections (per-row provenance note
  required for every touched file: what changed and why, one line, appended
  under a lane-keyed heading `## R1 CD provenance` — some units
  are shared with sibling lanes; keyed headings keep merges mechanical);
- your report `lode/language-family/residual-closure-2026-10-05/lanes/CD-REPORT.md`;
- your per-row dispositions `lode/language-family/residual-closure-2026-10-05/lanes/CD-dispositions.json`
  (array of {unit_id, artifact, disposition: "accepted"|"recorded-gap", note,
  provenance} — the controller applies the ledger flip scripted from this).

Never touch: `corpus-idiomatic/` (controller-only ledgers), any other
lane's rows, the five locked fixtures (`test/family/locked_fc01/`,
byte-frozen), `flake.nix`, `migration-ledger.json`, other languages'
sources, or
`lode/language-family/corpus-translation-2026-09-17/sections/*.md`
(register files are controller-owned — propose, never edit).

## Definition of done (per row + per lane)

Per row: a terminal state — `accepted` (route exits 0 on the rewritten
artifact, provenance noted) or `recorded-gap` (note sharpened to name the
exact blocking form — a class, not a diagnostic dump — and, where known,
the stage that unblocks it). No row keeps a bare "honest residual" note.

Per lane: value-level tests for any new surface (never structural smoke),
located-diagnostic tests for any new refusal, the fixture pin check
before/after, your language's route sweep with 0 REGRESS (your own rows
flipping to accepted show as IMPROVE — expected), serialized
build/test green, the report per COMMON-LAWS with the REGISTER PROPOSAL,
and the dispositions file. Honesty law: a plainly-recorded correct
posture is acceptable work; a forced flip or a weakened gate never is.
