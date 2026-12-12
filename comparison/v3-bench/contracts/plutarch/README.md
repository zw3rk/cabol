# Plutarch validators for v3-bench

Plutarch (`Plutonomicon/plutarch-plutus`) sources for the four workloads in
`src/{Auction,Vesting,Escrow,Minting,Common}.hs`, writer in `app/Main.hs`,
build driver `build.sh`. ABI and verdicts are defined by
`../../vectors.py`.

Status: **built** — all four workloads compile to `out/*.uplc` and pass
62/62 vectors via pinned `pluc` (see `BUILD_STATUS.txt`).

Upstream Plutarch is **not vendored** in this repo. `cabal.project` fetches
`plutarch` 1.15.0, `plutarch-ledger-api` 3.8.0, and `plutarch-orphanage`
1.4.0 via Cabal `source-repository-package` entries pinned to upstream rev
`84f02d544c10d67084c8a0e304758ec8cfbc5dd7` (MIT, see `VENDOR.md` for the pin,
licence, and verification). A clean checkout therefore needs only network
access for Cabal's fetch (plus CHaP for plutus-core 1.71.0.0). Build in the
sub-flake shell:

```
nix develop path:$PWD -c ./build.sh   # run from this directory
```
