# Damp: Lean 4 → Midnight ZKIR

Provenance (moved here from `comparison/v3-bench/contracts/damp/` on
2026-12-11; Damp was removed from the Plutus V3 bench because it has no
UPLC backend — see below):

Checked 2026-12-11 against `SeungheonOh/damp` @
`96afe52f7e24a7ab43288ff2fbb398c4fd4dfe16` (only branch `main` /
`full-compact-parity`, identical revs): Damp's own README/DESIGN describe a
Lean 4 compiler that targets **Midnight** — contracts compile to ZKIR
circuits for Midnight's Impact VM (`lake exe damp-examples` emits
`zkir/<circuit>.zkir` + `contract.json`). There is no Plutus, UPLC, or
Cardano ScriptContext backend anywhere in `Damp/`; "plutus" occurs only in
the vendored Lean-blaster SMT benchmark examples.

Per-workload note previously published verbatim in `v3-bench/RESULTS.md`
(`{auction,vesting,escrow,minting}.blocked`, identical text):

> Damp (SeungheonOh/damp @ 96afe52f7e24a7ab43288ff2fbb398c4fd4dfe16) is a
> Lean 4 compiler for Midnight, not Cardano: it compiles contracts to
> Midnight ZKIR circuits (Damp/Compile, docs/language.md) executed by
> Midnight's Impact VM/ZKIR checker. It has no Plutus/UPLC backend and
> cannot emit a Plutus V3 ScriptContext validator on the shared
> comparison/v3-bench/vectors.py wire ABI, so no workload can be measured
> by the pinned pluc evaluator. (Plutus appears in the vendored
> Lean-blaster benchmarks only, as SMT examples.)

Status in this bench: **tracked, not yet built/measured.** No Damp ZKIR
artifact or Impact VM measurement exists in this repository yet; nothing
here is a measured result. A future Damp cell must come from a real
`lake exe damp-examples` (or successor) build evaluated by Midnight's own
ZKIR checker, never from the Plutus `pluc` evaluator.
