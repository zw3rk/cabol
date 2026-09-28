# W5 wave selection (T-19)

Campaign: `CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17`

Date: 2026-09-29. Branch context: controller main worktree
`/Users/angerman/Projects/zw3rk/cabol`; selection-only ask — no git commands,
no builds; the sole write is this file.

Selected from `corpus-idiomatic/cardano-2026-08-29/units.jsonl` (158 selected
units; 100 already translated through W4). Every pick was cross-checked
against `catalogue-map.jsonl`: each of the 14 contract_ids below maps to
exactly one `selected` catalogue row (row numbers 27, 28, 60, 63, 64, 143,
159, 162, 166, 167, 214, 228, 229, 230).

Law applied:

- Plan §4 selection gates (complete-source; license recorded; on-chain;
  expressible) + plan §4.5 wave ladder: **W5 = governance/voting/oracle/
  advanced crypto** — price-bet oracles, data-feed oracles, governance and
  committee-voting validators, zk-authentication, credential/role management,
  and the advanced-crypto data structures (merkle trees, merkle-patricia
  forestry, bilinear accumulators); Stage 2 T-19 records the wave in
  `waves/W5-selection.md` (this file).
- Prior-wave exclusion: the 100 already-translated units (pilot 10; W1 24;
  W2 24; W3 24; W4 18 — see waves/W4-selection.md for the latest list) are
  excluded.
- Hard bias: non-empty `source_sha256` (14/14); `completeness:
  complete-source` (14/14); license recorded — MIT ×5 (CU-027, CU-028, CU-063,
  CU-064, CU-214), Apache-2.0 ×6 (CU-060, CU-143, CU-159, CU-228, CU-229,
  CU-230), BSD-3-Clause ×3 (CU-162, CU-166, CU-167 — the user's 2026-09-23
  license rulings recorded the Plinth comparison rows).
- Wave-field preference: 11/14 picks carry the `W5` tag (every remaining
  W5-tagged row in the inventory is picked). Three picks are slides, each
  justified by its own row note ("Would be W5 governance once license
  lands" — CU-166, CU-167; CU-162 same repo/situation, governance guardrail):
  - CU-162-plinth-plutarch-comparison-guardrail-pro (`W1-candidate`): the
    guardrail/proposing validator — governance-ladder subject; license
    BSD-3-Clause now recorded.
  - CU-166-plinth-plutarch-comparison-certifying-vo (`W1-candidate`):
    certifying/vote-delegation pair — the note names W5 governance verbatim.
  - CU-167-plinth-plutarch-comparison-voting-hot-co (`W1-candidate`):
    committee-voting (hot credential) pair — the note names W5 governance
    verbatim.
- Core-target preference: multi-branch oracle/governance validators with real
  signing/admin logic — price-bet pairs (CU-027/028 Aiken+Scalus twins), the
  Pyth cross-chain data feed, open-oracle protocol, plutus-apps governance,
  reward-weighted voting, zkLogin, ambassador role management, and the three
  Scalus advanced-crypto structure libraries (CU-228/229/230).
- Spread floors (plan §4.5, W5 row): ≥3 oracles (CU-027, CU-028, CU-060,
  CU-159 — 4); ≥3 governance/voting (CU-143, CU-162, CU-166, CU-167, CU-214
  — 5); ≥2 advanced-crypto structures (CU-228, CU-229, CU-230 — 3);
  zk-auth/credential rung (CU-063, CU-064 — 2).

## Selected units

| Row | Unit | Contract | License |
|----:|------|----------|---------|
| 27 | CU-027-cardano-foundation-template-price-bet-ai | CC-0027 price bet (Aiken) | MIT |
| 28 | CU-028-cardano-foundation-template-price-bet-sc | CC-0028 price bet (Scalus) | MIT |
| 60 | CU-060-pyth-crosschain-cardano-components | CC-0060 Pyth cross-chain data feed | Apache-2.0 |
| 63 | CU-063-zklogin-aiken | CC-0063 zkLogin | MIT |
| 64 | CU-064-cardano-ambassador-tool-validators | CC-0064 ambassador role management | MIT |
| 143 | CU-143-plutus-apps-use-case-governance | CC-0143 governance | Apache-2.0 |
| 159 | CU-159-cardano-open-oracle-protocol | CC-0159 open oracle protocol | Apache-2.0 |
| 162 | CU-162-plinth-plutarch-comparison-guardrail-pro | CC-0162 guardrail/proposing (slide, note: W5 once license lands) | BSD-3-Clause |
| 166 | CU-166-plinth-plutarch-comparison-certifying-vo | CC-0166 certifying/vote delegation (slide, note: W5 governance) | BSD-3-Clause |
| 167 | CU-167-plinth-plutarch-comparison-voting-hot-co | CC-0167 committee voting (slide, note: W5 governance) | BSD-3-Clause |
| 214 | CU-214-reward-governance-votes | CC-0214 reward governance votes | MIT |
| 228 | CU-228-scalus-merkle-tree | CC-0228 merkle tree | Apache-2.0 |
| 229 | CU-229-scalus-merkle-patricia-forestry | CC-0229 merkle-patricia forestry | Apache-2.0 |
| 230 | CU-230-scalus-bilinear-accumulators | CC-0230 bilinear accumulators | Apache-2.0 |

14 units × 5 languages = **70 lanes** (within the W1-scaling window of
20-40 units per wave).

## Parallelism note (2026-09-29)

W5 runs in parallel with the R9 migration prelaunch/execution (user request):
disjoint trees (campaign artifacts vs the R9 namespaces), no shared builds
(authoring lanes never build; the controller's r1 gate re-snapshots parser
binaries before sweeping), and the R9 one-shot L-series keeps its exclusive
lease window — the controller sequences the W5 r1 gate sweep so it does not
overlap a running L-series.
