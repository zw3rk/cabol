# OX-D04 live-chain conformance corpus

Status: evidence and official-ledger derivation complete; CABOL independent
decode, projection, and verdict gates added in this branch.

This is not synthetic evidence. The corpus contains two real Plutus V3
transactions from Cardano preprod, all seven transactions that provide their
resolved regular/reference inputs, the exact raw transaction CBOR, the active
epoch-310 protocol parameters, and five Plutus V3 `ScriptContext` values
derived by the official Conway ledger implementation.

## Authority boundary

The official Mithril client verified all nine transaction ids against the
release-preprod genesis verification key. Its v2 result also supplies each
transaction's signed block hash, block number, and slot. The final result has
`non_certified_transactions: []`; it is preserved verbatim in
`evidence/mithril-certify-v2.jsonl`.

Koios supplied the initial raw-CBOR transport. Koios is **not** an authority in
this dossier. `verify_provenance.py` slices each exact transaction body and
computes Cardano's BLAKE2b-256 transaction id. All nine bodies equal the nine
Mithril-certified identities. This authorizes the source outputs used to build
the resolved UTxO: outputs are in the transaction body. It does not authorize
unrelated source-transaction witness bytes, which the derivation never uses.

The two target transactions have a stronger boundary. The official
`cardano-node:11.0.1` image synced a Mithril-restored ChainDB through slot
132,589,785. `evidence/a4d04d-block.cborhex` and
`evidence/e9b92d-block.cborhex` are the exact Conway blocks extracted from that
official ChainDB. The verifier recomputes each block-header hash and requires
the Mithril-certified block hash, recomputes the segregated-witness block-body
hash committed by that header, then reconstructs the target from its body,
witness, validity flag, and auxiliary data. Both reconstructed transactions
are byte-for-byte equal to the transported CBOR. Thus all target bytes used by
the official ledger derivation, including redeemers and datums, have direct
official-ChainDB authority.

Primary sources:

