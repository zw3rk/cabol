# WORK ORDER — Lane K4 — karda KARD-E2826 ×9

RESIDUAL-CLOSURE-2026-10-05, stage R1. Worktree
`/Users/angerman/Projects/zw3rk/cabol-k4-res01`, branch
`family/k4-res01`; branch point = the R0 baseline HEAD (controller
record). Common laws: `work-orders/COMMON-LAWS.md` (binding — read it
first). Your row input: the class cards + per-row source windows in
`lode/language-family/gap-closure-2026-10-03/residuals-report.html` (worktree-root-relative; read your lane's class card(s) and every row detail first).

## Mission

karda schema-field residuals: align artifact field names with declared records

## Your rows (9)

| unit | artifact (language file) | live span | first error (close HEAD) |
|------|--------------------------|-----------|---------------------------|
| [CU-038-cardano-foundation-template-upgradable-p](examples/corpus-idiomatic/cardano-2026-08-29/CU-038-cardano-foundation-template-upgradable-p/CU-038-cardano-foundation-template-upgradable-p.karda) | `CU-038-cardano-foundation-template-upgradable-p.karda` | line 93 col 65 | unknown datum key `owner`: the declared datum type ProxyDatum declares no such field (KRD-06: unknown keys fail checking; there is no fallback)… |
| [CU-041-cardano-foundation-template-vesting-aike](examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.karda) | `CU-041-cardano-foundation-template-vesting-aike.karda` | line 44 col 48 | unknown datum key `lock_until`: the declared datum type VestingDatum declares no such field (KRD-06: unknown keys fail checking; there is no fallback)… |
| [CU-043-sundaeswap-v3-contracts](/Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-043-sundaeswap-v3-contracts/CU-043-sundaeswap-v3-contracts.karda) | `CU-043-sundaeswap-v3-contracts.karda` | line 300 col 54 | unknown datum key `marketOpen`: the declared datum type PoolDatum declares no such field (KRD-06: unknown keys fail checking; there is no fallback)… |
| [CU-057-fluidswaps](/Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-057-fluidswaps/CU-057-fluidswaps.karda) | `CU-057-fluidswaps.karda` | line 117 col 55 | unknown datum key `deadline`: the declared datum type SwapDatum declares no such field (KRD-06: unknown keys fail checking; there is no fallback)… |
| [CU-097-mesh-swap](examples/corpus-idiomatic/cardano-2026-08-29/CU-097-mesh-swap/CU-097-mesh-swap.karda) | `CU-097-mesh-swap.karda` | line 88 col 39 | unknown datum key `initiator`: the declared datum type SwapDatum declares no such field (KRD-06: unknown keys fail checking; there is no fallback)… |
| [CU-154-plutus-apps-use-case-vesting](examples/corpus-idiomatic/cardano-2026-08-29/CU-154-plutus-apps-use-case-vesting/CU-154-plutus-apps-use-case-vesting.karda) | `CU-154-plutus-apps-use-case-vesting.karda` | line 108 col 46 | unknown datum key `owner`: the declared datum type VestingDatum declares no such field (KRD-06: unknown keys fail checking; there is no fallback)… |
| [CU-163-plinth-plutarch-comparison-crowdfund-spe](/Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-163-plinth-plutarch-comparison-crowdfund-spe/CU-163-plinth-plutarch-comparison-crowdfund-spe.karda) | `CU-163-plinth-plutarch-comparison-crowdfund-spe.karda` | line 158 col 32 | unknown datum key `recipient`: the declared datum type CrowdfundDatum declares no such field (KRD-06: unknown keys fail checking; there is no fallback)… |
| [CU-211-pebble-linear-vesting](examples/corpus-idiomatic/cardano-2026-08-29/CU-211-pebble-linear-vesting/CU-211-pebble-linear-vesting.karda) | `CU-211-pebble-linear-vesting.karda` | line 108 col 65 | unknown datum key `start`: the declared datum type VestingDatum declares no such field (KRD-06: unknown keys fail checking; there is no fallback)… |
| [CU-235-imperator-proof-of-concept-contracts](/Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-235-imperator-proof-of-concept-contracts/CU-235-imperator-proof-of-concept-contracts.karda) | `CU-235-imperator-proof-of-concept-contracts.karda` | line 81 col 43 | unknown datum key `pkh`: the declared datum type BeneficiaryDatum declares no such field (KRD-06: unknown keys fail checking; there is no fallback)… |

Live spans/diagnostics are from the close-HEAD sweep
(`gap-closure-2026-10-03/sweep-w3-boundary.jsonl`); re-run the route on
each artifact in your worktree to confirm before and after.

## Class guidance

Diagnosis (class card): schema-typed datum reads carry the imported
record's declared field set; a read naming a key outside that set refuses
located (locked_surface datum machinery) — no default, no silent omission.

Per row: align the artifact's field reads with the fields the imported
record actually declares (the drift is artifact-side in the recorded
cases); where the record genuinely lacks a field the artifact needs and
the register sanctions extending the mined module, extend it (ACL paths);
otherwise `recorded-gap` naming the field and the declared set it misses.

## ACL (hard)

Write ONLY inside your worktree, ONLY:
- `src/karda/`, `test/karda/` (surface/tests, only where your guidance sanctions implementation work; artifact-only rows need neither);
- the artifact files of YOUR rows above under
  `examples/corpus-idiomatic/cardano-2026-08-29/` and their unit
  `VERIFICATION.md`/`LIMITATIONS.md` sections (per-row provenance note
  required for every touched file: what changed and why, one line, appended
  under a lane-keyed heading `## R1 K4 provenance` — some units
  are shared with sibling lanes; keyed headings keep merges mechanical);
- your report `lode/language-family/residual-closure-2026-10-05/lanes/K4-REPORT.md`;
- your per-row dispositions `lode/language-family/residual-closure-2026-10-05/lanes/K4-dispositions.json`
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
