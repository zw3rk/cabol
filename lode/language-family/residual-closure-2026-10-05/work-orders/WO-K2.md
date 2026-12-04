# WORK ORDER — Lane K2 — karda vector-empty ×14

RESIDUAL-CLOSURE-2026-10-05, stage R1. Worktree
`/Users/angerman/Projects/zw3rk/cabol-k2-res01`, branch
`family/k2-res01`; branch point = the R0 baseline HEAD (controller
record). Common laws: `work-orders/COMMON-LAWS.md` (binding — read it
first). Your row input: the class cards + per-row source windows in
`lode/language-family/gap-closure-2026-10-03/residuals-report.html` (worktree-root-relative; read your lane's class card(s) and every row detail first).

## Mission

karda list-traversal residuals: prove the class boundary and record the R4-pending posture

## Your rows (14)

| unit | artifact (language file) | live span | first error (close HEAD) |
|------|--------------------------|-----------|---------------------------|
| [CU-001-cardano-foundation-template-anonymous-da](examples/corpus-idiomatic/cardano-2026-08-29/CU-001-cardano-foundation-template-anonymous-da/CU-001-cardano-foundation-template-anonymous-da.karda) | `CU-001-cardano-foundation-template-anonymous-da.karda` | no live span | empty… |
| [CU-051-encoins-core-aiken](examples/corpus-idiomatic/cardano-2026-08-29/CU-051-encoins-core-aiken/CU-051-encoins-core-aiken.karda) | `CU-051-encoins-core-aiken.karda` | no live span | empty… |
| [CU-053-cip-113-programmable-tokens-platform](examples/corpus-idiomatic/cardano-2026-08-29/CU-053-cip-113-programmable-tokens-platform/CU-053-cip-113-programmable-tokens-platform.karda) | `CU-053-cip-113-programmable-tokens-platform.karda` | no live span | empty… |
| [CU-086-parameter-validation](examples/corpus-idiomatic/cardano-2026-08-29/CU-086-parameter-validation/CU-086-parameter-validation.karda) | `CU-086-parameter-validation.karda` | no live span | empty… |
| [CU-095-mesh-nft-minting-machine](examples/corpus-idiomatic/cardano-2026-08-29/CU-095-mesh-nft-minting-machine/CU-095-mesh-nft-minting-machine.karda) | `CU-095-mesh-nft-minting-machine.karda` | no live span | empty… |
| [CU-104-opshin-example-lp-minting-policy](examples/corpus-idiomatic/cardano-2026-08-29/CU-104-opshin-example-lp-minting-policy/CU-104-opshin-example-lp-minting-policy.karda) | `CU-104-opshin-example-lp-minting-policy.karda` | no live span | empty… |
| [CU-108-opshin-example-nft-minting-policy](examples/corpus-idiomatic/cardano-2026-08-29/CU-108-opshin-example-nft-minting-policy/CU-108-opshin-example-nft-minting-policy.karda) | `CU-108-opshin-example-nft-minting-policy.karda` | no live span | empty… |
| [CU-113-opshin-example-wrapped-token](examples/corpus-idiomatic/cardano-2026-08-29/CU-113-opshin-example-wrapped-token/CU-113-opshin-example-wrapped-token.karda) | `CU-113-opshin-example-wrapped-token.karda` | no live span | empty… |
| [CU-129-muesliswap-myield-contracts](/Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-129-muesliswap-myield-contracts/CU-129-muesliswap-myield-contracts.karda) | `CU-129-muesliswap-myield-contracts.karda` | no live span | empty… |
| [CU-137-plutus-apps-use-case-currency](examples/corpus-idiomatic/cardano-2026-08-29/CU-137-plutus-apps-use-case-currency/CU-137-plutus-apps-use-case-currency.karda) | `CU-137-plutus-apps-use-case-currency.karda` | no live span | empty… |
| [CU-201-nft-mint](examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.karda) | `CU-201-nft-mint.karda` | no live span | empty… |
| [CU-203-nft-multisig](examples/corpus-idiomatic/cardano-2026-08-29/CU-203-nft-multisig/CU-203-nft-multisig.karda) | `CU-203-nft-multisig.karda` | no live span | empty… |
| [CU-227-scalus-starter-hello-cardano](examples/corpus-idiomatic/cardano-2026-08-29/CU-227-scalus-starter-hello-cardano/CU-227-scalus-starter-hello-cardano.karda) | `CU-227-scalus-starter-hello-cardano.karda` | no live span | empty… |
| [CU-230-scalus-bilinear-accumulators](/Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-230-scalus-bilinear-accumulators/CU-230-scalus-bilinear-accumulators.karda) | `CU-230-scalus-bilinear-accumulators.karda` | no live span | empty… |

Live spans/diagnostics are from the close-HEAD sweep
(`gap-closure-2026-10-03/sweep-w3-boundary.jsonl`); re-run the route on
each artifact in your worktree to confirm before and after.

## Class guidance

Diagnosis (class card): list-shaped operands have no locked lowering —
the vector ledger comes back empty (fail-closed). Raw list traversal is the
R4 census class (194 bullets corpus-wide); **this lane does NOT ship it.**

Per row:
- prove the row fails exactly on the list-traversal boundary (no second
  bug hiding under it) — record the evidence line;
- where the artifact's list use can be re-expressed with the sanctioned
  membership/threshold forms (`(x) in tx`signatories`, KRD-08 fused `+/` or
  `&/` reductions), rewrite it and flip to `accepted`;
- where the artifact genuinely needs raw traversal, keep the refusal and
  sharpen the note to: vector-empty, blocked by R4 list-traversal, naming
  the artifact's offending operand. Row becomes `recorded-gap`.

## ACL (hard)

Write ONLY inside your worktree, ONLY:
- `src/karda/`, `test/karda/` (surface/tests, only where your guidance sanctions implementation work; artifact-only rows need neither);
- the artifact files of YOUR rows above under
  `examples/corpus-idiomatic/cardano-2026-08-29/` and their unit
  `VERIFICATION.md`/`LIMITATIONS.md` sections (per-row provenance note
  required for every touched file: what changed and why, one line, appended
  under a lane-keyed heading `## R1 K2 provenance` — some units
  are shared with sibling lanes; keyed headings keep merges mechanical);
- your report `lode/language-family/residual-closure-2026-10-05/lanes/K2-REPORT.md`;
- your per-row dispositions `lode/language-family/residual-closure-2026-10-05/lanes/K2-dispositions.json`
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
