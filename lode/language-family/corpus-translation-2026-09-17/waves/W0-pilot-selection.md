# W0 pilot selection (T-09)

Campaign: `CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17`

Selected from `corpus-idiomatic/cardano-2026-08-29/units.jsonl` (134 selected
units; all `complete-source`, all with recorded `source_sha256`, all permissive
licenses: MIT 77 / Apache-2.0 54 / BSD-3-Clause 2 / CC0-1.0 1; counts updated
2026-09-22 after the Qwen round-1 re-disposition of CC-0133 moved the
inventory from 135 to 134 units — the ten picks below are unaffected). Each pick was
cross-checked against `catalogue-map.jsonl`: every unit below maps to exactly
one `selected` catalogue row (row numbers 5, 17, 19, 29, 32, 41, 84, 112, 148,
201).

Rule applied (plan §4.5 + T-09): 10 units spanning the category ladder
(≥1 signer/time, ≥1 stateful, ≥1 minting, ≥1 multi-validator, ≥1
native-script-era), biased to `complete-source` and clean licenses, W0-candidate
rows preferred, origin spread as a plus. All ten are W0 pilot units (Stage 1:
10 × 5 languages = 50 artifacts); the `wave` column is the capability-wave tag
each row carries in `units.jsonl`.

## Selected units

| # | unit_id | title | category | wave | license | ladder (primary) | selection rationale |
|---|---------|-------|----------|------|---------|------------------|---------------------|
| 1 | `CU-029-cardano-foundation-template-simple-trans` | Cardano Foundation template — Simple transfer (Aiken) | Transfer / payment | W0-candidate | MIT | signer-time | Minimal floor probe: 577-byte parameterized receiver-pkh signature gate, no datum, no timelock — the simplest unit in the shard ("canonical pilot candidate" per its row note); every language's pipeline must clear it. |
| 2 | `CU-041-cardano-foundation-template-vesting-aike` | Cardano Foundation template — Vesting (Aiken) | Time-locked payment | W0-candidate | MIT | signer-time | **SMOKE.** 139-line single validator — owner clawback OR (beneficiary AND valid_after lock_until) — the same shape as the locked FC01 `family_vesting_claim` exemplars (plan §5 anchors); inline Aiken tests aid verification; exercises signer + time + payment directly on the locked surface. |
| 3 | `CU-112-opshin-example-vesting` | OpShin example — Vesting | Vesting / timelock | W1 | MIT | signer-time | Same signer+deadline policy as the anchor rung but from a Python-source dialect (OpShin, `beneficiary` + `deadline` via interval containment) — probes the template against non-Aiken/non-Scala source shape. |
| 4 | `CU-148-plutus-apps-use-case-pubkey` | plutus-apps use case — PubKey | Public-key payment | W0-candidate | Apache-2.0 | signer-time | Entire on-chain validator is a single `txSignedBy` check (smallest Haskell-origin unit); its row note flags it as equivalent in shape to CC-0029, giving a controlled same-policy/Aiken-vs-Haskell-source comparison with unit 1. |
| 5 | `CU-017-cardano-foundation-template-escrow-aiken` | Cardano Foundation template — Escrow (Aiken) | Escrow | W0-candidate | MIT | stateful | Classic two-party escrow state machine (Initiation → ActiveEscrow → CompleteTrade/CancelTrade) with both parties + asset bundles carried in datum; pilot-flagged, complete with tests. |
| 6 | `CU-005-cardano-foundation-template-auction-aike` | Cardano Foundation template — Auction (Aiken) | Auction | W2 | MIT | stateful | Second stateful probe, richer rung: seller/highestBidder/deadline datum + minted lot-NFT identity — exercises stateful spending's time and mint adjacencies in one contract (12.3KB, bid/withdraw/end). Note: declares non-vendored `sidan-lab/vodka` helpers; record in LIMITATIONS at translation time. |
| 7 | `CU-084-transaction-level-minting` | Transaction-level minting | Transaction-level validation | W0-candidate | MIT | minting | 47-line self-contained one-shot mint policy paired with a spend endpoint — the minting rung's simplest probe and an early test of Map/list support on redeemers (row note: "pilot-suitable"). |
| 8 | `CU-201-nft-mint` | NFT mint | NFT minting | W0-candidate | MIT | minting | 28-line one-shot NFT minting policy (UTxO-consumed check + exact mint) in Helios source — second minting probe and a fifth source language; "tiny, complete, clean MIT" per its row note. |
| 9 | `CU-019-cardano-foundation-template-factory-aike` | Cardano Foundation template — Factory (Aiken) | Factory / instance creation | W3 | MIT | multi-validator | The multi-validator rung: three coupled validators (factory state holder, one-shot UTxO-parameterized marker policy, product checking the marker) + lib + tests — marker-NFT continuity is the pattern the locked surface must coordinate. |
| 10 | `CU-032-cardano-foundation-template-simple-walle` | Cardano Foundation template — Simple wallet (Scalus) | Wallet / authorization | W1 | MIT | native-script-era | Only native-script-era row in the entire 134-unit inventory: pubkey spends + native `Timelock.MOf` m-of-n multisig, "No Plutus contract is required" per source — mandatory pick for that ladder rung; tests the native-policy authorization rung (W1) of the locked surface. |

