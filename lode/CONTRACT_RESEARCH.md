# Contract Research — Next Targets for the CABOL Corpus

> Last updated: 2026-05-30. Synthesised from four parallel
> agent surveys (DEX/CFMM, lending/CDP, RWA/tokenisation,
> staking/NFT/derivatives) cross-referenced against the
> existing 50-contract CABOL corpus.

## Why this exists

We've shipped a production-grade AMM (`amm_pool` + `amm_lp_mint`)
that closes the continuing-output gap and exercises every output-
side primitive added in commit `d762afa`. The natural question:
what's the next contract — and *category* of contract — that's
worth modelling in CABOL?

This document captures the research synthesis so the next person
(or session) can pick up the prioritisation without re-running
the four agents.

## Categorical gap analysis

Categories the existing CABOL corpus already covers well:

  - AMM / DEX (pool-UTxO model)        — `amm_pool`, `amm_demo`, `batched_pool_v5`
  - Lending / CDP                      — `cdp_vault`
  - Vesting (linear + cliff)           — `vesting_cliff`, `linear_vesting`
  - Multisig                           — `multisig`, `multisig_simple`
  - DAO treasury + voting              — `treasury`, `token_voting`
  - Oracle (signature-authority)       — `oracle.cabol` per ecosystem
  - NFT mint (one-shot, multi-action)  — `nft_minting` per ecosystem
  - Escrow + arbitration               — `escrow_arbitration`
  - HTLC / hash-preimage               — `htlc_contract`, `hash_preimage`
  - PoW commitment                     — `fortuna`
  - Token faucet                       — `token_faucet`

Categories with NO existing coverage:

  - **Auction over time** (English ascending, Dutch descending)
  - **Order book** (per-order UTxO state machine, distinct from pool-UTxO)
  - **Name / identity registry** (table-driven naming state)
  - **Prediction market / conditional tokens** (outcome resolution + dispute window)
  - **Tranche / waterfall** (proportional distribution under priority)
  - **Algorithmic stablecoin** (reserve-ratio bounds, three-token model)
  - **Permissioned token** (role-based authority + blacklist + pause)
  - **Numeric convergence in validator** (Newton, binary search)
  - **Time-accrued interest index** (Compound borrowIndex pattern)

## Strong recommendations — Tier 1 (cheap, broadens corpus) ✅ ALL SHIPPED

These are under ~1.5× AMM cost and require no new compiler
primitives. Each opens a genuinely new category for the corpus.

| Rank | Contract | What it demonstrates | Shipped |
|---|---|---|---|
| 1 | **English + Dutch auction** | State machine over time, bid escrow + refund chain, Dutch price decay via `tx-valid-from` | ✅ `ea6cb75` |
| 2 | **JPG Store-style NFT marketplace** | Datum-based listing + royalty payout enforcement | ✅ `cfbed97` |
| 3 | **ENS-style name registry** | Table-driven naming state, ownership chain, expiry | ✅ `cfbed97` |
| 4 | **DJED-style algorithmic stablecoin** | Reserve-ratio bounds, three-token model (reserve + stable + reserve-coin), Cardano-native | ✅ `ea6cb75` |

Lesson captured during build: `VALUE x""` on `PIC X(1)` produces
a true empty bytestring at runtime (`con bytestring #`) and
round-trips correctly with pluc's `B #` for Cardano lovelace
identification — no `lovelace-paid-to-pubkey` convenience
primitive needed. Verified end-to-end.

## Tier 2 — Showcases CABOL's distinctive pitch (~2× AMM)

