# Damp: not-expressible on the v3-bench wire ABI

Status: **not-expressible** for all four workloads (see
`{auction,vesting,escrow,minting}.blocked`, published verbatim by
`run_bench.py`).

Checked 2026-12-11 against `SeungheonOh/damp` @
`96afe52f7e24a7ab43288ff2fbb398c4fd4dfe16` (only branch `main` /
`full-compact-parity`, identical revs): Damp's own README/DESIGN describe a
Lean 4 compiler that targets **Midnight** — contracts compile to ZKIR
circuits for Midnight's Impact VM (`lake exe damp-examples` emits
`zkir/<circuit>.zkir` + `contract.json`). There is no Plutus, UPLC, or
Cardano ScriptContext backend anywhere in `Damp/`; "plutus" occurs only in
the vendored Lean-blaster SMT benchmark examples. A Midnight ZKIR circuit
cannot be evaluated by the pinned `pluc` on Plutus V3 ScriptContext bytes,
so no honest on-chain metric exists for Damp in this bench.
