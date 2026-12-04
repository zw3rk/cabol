# Cardano Smart Contract Language Comparison

This directory contains example smart contracts from various Cardano smart contract languages for comparison with CABOL implementations.

## Languages and Examples

1. **PlutusTx** (5 contracts): The original Haskell-based language for Plutus
   - Vesting, MultiSig, TokenMinting, Auction, Oracle

2. **Aiken** (5 contracts): A newer, more developer-friendly language
   - Hello World, Vesting, MultiSig, NFT Minting, Fortuna (PoW)

3. **Scalus** (5 contracts): Scala-based framework compiling to Plutus Core
   - Hello Validator, Preimage, Vesting, Token Minting, HTLC

4. **OpShin** (5 contracts): Python-based language (formerly PySC)
   - Gift, Vesting, NFT Minting, Oracle, MultiSig

5. **plu-ts** (5 contracts): TypeScript-based framework
   - Hello plu-ts, Vesting, MultiSig, NFT Minting, Oracle

6. **Plutarch** (5 contracts): Typed eDSL in Haskell for efficient contracts
   - Gift, Vesting, Stake Validator, NFT Minting, Multi-Validator

## Structure

- `examples/<language>/` — original implementations in each language
- `scripts/` — compile helpers that emit UPLC when a compiler is available locally
- `output/uplc/` — historical UPLC artifacts from the 2025 compiler comparison
- `aiken-project/` and `compiled/` — later Aiken project + checked-in UPLC
- `CONTRACT_SOURCES.md` — where each example was sourced from
- `USAGE.md`, `COMPILATION_STATUS.md`, `COMPILER_BUILD_GUIDE.md` — how the
  comparison was run

Compiler source trees (`comparison/compilers/`), Cabal stores, and the
experimental flake from `cabol-comparison-compilation` were **not** folded
into master. The compile scripts look for binaries under
`comparison/compilers/<lang>/`. Rebuild those locally; do not commit them.

Existing example files that already lived on master were kept as-is. Extra
examples, scripts, docs, and UPLC artifacts from that branch were added
beside them.

## Purpose

These examples serve as reference implementations to:
- Compare syntax and expressiveness across languages
- Understand different approaches to common smart contract patterns
- Benchmark compilation efficiency
- Identify features and patterns for CABOL implementation