# WORK ORDER — Lane L2b — cardalog CLOG-E3009 ×2

RESIDUAL-CLOSURE-2026-10-05, stage R1. Worktree
`/Users/angerman/Projects/zw3rk/cabol-l2b-res01`, branch
`family/l2b-res01`; branch point = the R0 baseline HEAD (controller
record). Common laws: `work-orders/COMMON-LAWS.md` (binding — read it
first). Your row input: the class cards + per-row source windows in
`lode/language-family/gap-closure-2026-10-03/residuals-report.html` (worktree-root-relative; read your lane's class card(s) and every row detail first).

## Mission

cardalog mode-error residuals: bind the ::in arguments per row

## Your rows (2)

| unit | artifact (language file) | live span | first error (close HEAD) |
|------|--------------------------|-----------|---------------------------|
| [CU-136-plutus-apps-use-case-crowdfunding](examples/corpus-idiomatic/cardano-2026-08-29/CU-136-plutus-apps-use-case-crowdfunding/CU-136-plutus-apps-use-case-crowdfunding.clog) | `CU-136-plutus-apps-use-case-crowdfunding.clog` | no live span | CLOG-E3009: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-136-plutus-apps-use-case-crowdfunding/CU-136-plutus-apps-use-ca… |
| [CU-212-pebble-two-party-escrow](examples/corpus-idiomatic/cardano-2026-08-29/CU-212-pebble-two-party-escrow/CU-212-pebble-two-party-escrow.clog) | `CU-212-pebble-two-party-escrow.clog` | no live span | CLOG-E3009: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-212-pebble-two-party-escrow/CU-212-pebble-two-party-escrow.clog… |

Live spans/diagnostics are from the close-HEAD sweep
(`gap-closure-2026-10-03/sweep-w3-boundary.jsonl`); re-run the route on
each artifact in your worktree to confirm before and after.

## Class guidance

Diagnosis (class card): a declared `::in` relation argument must be
bound before its goal (and no anonymous `_` in an In position) —
Mercury-style mode checking (LD-D3), correctly refused.

Per row (artifact-side fixes): declare the producer `::out`, or bind the
variable from the context head before the goal; rewrite the artifact and
flip to `accepted`. If a row's producer genuinely has no sanctioned
producer form, `recorded-gap` naming the relation and the missing producer
surface.

## ACL (hard)

Write ONLY inside your worktree, ONLY:
- `src/cardalog/`, `test/cardalog/` (surface/tests, only where your guidance sanctions implementation work; artifact-only rows need neither);
- the artifact files of YOUR rows above under
  `examples/corpus-idiomatic/cardano-2026-08-29/` and their unit
  `VERIFICATION.md`/`LIMITATIONS.md` sections (per-row provenance note
  required for every touched file: what changed and why, one line, appended
  under a lane-keyed heading `## R1 L2B provenance` — some units
  are shared with sibling lanes; keyed headings keep merges mechanical);
- your report `lode/language-family/residual-closure-2026-10-05/lanes/L2B-REPORT.md`;
- your per-row dispositions `lode/language-family/residual-closure-2026-10-05/lanes/L2B-dispositions.json`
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
