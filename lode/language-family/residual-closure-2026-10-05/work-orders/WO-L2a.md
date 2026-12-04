# WORK ORDER — Lane L2a — cardalog CLG-11 ×4

RESIDUAL-CLOSURE-2026-10-05, stage R1. Worktree
`/Users/angerman/Projects/zw3rk/cabol-l2a-res01`, branch
`family/l2a-res01`; branch point = the R0 baseline HEAD (controller
record). Common laws: `work-orders/COMMON-LAWS.md` (binding — read it
first). Your row input: the class cards + per-row source windows in
`lode/language-family/gap-closure-2026-10-03/residuals-report.html` (worktree-root-relative; read your lane's class card(s) and every row detail first).

## Mission

cardalog aggregate relations: land count/2 and sum/3 on the check route

## Your rows (4)

| unit | artifact (language file) | live span | first error (close HEAD) |
|------|--------------------------|-----------|---------------------------|
| [CU-032-cardano-foundation-template-simple-walle](examples/corpus-idiomatic/cardano-2026-08-29/CU-032-cardano-foundation-template-simple-walle/CU-032-cardano-foundation-template-simple-walle.clog) | `CU-032-cardano-foundation-template-simple-walle.clog` | no live span | CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-032-cardano-foundation-template-simple-walle/CU-032-carda… |
| [CU-040-cardano-foundation-template-vault-scalus](examples/corpus-idiomatic/cardano-2026-08-29/CU-040-cardano-foundation-template-vault-scalus/CU-040-cardano-foundation-template-vault-scalus.clog) | `CU-040-cardano-foundation-template-vault-scalus.clog` | no live span | CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-040-cardano-foundation-template-vault-scalus/CU-040-carda… |
| [CU-144-plutus-apps-use-case-multisig](examples/corpus-idiomatic/cardano-2026-08-29/CU-144-plutus-apps-use-case-multisig/CU-144-plutus-apps-use-case-multisig.clog) | `CU-144-plutus-apps-use-case-multisig.clog` | no live span | CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-144-plutus-apps-use-case-multisig/CU-144-plutus-apps-use-… |
| [CU-214-reward-governance-votes](examples/corpus-idiomatic/cardano-2026-08-29/CU-214-reward-governance-votes/CU-214-reward-governance-votes.clog) | `CU-214-reward-governance-votes.clog` | no live span | CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-214-reward-governance-votes/CU-214-reward-governance-vote… |

Live spans/diagnostics are from the close-HEAD sweep
(`gap-closure-2026-10-03/sweep-w3-boundary.jsonl`); re-run the route on
each artifact in your worktree to confirm before and after.

## Class guidance

Diagnosis (class card): the bounded aggregate relations (`count/2`,
  `sum/3`) are not carried by the check route; at close HEAD these rows
  fail even earlier (LC2 parse — the head shapes must parse before the
  aggregate goal is reached).

This lane SHIPS the aggregate relations per the CLG-11 register shape
  (`threshold_met(Count) :- count(present(_), Count), 2 <= Count.`):
1. make the rows' head shapes parse on the locked LC2 grammar (additive,
   per-form gated — if a head construct needs new surface, that surface
   lands in this lane's ACL with a register proposal);
2. implement `count/2` and `sum/3` as bounded aggregate relations on the
   check route with mode-correct semantics (determinism, modes per LD-D3);
3. value-level tests: concrete counts/sums through check, plus located
   refusals for unbounded/mis-moded uses;
4. rewrite the four artifacts to the sanctioned shape; flip rows to
   `accepted` (or `recorded-gap` with the exact remaining blocker).

## ACL (hard)

Write ONLY inside your worktree, ONLY:
- `src/cardalog/`, `test/cardalog/` (surface/tests, only where your guidance sanctions implementation work; artifact-only rows need neither);
- the artifact files of YOUR rows above under
  `examples/corpus-idiomatic/cardano-2026-08-29/` and their unit
  `VERIFICATION.md`/`LIMITATIONS.md` sections (per-row provenance note
  required for every touched file: what changed and why, one line, appended
  under a lane-keyed heading `## R1 L2A provenance` — some units
  are shared with sibling lanes; keyed headings keep merges mechanical);
- your report `lode/language-family/residual-closure-2026-10-05/lanes/L2A-REPORT.md`;
- your per-row dispositions `lode/language-family/residual-closure-2026-10-05/lanes/L2A-dispositions.json`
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
