# v3-bench-top30: Top-30 next-gen shootout, Batches 1–3 + Wave 2A (30/30 COMPLETE)

Thirty permissive-licensed Plutus V3 contracts from the Top-30
blueprint (`/tmp/cabol-corpus-study/IN_DEPTH_STUDY.md` section 5),
the Batch 2–3 additions, and the Wave 2A originals (`lend_liquid`, `order_fill`,
`auction_bid`, `stream_pay`, `subs_pay`, `amm_swap`, `lp_mint`, `oracle_feed`,
`gov_vote`, `stake_reward`, `bridge_mint`, `royalty_mkt`, `dao_treasury`,
`thread_nft`, `batch_order`), each translated into all five CABOL-family
languages and measured through pinned `pluc` at `-O3` checked
**and** `-O3 --unchecked`. That is 150 translations and 300
cells (30 contracts × 5 languages × 2 modes), all passing with
`failures: []` and a maximum Flat size of 2,184 B (envelope
16,384 B), plus 100% `Eval_reference` parity over the same
business batteries.

| Batch | Slug | Category | Upstream | Purpose (translated arm) |
|---|---|---|---|---|
| 1 | `escrow3` | vesting-escrow | pebble | SPENDING (full file) |
| 1 | `propose20` | tokens-cip113 | aiken | MINTING (ApproveProposal) |
| 1 | `oracle22` | oracle | aiken | SPENDING (MintPlutusNFT) |
| 1 | `campaign19` | staking-farming | aiken | MINTING (Delegate) |
| 1 | `identity12` | design-pattern | scalus | MINTING (CreateIdentity) |
| 2 | `hns_sig` | identity-dns | aiken | MINTING |
| 2 | `atomic_swap` | atomic-swap | aiken | SPENDING (Spend and Refund) |
| 2 | `dia_oracle17` | oracle | aiken | SPENDING (Update) |
| 2 | `zk_password` | zk-password | aiken | SPENDING (Groth16) |
| 2 | `ibc_trace25` | ibc-registry | aiken | SPENDING (depth-4 insert) |
| 3 | `usdcx_mint` | tokens-cip113 | scalus | MINTING |
| 3 | `amm_pool` | dex-amm | scalus | SPENDING (Swap) |
| 3 | `vault_v3` | vault | scalus | SPENDING (four arms) |
| 3 | `pricebet` | oracle-bet | scalus | SPENDING (Join, Win, Timeout) |
| 3 | `midgard_sig` | l2-fraud-proof | aiken | SPENDING (invalid-signature step 02) |
| 2A | `lend_liquid` (#16) | lending-liquidation | native | SPENDING (Borrow, Repay, Liquidate) |
| 2A | `order_fill` (#17) | orderbook | native | SPENDING (Fill, Cancel) |
| 2A | `auction_bid` (#18) | auction | native | SPENDING (Bid, Settle, Cancel) |
| 2A | `stream_pay` (#19) | payment-streaming | native | SPENDING (Claim, Close) |
| 2A | `subs_pay` (#20) | subscription | native | SPENDING (Pay, Cancel) |
| 2A-B2 | `amm_swap` (#21) | amm-swap | native | SPENDING (Swap) |
| 2A-B2 | `lp_mint` (#22) | liquidity-mint-burn | native | MINTING (Mint, Burn) |
| 2A-B2 | `oracle_feed` (#23) | oracle-price-feed | native | SPENDING (Update) |
| 2A-B2 | `gov_vote` (#24) | governance-voting | native | VOTING (DRep vote) |
| 2A-B2 | `stake_reward` (#25) | staking-rewards | native | REWARDING (Withdraw) |
| 2A-B3 | `bridge_mint` (#26) | bridge-mint-burn | native | MINTING (Mint, Burn) |
| 2A-B3 | `royalty_mkt` (#27) | royalty-marketplace | native | SPENDING (Buy, Cancel) |
| 2A-B3 | `dao_treasury` (#28) | dao-treasury-timelock | native | SPENDING (Execute, Cancel) |
| 2A-B3 | `thread_nft` (#29) | state-thread-nft | native | MINTING (Mint, Burn) |
| 2A-B3 | `batch_order` (#30) | batcher-orders | native | SPENDING (Fill, Cancel) |

Provenance (pinned commit, raw URL, license, wire ABI, and the
per-contract narrowing / baked-parameter encoding) is in
[`manifest.json`](manifest.json). Batch 3 pins `scalus3/scalus`
`fe73cb07da` (Apache-2.0) for `usdcx_mint`, `amm_pool`, `vault_v3`
and `pricebet`, and `Anastasia-Labs/midgard` `41284d897456`
(Apache-2.0) for `midgard_sig`. `vectors.py` is the single wire
ABI and scenario battery. Business vectors must give identical
verdicts in all five languages at both `-O3` checked and
`-O3 --unchecked`; structural probes assert in checked mode
(their unchecked verdicts are recorded in `results.json`).

## Substitutions and scope decisions

- **#17 DIA Oracle -> #22 Mesh oracle.** The DIA `logic.ak` verifies
  secp256k1 intent signatures and EIP-712 domain data, which has no
  faithful CABOL-family translation without hard-crypto builtins.
  #22 is a clean same-category substitute.
- **#15 passkey wallet -> #19 Dyma campaign policy.** #15 implements
  P-256/WebAuthn passkey verification (EC math, no secp256r1
  builtin). Of the brief's alternatives, #24 (`registry_mint`)
  delegates to external linked-list helpers not present in the
  cached source and #26 (`app_deposit`) delegates to external
  cocktail/hydra_dex helpers including a Merkle account-balance
  increase not present in the cached source; #19's Delegate arm is
  self-contained given its baked state/shard token names.
- **#18 / #23 vesting drafts dropped.** `escrow3` already covers
  vesting-escrow; Batch 1 keeps five genuinely distinct categories.
  The earlier run's empty `vesting18-*` / `vesting23-*` directories
  were removed.
- **#12 kept, narrowed.** #12 is self-contained (in-file helpers,
  standard-library imports only) and its CreateIdentity mint arm
  needs no hashing, so the design-pattern slot is retained instead
  of substituting #14 or #26. The remaining arms (which derive
  token names with `blake2b_224` and read reference-input datums)
  are deferred; the translated arm rejects them. This follows the
  earlier drafts' precedent for #20/#22: one live arm translated
  faithfully, out-of-scope arms reject, encodings documented in
  `manifest.json` and every source header.
- **Earlier PasCard drafts kept.** `escrow3-pascard`,
  `oracle22-pascard`, and `propose20-pascard` were verified against
  the batteries; one literal fix was required (the propose20 intent
  asset name must use the ASCII literal form on the PasCard
  surface).

## Layout

```
contracts/<slug>-<lang>/contract.<ext>   150 translations (30/30)
  cabol (.cabol)  pascard (.pascard)  adabasic (.abas)
  cardalog (.clog)  karda (.karda)
vectors.py        wire ABIs + scenario batteries
manifest.json     pinned upstream provenance + wire_abi + substitutions
run_top30.py      compile + measure + assert (writes results)
results.json      machine-readable cells, env, failures
RESULTS.md        Flat/CPU/memory/fee tables, both modes, parity table
```

Each translation follows its language's historical lineage
(COBOL-85 divisions, Wirthian Pascal, QuickBASIC/VB structure,
Edinburgh Prolog Horn clauses, pure K3/K4 vector algebra). The
Karda sources contain no SQL/`q` English keywords; verify with:

```bash
! grep -rnE '\b(SELECT|FROM|WHERE|BY|GROUP|ORDER|JOIN|TABLE|ROW|SCHEMA)\b' \
  comparison/v3-bench-top30/ --include='*.karda' --include='*.abas' \
  | grep -v 'SELECT CASE\|END SELECT'
```

## Run

Build the family compilers into `_build/install/default/bin`
(repo root: `nix develop -c dune build` plus the install step used
by `comparison/v3-bench`), then:

```bash
nix develop -c python3 comparison/v3-bench-top30/run_top30.py
```

Exit 0 requires: every cell compiles at both modes, Flat <
16,384 B, and 100% business-vector parity across languages and
modes (structural probes asserted in checked mode). The runner
refuses an unpinned `pluc` (see `PINNED_PLUC_STORE` in
`run_top30.py`, matching `comparison/v3-bench/run_bench.py`);
`--allow-unpinned-pluc` exists for local debugging only.
`--bin-dir` selects another compiler directory.

Fee scores use `../v3-bench/protocol-parameters.json` through
`scripts/cost/fee.py` on each workload's first accepting scenario,
exactly as in `v3-bench`.
