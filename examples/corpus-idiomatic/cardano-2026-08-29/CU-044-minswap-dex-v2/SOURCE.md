# SOURCE — CU-044-minswap-dex-v2

- **Corpus row id:** CC-0044
- **Contract:** Minswap DEX V2
- **Category / wave:** DeFi / exchange / W7 (makeup)
- **License situation:** GPLv3 — user license exception 2026-09-30
- **Source repo (upstream):** minswap/minswap-dex-v2
- **Pinned commit:** c3293ad435792ba502f5a2b1691c6736e5f167e6
- **Source path:** validators/pool_validator.ak
- **Source sha256:** f6a2d12ff5ce1e6f785b5197e349cab86993164224e264b5a440dc6f0bb382b4
- **License:** GPL-3.0-only
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-30

Wave W7 makeup (T-28 resolution; waves/W7-makeup-selection.md). Controller pre-resolved and
hash-verified provenance; each lane re-verified independently (5/5 provenance_ok).

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-044-minswap-dex-v2/CU-044-minswap-dex-v2.cabol
- Purpose (header): spending+rewarding
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-044-minswap-dex-v2/CU-044-minswap-dex-v2.pascard
- Purpose (header): spending (rendered subject validate_pool is the spending pool-UTxO validator; the file's second validator validate_pool_batching is rewarding/WithdrawFrom — disclosed dropped sibling; header purpose token records spending/rewarding, never swapped)
- Provenance verified by lane: yes

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-044-minswap-dex-v2/CU-044-minswap-dex-v2.abas
- Purpose (header): spending/rewarding (dual-purpose; built as spending)
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-044-minswap-dex-v2/CU-044-minswap-dex-v2.karda
- Purpose (header): spending/withdrawing — both source endpoints preserved, never swapped: the spending validate_pool (pool_validator.ak:22-138, param authen_policy_id, PoolRedeemer legs Batching/UpdatePoolParameters/WithdrawFeeSharing) renders as the locked spendingValidator face; the WithdrawFrom validate_pool_batching (141-391) has no locked combinator and registers no entry.
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-044-minswap-dex-v2/CU-044-minswap-dex-v2.clog
- Purpose (header): spending+withdrawal — the pinned file's own two purposes: validate_pool runs under Spend (pool_validator.ak:31-32) and validate_pool_batching under WithdrawFrom (pool_validator.ak:151-154); the corpus row's repo-level record 'Spending + minting' is disclosed in the header (minting lives in the unpinned sibling authen_minting_policy.ak)
- Provenance verified by lane: yes