| Rank | Contract | Why it fits CABOL | What it forces us to build |
|---|---|---|---|
| 5 | **USDC/Paxos-style permissioned token** | Role hierarchy + per-minter quota + pause maps 1:1 to COBOL DATA/PROCEDURE divisions. Institutional pitch ("compliance in COBOL") writes itself | ✅ `0619aa6` — `permissioned_token_control` (6-action state machine over a control UTxO) + `permissioned_token_mint` (gates positive mints on control spend; burns unconditional). Three-tier role hierarchy: ISSUER → MASTER-MINTER → MINTER. Blacklist intentionally omitted — Cardano native tokens have no transfer hooks so on-chain blacklist enforcement isn't possible without putting every token at a script address. |
| 6 | **DJED reimplementation (full)** | Cardano-native, formally-verifiable in literature, fully on-chain | (same as #4 but exposed for the institutional pitch angle) |
| 7 | **Cardano stake-delegation LST** | Exercises native Cardano stake-cert primitives | New: stake-cert reference reads in V3 ScriptContext |

## Tier 3 — Push the language forward (~3× AMM, new primitives)

| Rank | Contract | New primitives needed | Status |
|---|---|---|---|
| 8 | **Morpho-style lending position** (simplified from Blue) | `read-reference-input-datum-field-{int,bytes}` (oracle ref-input) + simple-interest accrual via `tx-valid-from` | ✅ `8059614` — first contract using the new primitive. Time-scaled accrual + oracle health check + partial liquidation. |
| 9 | **Curve StableSwap-2** | Inequality form of the n=2 invariant (f(x,y,D) ≥ 0) — sidesteps Newton iteration in the validator by storing D in the datum + verifying via inequality + user-supplied DY-NO-FEE | ✅ `deb983b` — `curve_stableswap`. Pure integer arithmetic; 2 happy + 7 adversarial including invariant breach (DY-NF=10 at D=200 forces f < 0). |
| 10 | **Polymarket-style CTF prediction market** | Reuses oracle ref-input from `8059614` + multi-token mint coordination (YES/NO outcome tokens) | ✅ `8d96f3c` — `prediction_market` + companion `prediction_market_outcome_mint`. Five lifecycle actions (SPLIT / MERGE / RESOLVE / REDEEM-YES / REDEEM-NO). Together with `lending_position`, proves the ref-input primitive reusable across orthogonal patterns. |
| 11 | **Opyn-style covered-call option** | Per-position WRITE / EXERCISE / REDEEM-EXPIRED state machine + oToken policy delegation; reuses canonical continuing-output skeleton | ✅ `deb983b` — `opyn_covered_call` + `opyn_otoken_mint`. 3 happy + 8 adversarial covering every reject path. |

## Tier 4 — Ambitious, only if Tier 1–3 leaves something unsaid

| Rank | Contract | Why ambitious |
|---|---|---|
| 12 | **Centrifuge tranche waterfall** | ✅ `a0f1c9e` — `centrifuge_tranche_pool` + `centrifuge_tranche_mint`. Five actions (DEPOSIT-SR / WITHDRAW-SR / DEPOSIT-JR / WITHDRAW-JR / DISTRIBUTE-LOSS). Junior tranche NAV pricing via cross-multiplication; senior pro-rata haircut on undercollateralised exit. |
| 13 | **ERC-3643-equivalent permissioned token** | ✅ — `compliance_registry` + `compliance_registry_mint`. Depth-4 Merkle-rooted approved-holder set, walked in pure CABOL via FUNCTION SHA-256 + FUNCTION APPEND-BYTESTRING. No new compiler primitives required — proof-of-existence demo that Merkle-proof verification is already expressible end-to-end on the existing builtin surface. 8 pluc scenarios (2 happy + 6 adversarial) green. |
| 14 | **GMX-style stripped perp** | ✅ — `gmx_perp`. Bilateral, fully-collateralised LONG/SHORT perpetual position priced against an oracle ref-input. CLOSE-BY-TRADER verifies a cross-multiplied PnL equation (no integer division); LIQUIDATE checks a cross-multiplied maintenance-margin inequality and pays a keeper bounty. Symmetric LONG/SHORT support via `EVALUATE TRUE WHEN IS-LONG ... WHEN IS-SHORT ...` on the equity delta. 6 happy + 7 adversarial pluc scenarios. Same trust-shape as Opyn covered call but with continuous PnL instead of binary payoff. |

## Hard skips — agree with all four agents

  - **BlackRock BUIDL, MakerDAO RWA vaults, sUSDe, RealT** —
    validator is a signature gate; the contract is the off-chain
    legal stack. Bad showcase for a programming language.

  - **Uniswap V3 / Balancer / Lyra options** — need fixed-point
    sqrt/pow/ln; ~3–5× cost for marginal value beyond plain AMM.

  - **Lido stETH (full)** — mostly off-chain accounting; the
    on-chain BLS aggregate-verify piece is now shipped as
    `lido_oracle` (BLS_POP aggregate-sig oracle committee with
    POST-REPORT and ROTATE-COMMITTEE). Full Lido staking
    accounting is genuinely off-chain heavy and would need a
    Cardano-native LST treatment (separate workstream).

  - **Dark Forest** (zkSNARK), **PoolTogether** (VRF),
    **dYdX V4 / Hyperliquid** (off-chain matching) — not feasible
    on UPLC or 95% off-chain.

## Cross-cutting compiler gaps surfaced by the research

These primitives would unblock multiple Tier 2/3 contracts at
once. Highest leverage first:

  1. **`read-reference-input-datum-field-{int,bytes,data}`** — symmetric
     counterpart of `read-input-datum-field-*` but iterating
     `txInfo.referenceInputs` (V3 field 1) instead of inputs.
     ~50 LoC in `transform_v3_helpers.ml`. Unblocks Morpho,
     prediction markets, options, USDM oracle reads.

  2. **`lovelace-paid-to-pubkey` / `lovelace-at-script-output`** —
     conveniences that hardcode empty bytestrings for ADA's
     policy/name. Avoids the awkwardness of trying to declare
     empty-bytestring constants in WORKING-STORAGE. Used by
     every Cardano-native contract that handles ADA flows.

  3. **Time-scaled accumulator helper** — multiplicative interest
     accrual `index_new = index_old * (1 + r) ^ Δt` via Taylor
     approximation. Pattern, not necessarily a builtin; a
     CABOL-side macro library would suffice.

  4. **WAD/RAY fixed-point helpers** — multiply-divide with
     known scale factors. Same — library, not builtin.

  5. **Merkle-proof verification** — for whitelists, claim trees,
     compliance registries. Needed for ERC-3643 / Tokeny-class.
     `keccak_256` builtin already exists; need a verify-Merkle-path
     primitive or a CABOL library.

## Immediate plan — concurrent build of Tier 1 #1 and #4

The user's explicit ask is to start with **English+Dutch auction**
and the **DJED-style stablecoin** in parallel.

Both are:
  - Under 2× AMM implementation cost
  - Pure integer arithmetic
  - No new compiler primitives required (the auction may surface
    the lovelace-convenience primitive but it isn't blocking)
  - Cardano-native idioms
  - Genuinely on-chain logic (not bureaucracy with a signature
    gate)
  - Complementary categories — one tests time arithmetic in a
    state machine over time, the other tests reserve-ratio
    arithmetic in a multi-token mint/burn state machine

Track outcomes here as the contracts ship; capture any new
compiler features surfaced during implementation in
`lode/STATE.md` and the per-contract commit message.
