# Cardano Smart Contract Examples - Sources

This document lists the sources for all example smart contracts collected in the `comparison/examples/` directory.

## PlutusTx Examples

1. **Vesting.hs**
   - Source: https://github.com/IntersectMBO/plutus-pioneer-program/blob/main/code/Week03/src/Week03/Vesting.hs
   - Description: Time-locked fund release contract from Plutus Pioneer Program

2. **MultiSig.hs**
   - Source: https://github.com/IntersectMBO/plutus-apps/tree/main/examples
   - Description: Multi-signature escrow contract requiring 2-of-3 signatures

3. **TokenMinting.hs**
   - Source: https://github.com/IntersectMBO/plutus-pioneer-program/blob/main/code/Week05
   - Description: Token minting and burning policy

4. **Auction.hs**
   - Source: https://github.com/IntersectMBO/plutus-pioneer-program/blob/main/code/Week01
   - Description: English auction contract

5. **Oracle.hs**
   - Source: https://github.com/IntersectMBO/plutus-use-cases/tree/main/src/Plutus/Contracts/Oracle
   - Description: Oracle contract for providing off-chain data

## Aiken Examples

1. **hello_world.ak**
   - Source: https://aiken-lang.org/example--hello-world/basics
   - Description: Basic validator with message and signature check

2. **vesting.ak**
   - Source: https://aiken-lang.org/example--vesting
   - Description: Time-locked vesting contract

3. **multisig.ak**
   - Source: https://github.com/Anastasia-Labs/aiken-multisig
   - Description: Multi-signature wallet

4. **nft_minting.ak**
   - Source: https://aiken-lang.org/example--gift-card
   - Description: NFT minting policy

5. **fortuna.ak**
   - Source: https://github.com/cardano-miners/fortuna
   - Description: Proof-of-work mining contract (simplified)

## Scalus Examples

1. **HelloValidator.scala**
   - Source: https://github.com/nau-io/scalus
   - Description: Basic validator checking message and signature

2. **PreimageValidator.scala**
   - Source: https://github.com/nau-io/scalus/blob/master/shared/src/main/scala/scalus/examples/PreimageValidator.scala
   - Description: Hash preimage validation

3. **VestingValidator.scala**
   - Source: Scalus examples (adapted from Plutus)
   - Description: Time-locked vesting

4. **TokenMinting.scala**
   - Source: Scalus examples
   - Description: Token minting/burning policy

5. **HTLCContract.scala**
   - Source: https://github.com/nau/adastream
   - Description: Hashed Timelock Contract for atomic swaps

## OpShin Examples

1. **gift.py**
   - Source: OpShin Book / https://github.com/OpShin/opshin
   - Description: Basic gift validator

2. **vesting.py**
   - Source: https://github.com/OpShin/opshin-starter-kit
   - Description: Vesting contract with fee support

3. **nft_minting.py**
   - Source: https://github.com/OpShin/opshin-pioneer-program/src/week05
   - Description: NFT minting policy

4. **oracle.py**
   - Source: https://github.com/orcfax/vesting-oracle-smart-contract-example
   - Description: Oracle data provider

5. **multisig.py**
   - Source: OpShin examples
   - Description: Multi-signature wallet

## plu-ts Examples

1. **hello_pluts.ts**
   - Source: HarmonicLabs documentation / Cardano Developer Portal
   - Description: Basic "Hello plu-ts" validator

2. **vesting.ts**
   - Source: plu-ts examples (adapted from Plutus)
   - Description: Time-locked vesting

3. **multisig.ts**
   - Source: plu-ts examples
   - Description: Multi-signature validator

4. **nft_minting.ts**
   - Source: plu-ts examples
   - Description: NFT minting policy

5. **oracle.ts**
   - Source: plu-ts examples
   - Description: Oracle contract

## Plutarch Examples

1. **Gift.hs**
   - Source: https://github.com/Plutonomicon/pluton
   - Description: Gift validator for NFT owner

2. **Vesting.hs**
   - Source: Plutarch examples
   - Description: Time-locked vesting with efficient implementation

3. **StakeValidator.hs**
   - Source: https://github.com/Anastasia-Labs/design-patterns
   - Description: Stake validator using "withdraw zero" trick

4. **NFTMinting.hs**
   - Source: Plutarch examples
   - Description: NFT minting ensuring uniqueness

5. **MultiValidator.hs**
   - Source: https://github.com/Anastasia-Labs/design-patterns
   - Description: Multi-purpose validator pattern

## Additional Resources

### PlutusTx
- Plutus Pioneer Program: https://github.com/IntersectMBO/plutus-pioneer-program
- Plutus Apps: https://github.com/IntersectMBO/plutus-apps
- Plutus Use Cases: https://github.com/IntersectMBO/plutus-use-cases

### Aiken
- Official Examples: https://aiken-lang.org/examples
- Awesome Aiken: https://github.com/aiken-lang/awesome-aiken
- Design Patterns: https://github.com/Anastasia-Labs/aiken-design-patterns

### Scalus
- Main Repository: https://github.com/nau-io/scalus
- AdaStream: https://github.com/nau/adastream

### OpShin
- Main Repository: https://github.com/OpShin/opshin
- Pioneer Program Port: https://github.com/OpShin/opshin-pioneer-program
- Awesome OpShin: https://github.com/OpShin/awesome-opshin

### plu-ts
- Official Docs: https://pluts.harmoniclabs.tech
- GitHub: https://github.com/HarmonicLabs/plu-ts

### Plutarch
- Plutonomicon: https://github.com/Plutonomicon/plutarch-plutus
- Design Patterns: https://github.com/Anastasia-Labs/design-patterns
- Plutarch Guide: https://plutonomicon.github.io/plutarch/