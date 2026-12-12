# Moist validators for v3-bench

Idiomatic Moist (SeungheonOh/Moist, Lean 4.24.0 → UPLC): `@[onchain]`
validators taking a typed `ScriptContext` (`Moist.Cardano.V3`), with
`@[plutus_data]` datum/redeemer types matching the `../../vectors.py` wire
ABI and typed ledger helpers (signatories, outputs-at-address, AssocMap
value lookups) following the `SeungheonOh/moist-examples` idiom. Sources:
`Contracts/{Auction,Vesting,Escrow,Minting}.lean` + `Contracts/Common.lean`;
`GenUplc.lean` compiles each with the `compile!` elaborator and writes Flat
(moist pretty-printing is not pluc-canonical), which `build.sh` converts to
textual UPLC with the pinned `pluc --input-format flat --echo`.

The Moist compiler is vendored on first build into `vendor/moist`
(gitignored) at rev `9d52f745e3ad7b12b34d87a495e8c68f2ac7fba2` with two
documented lakefile patches: drop the private PlutusCore/Blaster
requirements (upstream's public `-Kci` CI configuration — the dependency
cannot be a path dep with `-Kci` propagated) and skip the `zig build` FFI
job when the static libs were built manually (Zig 0.15.2's build-runner
cannot link on macOS ≥ 26; on Darwin the FFI libs are compiled with an
explicit `aarch64-macos.14.0` target).

## Build

```bash
export PATH="$HOME/.elan/bin:<zig-0.15.2-dir>:$PATH"   # Lean 4.24.0 + Zig 0.15.2
cd comparison/v3-bench/contracts/moist
nix develop path:$PWD/../.. -c ./build.sh   # adds pinned pluc + aiken + python3
```

Writes `out/<workload>.uplc` + `.compile_seconds` (rebuild of the
`compile!` driver + render, 3 runs). `run_bench.py` reads `out/`
(override with `MOIST_OUT`); with no build output it reports Moist
`not-built` with `BUILD_STATUS.txt`.
