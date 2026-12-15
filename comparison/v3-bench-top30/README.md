# v3-bench-top30: Top-30 next-gen shootout, Batch 1

Five diverse, permissive-licensed Plutus V3 contracts from the Top-30
blueprint (`/tmp/cabol-corpus-study/IN_DEPTH_STUDY.md` section 5),
each translated into all five CABOL-family languages and measured
through pinned `pluc` at `-O3` checked **and** `-O3 --unchecked`.

| Rank | Slug | Category | Tier | Upstream | Purpose (translated arm) |
|---:|---|---|---|---|---|
| 3 | `escrow3` | vesting-escrow | small | pebble | SPENDING (full file) |
| 20 | `propose20` | tokens-cip113 | small | aiken | MINTING (ApproveProposal) |
| 22 | `oracle22` | oracle | small | aiken | SPENDING (MintPlutusNFT) |
| 19 | `campaign19` | staking-farming | small | aiken | MINTING (Delegate) |
| 12 | `identity12` | design-pattern | medium | scalus | MINTING (CreateIdentity) |

Provenance (pinned commit, raw URL, license, wire ABI, and the
per-contract narrowing / baked-parameter encoding) is in
[`manifest.json`](manifest.json). `vectors.py` is the single wire
ABI and scenario battery: 67 business vectors (12-15 per contract,
accept and reject) plus one structural wrong-purpose probe per
contract. Business vectors must give identical verdicts in all
five languages at both `-O3` checked and `-O3 --unchecked`;
structural probes assert in checked mode (their unchecked verdicts
are recorded in `results.json`).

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
contracts/<slug>-<lang>/contract.<ext>   25 translations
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
grep -rnE '\b(SELECT|FROM|WHERE|GROUP|ORDER|JOIN|TABLE|ROW|SCHEMA)\b' \
  comparison/v3-bench-top30/ --include='*.karda'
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
