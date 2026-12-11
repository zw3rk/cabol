# Plutarch validators for v3-bench

Plutarch (`Plutonomicon/plutarch-plutus`) sources for the four workloads in
`src/{Auction,Vesting,Escrow,Minting,Common}.hs`, writer in `app/Main.hs`,
build driver `build.sh`. ABI and verdicts are defined by
`../../vectors.py`.

Status: **built** — all four workloads compile to `out/*.uplc` and pass
62/62 vectors via pinned `pluc` (see `BUILD_STATUS.txt`). Upstream
Plutarch sources are vendored locally under `vendor/plutarch-plutus/`
(gitignored build input, never committed); build in the sub-flake shell:

```
nix develop path:$PWD -c ./build.sh   # run from this directory
```
