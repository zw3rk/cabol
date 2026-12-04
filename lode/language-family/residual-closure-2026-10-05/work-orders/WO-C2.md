# WORK ORDER — Lane C2 — cabol CABOL-PARSE-041 ×10

RESIDUAL-CLOSURE-2026-10-05, stage R1. Worktree
`/Users/angerman/Projects/zw3rk/cabol-c2-res01`, branch
`family/c2-res01`; branch point = the R0 baseline HEAD (controller
record). Common laws: `work-orders/COMMON-LAWS.md` (binding — read it
first). Your row input: the class cards + per-row source windows in
`lode/language-family/gap-closure-2026-10-03/residuals-report.html` (worktree-root-relative; read your lane's class card(s) and every row detail first).

## Mission

cabol level-family residuals: one consistent record level family per artifact

## Your rows (10)

| unit | artifact (language file) | live span | first error (close HEAD) |
|------|--------------------------|-----------|---------------------------|
| [CU-011-cardano-foundation-template-crowdfund-ai](examples/corpus-idiomatic/cardano-2026-08-29/CU-011-cardano-foundation-template-crowdfund-ai/CU-011-cardano-foundation-template-crowdfund-ai.cabol) | `CU-011-cardano-foundation-template-crowdfund-ai.cabol` | no live span | [PARSE-041] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-011-cardano-foundation-template-crowdfund-ai/CU-011-cardano-fou… |
| [CU-063-zklogin-aiken](examples/corpus-idiomatic/cardano-2026-08-29/CU-063-zklogin-aiken/CU-063-zklogin-aiken.cabol) | `CU-063-zklogin-aiken.cabol` | no live span | [PARSE-041] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-063-zklogin-aiken/CU-063-zklogin-aiken.cabol:181:22… |
| [CU-085-merkleized-validator](examples/corpus-idiomatic/cardano-2026-08-29/CU-085-merkleized-validator/CU-085-merkleized-validator.cabol) | `CU-085-merkleized-validator.cabol` | no live span | [PARSE-041] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-085-merkleized-validator/CU-085-merkleized-validator.cabol:173:… |
| [CU-094-mesh-marketplace](examples/corpus-idiomatic/cardano-2026-08-29/CU-094-mesh-marketplace/CU-094-mesh-marketplace.cabol) | `CU-094-mesh-marketplace.cabol` | no live span | [PARSE-041] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-094-mesh-marketplace/CU-094-mesh-marketplace.cabol:121:22… |
| [CU-103-opshin-example-liquidity-pool](examples/corpus-idiomatic/cardano-2026-08-29/CU-103-opshin-example-liquidity-pool/CU-103-opshin-example-liquidity-pool.cabol) | `CU-103-opshin-example-liquidity-pool.cabol` | no live span | [PARSE-041] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-103-opshin-example-liquidity-pool/CU-103-opshin-example-liquidi… |
| [CU-105-opshin-example-marketplace](examples/corpus-idiomatic/cardano-2026-08-29/CU-105-opshin-example-marketplace/CU-105-opshin-example-marketplace.cabol) | `CU-105-opshin-example-marketplace.cabol` | no live span | [PARSE-041] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-105-opshin-example-marketplace/CU-105-opshin-example-marketplac… |
| [CU-118-smart-contracts-for-ai-inference-payments](/Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-118-smart-contracts-for-ai-inference-payments/CU-118-smart-contracts-for-ai-inference-payments.cabol) | `CU-118-smart-contracts-for-ai-inference-payments.cabol` | no live span | [PARSE-041] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-118-smart-contracts-for-ai-inference-payments/CU-118-smart-cont… |
| [CU-127-muesliswap-order-book-contracts](/Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-127-muesliswap-order-book-contracts/CU-127-muesliswap-order-book-contracts.cabol) | `CU-127-muesliswap-order-book-contracts.cabol` | no live span | [PARSE-041] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-127-muesliswap-order-book-contracts/CU-127-muesliswap-order-boo… |
| [CU-132-cardano-options-catalyst-milestone](examples/corpus-idiomatic/cardano-2026-08-29/CU-132-cardano-options-catalyst-milestone/CU-132-cardano-options-catalyst-milestone.cabol) | `CU-132-cardano-options-catalyst-milestone.cabol` | no live span | [PARSE-041] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-132-cardano-options-catalyst-milestone/CU-132-cardano-options-c… |
| [CU-234-hebi-example-contracts](/Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-234-hebi-example-contracts/CU-234-hebi-example-contracts.cabol) | `CU-234-hebi-example-contracts.cabol` | no live span | [PARSE-041] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-234-hebi-example-contracts/CU-234-hebi-example-contracts.cabol:… |

Live spans/diagnostics are from the close-HEAD sweep
(`gap-closure-2026-10-03/sweep-w3-boundary.jsonl`); re-run the route on
each artifact in your worktree to confirm before and after.

## Class guidance

Diagnosis (class card): integer-spelled data levels (02..06) desugar to
the nearest deeper token level; where that changes the nesting the source
expresses, the entry refuses (PARSE-041).

Per row (artifact-side): re-express the record with one consistent level
family (01/02, or 01/05/10) so every child's parent is the nearest
shallower entry; flip to `accepted` on parse exit 0. No grammar change is
expected — if a row cannot be re-expressed without changing its meaning,
`recorded-gap` naming the nesting the desugar cannot preserve.

## ACL (hard)

Write ONLY inside your worktree, ONLY:
- none — this lane is artifact re-expression only. If you believe a grammar change is required, STOP and record the blocker in your report (controller ruling); do not edit compiler sources.;
- the artifact files of YOUR rows above under
  `examples/corpus-idiomatic/cardano-2026-08-29/` and their unit
  `VERIFICATION.md`/`LIMITATIONS.md` sections (per-row provenance note
  required for every touched file: what changed and why, one line, appended
  under a lane-keyed heading `## R1 C2 provenance` — some units
  are shared with sibling lanes; keyed headings keep merges mechanical);
- your report `lode/language-family/residual-closure-2026-10-05/lanes/C2-REPORT.md`;
- your per-row dispositions `lode/language-family/residual-closure-2026-10-05/lanes/C2-dispositions.json`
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
