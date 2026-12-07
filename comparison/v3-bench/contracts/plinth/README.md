# Plinth validators for v3-bench

Idiomatic Plinth (PlutusTx plugin, SOP encoding, datum/redeemer types via
`PlutusTx.AsData.asData`) for the four workloads. ABI and verdicts are defined by
`../../vectors.py`. Sources: `src/{Auction,Vesting,Escrow,Minting}.hs`, shared
helpers in `src/Common.hs`, writer in `app/Main.hs`, build driver `build.sh`.

Status: the sources have NOT been type-checked or compiled yet (the Nix
dependency build did not finish in the time box); see `BUILD_STATUS.txt`.

## Reproduce

Standalone sub-flake (haskell.nix + CHaP, GHC 9.6.7, plutus 1.73), pinned by
`flake.lock`, copied from IntersectMBO/plinth-template. It does not touch the repo
root flake. cache.iog.io is a substituter but does not cover this plan, so the
~150 Haskell dependency derivations (plutus-core, plutus-tx, cardano-crypto-class,
...) are built from source. Run each step under `timeout`; completed derivations
stay in the store, so the build can be repeated until it finishes.

```
cd comparison/v3-bench/contracts/plinth
# 1. build the dev shell (dependencies); repeat until it succeeds
timeout 1800 nix build --max-jobs 8 --cores 4 -o /tmp/plinth-shell path:$PWD#devShells.aarch64-darwin.default
# 2. compile the validators and write out/<workload>.{cbor.hex,compile_seconds}
timeout 5400 nix develop path:$PWD -c ./build.sh
#    (build.sh also runs `aiken uplc decode --cbor --hex` -> out/<workload>.uplc; if
#     aiken is not on PATH in this shell, run that last loop from the repo root:
#     nix develop <repo root> -c aiken uplc decode --cbor --hex out/<w>.cbor.hex > out/<w>.uplc)
# 3. test (repo root)
nix develop -c python3 comparison/v3-bench/run_bench.py --lang plinth --workload vesting --runs 1
```