- [cardano-ledger commit 6176e413](https://github.com/IntersectMBO/cardano-ledger/tree/6176e413b2be9880c23cedbdaa899f9752693b22)
- [official Conway `toPlutusV3Args`](https://github.com/IntersectMBO/cardano-ledger/blob/6176e413b2be9880c23cedbdaa899f9752693b22/eras/conway/impl/src/Cardano/Ledger/Conway/TxInfo.hs)
- [official Mithril preprod genesis key](https://github.com/IntersectMBO/mithril/blob/main/mithril-infra/configuration/release-preprod/genesis.vkey)
- [official preprod Byron genesis](https://book.play.dev.cardano.org/environments/preprod/byron-genesis.json)
- [official preprod Shelley genesis](https://book.play.dev.cardano.org/environments/preprod/shelley-genesis.json)

## Named transactions and resolved UTxOs

`a4d04df82d7ee75090a670d5972a5f2e39471a502f709f4469d4c21afeb6c83a`
is in block
`dda22727f1434509a08a258329b3cfb9a2c40c9b876582e143d25565ee0840b0`,
block 5,125,782, slot 132,588,417. Its resolved regular inputs are:

- `020dc2e7902bd9ef4e0d3bfa1d84062715d7888957a2f1aea920ceb4eb7681f6#0`
- `d9b26b73fb3e4b82d300024ee76db14b6a8811b70bc1c2b1b5fde7c0758639e5#0`

It has no reference inputs. Its collateral input is
`9083249d5d298d13e4a4af62977fd5103f6369ab00bcc8562bfaab6afc9dd116#0`.
Collateral is present in the raw transaction but is not an input to the
successful Plutus V3 `TxInfo` derivation.

It yields one V3 Spending context. It covers the signed-by, finite validity
range, multi-asset output, datum, redeemer, transaction-id, input, and output
shapes used by the CABOL/family residual routes.

`e9b92de3376f0d75cd1ababc2be8b729f7c571ff44d246d5db4d6788663748f6`
is in block
`6139c229cb8618715de75ebfb72518e54520ad82b4eff665907d49b2d75addf5`,
block 5,125,842, slot 132,589,745. Its resolved regular inputs are:

- `0f4b2614c3093a6d0bd3c7b1e1fbffc67e6d1d0bdbaa3cc35b41791b0f0f2c5e#4`
- `c930219ac8124cfffefe07eb577f6895d962a5ce03759ccc77ef86d20e417eae#2`

Its resolved reference inputs are:

- `45b2db056e3ab3c2b97ac504f342c9e783fae1701f05bfe6259efb9e04d39b7d#0`
- `52248549703460f1c2538d1ecdb9dbba0749f98983576bcc956f348c246ac4f0#0`
- `52248549703460f1c2538d1ecdb9dbba0749f98983576bcc956f348c246ac4f0#2`
- `ca50ae63a4e887487d73955b785a031838b5920282a0011993df5bc31d489a00#0`

Its collateral input is also
`0f4b2614c3093a6d0bd3c7b1e1fbffc67e6d1d0bdbaa3cc35b41791b0f0f2c5e#4`.

It yields one V3 Spending context, two V3 Minting contexts, and one V3
Rewarding context. The shared rich `TxInfo` adds non-empty reference-input,
mint, withdrawal, redeemer-map, and multi-input shapes.

## Slot/time and protocol trace

Preprod does not have a fixed one-second clock from slot zero. Its official
Byron genesis specifies a 20-second slot. The first four epochs contain 21,600
slots each. Shelley epoch 4 begins at global slot 86,400; the official Shelley
genesis then specifies 432,000 one-second slots per epoch. For `slot >= 86400`:

```text
relativeSeconds = 86400 * 20 + (slot - 86400)
POSIXSeconds     = 1654041600 + relativeSeconds
```

The official node tip captured with the parameter query is epoch 310, slot
132,584,502, slot-in-epoch 306,102. It independently confirms the boundary:

```text
86400 + (310 - 4) * 432000 + 306102 = 132584502
```

Thus the signed target inclusion slots map to:

- `a4d04d…`: POSIX 1,788,271,617 = 2026-09-01T14:06:57Z
- `e9b92d…`: POSIX 1,788,272,945 = 2026-09-01T14:29:05Z

The official node image was
`ghcr.io/intersectmbo/cardano-node:11.0.1` at digest
`sha256:007da778998d0bdb043fb834c62b9da1c95e33610f31f6f9cccab29a945e2b99`.
It opened a Mithril-certified epoch-310 restore and returned protocol version
11.0, complete V1/V2/V3 cost models (332/332/350 parameters), and the remaining
parameters preserved in `evidence/protocol-parameters.json`. Both targets are
in epoch 310.

The ChainDB capture used this reproducible bounded restore command for snapshot
`d98937f2521c040962797d65a45cac4a5350208a7bfe1fbaab9c71e1a3d0e90b`
(certificate `32acbb8d549812b34096ae159c999ab8550f34d54eb3deb37448e764370ab6bf`,
immutable 6135), including its certified ancillary files:

```sh
AGGREGATOR_ENDPOINT=https://aggregator.release-preprod.api.mithril.network/aggregator \
GENESIS_VERIFICATION_KEY="$(curl --fail --silent --show-error \
  https://raw.githubusercontent.com/IntersectMBO/mithril/main/mithril-infra/configuration/release-preprod/genesis.vkey)" \
ANCILLARY_VERIFICATION_KEY="$(curl --fail --silent --show-error \
  https://raw.githubusercontent.com/IntersectMBO/mithril/main/mithril-infra/configuration/release-preprod/ancillary.vkey)" \
timeout 1800 mithril-client cardano-db download \
  d98937f2521c040962797d65a45cac4a5350208a7bfe1fbaab9c71e1a3d0e90b \
  --backend v2 --start 6135 --end 6135 --include-ancillary \
  --download-dir /var/tmp/cabol-d04-db
```

The restored tip was block 5,125,612 at slot 132,584,502. The official node
then synced the short range containing both targets. Node 11.0.1 repeatedly
exited with its internal `ClosedDBError` while copying volatile blocks, so the
capture used bounded restarts and stopped after its persisted tip passed both
target slots. This node defect does not enter the evidence chain: the checked-in
blocks must still satisfy their Mithril-certified header hashes and their
header-committed block-body hashes on every offline gate.

## Exact certification command

Client version: `mithril-client 0.13.20+23e124d`; downloaded asset SHA-256:
`70da55e23b31e3a422459b1ae4ca1f848b950b858d036e870cc3eac6ffc94879`.

```sh
AGGREGATOR_ENDPOINT=https://aggregator.release-preprod.api.mithril.network/aggregator \
GENESIS_VERIFICATION_KEY="$(curl --fail --silent --show-error \
  https://raw.githubusercontent.com/IntersectMBO/mithril/main/mithril-infra/configuration/release-preprod/genesis.vkey)" \
timeout 180 mithril-client cardano-transaction certify \
  --unstable --backend v2 \
  'a4d04df82d7ee75090a670d5972a5f2e39471a502f709f4469d4c21afeb6c83a,e9b92de3376f0d75cd1ababc2be8b729f7c571ff44d246d5db4d6788663748f6,020dc2e7902bd9ef4e0d3bfa1d84062715d7888957a2f1aea920ceb4eb7681f6,d9b26b73fb3e4b82d300024ee76db14b6a8811b70bc1c2b1b5fde7c0758639e5,0f4b2614c3093a6d0bd3c7b1e1fbffc67e6d1d0bdbaa3cc35b41791b0f0f2c5e,45b2db056e3ab3c2b97ac504f342c9e783fae1701f05bfe6259efb9e04d39b7d,52248549703460f1c2538d1ecdb9dbba0749f98983576bcc956f348c246ac4f0,c930219ac8124cfffefe07eb577f6895d962a5ce03759ccc77ef86d20e417eae,ca50ae63a4e887487d73955b785a031838b5920282a0011993df5bc31d489a00' \
  --json
```

At capture time the official Cardano-transactions certificate was
`0f2d5cac140aca33ca6c382f16e4ad7632c8d1313a8cbda633cbdc9a180a2ddc`,
with Merkle root
`a346635e4a13789aa0f15a8f7a6268a0c5034ec9aec7c16787f6f6a17e195625`
and latest block 5,126,099. The official client verified the certificate chain
from the genesis key before emitting the preserved result.

## Official ledger derivation

The preserved `official-ledger-extractor` is a small package compiled against
the exact official ledger commit. Its checked package layout is
`ox-d04-extract.cabal` plus `app/Main.hs`. It:

1. decodes the raw Conway transactions at protocol version 11;
2. constructs the resolved `UTxO` from every output of the certified source
   transactions;
3. resolves each redeemer pointer with `conwayRedeemerPointerInverse`;
4. calls `toPlutusTxInfoForPurpose SPlutusV3` and `toPlutusArgs SPlutusV3`;
5. serializes `PV3.toData context` with the official Plutus API.

Before deriving contexts, it emits the regular, reference, and collateral
input sets decoded by the official ledger. This makes the classifications
above part of the reproducible derivation trace instead of a
transport-provider interpretation.

Build from a fresh exact official clone by adding the checked extractor
directory as a package in that clone's `cabal.project.local`:

```sh
git clone https://github.com/IntersectMBO/cardano-ledger.git /path/to/cardano-ledger-6176e413
git -C /path/to/cardano-ledger-6176e413 checkout \
  6176e413b2be9880c23cedbdaa899f9752693b22
printf 'packages: /absolute/path/to/official-ledger-extractor\n' \
  > /path/to/cardano-ledger-6176e413/cabal.project.local
```

Then check and build that exact package from the clone root and use its
executable on `evidence/raw-transactions.koios-transport.json`:

```sh
cd /path/to/cardano-ledger-6176e413
timeout 300 nix develop -c sh -c \
  'cd /absolute/path/to/official-ledger-extractor && cabal check'
timeout 600 nix develop -c cabal build ox-d04-extract
```

The first clean build can reach the wall-clock bound. Re-run the same bounded
build command if needed; Cabal retains the objects that each invocation
completed.

```sh
ox-d04-extract raw-transactions.koios-transport.json \
  a4d04df82d7ee75090a670d5972a5f2e39471a502f709f4469d4c21afeb6c83a \
  020dc2e7902bd9ef4e0d3bfa1d84062715d7888957a2f1aea920ceb4eb7681f6 \
  d9b26b73fb3e4b82d300024ee76db14b6a8811b70bc1c2b1b5fde7c0758639e5

ox-d04-extract raw-transactions.koios-transport.json \
  e9b92de3376f0d75cd1ababc2be8b729f7c571ff44d246d5db4d6788663748f6 \
  0f4b2614c3093a6d0bd3c7b1e1fbffc67e6d1d0bdbaa3cc35b41791b0f0f2c5e \
  45b2db056e3ab3c2b97ac504f342c9e783fae1701f05bfe6259efb9e04d39b7d \
  52248549703460f1c2538d1ecdb9dbba0749f98983576bcc956f348c246ac4f0 \
  c930219ac8124cfffefe07eb577f6895d962a5ce03759ccc77ef86d20e417eae \
  ca50ae63a4e887487d73955b785a031838b5920282a0011993df5bc31d489a00
```

The five serialized outputs are pinned by decoded-byte length and SHA-256 in
`verify_provenance.py` and decoded independently by CABOL's
`Plutus_data_cbor` module. CABOL then projects exact transaction ids, input and
reference-input counts, signatories, finite/negative-infinite validity,
nested-Map lovelace values, and purpose tags. The bounded gate also corrupts
constructor and byte boundaries and requires fail-closed results.

## Local gates

```sh
nix develop -c make test-ox-d04-live-chain
nix develop -c make test-kernel
nix develop -c make test-backend
nix develop -c make test-family-portfolio
git diff --check
```

The first gate is deterministic and offline. Re-running Mithril certification
is an explicit network provenance refresh, not part of the default test suite.