## Smoke unit (T-08 end-to-end template test)

**`CU-041-cardano-foundation-template-vesting-aike`** — Cardano Foundation
template — Vesting (Aiken).

Why: it is the simplest unit that exercises the CABOL locked surface's anchor
combination — signer + time + payment-ish — in one small file: a 139-line
single spending validator with two authorization paths (owner clawback vs.
beneficiary claim after `valid_after lock_until`), which its row note calls the
same shape as the locked FC01 `family_vesting_claim` exemplars that anchor the
locked surface (plan §5). It is `complete-source` with inline Aiken tests,
cleanly MIT-licensed, W0-candidate-flagged ("five-language pilot natural fit"),
and carries a non-empty `source_sha256`
(`88fa5bb100db93cd65369d6fdea6f0a23d524871b644e9e5da72dfe1b3a554ef`,
`vesting/onchain/aiken/validators/vesting.ak` @ `cbc86fc5…` in
`cardano-foundation/cardano-templates`). Runners-up rejected: CU-029 has no
time element; CU-204/CU-154 vesting twins add no shape the FC01 anchors don't
already cover.

## Ladder coverage (T-09 requirement mapping)

| Ladder rung (T-09) | Satisfied by (primary) | Also touched by |
|---|---|---|
| ≥1 signer/time (`signer-time`) | **CU-041** (signer + `valid_after` timelock vesting) | CU-029 (pure signer gate), CU-112 (signer + deadline), CU-148 (pure signer gate) |
| ≥1 stateful (`stateful`) | **CU-017** (escrow datum state machine) | CU-005 (auction deadline + lot-NFT state) |
| ≥1 minting (`minting`) | **CU-084** (tx-level one-shot mint policy) | CU-201 (NFT one-shot mint policy) |
| ≥1 multi-validator (`multi-validator`) | **CU-019** (factory + marker policy + product) | CU-084 (mint+spend endpoint pair, adjacent) |
| ≥1 native-script-era (`native-script-era`) | **CU-032** (native `Timelock.MOf` multisig, no Plutus validator) | — (only such row in inventory) |

## Selection properties

- `complete-source`: 10/10.
- Licenses: MIT ×9, Apache-2.0 ×1 — all permissive, all recorded in the corpus
  `licenses/` tree per `units.jsonl`.
- Non-empty `source_sha256`: 10/10 (verified field-by-field from
  `units.jsonl`; see caveat below).
- W0-candidate rows: 6/10 (CU-029, CU-041, CU-017, CU-084, CU-201, CU-148);
  the four non-W0 rows (CU-112 W1, CU-005 W2, CU-019 W3, CU-032 W1) are forced
  or strongly preferred by ladder coverage — CU-032 is the inventory's sole
  native-era row, and no W0-candidate row is multi-validator.
- Origin spread: 5 pinned repos / 5 source languages —
  `cardano-foundation/cardano-templates` ×5 (Aiken ×4, Scalus ×1),
  `Anastasia-Labs/aiken-design-patterns` ×1 (Aiken), `OpShin/opshin` ×1
  (Python), `IntersectMBO/plutus-apps` ×1 (Haskell), `lley154/helios-examples`
  ×1 (Helios). Every unit is translated into all five family languages
  regardless of origin.
- Deliberate exclusions: content twins CU-018/CU-042/CU-030 (Scalus mirrors of
  picked Aiken units) stay for later waves; CU-031 is the Plutus twin of the
  native pick but its own row note says "Not pilot-simple"; heavier
  multi-script rows (CIP-113, ambassador tool, pyth) are deferred to W3+.

Provenance caveat: unit facts are taken from `units.jsonl` /
`catalogue-map.jsonl` as recorded at T-07 (sources read and hashed on disk at
selection time). The corpus bundle itself is not staged in this repository
(`staging/` holds only shard row JSONLs), so source bytes were not re-hashed
in this ask; artifact work orders must pin `repo@commit + path + source_sha256`
per `units.jsonl`.
