# WORK ORDER — Lane P1 — pascard residuals ×2

RESIDUAL-CLOSURE-2026-10-05, stage R1. Worktree
`/Users/angerman/Projects/zw3rk/cabol-p1-res01`, branch
`family/p1-res01`; branch point = the R0 baseline HEAD (controller
record). Common laws: `work-orders/COMMON-LAWS.md` (binding — read it
first). Your row input: the class cards + per-row source windows in
`lode/language-family/gap-closure-2026-10-03/residuals-report.html` (worktree-root-relative; read your lane's class card(s) and every row detail first).

## Mission

pascard residuals: dotted-form re-expression + the invented-aggregate-field row

## Your rows (2)

| unit | artifact (language file) | live span | first error (close HEAD) |
|------|--------------------------|-----------|---------------------------|
| [CU-012-cardano-foundation-template-crowdfund-sc](examples/corpus-idiomatic/cardano-2026-08-29/CU-012-cardano-foundation-template-crowdfund-sc/CU-012-cardano-foundation-template-crowdfund-sc.pascard) | `CU-012-cardano-foundation-template-crowdfund-sc.pascard` | no live span | error: [PASC-P5-E010] unknown v2 requirement "Datum"… |
| [CU-201-nft-mint](examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.pascard) | `CU-201-nft-mint.pascard` | no live span | error: [PASC-E2001] syntax error near unexpected token or incomplete construct; check if/case/function closers, require-*/when patterns, and subrange bounds… |

Live spans/diagnostics are from the close-HEAD sweep
(`gap-closure-2026-10-03/sweep-w3-boundary.jsonl`); re-run the route on
each artifact in your worktree to confirm before and after.

## Class guidance

Two rows, two different classes:

1. **PASC-E2001** (parser): dotted forms are closed to the locked
   assignment/require shapes (PAS-05 amended — two `as` bindings, the
   parenthesized locked predicates). Re-express the artifact's invented
   dotted helper to a sanctioned shape; flip to `accepted` on parse
   exit 0.
2. **PASC-P5-E010** (checker): `require Datum.totalSum >= Datum.goal`
   reads an invented aggregate field (PAS-15(11)). Either re-express with
   the declared fields / a sanctioned aggregate view, or — if mint/datum
   aggregate views are the unshipped R3 capability the row needs —
   `recorded-gap` naming the aggregate view class and PAS-15(11).

## ACL (hard)

Write ONLY inside your worktree, ONLY:
- `src/pascard/`, `test/pascard/` (surface/tests, only where your guidance sanctions implementation work; artifact-only rows need neither);
- the artifact files of YOUR rows above under
  `examples/corpus-idiomatic/cardano-2026-08-29/` and their unit
  `VERIFICATION.md`/`LIMITATIONS.md` sections (per-row provenance note
  required for every touched file: what changed and why, one line, appended
  under a lane-keyed heading `## R1 P1 provenance` — some units
  are shared with sibling lanes; keyed headings keep merges mechanical);
- your report `lode/language-family/residual-closure-2026-10-05/lanes/P1-REPORT.md`;
- your per-row dispositions `lode/language-family/residual-closure-2026-10-05/lanes/P1-dispositions.json`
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
