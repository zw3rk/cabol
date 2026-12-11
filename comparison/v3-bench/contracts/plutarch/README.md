# Plutarch validators for v3-bench

Plutarch (`Plutonomicon/plutarch-plutus`) sources for the four workloads in
`src/{Auction,Vesting,Escrow,Minting,Common}.hs`, writer in `app/Main.hs`,
build driver `build.sh`. ABI and verdicts are defined by
`../../vectors.py`.

Status: **not-built** — the sources have NOT been type-checked or compiled
(GHC 9.8.4 / plutus-core 1.71 plan; same uncached-source-build wall measured
for Plinth: 134 derivations, 25-minute bounded attempt expired). See
`BUILD_STATUS.txt` for the exact evidence and unverified API points. No
Plutarch number appears in `../../RESULTS.md`.
