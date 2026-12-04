# WORK ORDER — Lane A1 — adabasic ABAS-E2101 ×3

RESIDUAL-CLOSURE-2026-10-05, stage R1. Worktree
`/Users/angerman/Projects/zw3rk/cabol-a1-res01`, branch
`family/a1-res01`; branch point = the R0 baseline HEAD (controller
record). Common laws: `work-orders/COMMON-LAWS.md` (binding — read it
first). Your row input: the class cards + per-row source windows in
`lode/language-family/gap-closure-2026-10-03/residuals-report.html` (worktree-root-relative; read your lane's class card(s) and every row detail first).

## Mission

adabasic block-construct residuals: re-express to the flat ABA-27 skeleton

## Your rows (3)

| unit | artifact (language file) | live span | first error (close HEAD) |
|------|--------------------------|-----------|---------------------------|
| [CU-028-cardano-foundation-template-price-bet-sc](examples/corpus-idiomatic/cardano-2026-08-29/CU-028-cardano-foundation-template-price-bet-sc/CU-028-cardano-foundation-template-price-bet-sc.abas) | `CU-028-cardano-foundation-template-price-bet-sc.abas` | no live span | [ABAS-E2101] IF requires ELSE before END IF… |
| [CU-132-cardano-options-catalyst-milestone](examples/corpus-idiomatic/cardano-2026-08-29/CU-132-cardano-options-catalyst-milestone/CU-132-cardano-options-catalyst-milestone.abas) | `CU-132-cardano-options-catalyst-milestone.abas` | no live span | [ABAS-E2101] expected an identifier… |
| [CU-212-pebble-two-party-escrow](examples/corpus-idiomatic/cardano-2026-08-29/CU-212-pebble-two-party-escrow/CU-212-pebble-two-party-escrow.abas) | `CU-212-pebble-two-party-escrow.abas` | no live span | [ABAS-E2101] CASE expects an integer, boolean, or string literal… |

Live spans/diagnostics are from the close-HEAD sweep
(`gap-closure-2026-10-03/sweep-w3-boundary.jsonl`); re-run the route on
each artifact in your worktree to confirm before and after.

## Class guidance

Diagnosis (class card): the locked skeleton is flat REQUIRE lines
(ABA-27); block/branch constructs (CASE arms, IF/END IF) are not in the
grammar.

Per row (artifact-side): re-express the artifact's CASE/END-IF logic as
flat REQUIRE lines per the ABA-27 DO skeleton on the class card; flip to
`accepted` on `adabasic parse` exit 0. Rows whose logic cannot flatten
without losing meaning: `recorded-gap` naming the branch construct.

## ACL (hard)

Write ONLY inside your worktree, ONLY:
- `src/adabasic/`, `test/adabasic/` (surface/tests, only where your guidance sanctions implementation work; artifact-only rows need neither);
- the artifact files of YOUR rows above under
  `examples/corpus-idiomatic/cardano-2026-08-29/` and their unit
  `VERIFICATION.md`/`LIMITATIONS.md` sections (per-row provenance note
  required for every touched file: what changed and why, one line, appended
  under a lane-keyed heading `## R1 A1 provenance` — some units
  are shared with sibling lanes; keyed headings keep merges mechanical);
- your report `lode/language-family/residual-closure-2026-10-05/lanes/A1-REPORT.md`;
- your per-row dispositions `lode/language-family/residual-closure-2026-10-05/lanes/A1-dispositions.json`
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
