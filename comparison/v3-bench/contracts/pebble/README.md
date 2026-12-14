# Pebble validators for v3-bench

Idiomatic Pebble (HarmonicLabs/pebble, `@harmoniclabs/pebble-cli` 0.7.1,
pinned in `package.json`) in the export-function idiom: one exported
`(data) -> void` validator per workload taking the whole `ScriptContext`
as Data, casting the purpose/datum/redeemer to typed prelude structs
(`ScriptContext`, `Tx`, `Spend`/`Mint` purposes). ABI and verdicts are
defined by `../../vectors.py`; sources: `auction.pebble`, `vesting.pebble`,
`escrow.pebble`, `minting.pebble`.

## Build

```bash
nix develop ./comparison/v3-bench
cd comparison/v3-bench/contracts/pebble
npm ci --ignore-scripts --no-audit --no-fund   # provides ./node_modules/.bin/pebble
```

`run_bench.py` then compiles each workload with
`pebble export --function-name <workload>_validator` (traces removed,
`removeTraces: true` — the analogue of Aiken's `-t silent`) and converts
the Flat output to canonical textual UPLC with
`pebble uplc pretty --canonical`, which `pluc` evaluates. A `pebble`
binary on `PATH` (or `$PEBBLE_BIN`) is used when the local install is
absent. The runner checks both the CLI and compiler versions before scoring.
With neither executable available, the cells report `not-built`.
